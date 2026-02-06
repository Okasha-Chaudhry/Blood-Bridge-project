import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/screens/auth_screen.dart';
import 'package:blood_bridge/screens/home_screen.dart';
import 'package:blood_bridge/screens/profile_setup_screen.dart';
import 'package:blood_bridge/services/hive_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Hive for local storage
  await HiveService.init();

  // Initialize OneSignal (Replace with YOUR App ID)
  OneSignal.initialize("034bf7c3-03db-4817-a346-d8bc79d76362");  // â† ADD THIS

  // Request notification permission
  OneSignal.Notifications.requestPermission(true);  // â† ADD THIS

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BloodBridge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: primaryRed,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryRed,
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryRed,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryRed, width: 2),
          ),
        ),
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<bool> _hasProfile(String uid) async {
    // First check Hive (fast, offline)
    if (HiveService.hasLocalProfile()) {
      return true;
    }

    // If not in Hive, check Firestore and sync to Hive
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists) {
        // Sync to Hive for next time
        final profileData = doc.data()!;
        // We'll handle the sync in profile_setup_screen
        return true;
      }
    } catch (e) {
      print('Error checking profile: $e');
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: primaryRed),
                  SizedBox(height: 20),
                  Text(
                    'BloodBridge',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: primaryRed,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // User is authenticated
        if (snapshot.hasData) {
          final uid = snapshot.data!.uid;

          return FutureBuilder<bool>(
            future: _hasProfile(uid),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(color: primaryRed),
                  ),
                );
              }
              // Navigate based on profile existence
              return profileSnapshot.data == true
                  ? const HomeScreen() : const ProfileSetupScreen();
            },
          );
        }
        // User is not authenticated
        return const AuthScreen();
      },
    );
  }
}