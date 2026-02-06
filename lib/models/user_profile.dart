class UserProfile {
  final String uid;
  final String name;
  final String phone;
  final int age;
  final String bloodType;
  final String city;  // Added city field for better location matching
  final double? latitude;
  final double? longitude;
  final bool isDonor;
  final DateTime lastDonated;
  final String? deviceToken;
  final DateTime? createdAt;

  UserProfile({
    required this.uid,
    required this.name,
    required this.phone,
    required this.age,
    required this.bloodType,
    required this.city,
    this.latitude,
    this.longitude,
    this.isDonor = true,
    required this.lastDonated,
    this.deviceToken,
    this.createdAt,
  });

  // Check if user can donate (at least 3 months since last donation)
  bool get canDonate {
    final daysSinceLastDonation = DateTime.now().difference(lastDonated).inDays;
    return daysSinceLastDonation >= 90; // 3 months = ~90 days
  }

  // Get days until can donate again
  int get daysUntilCanDonate {
    final daysSinceLastDonation = DateTime.now().difference(lastDonated).inDays;
    final remaining = 90 - daysSinceLastDonation;
    return remaining > 0 ? remaining : 0;
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'phone': phone,
      'age': age,
      'bloodType': bloodType,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'isDonor': isDonor,
      'lastDonated': lastDonated.toIso8601String(),
      'deviceToken': deviceToken,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  factory UserProfile.fromMap(Map<dynamic, dynamic> map) {
    return UserProfile(
      uid: map['uid'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      age: map['age'] as int? ?? 18,
      bloodType: map['bloodType'] as String,
      city: map['city'] as String? ?? '',
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
      isDonor: map['isDonor'] as bool? ?? true,
      lastDonated: DateTime.parse(
          map['lastDonated'] as String? ?? DateTime.now().subtract(Duration(days: 365)).toIso8601String()
      ),
      deviceToken: map['deviceToken'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
    );
  }

  // Copy with method for easy updates
  UserProfile copyWith({
    String? name,
    String? phone,
    int? age,
    String? bloodType,
    String? city,
    double? latitude,
    double? longitude,
    bool? isDonor,
    DateTime? lastDonated,
    String? deviceToken,
  }) {
    return UserProfile(
      uid: uid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      age: age ?? this.age,
      bloodType: bloodType ?? this.bloodType,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDonor: isDonor ?? this.isDonor,
      lastDonated: lastDonated ?? this.lastDonated,
      deviceToken: deviceToken ?? this.deviceToken,
      createdAt: createdAt,
    );
  }
}