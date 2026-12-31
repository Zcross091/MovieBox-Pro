import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'api_service.dart';
import 'auth_provider.dart';

class VideoPlayerScreen extends StatefulWidget {
  final String videoId;

  const VideoPlayerScreen({super.key, required this.videoId});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  Map<String, dynamic>? _video;
  String? _streamUrl;
  bool _isLoading = true;
  String? _error;
  String _quality = '1080p';

  final List<String> _qualities = ['360p', '720p', '1080p', '4K', '8K', 'org'];

  @override
  void initState() {
    super.initState();
    _loadVideo();
  }

  Future<void> _loadVideo() async {
    try {
      final api = context.read<ApiService>();
      final detail = await api.getVideoDetail(widget.videoId);
      setState(() => _video = detail);
      _fetchStream();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchStream() async {
    if (_video == null) return;
    try {
      final api = context.read<ApiService>();
      final auth = context.read<AuthProvider>();
      final session = auth.session;
      final data = await api.getSignedStreamUrl(
        videoId: widget.videoId,
        quality: _quality,
        sessionKey: session?['sessionKey'],
        uidV2Exp: session?['uid_v2_exp'],
      );
      setState(() {
        _streamUrl = data['streamUrl'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _video == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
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
      body: Column(
        children: [
          AppBar(
            title: Text(_video?['title'] ?? 'Video'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: _streamUrl != null
                ? _buildPlayer()
                : const Center(child: CircularProgressIndicator()),
          ),
          _buildStreamInfo(),
        ],
      ),
    );
  }

  Widget _buildPlayer() {
    return Column(
      children: [
        Expanded(
          child: Container(
            color: Colors.black,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_circle, size: 80, color: Colors.white54),
                  const SizedBox(height: 16),
                  const Text(
                    'Video Player',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _streamUrl!,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF10B981),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          color: const Color(0xFF1A1A1A),
          child: Row(
            children: [
              const Icon(Icons.play_circle, color: Color(0xFF10B981), size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _video?['title'] ?? 'Video',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Signed URL: KEY1..KEY8',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              DropdownButton<String>(
                value: _quality,
                items: _qualities
                    .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                    .toList(),
                onChanged: (q) {
                  if (q != null) {
                    setState(() => _quality = q);
                    _fetchStream();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStreamInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: const Color(0xFF1A1A1A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Stream Details',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _infoRow('Engine', 'FebPlayer / ExoPlayer'),
          _infoRow('User-Agent', 'FebPlayer'),
          _infoRow('Quality List', 'febbox_video_quality_list_v3'),
          _infoRow('Format', 'KEY1..KEY8 signed CDN URL'),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
