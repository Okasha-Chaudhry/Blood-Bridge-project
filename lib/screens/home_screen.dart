import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/screens/donor_profile_screen.dart';
import 'package:blood_bridge/screens/find_donor_screen.dart';
import 'package:blood_bridge/screens/my_requests_screen.dart';
import 'package:blood_bridge/screens/request_blood_screen.dart';
import 'package:blood_bridge/services/hive_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final profile = HiveService.getProfile();
    final displayName = profile?.name ?? user.displayName ?? user.email?.split('@')[0] ?? 'User';

    return Scaffold(
      appBar: AppBar(
        title: const Text('BloodBridge'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              await HiveService.clearProfile();  // Clear local profile to force setup on next login
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome, $displayName!',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Save lives with just a tap',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 40),

            // Quick Actions
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildActionCard(
                    context,
                    icon: Icons.emergency,
                    title: 'Request Blood',
                    color: Colors.red[600]!,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RequestBloodScreen())),
                  ),
                  _buildActionCard(
                    context,
                    icon: Icons.search,
                    title: 'Find Donors',
                    color: Colors.blue[600]!,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FindDonorScreen())),
                  ),
                  _buildActionCard(
                    context,
                    icon: Icons.list_alt,
                    title: 'My Requests',
                    color: Colors.green[600]!,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRequestsScreen())),
                  ),
                  _buildActionCard(
                    context,
                    icon: Icons.person,
                    title: 'My Profile',
                    color: Colors.purple[600]!,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonorProfileScreen())),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, {required IconData icon, required String title, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 60, color: color),
            const SizedBox(height: 16),
            Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}