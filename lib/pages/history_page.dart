import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../firestore.dart';
import 'activity_detail_page.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestore = FirestoreService();

    // ganti dengan FirebaseAuth.currentUser!.uid
    String userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Ride History"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: firestore.getActivities(userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text("Failed to load activities"),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("No activity found"),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final activity = docs[index];

              final double distance =
                  (activity['distance'] as num).toDouble();

              final int duration =
                  (activity['duration'] as num).toInt();

              final double avgSpeed =
                  (activity['avgSpeed'] as num).toDouble();

              final Timestamp createdAt =
                  activity['createdAt'] as Timestamp;

              final data = activity.data() as Map<String, dynamic>;
              final String name = data.containsKey('name') ? data['name'] : 'Unnamed Activity';

              return Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: ListTile(
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "${createdAt.toDate().day}/${createdAt.toDate().month}/${createdAt.toDate().year}",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          _showEditNameDialog(context, activity.id, name, firestore);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Activity'),
                              content: const Text('Are you sure you want to delete this history?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    firestore.deleteActivity(activity.id);
                                    Navigator.pop(context);
                                  },
                                  child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Icon(Icons.arrow_forward_ios),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ActivityDetailPage(
                          activityId: activity.id,
                          polyline: activity['polyline'],
                          distance: distance,
                          duration: duration,
                          avgSpeed: avgSpeed,
                          date: createdAt.toDate(),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  static String _formatDuration(int seconds) {
    final hours =
        (seconds ~/ 3600).toString().padLeft(2, '0');

    final minutes =
        ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');

    final secs =
        (seconds % 60).toString().padLeft(2, '0');

    return "$hours:$minutes:$secs";
  }

  void _showEditNameDialog(BuildContext context, String id, String currentName, FirestoreService firestore) {
    final TextEditingController _nameController = TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Activity Name"),
          content: TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: "Activity Name"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                final newName = _nameController.text.trim();
                if (newName.isNotEmpty) {
                  firestore.updateActivityName(id, newName);
                }
                Navigator.pop(context);
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }
}