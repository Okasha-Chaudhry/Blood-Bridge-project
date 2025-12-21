import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MyRequestsScreen extends StatelessWidget {
  const MyRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Blood Requests')),
        body: const Center(child: Text('Please login to see requests')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Blood Requests')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('requests')
            .where('requesterId', isEqualTo: userId)  // ya 'donorId' agar donor ke liye
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text('No requests yet'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();  // Already Map<String, dynamic>
              final bloodType = data['bloodType'] ?? 'Unknown';
              final status = data['status'] ?? 'Pending';
              final requesterName = data['requesterName'] ?? 'Someone';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text('Need $bloodType Blood'),
                  subtitle: Text('From: $requesterName'),
                  trailing: Chip(
                    label: Text(status),
                    backgroundColor: status == 'Pending' ? Colors.orange[100] : Colors.green[100],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}