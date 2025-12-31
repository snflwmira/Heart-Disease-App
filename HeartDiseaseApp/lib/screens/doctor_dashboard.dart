import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'notificationscreen.dart'; // ⬅️ make sure this file exists!

/// DoctorDashboard
/// ─────────────────────────────────────────────────────────────────
/// • Lists all families
/// • Shows a pop‑up when any new appointment (doctorAlertStatus == 'pending')
///   is written for the current doctor
/// • App‑bar Notifications icon opens a feed; badge shows unread count
/// • Logout feature to sign out the doctor
class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({Key? key}) : super(key: key);

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  StreamSubscription<QuerySnapshot>? _apptSub;
  bool _dialogShowing = false;

  @override
  void initState() {
    super.initState();
    _initAppointmentListener();
  }

  @override
  void dispose() {
    _apptSub?.cancel();
    super.dispose();
  }

  // ───────────────────────────────── pop‑up listener
  void _initAppointmentListener() {
    final user = _auth.currentUser;
    if (user == null) return;

    _apptSub = _db
        .collectionGroup('appointments')
        .where('doctorUid', isEqualTo: user.uid)
        .where('doctorAlertStatus', isEqualTo: 'pending')
        .snapshots()
        .listen((snap) {
          if (_dialogShowing || snap.docs.isEmpty) return;

          final doc = snap.docs.first;
          final data = doc.data();

          final famId = doc.reference.parent.parent?.id ?? 'Unknown';
          final patient = data['patientName'] ?? 'Patient';
          final date = data['appointmentDate'] ?? '';
          final time = data['appointmentTime'] ?? '';

          _showApptDialog(doc.reference, famId, patient, date, time);
        });
  }

  void _showApptDialog(
    DocumentReference ref,
    String famId,
    String patient,
    String date,
    String time,
  ) {
    _dialogShowing = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => AlertDialog(
            title: const Text('📅  New Appointment'),
            content: Text(
              'Family:  $famId\nPatient: $patient\nDate:    $date\nTime:    $time',
            ),
            actions: [
              TextButton(
                child: const Text('Got it'),
                onPressed: () async {
                  await ref.update({'doctorAlertStatus': 'seen'});
                  if (mounted) Navigator.of(context).pop();
                  _dialogShowing = false;
                },
              ),
            ],
          ),
    );
  }

  // ───────────────────────────────── logout function
  void _handleLogout() async {
    try {
      await _auth.signOut();
      if (mounted) {
        // Navigate to login screen or home screen
        // Replace '/login' with your actual login route
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/login', (Route<dynamic> route) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error signing out: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ───────────────────────────────── UI
  @override
  Widget build(BuildContext context) {
    final uid = _auth.currentUser?.uid ?? '';

    /// badge stream – count unread notifications
    final notifCountStream =
        _db
            .collection('users')
            .doc(uid)
            .collection('notifications')
            .where('read', isEqualTo: false)
            .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor Dashboard'),
        actions: [
          // 🔔 Notifications icon with unread badge
          StreamBuilder<QuerySnapshot>(
            stream: notifCountStream,
            builder: (_, snap) {
              final unread = snap.hasData ? snap.data!.size : 0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      );
                    },
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 11,
                      top: 11,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        child: Text(
                          '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          // 🚪 Logout button
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),

      body: Column(
        children: [
          const SizedBox(height: 20),
          const CircleAvatar(radius: 30, child: Icon(Icons.person)),
          const SizedBox(height: 10),

          /// Doctor name
          StreamBuilder<DocumentSnapshot>(
            stream: _db.collection('users').doc(uid).snapshots(),
            builder: (_, snap) {
              if (!snap.hasData) {
                return const Text('Loading…', style: TextStyle(fontSize: 18));
              }
              final name =
                  (snap.data!.data() as Map<String, dynamic>?)?['name'] ??
                  'Doctor';
              return Text(
                name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),

          const SizedBox(height: 20),
          const Text(
            'List of Families',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          /// Family cards
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collection('families').snapshots(),
              builder: (_, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.data!.docs.isEmpty) {
                  return const Center(child: Text('No families found'));
                }

                final famDocs = snap.data!.docs;
                return ListView.builder(
                  itemCount: famDocs.length,
                  itemBuilder: (_, i) {
                    final famId = famDocs[i].id;
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Family ID: $famId',
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.brown[200],
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed:
                                        () => Navigator.pushNamed(
                                          context,
                                          '/patientList',
                                          arguments: famId,
                                        ),
                                    child: const Text(
                                      'Patient List',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.brown[400],
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed:
                                        () => Navigator.pushNamed(
                                          context,
                                          '/appointmentPatient',
                                          arguments: {'familyId': famId},
                                        ),
                                    child: const Text(
                                      'Appointments',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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
  }
}
