package com.movieboxpro.android

import android.content.Intent
import android.hardware.KeyEvent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

/**
 * Shared by both flavors.
 *
 * On the TV variant this is where TV-remote compatibility lives: Flutter's own
 * event pipeline receives D-pad (DPAD_*) and most keys, but dedicated media
 * keys on TV remotes (PLAY, PAUSE, REWIND, FAST_FORWARD, STOP, RECORD, ZOOM,
 * NEXT/previous) are intercepted by the OS media-key stack and never reach
 * Flutter. We catch them here with onKeyDown and forward them to Dart over
 * the "movieboxpro/keys" MethodChannel, which Dart listens to in
 * lib/tv_keys.dart.
 *
 * Also hosts the in-app updater:
 *   MethodChannel "movieboxpro/updater"   - currentVersion / flavor / install
 *   EventChannel  "movieboxpro/updater-progress"
 *       events: {stage: "downloading", percent, doneBytes, totalBytes}
 *                {stage: "installing"}
 *                {stage: "done"}
 *                {stage: "blocked", message}
 *                {stage: "error", message}
 *
 * `install` downloads a release APK to internal storage and hands it to the
 * system installer via PackageInstaller, so the user never has to visit the
 * release page.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val KEY_CHANNEL = "movieboxpro/keys"
        private const val UPDATER_CHANNEL = "movieboxpro/updater"
        private const val UPDATER_PROGRESS_CHANNEL = "movieboxpro/updater-progress"
    }

    private var keyChannel: MethodChannel? = null
    private var progressSink: EventChannel.EventSink? = null
    private val uiHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        keyChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, KEY_CHANNEL)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_PROGRESS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, events: EventChannel.EventSink) {
                    progressSink = events
                }

                override fun onCancel(args: Any?) {
                    progressSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "currentVersion" -> {
                        @Suppress("DEPRECATION")
                        val pi = packageManager.getPackageInfo(packageName, 0)
                        result.success(
                            mapOf(
                                "versionCode" to pi.longVersionCode,
                                "versionName" to (pi.versionName ?: ""),
                            ),
                        )
                    }
                    "flavor" -> {
                        // com.movieboxpro.android -> phone, com.movieboxpro.android.tv -> tv
                        result.success(
                            if (packageName != null && packageName.endsWith(".tv")) "tv" else "phone"
                        )
                    }
                    "install" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrBlank()) {
                            result.error("BAD_ARGUMENT", "url is required", null)
                        } else {
                            downloadAndInstall(url)
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // BACK on TV remotes is handled by the system (ComponentActivity.onBackPressed)
    // and also reaches Flutter's focus system, so no custom override is needed.

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        when (keyCode) {
            KeyEvent.KEYCODE_MEDIA_PLAY,
            KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
            KeyEvent.KEYCODE_MEDIA_PAUSE,
            KeyEvent.KEYCODE_MEDIA_STOP,
            KeyEvent.KEYCODE_MEDIA_REWIND,
            KeyEvent.KEYCODE_MEDIA_FAST_FORWARD,
            KeyEvent.KEYCODE_MEDIA_NEXT,
            KeyEvent.KEYCODE_MEDIA_PREVIOUS,
            KeyEvent.KEYCODE_MEDIA_RECORD,
            KeyEvent.KEYCODE_ZOOM_IN,
            KeyEvent.KEYCODE_ZOOM_OUT,
            KeyEvent.KEYCODE_MUTE,
            KeyEvent.KEYCODE_GUIDE,
            KeyEvent.KEYCODE_TV,
            KeyEvent.KEYCODE_KBD,
            KeyEvent.KEYCODE_VIDEO,
            KeyEvent.KEYCODE_AV,
            KeyEvent.KEYCODE_INFO -> {
                keyChannel?.invokeMethod("onKey", keyName(keyCode))
                return true
            }
            KeyEvent.KEYCODE_DPAD_CENTER,
            KeyEvent.KEYCODE_ENTER -> {
                keyChannel?.invokeMethod("onKey", "center")
                // Let Flutter's focus system also process it
                return super.onKeyDown(keyCode, event)
            }
            else -> return super.onKeyDown(keyCode, event)
        }
    }

    private fun keyName(keyCode: Int): String = when (keyCode) {
        KeyEvent.KEYCODE_MEDIA_PLAY, KeyEvent.KEYCODE_PLAY -> "media.play"
        KeyEvent.KEYCODE_MEDIA_PAUSE, KeyEvent.KEYCODE_PAUSE -> "media.pause"
        KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE -> "media.playPause"
        KeyEvent.KEYCODE_MEDIA_STOP, KeyEvent.KEYCODE_MEDIA_CLOSE -> "media.stop"
        KeyEvent.KEYCODE_MEDIA_REWIND -> "media.rewind"
        KeyEvent.KEYCODE_MEDIA_FAST_FORWARD -> "media.fastForward"
        KeyEvent.KEYCODE_MEDIA_NEXT -> "media.next"
        KeyEvent.KEYCODE_MEDIA_PREVIOUS -> "media.previous"
        KeyEvent.KEYCODE_MEDIA_RECORD -> "media.record"
        KeyEvent.KEYCODE_ZOOM_IN -> "media.zoomIn"
        KeyEvent.KEYCODE_ZOOM_OUT -> "media.zoomOut"
        KeyEvent.KEYCODE_MUTE -> "media.mute"
        KeyEvent.KEYCODE_GUIDE -> "guide"
        else -> "media.unknown"
    }

    // ---------------------------------------------------------------------
    // In-app updater: download APK -> PackageInstaller -> system install UI
    // ---------------------------------------------------------------------

    private fun emitProgress(stage: String, extra: Map<String, Any> = emptyMap()) {
        // Event sinks must be used on the platform (main) thread.
        uiHandler.post {
            progressSink?.success(mutableMapOf<String, Any>("stage" to stage).apply { putAll(extra) })
        }
    }

    private fun downloadAndInstall(url: String) {
        Thread {
            try {
                val dir = File(filesDir, "updates")
                if (!dir.exists()) dir.mkdirs()
                val target = File(dir, "movieboxpro-update.apk")

                // 1. Download the APK
                val conn = URL(url).openConnection() as HttpURLConnection
                conn.connect()
                val http = conn.responseCode
                if (http != 200) {
                    conn.disconnect()
                    emitProgress("error", mapOf("message" to "Download failed: HTTP $http"))
                    return@Thread
                }
                val total = conn.contentLength.toLong()
                var lastPercent = -1
                conn.inputStream.use { input ->
                    target.outputStream().use { out ->
                        val buf = ByteArray(64 * 1024)
                        var read = 0L
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            out.write(buf, 0, n)
                            read += n
                            if (total > 0) {
                                val pct = ((read * 100) / total).toInt()
                                if (pct != lastPercent) {
                                    lastPercent = pct
                                    emitProgress(
                                        "downloading",
                                        mapOf("percent" to pct, "doneBytes" to read, "totalBytes" to total),
                                    )
                                }
                            }
                        }
                    }
                }
                conn.disconnect()
                if (!target.exists() || target.length() < 1024L) {
                    emitProgress("error", mapOf("message" to "Download failed: empty file"))
                    return@Thread
                }

                // 2. Hand the APK to the system installer via PackageInstaller
                emitProgress("installing")
                @Suppress("DEPRECATION")
                val session = packageManager.packageInstaller.openSession(target, target.length())
                try {
                    @Suppress("DEPRECATION")
                    val response = session.openOutputStream()
                    val fd = response.channel
                    ParcelFileDescriptor.AutoCloseOutputStream(fd).use { out ->
                        target.inputStream().copyTo(out)
                    }
                    @Suppress("DEPRECATION")
                    session.commit(fd)

                    val intent: Intent =
                        if (Build.VERSION.SDK_INT >= 34) {
                            packageManager.packageInstaller.startInstallPackage(session.sessionId, Intent())
                        } else {
                            @Suppress("DEPRECATION")
                            session.createInstallIntent()
                        }
                    uiHandler.post {
                        try {
                            startActivity(intent)
                            emitProgress("done")
                        } catch (e: SecurityException) {
                            // "Install unknown apps" not allowed for this source yet.
                            val settings = Intent(
                                android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName"),
                            )
                            startActivity(settings)
                            emitProgress(
                                "blocked",
                                mapOf("message" to "Permission to install unknown apps is required"),
                            )
                        }
                    }
                } finally {
                    session.close()
                }
                target.delete() // the installer session already holds a copy
            } catch (e: Exception) {
                emitProgress("error", mapOf("message" to (e.message ?: "Update failed")))
            }
        }.start()
    }
}
