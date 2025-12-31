import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mirah/routes.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String patientName = 'Loading...';
  String familyCode = '';
  String nextReminder = 'No reminders';
  String nextAppointment = 'No appointments';
  String nickname = '';
  String userRole = 'Loading...'; // Added to store user role

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          setState(() {
            patientName = userData['name'] ?? userData['email'] ?? 'Patient';
            familyCode = userData['familyCode'] ?? '';
            nickname = userData['nickname'] ?? '';
            userRole = userData['role'] ?? 'User'; // Get role from Firebase
          });

          if (familyCode.isNotEmpty) {
            await _loadFamilyData();
          }
        }
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  Future<void> _loadFamilyData() async {
    try {
      await _getNextAppointment();
      await _getNextMedicationReminder();
    } catch (e) {
      print('Error loading family data: $e');
    }
  }

  Future<void> _getNextAppointment() async {
    try {
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final appointmentsSnapshot =
          await _firestore
              .collection('families')
              .doc(familyCode)
              .collection('appointments')
              .get();

      if (appointmentsSnapshot.docs.isNotEmpty) {
        DateTime? nextApptDate;
        String? nextApptTime;
        String? doctorName;

        for (var doc in appointmentsSnapshot.docs) {
          final data = doc.data();
          final apptDateStr = data['appointmentDate'] as String?;

          if (apptDateStr != null) {
            try {
              final apptDate = DateTime.parse(apptDateStr);

              if (apptDate.isAfter(now) || apptDateStr == todayStr) {
                if (nextApptDate == null || apptDate.isBefore(nextApptDate)) {
                  nextApptDate = apptDate;
                  nextApptTime = data['appointmentTime'] ?? '';
                  doctorName = data['doctorName'] ?? 'Unknown Doctor';
                }
              }
            } catch (e) {
              print('Error parsing date: $apptDateStr');
            }
          }
        }

        if (nextApptDate != null) {
          setState(() {
            nextAppointment =
                '${_formatDate(nextApptDate!)} at $nextApptTime\nDr. $doctorName';
          });
        }
      }
    } catch (e) {
      print('Error getting next appointment: $e');
    }
  }

  Future<void> _getNextMedicationReminder() async {
    try {
      final medicationsSnapshot =
          await _firestore
              .collection('families')
              .doc(familyCode)
              .collection('medications')
              .get();

      if (medicationsSnapshot.docs.isNotEmpty) {
        List<String> medications = [];
        int totalPills = 0;

        for (var doc in medicationsSnapshot.docs) {
          final data = doc.data();
          final medName = data['medicationName'] as String?;
          final pillCount = data['pillCount'] as int?;

          if (medName != null && pillCount != null && pillCount > 0) {
            medications.add(medName);
            totalPills += pillCount;
          }
        }

        if (medications.isNotEmpty) {
          setState(() {
            if (medications.length == 1) {
              nextReminder = '${medications[0]} - $totalPills pills left';
            } else {
              nextReminder =
                  '${medications.length} medications - $totalPills pills total';
            }
          });
        } else {
          setState(() {
            nextReminder = 'No medications with pills remaining';
          });
        }
      }
    } catch (e) {
      print('Error getting medication reminder: $e');
    }
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF6F0), // Light beige background
      appBar: AppBar(
        title: const Text("Patient Dashboard"),
        backgroundColor: const Color(0xFF8B4513), // Brown
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient Info
            Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.brown,
                  child: Icon(Icons.person, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patientName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        userRole, // Changed from hardcoded 'Patient Caregivers' to dynamic userRole
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                      if (nickname.isNotEmpty)
                        Text(
                          'Nickname: $nickname',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // Prescription Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PRESCRIPTION',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B4513),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.medication,
                        color: Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          nextReminder,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Appointment Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'NEXT APPOINTMENT',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8B4513),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        color: Colors.green,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          nextAppointment,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Navigation Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, Routes.profile);
                    },
                    child: const Text('Profile'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B4513),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, Routes.appointmentList);
                    },
                    child: const Text('Appointment'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B4513),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, Routes.medicationList);
                    },
                    child: const Text('Prescription'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B4513),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushNamed(context, Routes.record);
                    },
                    child: const Text('Record'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B4513),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Notifications Button - Added here
            Center(
              child: ElevatedButton(
                onPressed: () {
                  if (familyCode.isNotEmpty) {
                    Navigator.pushNamed(
                      context,
                      Routes.reminder,
                      arguments: {'familyCode': familyCode},
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Family code is not set')),
                    );
                  }
                },
                child: const Text('Notifications'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B4513),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 32,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
