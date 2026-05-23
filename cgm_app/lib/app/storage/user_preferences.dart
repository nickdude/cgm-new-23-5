import 'package:shared_preferences/shared_preferences.dart';

class UserPreferences {
  static const String _keyPhoneNumber = 'phoneNumber';
  static const String _keyProfileCompleted = 'profileCompleted';
  static const String _keyOnboardingCompleted = 'onboardingCompleted';
  static const String _keyCgmConnected = 'cgmConnected';
  static const String _keyConnectedSensorSn = 'connectedSensorSn';

  static Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  static Future<String?> getPhoneNumber() async {
    final prefs = await _prefs;
    return prefs.getString(_keyPhoneNumber);
  }

  static Future<void> setPhoneNumber(String phoneNumber) async {
    final prefs = await _prefs;
    await prefs.setString(_keyPhoneNumber, phoneNumber);
  }

  static Future<bool> isProfileCompleted() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyProfileCompleted) ?? false;
  }

  static Future<void> setProfileCompleted(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyProfileCompleted, value);
  }

  static Future<bool> isOnboardingCompleted() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyOnboardingCompleted) ?? false;
  }

  static Future<void> setOnboardingCompleted(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyOnboardingCompleted, value);
  }

  static Future<bool> isCgmConnected() async {
    final prefs = await _prefs;
    return prefs.getBool(_keyCgmConnected) ?? false;
  }

  static Future<void> setCgmConnected(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_keyCgmConnected, value);
  }

  static Future<String?> getConnectedSensorSn() async {
    final prefs = await _prefs;
    return prefs.getString(_keyConnectedSensorSn);
  }

  static Future<void> setConnectedSensorSn(String? sn) async {
    final prefs = await _prefs;
    if (sn == null) {
      await prefs.remove(_keyConnectedSensorSn);
    } else {
      await prefs.setString(_keyConnectedSensorSn, sn);
    }
  }

  static Future<void> clearAll() async {
    final prefs = await _prefs;
    await prefs.remove(_keyPhoneNumber);
    await prefs.remove(_keyProfileCompleted);
    await prefs.remove(_keyOnboardingCompleted);
    await prefs.remove(_keyCgmConnected);
    await prefs.remove(_keyConnectedSensorSn);
  }
}
