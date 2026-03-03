import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  static const _kAccessTokenKey = 'access_token';

  Future<String?> readAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kAccessTokenKey);
  }

  Future<void> writeAccessToken(String? token) async {
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.trim().isEmpty) {
      await prefs.remove(_kAccessTokenKey);
    } else {
      await prefs.setString(_kAccessTokenKey, token);
    }
  }
}
