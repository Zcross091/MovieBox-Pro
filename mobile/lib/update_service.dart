import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' as services;
import 'package:http/http.dart' as http;

/// A newer build of the matching flavor, pulled from the repo's latest
/// GitHub release.
class UpdateInfo {
  final int currentCode;
  final String currentName;
  final int latestCode;
  final String latestName;
  final String flavor;
  final String assetUrl;
  final String releaseUrl;

  const UpdateInfo({
    required this.currentCode,
    required this.currentName,
    required this.latestCode,
    required this.latestName,
    required this.flavor,
    required this.assetUrl,
    required this.releaseUrl,
  });
}

/// In-app updater for MovieBox Pro.
///
/// The check: reads the installed versionCode over the
/// "movieboxpro/updater" MethodChannel, fetches the repo's latest GitHub
/// release, and compares against the published `versionCode` line (with a
/// dotted versionName fallback for releases that predate it).
///
/// The install: "Update now" calls the native `install` method, which
/// downloads the flavor's APK to internal storage and hands it to the system
/// installer via PackageInstaller — no release page involved. Progress comes
/// back over the "movieboxpro/updater-progress" EventChannel.
///
/// The TV flavor is excluded: Android TV has no practical "install unknown
/// apps" flow, so self-updating only runs on phones.
class UpdateService {
  static const String _repo = 'Zcross091/MovieBox-Pro';

  static const services.MethodChannel _channel =
      services.MethodChannel('movieboxpro/updater');

  static final services.EventChannel _progress =
      services.EventChannel('movieboxpro/updater-progress');

  /// Latest release events: {stage: downloading|installing|done|blocked|error,
  /// percent?, doneBytes?, totalBytes?, message?}
  Stream<Map<String, dynamic>> get progress =>
      _progress.receiveBroadcastStream().map((e) => Map<String, dynamic>.from(e as Map));

  /// Returns an [UpdateInfo] when a newer matching-flavor APK is published,
  /// otherwise null (including for the TV flavor and on any network error).
  Future<UpdateInfo?> checkForUpdate() async {
    try {
      final flavor =
          await _channel.invokeMethod<String>('flavor') ?? 'phone';
      if (flavor == 'tv') return null;

      final current =
          await _channel.invokeMapMethod<String, dynamic>('currentVersion');
      final currentCode = (current?['versionCode'] as num?)?.toInt() ?? 0;
      final currentName = (current?['versionName'] as String?) ?? '';

      final res = await http.get(
        Uri.parse('https://api.github.com/$_repo/releases/latest'),
      );
      if (res.statusCode != 200) return null;
      final release = json.decode(res.body) as Map<String, dynamic>;

      // The CI release publishes one APK per flavor with a fixed name.
      final assetName = 'movieboxpro-$flavor.apk';
      final assets = (release['assets'] as List?) ?? const [];
      Map<String, dynamic>? asset;
      for (final a in assets.cast<Map<String, dynamic>>()) {
        if (a['name'] == assetName) {
          asset = a;
          break;
        }
      }
      if (asset == null) return null;

      final tag = (release['tag_name'] as String?) ?? '';
      final latestName = tag.startsWith('v') ? tag.substring(1) : tag;

      // Prefer the versionCode published in the release body; fall back to
      // a dotted versionName comparison for older releases.
      final codeMatch =
          RegExp(r'versionCode:\s*(\d+)').firstMatch(release['body'] as String? ?? '');
      final latestCode =
          int.tryParse(codeMatch?.group(1) ?? '') ?? null;

      final hasUpdate = latestCode != null
          ? latestCode > currentCode
          : _compareDotted(latestName, currentName) > 0;
      if (!hasUpdate) return null;

      return UpdateInfo(
        currentCode: currentCode,
        currentName: currentName,
        latestCode: latestCode ?? 0,
        latestName: latestName,
        flavor: flavor,
        assetUrl: (asset['browser_download_url'] as String?) ?? asset['url'].toString(),
        releaseUrl: (release['html_url'] as String?) ?? '',
      );
    } catch (_) {
      return null; // update checks must never break the app
    }
  }

  /// Starts the download + system install flow; follow [progress] for events.
  Future<void> install(UpdateInfo update) async {
    await _channel.invokeMethod('install', {'url': update.assetUrl});
  }

  /// 1.2.3 vs 1.10.0 -> -1 (numeric per segment, like versionCode semantics).
  static int _compareDotted(String a, String b) {
    final pa = a.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final pb = b.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    for (var i = 0; i < pa.length || i < pb.length; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x < y ? -1 : 1;
    }
    return 0;
  }
}

/// Shows the bottom slide-up update prompt.
///
/// Idle: "Installed x — Latest y" with [Later] / [Update now].
/// Once "Update now" is tapped the sheet switches to a progress state
/// (downloading %, installing) and the buttons collapse to [Later] (dismiss)
/// plus an install confirmation line when the system installer launches.
Future<void> showUpdateSheet(BuildContext context, UpdateInfo update) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => UpdateSheet(update: update),
  );
}

enum _InstallStage { idle, downloading, installing, done, error, blocked }

class UpdateSheet extends StatefulWidget {
  final UpdateInfo update;

  const UpdateSheet({super.key, required this.update});

  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<UpdateSheet> {
  final _service = UpdateService();
  late final StreamSubscription<Map<String, dynamic>> _sub;

  _InstallStage _stage = _InstallStage.idle;
  int _percent = 0;
  String _message = '';
  bool _installStarted = false;

  @override
  void initState() {
    super.initState();
    _sub = _service.progress.listen(_onProgress);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  void _onProgress(Map<String, dynamic> e) {
    if (!mounted) return;
    final stage = e['stage'] as String?;
    setState(() {
      switch (stage) {
        case 'downloading':
          _stage = _InstallStage.downloading;
          _percent = (e['percent'] as num?)?.toInt() ?? _percent;
        case 'installing':
          _stage = _InstallStage.installing;
        case 'done':
          _stage = _InstallStage.done;
        case 'blocked':
          _stage = _InstallStage.blocked;
          _message = (e['message'] as String?) ?? '';
        case 'error':
          _stage = _InstallStage.error;
          _message = (e['message'] as String?) ?? 'Update failed';
      }
    });
  }

  Future<void> _startInstall() async {
    setState(() {
      _installStarted = true;
      _stage = _InstallStage.downloading;
      _percent = 0;
      _message = '';
    });
    await _service.install(widget.update);
  }

  @override
  Widget build(BuildContext context) {
    final accent = const Color(0xFF6366F1);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B1F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                Icon(Icons.update, color: accent, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'MovieBox Pro update available',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _versionCard('Installed', widget.update.currentName, accent: Colors.white),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, color: Colors.white54),
                ),
                Expanded(
                  child: _versionCard('Latest', widget.update.latestName, accent: accent),
                ),
              ],
            ),
            if (_installStarted) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _stage == _InstallStage.downloading ? _percent / 100 : null,
                  minHeight: 6,
                  backgroundColor: Colors.white12,
                  color: accent,
                ),
              ),
              const SizedBox(height: 8),
              _statusText(),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Later'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed:
                        _installStarted && _stage != _InstallStage.error
                            ? null
                            : _startInstall,
                    child: _installStarted && _stage == _InstallStage.error
                        ? const Text('Try again')
                        : const Text('Update now'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusText() {
    switch (_stage) {
      case _InstallStage.downloading:
        return _line('Downloading… $_percent%', Colors.white70);
      case _InstallStage.installing:
        return _line('Preparing system installer…', Colors.white70);
      case _InstallStage.done:
        return _line('Confirm the install in the system dialog.', Colors.white70);
      case _InstallStage.blocked:
        return _line(_message.isEmpty
            ? 'Install blocked by the system.'
            : _message,
            Colors.orangeAccent);
      case _InstallStage.error:
        return _line(_message.isEmpty ? 'Update failed.' : _message, Colors.redAccent);
      case _InstallStage.idle:
        return const SizedBox.shrink();
    }
  }

  Widget _line(String text, Color color) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          text,
          style: TextStyle(color: color, fontSize: 13),
        ),
      );

  Widget _versionCard(String label, String value, {required Color accent}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
