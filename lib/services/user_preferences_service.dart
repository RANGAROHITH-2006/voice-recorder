import 'package:shared_preferences/shared_preferences.dart';

class UserPreferencesService {
  static const String _keyEmail = 'user_email';
  static const String _keyFirstName = 'user_first_name';
  static const String _keyLastName = 'user_last_name';
  static const String _keyProfileImageUrl = 'user_profile_image_url';
  static const String _keyFullName = 'user_full_name';

  // Save user data to local storage
  static Future<void> saveUserData({
    required String email,
    required String firstName,
    required String lastName,
    String? profileImageUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyEmail, email);
    await prefs.setString(_keyFirstName, firstName);
    await prefs.setString(_keyLastName, lastName);
    await prefs.setString(_keyFullName, '$firstName $lastName'.trim());
    
    if (profileImageUrl != null) {
      await prefs.setString(_keyProfileImageUrl, profileImageUrl);
    }
  }

  // Get user email
  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEmail);
  }

  // Get user first name
  static Future<String?> getUserFirstName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyFirstName);
  }

  // Get user last name
  static Future<String?> getUserLastName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLastName);
  }

  // Get user full name
  static Future<String?> getUserFullName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyFullName);
  }

  // Get user profile image URL
  static Future<String?> getUserProfileImageUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyProfileImageUrl);
  }

  // Get all user data
  static Future<Map<String, String?>> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'email': prefs.getString(_keyEmail),
      'firstName': prefs.getString(_keyFirstName),
      'lastName': prefs.getString(_keyLastName),
      'fullName': prefs.getString(_keyFullName),
      'profileImageUrl': prefs.getString(_keyProfileImageUrl),
    };
  }

  // Clear user data
  static Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyFirstName);
    await prefs.remove(_keyLastName);
    await prefs.remove(_keyFullName);
    await prefs.remove(_keyProfileImageUrl);
  }

  // Check if user data exists
  static Future<bool> hasUserData() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyEmail);
  }
}
