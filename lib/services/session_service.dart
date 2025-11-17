import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const _kEmail = 'session_email';
  static const _kDisplayName = 'session_display_name';
  static const _kLoggedIn = 'session_logged_in';

  Future<void> setUser({required String email, String? displayName}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEmail, email);
    if (displayName != null) {
      await prefs.setString(_kDisplayName, displayName);
    }
    await prefs.setBool(_kLoggedIn, true);
  }

  Future<void> updateDisplayName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDisplayName, name);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kEmail);
    await prefs.remove(_kDisplayName);
    await prefs.setBool(_kLoggedIn, false);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kLoggedIn) ?? false;
  }

  Future<String?> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kEmail);
  }

  Future<String?> getDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kDisplayName);
  }
}
