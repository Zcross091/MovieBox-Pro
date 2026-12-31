import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiService extends ChangeNotifier {
  static const String baseUrl = 'http://localhost:3000/api/v2';

  final http.Client _client = http.Client();

  Future<Map<String, dynamic>> getAppInfo() async {
    final response = await _client.get(Uri.parse('$baseUrl/app/info'));
    return json.decode(response.body);
  }

  Future<List<Map<String, dynamic>>> getVideos({
    String? type,
    bool? isVip,
    int limit = 50,
    int offset = 0,
  }) async {
    final uri = Uri.parse('$baseUrl/videos').replace(queryParameters: {
      if (type != null) 'type': type,
      if (isVip != null) 'isVip': isVip.toString(),
      'limit': limit.toString(),
      'offset': offset.toString(),
    });
    final response = await _client.get(uri);
    final data = json.decode(response.body);
    return List<Map<String, dynamic>>.from(data['videos'] ?? []);
  }

  Future<Map<String, dynamic>> getVideoDetail(String id) async {
    final response = await _client.get(Uri.parse('$baseUrl/videos/$id'));
    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> createSession(String email, String password) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/session/create'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email, 'password': password}),
    );
    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> getSignedStreamUrl({
    required String videoId,
    String quality = '1080p',
    String? sessionKey,
    String? uidV2Exp,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/stream/url'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'videoId': videoId,
        'quality': quality,
        if (sessionKey != null) 'sessionKey': sessionKey,
        if (uidV2Exp != null) 'uid_v2_exp': uidV2Exp,
      }),
    );
    return json.decode(response.body);
  }

  Future<List<String>> getQualities() async {
    final response = await _client.get(Uri.parse('$baseUrl/stream/qualities'));
    final data = json.decode(response.body);
    return List<String>.from(data['qualities'] ?? []);
  }
}
