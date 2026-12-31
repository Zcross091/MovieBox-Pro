import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'api_service.dart';
import 'auth_provider.dart';
import 'tv_keys.dart';

class VideoPlayerScreen extends StatefulWidget {
  final String videoId;
  final String? title;

  const VideoPlayerScreen({super.key, required this.videoId, this.title});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  final FocusScopeNode _rootFocusNode = FocusScopeNode();
  late TvKeys _tvKeys;
  bool _isPlaying = false;
  bool _isLoading = true;
  bool _showControls = true;
  Timer? _controlsTimer;

  String? _error;
  String _quality = '1080p';
  String _engine = 'ExoPlayer (Media3)';
  String _subtitleTrack = 'English (SRT)';
  String? _streamUrl;
  Map<String, dynamic>? _video;

  static const _kPlaceholderUrl =
      'https://devimages.devdn.apple.com/apps/appleTvClips/bbb/1280x720/bbb.mp4';

  final List<String> _qualities = ['360p', '720p', '1080p', '4K', '8K', 'org'];
  final List<String> _engines = ['ExoPlayer (Media3)', 'FebPlayer (VLC + FFmpeg)'];
  final List<String> _subtitleTracks = ['Off', 'English (SRT)', 'Spanish', 'French'];

  @override
  void initState() {
    super.initState();
    _tvKeys = TvKeys();
    _tvKeys.start(_onRemoteKey);
    _rootFocusNode.requestFocus();
    _initPlayer(_kPlaceholderUrl);
    _loadVideo();
    _startControlsTimer();
  }

  void _startControlsTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isPlaying) {
        setState(() => _showControls = false);
      }
    });
  }

  void _wakeControls() {
    if (!_showControls) {
      setState(() => _showControls = true);
    }
    _startControlsTimer();
  }

  Future<void> _initPlayer(String url) async {
    try {
      setState(() => _isLoading = true);
      final oldController = _videoController;
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      await oldController?.dispose();
      await _videoController!.initialize();
      _videoController!.setLooping(true);

      _videoController!.addListener(() {
        if (mounted) {
          setState(() {
            _isPlaying = _videoController!.value.isPlaying;
          });
        }
      });

      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlaying = _videoController!.value.isPlaying;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Player init failed: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadVideo() async {
    try {
      final api = context.read<ApiService>();
      final detail = await api.getVideoDetail(widget.videoId);
      if (mounted) {
        setState(() => _video = detail);
      }
      _fetchStream(detail['id'] ?? widget.videoId);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    }
  }

  Future<void> _fetchStream(String videoId) async {
    try {
      final api = context.read<ApiService>();
      final auth = context.read<AuthProvider>();
      final session = auth.session;
      final data = await api.getSignedStreamUrl(
        videoId: videoId,
        quality: _quality,
        sessionKey: session?['sessionKey'],
        uidV2Exp: session?['uid_v2_exp'],
      );
      final url = data['streamUrl'] as String?;
      if (url != null && url.isNotEmpty) {
        _streamUrl = url;
        debugPrint('Signed stream URL for ${_quality} via ${_engine}: $url');
        await _initPlayer(url);
      }
    } catch (e) {
      debugPrint('Stream fetch fallback: $e');
    }
  }

  void _togglePlayPause() {
    _wakeControls();
    if (_videoController == null || !_videoController!.value.isInitialized) return;
    setState(() {
      if (_videoController!.value.isPlaying) {
        _videoController!.pause();
        _isPlaying = false;
      } else {
        _videoController!.play();
        _isPlaying = true;
      }
    });
  }

  Future<void> _seekBy(int seconds) async {
    _wakeControls();
    if (_videoController == null || !_videoController!.value.isInitialized) return;
    final pos = _videoController!.value.position;
    final dur = _videoController!.value.duration;
    final target = (pos + Duration(seconds: seconds)).inMilliseconds;
    await _videoController!.seekTo(
      Duration(milliseconds: target.clamp(0, dur.inMilliseconds)),
    );
  }

  void _adjustVolume(double delta) {
    _wakeControls();
    if (_videoController == null || !_videoController!.value.isInitialized) return;
    final newVol = (_videoController!.value.volume + delta).clamp(0.0, 1.0);
    _videoController!.setVolume(newVol);
    setState(() {});
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      _wakeControls();
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.keyK) {
        _togglePlayPause();
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyJ) {
        _seekBy(-10);
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyL) {
        _seekBy(10);
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _adjustVolume(0.1);
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowDown) {
        _adjustVolume(-0.1);
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.escape) {
        Navigator.pop(context);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _onRemoteKey(String action) {
    _wakeControls();
    switch (action) {
      case 'media.play':
      case 'media.pause':
      case 'media.playPause':
        _togglePlayPause();
      case 'media.stop':
        if (_videoController != null && _videoController!.value.isInitialized) {
          _videoController!.pause();
          _videoController!.seekTo(Duration.zero);
          setState(() => _isPlaying = false);
        }
      case 'media.rewind':
        _seekBy(-10);
      case 'media.fastForward':
        _seekBy(10);
      case 'media.next':
      case 'media.previous':
        _changeQuality(action == 'media.next' ? 1 : -1);
      case 'guide':
        Navigator.of(context).pushNamed('/dashboard');
    }
  }

  void _changeQuality(int delta) {
    final idx = _qualities.indexOf(_quality);
    final target = (idx + delta).clamp(0, _qualities.length - 1);
    if (target == idx) return;
    setState(() => _quality = _qualities[target]);
    _fetchStream(widget.videoId);
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours > 0) {
      final hours = duration.inHours.toString().padLeft(2, '0');
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _controlsTimer?.cancel();
    _tvKeys.dispose();
    _videoController?.dispose();
    _rootFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null && !_isLoading) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, title: const Text('Error')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Color(0xFFE50914)),
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to Catalog', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: FocusScope(
        node: _rootFocusNode,
        onKeyEvent: _onKeyEvent,
        child: MouseRegion(
          onHover: (_) => _wakeControls(),
          child: GestureDetector(
            onTap: _wakeControls,
            child: Stack(
              children: [
                Center(child: _buildPlayerView()),
                if (_showControls) _buildPlayerOverlay(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerView() {
    return (_videoController != null && _videoController!.value.isInitialized)
        ? AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: VideoPlayer(_videoController!),
          )
        : const CircularProgressIndicator(color: Color(0xFFE50914));
  }

  Widget _buildPlayerOverlay() {
    final position = _videoController?.value.position ?? Duration.zero;
    final duration = _videoController?.value.duration ?? Duration.zero;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.85),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.9),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title ?? _video?['title'] ?? 'MovieBox Pro Player',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                      ),
                      Text(
                        'CDN KEY1..KEY8 Signed Stream • Engine: $_engine',
                        style: const TextStyle(fontSize: 11, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                // Engine Selector
                DropdownButton<String>(
                  value: _engine,
                  dropdownColor: const Color(0xFF181824),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  underline: const SizedBox(),
                  icon: const Icon(Icons.settings_suggest, color: Color(0xFFE50914), size: 18),
                  items: _engines
                      .map((eng) => DropdownMenuItem(value: eng, child: Text(eng)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _engine = val);
                      _fetchStream(widget.videoId);
                    }
                  },
                ),
              ],
            ),
          ),

          // Center Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 48,
                icon: const Icon(Icons.replay_10_rounded, color: Colors.white),
                onPressed: () => _seekBy(-10),
              ),
              const SizedBox(width: 24),
              IconButton(
                iconSize: 64,
                icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled, color: const Color(0xFFE50914)),
                onPressed: _togglePlayPause,
              ),
              const SizedBox(width: 24),
              IconButton(
                iconSize: 48,
                icon: const Icon(Icons.forward_10_rounded, color: Colors.white),
                onPressed: () => _seekBy(10),
              ),
            ],
          ),

          // Bottom Bar & Seekbar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(_formatDuration(position), style: const TextStyle(fontSize: 12, color: Colors.white)),
                    Expanded(
                      child: Slider(
                        value: position.inSeconds.toDouble().clamp(0.0, (duration.inSeconds > 0 ? duration.inSeconds.toDouble() : 1.0)),
                        max: (duration.inSeconds > 0 ? duration.inSeconds.toDouble() : 1.0),
                        activeColor: const Color(0xFFE50914),
                        inactiveColor: Colors.white24,
                        onChanged: (val) {
                          _seekBy((val - position.inSeconds).toInt());
                        },
                      ),
                    ),
                    Text(_formatDuration(duration), style: const TextStyle(fontSize: 12, color: Colors.white)),
                  ],
                ),
                Row(
                  children: [
                    // Subtitle Selector
                    const Icon(Icons.subtitles, size: 16, color: Colors.white70),
                    const SizedBox(width: 6),
                    DropdownButton<String>(
                      value: _subtitleTrack,
                      dropdownColor: const Color(0xFF181824),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      underline: const SizedBox(),
                      items: _subtitleTracks
                          .map((sub) => DropdownMenuItem(value: sub, child: Text(sub)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _subtitleTrack = val);
                        }
                      },
                    ),
                    const Spacer(),
                    // Quality Selector
                    const Icon(Icons.high_quality, size: 18, color: Color(0xFFE50914)),
                    const SizedBox(width: 6),
                    DropdownButton<String>(
                      value: _quality,
                      dropdownColor: const Color(0xFF181824),
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      underline: const SizedBox(),
                      items: _qualities
                          .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                          .toList(),
                      onChanged: (q) {
                        if (q != null) {
                          setState(() => _quality = q);
                          _fetchStream(widget.videoId);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
