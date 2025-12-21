import 'package:blood_bridge/services/hive_service.dart';
import 'package:blood_bridge/services/location_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;  // ← Notification ke liye http use kar rahe hain (SDK se direct nahi bhej sakte client side)
import 'dart:convert';

class FindDonorScreen extends StatefulWidget {
  const FindDonorScreen({super.key});

  @override
  State<FindDonorScreen> createState() => _FindDonorScreenState();
}

class _FindDonorScreenState extends State<FindDonorScreen> {
  LatLng? _currentPosition;
  final Set<Marker> _markers = {};
  String _searchBloodType = '';

  @override
  void initState() {
    super.initState();
    _loadDonors();
  }

  Future<void> _loadDonors() async {
    try {
      final position = await LocationService.getCurrentLocation();
      setState(() => _currentPosition = LatLng(position.latitude, position.longitude));

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isDonor', isEqualTo: true)
          .get();

      for (var doc in snapshot.docs) {  // ← YEH HAI snapshots.docs
        // data use kar
      }

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final lat = data['latitude'] as double?;
        final lng = data['longitude'] as double?;
        final blood = data['bloodType'] as String?;
        final name = data['name'] as String?;
        final phone = data['phone'] as String?;
        final token = data['deviceToken'] as String?;

        if (lat == null || lng == null || blood == null || name == null) continue;

        final distance = Geolocator.distanceBetween(
            position.latitude, position.longitude, lat, lng) /
            1000; // KM

        if (distance > 50) continue;
        if (_searchBloodType.isNotEmpty && blood != _searchBloodType) continue;

        _markers.add(
          Marker(
            markerId: MarkerId(doc.id),
            position: LatLng(lat, lng),
            infoWindow: InfoWindow(
              title: '$name ($blood)',
              snippet: '${distance.toStringAsFixed(1)} km away',
            ),
            onTap: () => _showRequestDialog(doc.id, name, phone ?? '', token ?? ''),
          ),
        );
      }

      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _showRequestDialog(String donorId, String donorName, String donorPhone, String deviceToken) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Request $donorName?'),
        content: Text('Blood Group Needed\nPhone: $donorPhone'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _sendRequest(donorId, deviceToken);
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendRequest(String donorId, String deviceToken) async {
    final profile = HiveService.getProfile();
    final userId = FirebaseAuth.instance.currentUser!.uid;

    try {
      // Save request in Firestore
      await FirebaseFirestore.instance.collection('requests').add({
        'requesterId': userId,
        'donorId': donorId,
        'requesterName': profile?.name,
        'bloodType': profile?.bloodType,
        'status': 'Pending',
        'timestamp': Timestamp.now(),
      });

      // Send notification using OneSignal REST API (client side safe way)
      if (deviceToken.isNotEmpty) {
        final String oneSignalAppId = "2ed4f4ef-076e-4a26-8f41-6a747f3f6a72";  // ← Yahan apna App ID paste kar
        final String restApiKey = "os_v2_app_f3kpj3yhnzfcnd2bnj2h6p3koibos63jn6aevtm45jxcr5lj6el3omnwaxa2zwbmx7btjqsjfptokmakwo6ox5cwn5mmlf2dill3j3y";  // ← OneSignal dashboard > Settings > Keys & IDs se "REST API Key" copy kar

        final response = await http.post(
          Uri.parse('https://onesignal.com/api/v1/notifications'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Basic $restApiKey',
          },
          body: jsonEncode({
            "app_id": oneSignalAppId,
            "include_player_ids": [deviceToken],
            "headings": {"en": "Urgent Blood Request"},
            "contents": {"en": "${profile?.name} needs ${profile?.bloodType} blood near you!"},
          }),
        );

        if (response.statusCode == 200) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request & Notification sent!')));
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notification failed')));
        }
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request sent (no notification)')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find Nearby Donors')),
      body: Stack(
        children: [
          _currentPosition == null
              ? const Center(child: CircularProgressIndicator())
              : GoogleMap(
            initialCameraPosition: CameraPosition(target: _currentPosition!, zoom: 12),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            markers: _markers,
          ),
          Positioned(
            top: 10,
            left: 15,
            right: 15,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search blood type (e.g., O+)',
                    border: InputBorder.none,
                    suffixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (value) {
                    _searchBloodType = value.trim();
                    _loadDonors();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}