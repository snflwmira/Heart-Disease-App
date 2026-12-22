import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PatientDetailScreen extends StatelessWidget {
  const PatientDetailScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    final String userId = args['userId'];
    final String familyId = args['familyId'];

    final userDocRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId);

    // Corrected: Fetch medication history from users/{userId}/medicationHistory
    final medicationHistoryRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('medicationHistory')
        .orderBy('timestamp', descending: true);

    return Scaffold(
      appBar: AppBar(title: Text('Patient Details')),
      body: FutureBuilder<DocumentSnapshot>(
        future: userDocRef.get(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(child: Text("Patient not found"));
          }

          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
          final name = userData['name'] ?? 'No name';
          final gender = userData['gender'] ?? 'Not specified';
          final dob = userData['dob'] ?? 'Unknown';

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Name: $name", style: TextStyle(fontSize: 18)),
                Text("Gender: $gender", style: TextStyle(fontSize: 18)),
                Text("DOB: $dob", style: TextStyle(fontSize: 18)),
                const SizedBox(height: 20),
                const Text(
                  "Medication History:",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: medicationHistoryRef.snapshots(),
                    builder: (context, medSnapshot) {
                      if (medSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!medSnapshot.hasData ||
                          medSnapshot.data!.docs.isEmpty) {
                        return const Text("No medication records found.");
                      }

                      final records = medSnapshot.data!.docs;

                      return ListView.separated(
                        itemCount: records.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (context, index) {
                          final record =
                              records[index].data() as Map<String, dynamic>;

                          // Handle different possible field names and formats
                          final timestamp = _getTimestamp(record);
                          final medicationName =
                              record['medicationName'] ??
                              record['name'] ??
                              record['medication'] ??
                              'Unknown Medication';
                          final dosage =
                              record['dosage'] ??
                              record['dose'] ??
                              'Not specified';
                          final notes =
                              record['notes'] ??
                              record['description'] ??
                              'No notes';
                          final taken = _getTakenStatus(record);
                          final frequency =
                              record['frequency'] ??
                              record['schedule'] ??
                              'Not specified';

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: Icon(
                                Icons.medical_services,
                                color:
                                    taken == "✅ Taken"
                                        ? Colors.green
                                        : Colors.red,
                              ),
                              title: Text(
                                medicationName,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (dosage != 'Not specified')
                                    Text("Dosage: $dosage"),
                                  if (frequency != 'Not specified')
                                    Text("Frequency: $frequency"),
                                  Text("Time: $timestamp"),
                                  if (notes != 'No notes')
                                    Text("Notes: $notes"),
                                  Text(
                                    "Status: $taken",
                                    style: TextStyle(
                                      color:
                                          taken == "✅ Taken"
                                              ? Colors.green
                                              : Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              isThreeLine: true,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _getTimestamp(Map<String, dynamic> record) {
    try {
      if (record['timestamp'] != null) {
        if (record['timestamp'] is Timestamp) {
          return (record['timestamp'] as Timestamp).toDate().toString();
        } else if (record['timestamp'] is String) {
          return record['timestamp'];
        }
      }
      if (record['createdAt'] != null) {
        if (record['createdAt'] is Timestamp) {
          return (record['createdAt'] as Timestamp).toDate().toString();
        } else if (record['createdAt'] is String) {
          return record['createdAt'];
        }
      }
      if (record['date'] != null) {
        return record['date'].toString();
      }
    } catch (e) {
      print('Error parsing timestamp: $e');
    }
    return 'Unknown time';
  }

  String _getTakenStatus(Map<String, dynamic> record) {
    if (record['taken'] == true || record['taken'] == 'true') {
      return "✅ Taken";
    } else if (record['taken'] == false || record['taken'] == 'false') {
      return "❌ Missed";
    } else if (record['status'] != null) {
      String status = record['status'].toString().toLowerCase();
      if (status.contains('taken') || status.contains('completed')) {
        return "✅ Taken";
      } else if (status.contains('missed') || status.contains('skipped')) {
        return "❌ Missed";
      }
    }
    return "❓ Unknown";
  }
}
