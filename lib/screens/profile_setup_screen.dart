import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/models/user_profile.dart';
import 'package:blood_bridge/screens/home_screen.dart';
import 'package:blood_bridge/services/hive_service.dart';
import 'package:blood_bridge/services/location_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _ageController = TextEditingController();
  final _cityController = TextEditingController();
  String? _selectedBloodType;
  bool _isDonor = true;
  bool _isLoading = false;
  String _locationStatus = 'Tap to get location';
  bool _locationError = false;

  @override
  void initState() {
    super.initState();
    _loadExistingProfile();  // Edit mode ke liye pre-fill
  }

  Future<void> _loadExistingProfile() async {
    final localProfile = HiveService.getProfile();
    if (localProfile != null) {
      _nameController.text = localProfile.name;
      _phoneController.text = localProfile.phone;
      _ageController.text = localProfile.age.toString();
      _selectedBloodType = localProfile.bloodType;
      _isDonor = localProfile.isDonor;

      // City Firestore se load (manual thi)
      try {
        final userId = FirebaseAuth.instance.currentUser!.uid;
        final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
        if (doc.exists) {
          final data = doc.data()!;
          _cityController.text = data['city'] ?? '';
        }
      } catch (e) {
        // ignore
      }
    } else {
      // New user – Google name pre-fill
      final user = FirebaseAuth.instance.currentUser;
      if (user?.displayName != null) {
        _nameController.text = user!.displayName!;
      }
    }
    setState(() {});
  }

  Future<void> _getLocation() async {
    setState(() {
      _isLoading = true;
      _locationError = false;
      _locationStatus = 'Getting location...';
    });

    try {
      final position = await LocationService.getCurrentLocation().timeout(const Duration(seconds: 20));
      setState(() {
        _cityController.text = "Lat: ${position.latitude.toStringAsFixed(4)}, Long: ${position.longitude.toStringAsFixed(4)}";
        _locationStatus = 'Location captured!';
      });
    } catch (e) {
      setState(() {
        _locationError = true;
        _locationStatus = 'Failed. Enter manually.';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate() || _selectedBloodType == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }
    if (_cityController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter location')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;

      final profile = UserProfile(
        uid: userId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        age: int.parse(_ageController.text.trim()),
        bloodType: _selectedBloodType!,
        latitude: null,
        longitude: null,
        isDonor: _isDonor,
        lastDonated: DateTime.now().subtract(const Duration(days: 90)),
        deviceToken: null,
      );

      // Save to Hive (local – fast & offline)
      await HiveService.saveProfile(profile);

      // Save to Firestore (cloud – for others to see)
      await FirebaseFirestore.instance.collection('users').doc(userId).set({
        'name': profile.name,
        'phone': profile.phone,
        'age': profile.age,
        'bloodType': profile.bloodType,
        'city': _cityController.text.trim(),
        'isDonor': profile.isDonor,
        'lastDonated': profile.lastDonated.toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved successfully!')));
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complete Your Profile')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text('Personal Information', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder()),
                validator: (v) => v!.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder()),
                validator: (v) => v!.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age', border: OutlineInputBorder()),
                validator: (v) {
                  if (v!.trim().isEmpty) return 'Required';
                  final age = int.tryParse(v);
                  if (age == null || age < 18) return 'Age must be 18+';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedBloodType,
                hint: const Text('Select Blood Type'),
                items: bloodTypes.map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(),
                onChanged: (value) => setState(() => _selectedBloodType = value),
                decoration: const InputDecoration(border: OutlineInputBorder()),
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 30),
              const Text('Location', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _cityController,
                      decoration: InputDecoration(
                        labelText: 'City / Area or Coordinates',
                        border: const OutlineInputBorder(),
                        suffixIcon: _isLoading ? const CircularProgressIndicator(strokeWidth: 2) : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _getLocation,
                    child: const Text('Get GPS'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(_locationStatus, style: TextStyle(color: _locationError ? Colors.red : Colors.green)),
              const SizedBox(height: 20),
              SwitchListTile(
                title: const Text('I am available to donate blood'),
                value: _isDonor,
                onChanged: (v) => setState(() => _isDonor = v),
              ),
              const SizedBox(height: 40),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(backgroundColor: primaryRed),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Save Profile & Continue', style: TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}