import 'package:hive_flutter/hive_flutter.dart';
import 'package:blood_bridge/models/user_profile.dart';

class HiveService {
  static const String _profileBox = 'user_profile_box';
  static const String _profileKey = 'current_user_profile';
  static late Box _box;  // Static box for app-wide access

  // Initialize Hive and open box (call in main.dart)
  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_profileBox);
  }

  // Save user profile locally
  static Future<void> saveProfile(UserProfile profile) async {
    await _box.put(_profileKey, profile.toMap());
  }

  // Get saved profile
  static UserProfile? getProfile() {
    final data = _box.get(_profileKey);
    if (data != null && data is Map) {
      return UserProfile.fromMap(Map<String, dynamic>.from(data as Map));
    }
    return null;
  }

  // Check if profile exists
  static bool hasProfile() {
    return _box.containsKey(_profileKey);
  }

  // Delete profile (for logout)
  static Future<void> clearProfile() async {
    await _box.delete(_profileKey);
  }
}