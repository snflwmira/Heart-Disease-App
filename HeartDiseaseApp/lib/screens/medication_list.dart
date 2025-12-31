import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'record_screen.dart';

class MedicationListScreen extends StatefulWidget {
  @override
  _MedicationListScreenState createState() => _MedicationListScreenState();
}

class _MedicationListScreenState extends State<MedicationListScreen> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  late Future<String?> _familyCodeFuture;
  StreamSubscription<QuerySnapshot>? _dueMedSubscription;

  bool _dialogShowing = false;

  @override
  void initState() {
    super.initState();
    _familyCodeFuture = _getFamilyCode();
    _familyCodeFuture.then((code) {
      if (code != null) _listenForDueMedications(code);
    });
  }

  @override
  void dispose() {
    _dueMedSubscription?.cancel();
    super.dispose();
  }

  // ───────────────────────────────── family code
  Future<String?> _getFamilyCode() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _db.collection('users').doc(user.uid).get();
    return doc.data()?['familyCode'] as String?;
  }

  // ───────────────────────────────── real‑time listener for due meds
  void _listenForDueMedications(String familyCode) {
    _dueMedSubscription?.cancel();
    _dueMedSubscription = _db
        .collection('families')
        .doc(familyCode)
        .collection('medications')
        .where('remindMe', isEqualTo: true)
        .where('reminderStatus', isEqualTo: 'pending')
        .snapshots()
        .listen((snap) {
          if (_dialogShowing) return; // only one dialog at a time
          for (final doc in snap.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final ts = data['reminderDateTime'] as Timestamp?;
            if (ts == null) continue;

            // if reminder time is due
            if (ts.toDate().isBefore(DateTime.now())) {
              final name = data['medicationName'] ?? 'Medication';
              _showReminderDialog(familyCode, doc.id, name);
              break; // show one at a time
            }
          }
        });
  }

  void _showReminderDialog(String familyCode, String medId, String medName) {
    _dialogShowing = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => AlertDialog(
            title: const Text('⏰ Medication Reminder'),
            content: Text('Time to take $medName.\nTap “Taken” when done.'),
            actions: [
              TextButton(
                child: const Text('Taken'),
                onPressed: () async {
                  await _db
                      .collection('families')
                      .doc(familyCode)
                      .collection('medications')
                      .doc(medId)
                      .update({'reminderStatus': 'taken'});

                  if (mounted) Navigator.of(context).pop();
                  _dialogShowing = false;
                },
              ),
            ],
          ),
    );
  }

  // ───────────────────────────────── mark pill helper
  Future<void> _markPill(
    String familyCode,
    String medId,
    String medName,
    int pillsLeft,
    String status,
  ) async {
    if (pillsLeft <= 0) return;

    await _db
        .collection('families')
        .doc(familyCode)
        .collection('medications')
        .doc(medId)
        .update({
          'pillCount': pillsLeft - 1,
          if (status == 'Taken') 'reminderStatus': 'taken',
        });

    final user = _auth.currentUser;
    if (user != null) {
      await _db
          .collection('users')
          .doc(user.uid)
          .collection('medicationHistory')
          .add({
            'medicationName': medName,
            'status': status,
            'timestamp': FieldValue.serverTimestamp(),
          });
    }
  }

  // ───────────────────────────────── UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prescription'),
        backgroundColor: const Color(0xFF8B4513),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MedicationRecordScreen()),
                ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.pushNamed(context, '/addMedication'),
          ),
        ],
      ),
      body: FutureBuilder<String?>(
        future: _familyCodeFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData || snap.data == null) {
            return const Center(child: Text('Family code not found'));
          }

          final familyCode = snap.data!;
          return StreamBuilder<QuerySnapshot>(
            stream:
                _db
                    .collection('families')
                    .doc(familyCode)
                    .collection('medications')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
            builder: (context, s) {
              if (s.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!s.hasData || s.data!.docs.isEmpty) {
                return const Center(child: Text('No medications found'));
              }

              final meds = s.data!.docs;
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PRESCRIPTION LIST',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: ListView.builder(
                        itemCount: meds.length,
                        itemBuilder: (_, i) {
                          final m = meds[i];
                          final data = m.data() as Map<String, dynamic>;
                          final name = data['medicationName'] ?? 'Unknown';
                          final left = data['pillCount'] ?? 0;

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            child: ListTile(
                              title: Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              subtitle: Text('Pills left: $left'),
                              trailing: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Mark'),
                                onPressed:
                                    () => showDialog(
                                      context: context,
                                      builder:
                                          (_) => AlertDialog(
                                            title: const Text(
                                              'Mark This Pill!',
                                            ),
                                            content: Text(
                                              'Mark $name as Taken or Missed?',
                                            ),
                                            actions: [
                                              TextButton(
                                                style: TextButton.styleFrom(
                                                  backgroundColor: Colors.green,
                                                  foregroundColor: Colors.white,
                                                ),
                                                child: const Text('Taken'),
                                                onPressed: () {
                                                  _markPill(
                                                    familyCode,
                                                    m.id,
                                                    name,
                                                    left,
                                                    'Taken',
                                                  );
                                                  Navigator.pop(context);
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        '$name marked as taken!',
                                                      ),
                                                      backgroundColor:
                                                          Colors.green,
                                                    ),
                                                  );
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder:
                                                          (_) =>
                                                              MedicationRecordScreen(),
                                                    ),
                                                  );
                                                },
                                              ),
                                              TextButton(
                                                style: TextButton.styleFrom(
                                                  backgroundColor: Colors.red,
                                                  foregroundColor: Colors.white,
                                                ),
                                                child: const Text('Missed'),
                                                onPressed: () {
                                                  _markPill(
                                                    familyCode,
                                                    m.id,
                                                    name,
                                                    left,
                                                    'Missed',
                                                  );
                                                  Navigator.pop(context);
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        '$name marked as missed.',
                                                      ),
                                                      backgroundColor:
                                                          Colors.red,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                    ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
