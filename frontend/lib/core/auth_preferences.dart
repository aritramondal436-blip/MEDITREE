import 'package:shared_preferences/shared_preferences.dart';

class AuthPreferences {
  const AuthPreferences._();

  static const String rememberMeKey = 'remember_me';
  static const String savedEmailKey = 'saved_email';
  static const String userRoleKey = 'user_role';
  static const String providerTypeKey = 'provider_type';
  static const String providerVerificationStatusKey = 'provider_verification_status';

  static Future<bool> rememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(rememberMeKey) ?? false;
  }

  /// Returns the raw stored `remember_me` preference, or `null` if never set.
  static Future<bool?> rememberMeOrNull() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(rememberMeKey);
  }

  static Future<String?> savedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(savedEmailKey);
  }

  static Future<void> save({
    required bool rememberMe,
    String? email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(rememberMeKey, rememberMe);
    if (rememberMe && email != null) {
      await prefs.setString(savedEmailKey, email);
    } else {
      await prefs.remove(savedEmailKey);
    }
  }

  static Future<void> saveRole({
    required String role,
    String? providerType,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(userRoleKey, role);
    if (providerType == null || providerType.isEmpty) {
      await prefs.remove(providerTypeKey);
    } else {
      await prefs.setString(providerTypeKey, providerType);
    }
  }

  static Future<String?> savedRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(userRoleKey);
  }

  static Future<String?> savedProviderType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(providerTypeKey);
  }

  static Future<void> saveProviderVerificationStatus(String status) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(providerVerificationStatusKey, status);
  }

  static Future<String?> savedProviderVerificationStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(providerVerificationStatusKey);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(rememberMeKey, false);
    await prefs.remove(savedEmailKey);
    await prefs.remove(userRoleKey);
    await prefs.remove(providerTypeKey);
    await prefs.remove(providerVerificationStatusKey);
  }

  static Future<void> clear() => clearSession();
}
