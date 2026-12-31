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
  String? _error;
  String _quality = '1080p';
  String? _streamUrl;
  Map<String, dynamic>? _video;

  static const _kPlaceholderUrl =
      'https://devimages.devdn.apple.com/apps/appleTvClips/bbb/1280x720/bbb.mp4';
  final List<String> _qualities = ['360p', '720p', '1080p', '4K', '8K', 'org'];

  @override
  void initState() {
    super.initState();
    _tvKeys = TvKeys();
    _tvKeys.start(_onRemoteKey);
    _rootFocusNode.requestFocus();
    _initPlayer(_kPlaceholderUrl);
    _loadVideo();
  }

  Future<void> _initPlayer(String url) async {
    try {
      setState(() => _isLoading = true);
      final oldController = _videoController;
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      await oldController?.dispose();
      await _videoController!.initialize();
      _videoController!.setLooping(true);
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
        debugPrint('Signed stream URL for ${_quality}: $url');
        await _initPlayer(url);
      }
    } catch (e) {
      debugPrint('Stream fetch fallback: $e');
    }
  }

  void _togglePlayPause() {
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
    if (_videoController == null || !_videoController!.value.isInitialized) return;
    final pos = _videoController!.value.position;
    final dur = _videoController!.value.duration;
    final target = (pos + Duration(seconds: seconds)).inMilliseconds;
    await _videoController!.seekTo(
      Duration(
        milliseconds: target.clamp(0, dur.inMilliseconds),
      ),
    );
  }

  void _adjustVolume(double delta) {
    if (_videoController == null || !_videoController!.value.isInitialized) return;
    final newVol = (_videoController!.value.volume + delta).clamp(0.0, 1.0);
    _videoController!.setVolume(newVol);
    setState(() {});
  }

  // Windows PC / Desktop keyboard shortcuts & controls
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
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

  // TV remote buttons forwarded from MainActivity (media.play/pause/rewind/ff/...)
  void _onRemoteKey(String action) {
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

  @override
  void dispose() {
    _tvKeys.dispose();
    _videoController?.dispose();
    _rootFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null && !_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(_error!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back'),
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
        child: Column(
          children: [
            _buildPlayer(),
            _buildControlsBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayer() {
    return Expanded(
      child: GestureDetector(
        onTap: _togglePlayPause,
        child: Center(
          child: (_videoController != null && _videoController!.value.isInitialized)
              ? AspectRatio(
                  aspectRatio: _videoController!.value.aspectRatio,
                  child: VideoPlayer(_videoController!),
                )
              : const CircularProgressIndicator(),
        ),
      ),
    );
  }

  Widget _buildControlsBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: Colors.black87,
      child: Row(
        children: [
          IconButton(
            icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, size: 40),
            color: const Color(0xFF10B981),
            onPressed: (_videoController != null && _videoController!.value.isInitialized)
                ? _togglePlayPause
                : null,
            tooltip: 'Play/Pause (Space / K / TV button)',
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.replay_10),
            color: Colors.white,
            onPressed: () => _seekBy(-10),
            tooltip: 'Rewind 10s (Left Arrow / J)',
          ),
          IconButton(
            icon: const Icon(Icons.forward_10),
            color: Colors.white,
            onPressed: () => _seekBy(10),
            tooltip: 'Fast-forward 10s (Right Arrow / L)',
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title ?? _video?['title'] ?? 'Video',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  _streamUrl != null
                      ? 'Stream Active (Signed Token KEY1..KEY8)'
                      : 'Connecting to Feb API v2 backend...',
                  style: const TextStyle(fontSize: 12, color: Colors.white54),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          DropdownButton<String>(
            value: _quality,
            dropdownColor: Colors.grey[900],
            borderRadius: BorderRadius.circular(8),
            items: _qualities
                .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                .toList(),
            onChanged: (q) {
              if (q != null) {
                setState(() => _quality = q);
                _fetchStream(widget.videoId);
              }
            },
            hint: const Text('Quality'),
          ),
        ],
      ),
    );
  }
}

