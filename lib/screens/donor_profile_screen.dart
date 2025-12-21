import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/models/user_profile.dart';
import 'package:blood_bridge/screens/profile_setup_screen.dart';
import 'package:blood_bridge/services/hive_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class DonorProfileScreen extends StatefulWidget {
  const DonorProfileScreen({super.key});

  @override
  State<DonorProfileScreen> createState() => _DonorProfileScreenState();
}

class _DonorProfileScreenState extends State<DonorProfileScreen> {
  UserProfile? profile;
  String city = 'Loading...';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => loading = true);

    // Pehle local Hive se load (fast)
    final localProfile = HiveService.getProfile();
    if (localProfile != null) {
      profile = localProfile;
    }

    // City Firestore se load (manual field)
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (doc.exists) {
        final data = doc.data()!;
        city = data['city'] ?? 'Not set';
      }
    } catch (e) {
      city = 'Not set';
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (profile == null) {
      return const Scaffold(body: Center(child: Text('No profile found')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 60,
              backgroundColor: Colors.red,
              child: Icon(Icons.person, size: 60, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(profile!.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(profile!.bloodType, style: const TextStyle(fontSize: 32, color: Colors.red, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            _buildInfoRow('Phone', profile!.phone),
            _buildInfoRow('Age', profile!.age.toString()),
            _buildInfoRow('Last Donation', '90 days ago'),
            _buildInfoRow('Location', city),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
                  );
                  _loadProfile();  // Refresh after edit
                },
                style: ElevatedButton.styleFrom(backgroundColor: primaryRed),
                child: const Text('Edit Profile', style: TextStyle(fontSize: 18, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}