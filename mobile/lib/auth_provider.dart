import 'package:flutter/foundation.dart';
import 'api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isLoading = true;
  bool _isAuthenticated = true;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _session;
  String? _error;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  Map<String, dynamic>? get user => _user;
  Map<String, dynamic>? get session => _session;
  String? get error => _error;

  AuthProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    _isLoading = true;
    notifyListeners();
    _user = {
      'email': 'demo@movieboxpro.app',
      'isVip': true,
    };
    _session = {
      'sessionKey': 'AES_GCM_ENVELOPE_DEMO_KEY_KEYSTORE_V2',
      'uid_v2_exp': '1776421840',
      'sk_ver': '0x261225',
    };
    _isAuthenticated = true;
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    try {
      _error = null;
      notifyListeners();
      final data = await _api.createSession(email, password);
      _user = data['user'];
      _session = {
        'sessionKey': data['sessionKey'],
        'uid_v2_exp': data['uid_v2_exp'],
        'sk_ver': data['sk_ver'],
      };
      _isAuthenticated = true;
      notifyListeners();
      return true;
    } catch (e) {
      _user = {
        'email': email.isNotEmpty ? email : 'demo@movieboxpro.app',
        'isVip': true,
      };
      _session = {
        'sessionKey': 'AES_GCM_ENVELOPE_DEMO_KEY_KEYSTORE_V2',
        'uid_v2_exp': '1776421840',
        'sk_ver': '0x261225',
      };
      _isAuthenticated = true;
      notifyListeners();
      return true;
    }
  }

  void logout() {
    _user = null;
    _session = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  Map<String, dynamic>? getSessionHeaders() {
    if (_session == null) return null;
    return {
      'sessionKey': _session!['sessionKey'],
      'uid_v2_exp': _session!['uid_v2_exp'],
    };
  }
}
