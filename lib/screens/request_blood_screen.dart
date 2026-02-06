import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  final _cityController = TextEditingController();
  bool _isUrgent = false;
  bool _isLoading = false;
  String _requesterName = '';
  String _requesterPhone = '';

  @override
  void initState() {
    super.initState();
    _loadRequesterInfo();
  }

  Future<void> _loadRequesterInfo() async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _requesterName = data['name'] ?? 'Someone';
          _requesterPhone = data['phone'] ?? 'N/A';
          _cityController.text = data['city'] ?? '';
        });
      }
    } catch (e) {
      print('Error loading requester info: $e');
    }
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate() || _selectedBloodType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;

      // Create request document
      final requestData = {
        'requesterId': userId,
        'requesterName': _requesterName,
        'requesterPhone': _requesterPhone,
        'bloodType': _selectedBloodType,
        'hospital': _hospitalController.text.trim(),
        'city': _cityController.text.trim(),
        'notes': _notesController.text.trim(),
        'isUrgent': _isUrgent,
        'status': 'Pending',
        'timestamp': Timestamp.now(),
        'responses': 0, // Track how many donors responded
      };

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('requests')
          .add(requestData);

      // Send notifications to nearby donors with matching blood type
      await _notifyNearbyDonors();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Request submitted! Notifying nearby donors...'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _notifyNearbyDonors() async {
    try {
      // Find donors in the same city with matching blood type
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isDonor', isEqualTo: true)
          .where('bloodType', isEqualTo: _selectedBloodType)
          .where('city', isEqualTo: _cityController.text.trim())
          .get();

      final donorIds = snapshot.docs.map((doc) => doc.id).toList();

      if (donorIds.isNotEmpty) {
        // Send notification via OneSignal
        await NotificationService.sendNotificationToMultipleUsers(
          userIds: donorIds,
          title: _isUrgent ? 'ðŸš¨ URGENT Blood Request' : 'ðŸ©¸ Blood Needed',
          message: '$_selectedBloodType blood needed at ${_hospitalController.text.trim()}',
          data: {
            'type': 'blood_request',
            'bloodType': _selectedBloodType!,
            'hospital': _hospitalController.text.trim(),
            'requesterName': _requesterName,
            'requesterPhone': _requesterPhone,
            'isUrgent': _isUrgent.toString(),
          },
        );

        print('Notifications sent to ${donorIds.length} donors');
      }
    } catch (e) {
      print('Error sending notifications: $e');
      // Don't throw - request should still be created even if notifications fail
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
              // Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: lightRed,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primaryRed.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: primaryRed),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Nearby donors with matching blood type will be notified',
                        style: TextStyle(
                          fontSize: 13,
                          color: darkRed,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Blood Type Dropdown
              DropdownButtonFormField<String>(
                value: _selectedBloodType,
                decoration: const InputDecoration(
                  labelText: 'Blood Type Needed *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.bloodtype),
                ),
                items: bloodTypes.map((type) => DropdownMenuItem(
                  value: type,
                  child: Text(
                    type,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                )).toList(),
                onChanged: (value) => setState(() => _selectedBloodType = value),
                validator: (value) => value == null ? 'Select blood type' : null,
              ),
              const SizedBox(height: 16),

              // Hospital Field
              TextFormField(
                controller: _hospitalController,
                decoration: const InputDecoration(
                  labelText: 'Hospital / Medical Center *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_hospital),
                  hintText: 'e.g., PIMS Hospital',
                ),
                validator: (value) =>
                value!.trim().isEmpty ? 'Hospital name is required' : null,
              ),
              const SizedBox(height: 16),

              // City Field
              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(
                  labelText: 'City *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_city),
                  hintText: 'e.g., Islamabad',
                ),
                validator: (value) =>
                value!.trim().isEmpty ? 'City is required' : null,
              ),
              const SizedBox(height: 16),

              // Notes Field
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Additional Notes (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  hintText: 'Any specific requirements or details...',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Urgent Toggle
              Card(
                elevation: 0,
                color: _isUrgent ? Colors.red.shade50 : Colors.grey.shade100,
                child: SwitchListTile(
                  title: const Text(
                    'Mark as Urgent',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Donors will receive high-priority notification',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _isUrgent,
                  activeColor: Colors.red,
                  onChanged: (value) => setState(() => _isUrgent = value),
                ),
              ),
              const SizedBox(height: 30),

              // Submit Button
              ElevatedButton(
                onPressed: _isLoading ? null : _submitRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryRed,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.send, color: Colors.white),
                    const SizedBox(width: 8),
                    const Text(
                      'Submit Request',
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Info Text
              Text(
                'Your contact information will be shared with donors who respond',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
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
    _cityController.dispose();
    super.dispose();
  }
}