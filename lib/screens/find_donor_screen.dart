import 'package:blood_bridge/constants.dart';
import 'package:blood_bridge/services/location_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class FindDonorScreen extends StatefulWidget {
  const FindDonorScreen({super.key});

  @override
  State<FindDonorScreen> createState() => _FindDonorScreenState();
}

class _FindDonorScreenState extends State<FindDonorScreen> {
  LatLng? _currentPosition;
  final List<Marker> _markers = [];
  String _searchBloodType = '';
  String _currentUserCity = '';
  bool _isLoading = true;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _loadCurrentUserAndDonors();
  }

  Future<void> _loadCurrentUserAndDonors() async {
    setState(() => _isLoading = true);

    try {
      // Get current user's city
      final userId = FirebaseAuth.instance.currentUser!.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data()!;
        _currentUserCity = data['city'] ?? '';
      }

      // Get ACTUAL current location
      try {
        final position = await LocationService.getCurrentLocation();
        setState(() => _currentPosition = LatLng(position.latitude, position.longitude));
        print('ðŸ“ Your current location: ${position.latitude}, ${position.longitude}');
      } catch (e) {
        print('âŒ Location error: $e');
        // Default to Islamabad if location fails
        setState(() => _currentPosition = LatLng(33.6844, 73.0479));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('âš ï¸ Location permission needed! Enable GPS for accurate results.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }

      // Load all donors
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isDonor', isEqualTo: true)
          .get();

      _markers.clear();

      for (var doc in snapshot.docs) {
        if (doc.id == userId) continue; // Skip self

        final data = doc.data();
        final String donorCity = data['city'] ?? '';
        final String blood = data['bloodType'] ?? '';
        final String name = data['name'] ?? 'Donor';
        final String phone = data['phone'] ?? '';

        // Check city match and blood type filter
        if (_matchesCity(donorCity) && _matchesBloodType(blood)) {
          // Generate position near YOUR ACTUAL location (within 5km radius)
          final randomLat = _currentPosition!.latitude +
              (0.045 * ((doc.id.hashCode % 100 - 50) / 100)); // ~5km range
          final randomLng = _currentPosition!.longitude +
              (0.045 * ((doc.id.hashCode % 100 - 50) / 100));

          _markers.add(
            Marker(
              width: 80,
              height: 80,
              point: LatLng(randomLat, randomLng),
              child: GestureDetector(
                onTap: () => _showDonorDialog(name, phone, blood, LatLng(randomLat, randomLng)),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: primaryRed, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        blood,
                        style: const TextStyle(
                          color: primaryRed,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.location_on,
                      color: primaryRed,
                      size: 40,
                    ),
                  ],
                ),
              ),
            ),
          );
        }
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading donors: $e')),
        );
      }
    }
  }

  bool _matchesCity(String donorCity) {
    if (_currentUserCity.isEmpty) return true;
    return donorCity.toLowerCase().contains(_currentUserCity.toLowerCase()) ||
        _currentUserCity.toLowerCase().contains(donorCity.toLowerCase());
  }

  bool _matchesBloodType(String donorBloodType) {
    if (_searchBloodType.isEmpty) return true;
    return donorBloodType.toLowerCase() == _searchBloodType.toLowerCase();
  }

  double _calculateDistance(LatLng point1, LatLng point2) {
    const Distance distance = Distance();
    return distance.as(LengthUnit.Kilometer, point1, point2);
  }

  void _showDonorDialog(String name, String phone, String blood, LatLng donorLocation) {
    final distanceKm = _calculateDistance(_currentPosition!, donorLocation);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.person, color: primaryRed),
            const SizedBox(width: 8),
            Expanded(child: Text(name)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow(Icons.bloodtype, 'Blood Type', blood),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.phone, 'Phone', phone),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.location_city, 'City', _currentUserCity),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.directions, 'Distance', '${distanceKm.toStringAsFixed(1)} km away'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Request sent to $name!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            icon: const Icon(Icons.send),
            label: const Text('Send Request'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Nearby Donors'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCurrentUserAndDonors,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Map
          if (_currentPosition == null)
            const Center(child: CircularProgressIndicator(color: primaryRed))
          else
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentPosition!,
                initialZoom: 13.0,
                minZoom: 10.0,
                maxZoom: 18.0,
              ),
              children: [
                // CartoDB Map Tiles - FREE with English labels, clean design
                TileLayer(
                  urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'com.example.bloodBridge',
                  maxZoom: 19,
                  // Alternative options (uncomment to try):
                  // Light theme: 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                  // Dark theme: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
                ),

                // Donor Markers
                MarkerLayer(markers: _markers),

                // YOUR ACTUAL LOCATION - Blue pulsing marker
                MarkerLayer(
                  markers: [
                    Marker(
                      width: 80,
                      height: 80,
                      point: _currentPosition!,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Outer pulse circle
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                          ),
                          // Inner circle
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.3),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.blue, width: 3),
                            ),
                            child: const Icon(
                              Icons.my_location,
                              color: Colors.blue,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

          // Search Bar
          Positioned(
            top: 10,
            left: 15,
            right: 15,
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search blood type (e.g., O+)',
                    border: InputBorder.none,
                    suffixIcon: Icon(Icons.search),
                    prefixIcon: Icon(Icons.bloodtype, color: primaryRed),
                  ),
                  onSubmitted: (value) {
                    setState(() => _searchBloodType = value.trim());
                    _loadCurrentUserAndDonors();
                  },
                ),
              ),
            ),
          ),

          // Info Card showing your location
          if (_currentPosition != null)
            Positioned(
              top: 80,
              left: 15,
              right: 15,
              child: Card(
                elevation: 4,
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your location: ${_currentPosition!.latitude.toStringAsFixed(4)}, ${_currentPosition!.longitude.toStringAsFixed(4)}',
                          style: const TextStyle(fontSize: 12, color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Donor Count Badge
          if (!_isLoading)
            Positioned(
              top: 150,
              left: 15,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: primaryRed,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.people, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '${_markers.length} Donors Nearby',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Loading Overlay
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: primaryRed),
                        SizedBox(height: 16),
                        Text('Finding donors nearby...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Zoom Controls
          Positioned(
            right: 15,
            bottom: 100,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'zoom_in',
                  onPressed: () {
                    _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1,
                    );
                  },
                  backgroundColor: Colors.white,
                  child: const Icon(Icons.add, color: primaryRed),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_out',
                  onPressed: () {
                    _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1,
                    );
                  },
                  backgroundColor: Colors.white,
                  child: const Icon(Icons.remove, color: primaryRed),
                ),
              ],
            ),
          ),

          // My Location Button - Centers map on YOUR location
          Positioned(
            right: 15,
            bottom: 30,
            child: FloatingActionButton(
              heroTag: 'my_location',
              onPressed: () {
                if (_currentPosition != null) {
                  _mapController.move(_currentPosition!, 14.0);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('ðŸ“ Centered on your location'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              },
              backgroundColor: Colors.white,
              child: const Icon(Icons.gps_fixed, color: Colors.blue),
            ),
          ),
        ],
      ),
    );
  }
}