import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReminderScreen extends StatelessWidget {
  final String familyCode;

  const ReminderScreen({super.key, required this.familyCode});

  @override
  Widget build(BuildContext context) {
    final notificationsRef = FirebaseFirestore.instance
        .collection('families')
        .doc(familyCode)
        .collection('notifications')
        .orderBy('timestamp', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: Text('Notifications'),
        backgroundColor: const Color.fromARGB(94, 188, 114, 72),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: notificationsRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error loading notifications'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(child: Text('No notifications yet'));
          }
          return ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final message = data['message'] ?? 'No message';
              final timestamp = data['timestamp'] as Timestamp?;
              final timeStr =
                  timestamp != null
                      ? DateTime.fromMillisecondsSinceEpoch(
                        timestamp.millisecondsSinceEpoch,
                      ).toLocal().toString()
                      : '';

              return Card(
                color: Colors.purple[50],
                margin: EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Icon(Icons.campaign, color: Colors.deepPurple),
                  title: Text(message, style: TextStyle(fontSize: 16)),
                  subtitle: Text(timeStr, style: TextStyle(fontSize: 12)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
