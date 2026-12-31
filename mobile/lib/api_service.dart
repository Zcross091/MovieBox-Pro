import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiService extends ChangeNotifier {
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:3000/api/v2';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api/v2';
    }
    return 'http://localhost:3000/api/v2';
  }

  final http.Client _client = http.Client();

  static const Map<String, String> _kStreamUrlMap = {
    'movie_1': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
    'movie_2': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',
    'tv_1': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
    'movie_3': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
    'tv_2': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
  };

  static const List<Map<String, dynamic>> _kFallbackVideos = [
    {
      'id': 'movie_1',
      'title': 'Cyberpunk Odyssey',
      'type': 'movie',
      'year': 2026,
      'isVip': true,
      'poster': 'https://images.unsplash.com/photo-1534447677768-be436bb09401?w=500&q=80',
      'backdrop': 'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=1200&q=80',
      'description': 'In a neo-futuristic metropolis, a rogue hacker uncovers a clandestine neural network control system.',
    },
    {
      'id': 'movie_2',
      'title': 'The Horizon Project',
      'type': 'movie',
      'year': 2025,
      'isVip': false,
      'poster': 'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=500&q=80',
      'backdrop': 'https://images.unsplash.com/photo-1506703719100-a0f3a48c0f86?w=1200&q=80',
      'description': 'A deep-space mission to the outer galaxy reveals an uncharted wormhole anomaly.',
    },
    {
      'id': 'tv_1',
      'title': 'Chronicles of Valhalla',
      'type': 'tv',
      'year': 2026,
      'isVip': true,
      'poster': 'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?w=500&q=80',
      'backdrop': 'https://images.unsplash.com/photo-1519681393784-d120267933ba?w=1200&q=80',
      'description': 'An epic saga following ancient Nordic warriors battling against mythical realm entities.',
    },
    {
      'id': 'movie_3',
      'title': 'Subzero Protocol',
      'type': 'movie',
      'year': 2024,
      'isVip': false,
      'poster': 'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?w=500&q=80',
      'backdrop': 'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1200&q=80',
      'description': 'An arctic research team races against time to prevent an environmental cascade failure.',
    },
    {
      'id': 'tv_2',
      'title': 'Silicon Valley Protocol',
      'type': 'tv',
      'year': 2025,
      'isVip': false,
      'poster': 'https://images.unsplash.com/photo-1526374965328-7f61d4dc18c5?w=500&q=80',
      'backdrop': 'https://images.unsplash.com/photo-1534447677768-be436bb09401?w=1200&q=80',
      'description': 'Tech founders navigate corporate intrigue, AI development, and venture capital wars.',
    },
  ];

  Future<Map<String, dynamic>> getAppInfo() async {
    try {
      final response = await _client.get(Uri.parse('$baseUrl/app/info')).timeout(const Duration(seconds: 2));
      return json.decode(response.body);
    } catch (_) {
      return {'name': 'MovieBox Pro', 'version': '26.1225.20'};
    }
  }

  Future<List<Map<String, dynamic>>> getVideos({
    String? type,
    bool? isVip,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/videos').replace(queryParameters: {
        if (type != null) 'type': type,
        if (isVip != null) 'isVip': isVip.toString(),
        'limit': limit.toString(),
        'offset': offset.toString(),
      });
      final response = await _client.get(uri).timeout(const Duration(seconds: 2));
      final data = json.decode(response.body);
      final list = List<Map<String, dynamic>>.from(data['videos'] ?? []);
      if (list.isNotEmpty) return list;
    } catch (_) {}
    return _kFallbackVideos;
  }

  Future<Map<String, dynamic>> getVideoDetail(String id) async {
    try {
      final cleanId = id.split('_s')[0];
      final response = await _client.get(Uri.parse('$baseUrl/videos/$cleanId')).timeout(const Duration(seconds: 2));
      return json.decode(response.body);
    } catch (_) {}
    final cleanId = id.split('_s')[0];
    return _kFallbackVideos.firstWhere(
      (v) => v['id'] == cleanId,
      orElse: () => {
        'id': id,
        'title': 'MovieBox Pro Stream',
        'type': 'movie',
        'year': 2026,
        'isVip': true,
        'poster': 'https://images.unsplash.com/photo-1534447677768-be436bb09401?w=500&q=80',
        'description': 'Stream media in Full HD / 4K with signed token stream URLs.',
      },
    );
  }

  Future<Map<String, dynamic>> createSession(String email, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/session/create'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      ).timeout(const Duration(milliseconds: 800));
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (_) {}
    return {
      'user': {
        'email': email.isNotEmpty ? email : 'demo@movieboxpro.app',
        'isVip': true,
      },
      'sessionKey': 'AES_GCM_ENVELOPE_DEMO_KEY_KEYSTORE_V2',
      'uid_v2_exp': '1776421840',
      'sk_ver': '0x261225',
    };
  }

  Future<Map<String, dynamic>> getSignedStreamUrl({
    required String videoId,
    String quality = '1080p',
    String? sessionKey,
    String? uidV2Exp,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/stream/url'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'videoId': videoId,
          'quality': quality,
          if (sessionKey != null) 'sessionKey': sessionKey,
          if (uidV2Exp != null) 'uid_v2_exp': uidV2Exp,
        }),
      ).timeout(const Duration(seconds: 2));
      final resMap = json.decode(response.body);
      if (resMap['streamUrl'] != null) {
        return resMap;
      }
    } catch (_) {}

    final cleanId = videoId.split('_s')[0];
    final mediaUrl = _kStreamUrlMap[cleanId] ??
        'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4';
    final signedUrl =
        '$mediaUrl?KEY1=auth_token_signed_sha256&KEY2=1776421840&KEY3=${quality == "org" ? "15" : "10"}&KEY4=world&KEY5=output_$videoId.mp4&KEY7=febbox_video_quality_list_v3&KEY8=29607030';

    return {
      'streamUrl': signedUrl,
      'quality': quality,
      'videoId': videoId,
      'player': 'exo_or_feb',
    };
  }

  Future<List<String>> getQualities() async {
    try {
      final response = await _client.get(Uri.parse('$baseUrl/stream/qualities')).timeout(const Duration(seconds: 2));
      final data = json.decode(response.body);
      return List<String>.from(data['qualities'] ?? []);
    } catch (_) {
      return ['360p', '720p', '1080p', '4K', '8K', 'org'];
    }
  }
}
