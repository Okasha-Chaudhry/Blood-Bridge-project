// screens/request_blood_screen.dart

import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/services/location_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';  // Ab available
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RequestBloodScreen extends StatefulWidget {
  const RequestBloodScreen({super.key});

  @override
  State<RequestBloodScreen> createState() => _RequestBloodScreenState();
}

class _RequestBloodScreenState extends State<RequestBloodScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedBloodType;
  final _hospitalController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isUrgent = false;
  bool _isLoading = false;

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate() || _selectedBloodType == null) {
      return;
    }

    setState(() => _isLoading = true);

    // Async gap se pehle context check kar lo
    if (!mounted) return;

    try {
      final position = await LocationService.getCurrentLocation();
      final userId = FirebaseAuth.instance.currentUser!.uid;

      await FirebaseFirestore.instance.collection('requests').add({
        'userId': userId,
        'bloodType': _selectedBloodType,
        'hospital': _hospitalController.text.trim(),
        'notes': _notesController.text.trim(),
        'isUrgent': _isUrgent,
        'location': GeoPoint(position.latitude, position.longitude),  // Fixed
        'status': 'Pending',
        'timestamp': Timestamp.now(),  // Fixed
      });

      if (!mounted) return;  // Safety check

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request submitted successfully!')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Blood')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<String>(
                value: null,  // Remove deprecated 'value'
                hint: const Text('Blood Type Needed'),
                items: bloodTypes.map((type) {
                  return DropdownMenuItem(value: type, child: Text(type));
                }).toList(),
                onChanged: (value) => setState(() => _selectedBloodType = value),
                validator: (value) => value == null ? 'Select blood type' : null,
                decoration: const InputDecoration(
                  labelText: 'Blood Type',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _hospitalController,
                decoration: const InputDecoration(
                  labelText: 'Hospital / Location',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value!.trim().isEmpty ? 'Enter hospital' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Additional Notes (optional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Urgent Request'),
                value: _isUrgent,
                onChanged: (bool value) => setState(() => _isUrgent = value),
              ),
              const SizedBox(height: 30),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitRequest,
                  style: ElevatedButton.styleFrom(backgroundColor: primaryRed),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Submit Request', style: TextStyle(fontSize: 18, color: Colors.white)),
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
    _hospitalController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}