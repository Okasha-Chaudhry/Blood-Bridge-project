import 'dart:convert';
import 'package:http/http.dart' as http;

class NotificationService {
  // OneSignal App ID - Replace with your actual OneSignal App ID
  static const String _oneSignalAppId = '034bf7c3-03db-4817-a346-d8bc79d76362';
  static const String _oneSignalRestApiKey = 'os_v2_app_anf7pqyd3nebpi2g3c6htv3dmljv6tkn3zuejvnos3cik6b2fofkxwawi6yfqjywtjoyqezycgs73y5w567euy34wifgdj7vu3c5pnq';

  // Send notification to specific user
  static Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $_oneSignalRestApiKey',
        },
        body: jsonEncode({
          'app_id': _oneSignalAppId,
          'include_external_user_ids': [userId],
          'headings': {'en': title},
          'contents': {'en': message},
          'data': data ?? {},
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error sending notification: $e');
      return false;
    }
  }

  // Send notification to multiple users
  static Future<bool> sendNotificationToMultipleUsers({
    required List<String> userIds,
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $_oneSignalRestApiKey',
        },
        body: jsonEncode({
          'app_id': _oneSignalAppId,
          'include_external_user_ids': userIds,
          'headings': {'en': title},
          'contents': {'en': message},
          'data': data ?? {},
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error sending notifications: $e');
      return false;
    }
  }

  // Send notification based on blood type filter
  static Future<bool> sendNotificationByBloodType({
    required String bloodType,
    required String title,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $_oneSignalRestApiKey',
        },
        body: jsonEncode({
          'app_id': _oneSignalAppId,
          'filters': [
            {'field': 'tag', 'key': 'bloodType', 'relation': '=', 'value': bloodType},
            {'field': 'tag', 'key': 'isDonor', 'relation': '=', 'value': 'true'},
          ],
          'headings': {'en': title},
          'contents': {'en': message},
          'data': data ?? {},
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error sending blood type notifications: $e');
      return false;
    }
  }

  // Initialize OneSignal for a user
  static Future<void> initializeForUser(String userId, Map<String, String> tags) async {
    // This would typically be done in your main.dart with OneSignal SDK
    // OneSignal.shared.setExternalUserId(userId);
    // OneSignal.shared.sendTags(tags);
    print('Initialize OneSignal for user: $userId with tags: $tags');
  }
}