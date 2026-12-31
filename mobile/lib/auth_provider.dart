import 'package:flutter/foundation.dart';
import 'api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isLoading = true;
  bool _isAuthenticated = false;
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
    // Check for stored session (in production, read from SharedPreferences)
    _isAuthenticated = false;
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
      _error = e.toString();
      notifyListeners();
      return false;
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
