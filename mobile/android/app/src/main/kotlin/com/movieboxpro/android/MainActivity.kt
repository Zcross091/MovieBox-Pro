package com.movieboxpro.android

import android.hardware.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterSplashView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val KEY_CHANNEL = "movieboxpro/keys"
    }

    private var keyChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        keyChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, KEY_CHANNEL)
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
            KeyEvent.KEYCODE_PLAY,
            KeyEvent.KEYCODE_PAUSE,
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
}
