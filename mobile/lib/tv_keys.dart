import 'dart:async';

import 'package:flutter/services.dart';

/// Bridges TV-remote hardware key events that the Android OS intercepts
/// before they reach Flutter's own event pipeline.
///
/// MainActivity (Kotlin) catches dedicated media keys (play/pause/rewind/
/// fast-forward/stop/record/zoom/guide/...) with onKeyDown() and forwards
/// them over the "movieboxpro/keys" MethodChannel. D-pad movement, DPAD_CENTER
/// and BACK are handled natively by Flutter's Focus system, so this class only
/// sees the buttons Flutter never gets.
///
/// Usage (typically at app start, e.g. in main()):
///
///   TvKeys().start((action) {
///     switch (action) {
///       case 'media.play':
///       case 'media.pause':
///       case 'media.playPause':
///         player.togglePlayPause();
///       ...
///     }
///   });
class TvKeys {
  static const MethodChannel _channel = MethodChannel('movieboxpro/keys');
  StreamSubscription<String>? _sub;

  /// Starts listening for forwarded TV-remote keys.
  void start(void Function(String action) onKey) {
    _sub ??= _channel.receiveBroadcastStream().listen((call) {
      if (call.method == 'onKey') {
        onKey(call.arguments as String? ?? 'media.unknown');
      }
    });
  }

  /// Stops the listener and clears the Android-side handler.
  void dispose() {
    _sub?.cancel();
    _sub = null;
    _channel.setMethodCallHandler(null);
  }
}

/// Human-readable map of forwarded key names for debug logging / dashboards.
const Map<String, String> kTvKeyNames = {
  'media.play': 'TV remote: play',
  'media.pause': 'TV remote: pause',
  'media.playPause': 'TV remote: play/pause',
  'media.stop': 'TV remote: stop',
  'media.rewind': 'TV remote: rewind',
  'media.fastForward': 'TV remote: fast-forward',
  'media.next': 'TV remote: next track',
  'media.previous': 'TV remote: previous track',
  'media.record': 'TV remote: record',
  'media.zoomIn': 'TV remote: zoom in',
  'media.zoomOut': 'TV remote: zoom out',
  'media.mute': 'TV remote: mute',
  'guide': 'TV remote: guide (EPG)',
};
