import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure key-value persistence. On Android this uses encrypted shared
/// preferences protected by Android Keystore; no database or plaintext file.
class ThemePrefs {
  static const _key = 'app_theme_mode';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: true),
  );

  static Future<bool> loadThemeMode() async {
    final value = await _storage.read(key: _key);
    return value != 'light';
  }

  static Future<void> saveThemeMode(bool isDarkMode) {
    return _storage.write(key: _key, value: isDarkMode ? 'dark' : 'light');
  }
}
