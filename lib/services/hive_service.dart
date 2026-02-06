import 'package:blood_bridge/models/user_profile.dart';
import 'package:hive_flutter/hive_flutter.dart';

class HiveService {
  static const String _userBoxName = 'userProfileBox';
  static Box<Map>? _userBox;

  // Initialize Hive
  static Future<void> init() async {
    await Hive.initFlutter();
    _userBox = await Hive.openBox<Map>(_userBoxName);
  }

  // Save user profile locally
  static Future<void> saveUserProfile(UserProfile profile) async {
    if (_userBox == null) await init();
    await _userBox!.put('currentUser', profile.toMap());
  }

  // Get user profile from local storage
  static UserProfile? getUserProfile() {
    if (_userBox == null) return null;
    final data = _userBox!.get('currentUser');
    if (data == null) return null;
    return UserProfile.fromMap(Map<String, dynamic>.from(data));
  }

  // Clear user profile (on logout)
  static Future<void> clearUserProfile() async {
    if (_userBox == null) await init();
    await _userBox!.delete('currentUser');
  }

  // Check if profile exists locally
  static bool hasLocalProfile() {
    if (_userBox == null) return false;
    return _userBox!.containsKey('currentUser');
  }

  // Update specific field
  static Future<void> updateField(String key, dynamic value) async {
    final profile = getUserProfile();
    if (profile == null) return;

    final profileMap = profile.toMap();
    profileMap[key] = value;
    await _userBox!.put('currentUser', profileMap);
  }

  // Close Hive box
  static Future<void> close() async {
    await _userBox?.close();
  }
}