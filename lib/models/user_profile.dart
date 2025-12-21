class UserProfile {
  final String uid;
  final String name;
  final String phone;
  final int age;  // ← New: Age add
  final String bloodType;
  final double? latitude;
  final double? longitude;
  final bool isDonor;
  final DateTime lastDonated;
  final String? deviceToken;  // ← New: For notifications

  UserProfile({
    required this.uid,
    required this.name,
    required this.phone,
    required this.age,
    required this.bloodType,
    this.latitude,
    this.longitude,
    this.isDonor = true,
    required this.lastDonated,
    this.deviceToken,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'phone': phone,
      'age': age,
      'bloodType': bloodType,
      'latitude': latitude,
      'longitude': longitude,
      'isDonor': isDonor,
      'lastDonated': lastDonated.toIso8601String(),
      'deviceToken': deviceToken,
    };
  }

  factory UserProfile.fromMap(Map<dynamic, dynamic> map) {
    return UserProfile(
      uid: map['uid'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      age: map['age'] as int? ?? 18,  // Safe casting
      bloodType: map['bloodType'] as String,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
      isDonor: map['isDonor'] as bool? ?? true,
      lastDonated: DateTime.parse(map['lastDonated'] as String? ?? DateTime.now().toIso8601String()),
      deviceToken: map['deviceToken'] as String?,
    );
  }
}