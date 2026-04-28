import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void logout(context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacementNamed(context, 'login');
  }

  Future<Map<String, dynamic>> _fetchProfileData(String uid) async {
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final activitiesSnapshot = await FirebaseFirestore.instance.collection('activities').where('userId', isEqualTo: uid).get();

    double totalDistance = 0.0;
    int totalDuration = 0;

    for (var doc in activitiesSnapshot.docs) {
      final data = doc.data();
      totalDistance += (data['distance'] ?? 0.0) as double;
      totalDuration += (data['duration'] ?? 0) as int;
    }

    return {
      'name': userDoc.data()?['name'] ?? 'User',
      'vehicleName': userDoc.data()?['vehicleName'] ?? '-',
      'totalDistance': totalDistance,
      'totalDuration': totalDuration,
    };
  }

  String _formatDuration(int seconds) {
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return "$hours:$minutes:$secs";
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text("Not logged in"));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Profile'),
        centerTitle: true,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _fetchProfileData(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final data = snapshot.data!;
          
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.blue,
                  child: Icon(Icons.person, size: 50, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  data['name'],
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                Text(
                  user.email ?? '',
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 32),
                
                // Statistics
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCard(Icons.directions_bike, "Kendaraan", data['vehicleName']),
                    _buildStatCard(Icons.map, "Total Jarak", "${data['totalDistance'].toStringAsFixed(2)} km"),
                    _buildStatCard(Icons.timer, "Total Waktu", _formatDuration(data['totalDuration'])),
                  ],
                ),

                const SizedBox(height: 48),
                OutlinedButton.icon(
                  icon: const Icon(Icons.logout),
                  onPressed: () => logout(context),
                  label: const Text('Logout'),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Colors.blue),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}