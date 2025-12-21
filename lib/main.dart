import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/screens/auth_screen.dart';
import 'package:blood_bridge/screens/home_screen.dart';
import 'package:blood_bridge/screens/profile_setup_screen.dart';
import 'package:blood_bridge/services/hive_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await HiveService.init();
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
        appBarTheme: const AppBarTheme(backgroundColor: primaryRed, foregroundColor: Colors.white),
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.hasData) {
          // Pehle local Hive check
          if (HiveService.hasProfile()) {
            return const HomeScreen();
          }

          // Agar Hive mein nahi toh Firestore check (rare case)
          final uid = snapshot.data!.uid;
          return FutureBuilder<bool>(
            future: FirebaseFirestore.instance.collection('users').doc(uid).get().then((doc) => doc.exists),
            builder: (context, fsSnapshot) {
              if (fsSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              return fsSnapshot.data == true ? const HomeScreen() : const ProfileSetupScreen();
            },
          );
        }

        return const AuthScreen();
      },
    );
  }
}