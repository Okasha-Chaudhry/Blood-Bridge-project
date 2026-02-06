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
  bool _isEdit = false;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _loadExistingProfile();
  }

  Future<void> _loadExistingProfile() async {
    // First try to load from Hive (fast)
    final localProfile = HiveService.getUserProfile();

    if (localProfile != null) {
      setState(() {
        _isEdit = true;
        _nameController.text = localProfile.name;
        _phoneController.text = localProfile.phone;
        _ageController.text = localProfile.age.toString();
        _cityController.text = localProfile.city;
        _selectedBloodType = localProfile.bloodType;
        _isDonor = localProfile.isDonor;
        _latitude = localProfile.latitude;
        _longitude = localProfile.longitude;
      });
      return;
    }

    // If not in Hive, try Firestore
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();

      if (doc.exists) {
        final profile = UserProfile.fromMap(doc.data()!);
        // Save to Hive for future fast access
        await HiveService.saveUserProfile(profile);

        setState(() {
          _isEdit = true;
          _nameController.text = profile.name;
          _phoneController.text = profile.phone;
          _ageController.text = profile.age.toString();
          _cityController.text = profile.city;
          _selectedBloodType = profile.bloodType;
          _isDonor = profile.isDonor;
          _latitude = profile.latitude;
          _longitude = profile.longitude;
        });
      } else {
        // Pre-fill name from Google Sign-In
        final user = FirebaseAuth.instance.currentUser;
        if (user?.displayName != null) {
          _nameController.text = user!.displayName!;
        }
      }
    } catch (e) {
      print('Error loading profile: $e');
    }
  }

  Future<void> _getLocation() async {
    setState(() => _isLoading = true);
    try {
      final position = await LocationService.getCurrentLocation();
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location captured successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location error: $e')),
      );
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate() || _selectedBloodType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;

      // Create UserProfile object
      final profile = UserProfile(
        uid: userId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        age: int.parse(_ageController.text.trim()),
        bloodType: _selectedBloodType!,
        city: _cityController.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
        isDonor: _isDonor,
        lastDonated: DateTime.now().subtract(Duration(days: 365)), // Default: 1 year ago
        createdAt: DateTime.now(),
      );

      // Save to both Hive (local) and Firestore (cloud)
      await Future.wait([
        HiveService.saveUserProfile(profile),
        FirebaseFirestore.instance.collection('users').doc(userId).set(profile.toMap()),
      ]);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully!')),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Profile' : 'Complete Your Profile'),
        automaticallyImplyLeading: _isEdit,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Profile Icon
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: primaryRed.withOpacity(0.1),
                  child: Icon(Icons.person, size: 50, color: primaryRed),
                ),
              ),
              const SizedBox(height: 30),

              // Name Field
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) => v!.isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 16),

              // Phone Field
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
                validator: (v) => v!.isEmpty ? 'Phone is required' : null,
              ),
              const SizedBox(height: 16),

              // Age Field
              TextFormField(
                controller: _ageController,
                decoration: const InputDecoration(
                  labelText: 'Age',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v!.isEmpty) return 'Age is required';
                  final age = int.tryParse(v);
                  if (age == null || age < 18 || age > 65) {
                    return 'Age must be between 18 and 65';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Blood Type Dropdown
              DropdownButtonFormField<String>(
                value: _selectedBloodType,
                decoration: const InputDecoration(
                  labelText: 'Blood Type',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.bloodtype),
                ),
                items: bloodTypes.map((type) => DropdownMenuItem(
                  value: type,
                  child: Text(type, style: TextStyle(fontWeight: FontWeight.bold)),
                )).toList(),
                onChanged: (v) => setState(() => _selectedBloodType = v),
                validator: (v) => v == null ? 'Select blood type' : null,
              ),
              const SizedBox(height: 16),

              // City Field
              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(
                  labelText: 'City',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_city),
                  hintText: 'e.g., Islamabad, Karachi, Lahore',
                ),
                validator: (v) => v!.isEmpty ? 'City is required' : null,
              ),
              const SizedBox(height: 16),

              // GPS Location Button
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _getLocation,
                icon: Icon(_latitude != null ? Icons.check_circle : Icons.my_location),
                label: Text(
                  _latitude != null
                      ? 'GPS Location Captured âœ“'
                      : 'Capture GPS Location (Optional)',
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(
                    color: _latitude != null ? Colors.green : primaryRed,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_latitude != null)
                Text(
                  'Lat: ${_latitude!.toStringAsFixed(4)}, Lng: ${_longitude!.toStringAsFixed(4)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 16),

              // Donor Availability Switch
              Card(
                child: SwitchListTile(
                  title: const Text('Available to Donate Blood'),
                  subtitle: const Text('Turn on if you want to help others'),
                  value: _isDonor,
                  activeColor: primaryRed,
                  onChanged: (v) => setState(() => _isDonor = v),
                ),
              ),
              const SizedBox(height: 30),

              // Save Button
              ElevatedButton(
                onPressed: _isLoading ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryRed,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                  _isEdit ? 'Update Profile' : 'Save Profile',
                  style: const TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _cityController.dispose();
    super.dispose();
  }
}