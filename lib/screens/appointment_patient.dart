import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:mirah/routes.dart';
import 'package:mirah/screens/appointmentnotes.dart';

class AppointmentPatientScreen extends StatefulWidget {
  const AppointmentPatientScreen({Key? key}) : super(key: key);

  @override
  State<AppointmentPatientScreen> createState() =>
      _AppointmentPatientScreenState();
}

class _AppointmentPatientScreenState extends State<AppointmentPatientScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool showUpcoming = true;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<DocumentSnapshot>> _appointmentEvents = {};
  String userRole = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Initialize _selectedDay to today's normalized date
    final today = DateTime.now();
    _selectedDay = DateTime(today.year, today.month, today.day);
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
      if (userDoc.exists) {
        setState(
          () => userRole = (userDoc.data()?['role'] ?? 'Patient') as String,
        );
      }
    }
  }

  DateTime? _getAppointmentDate(Map<String, dynamic> data) {
    if (data['appointmentDateTime'] is Timestamp) {
      return (data['appointmentDateTime'] as Timestamp).toDate();
    }
    if (data['appointmentDate'] != null) {
      DateTime date;
      if (data['appointmentDate'] is Timestamp) {
        date = (data['appointmentDate'] as Timestamp).toDate();
      } else {
        date = DateTime.parse(data['appointmentDate']);
      }
      if (data['appointmentTime'] is String) {
        final parts = (data['appointmentTime'] as String).split(':');
        if (parts.length >= 2) {
          date = DateTime(
            date.year,
            date.month,
            date.day,
            int.parse(parts[0]),
            int.parse(parts[1]),
          );
        }
      }
      return date;
    }
    if (data['timestamp'] is Timestamp) {
      return (data['timestamp'] as Timestamp).toDate();
    }
    return null;
  }

  void _openNotesOrDetails(BuildContext ctx, String familyId, String apptId) {
    if (userRole == 'Doctor') {
      Navigator.push(
        ctx,
        MaterialPageRoute(
          builder:
              (_) => AppointmentNotesScreen(
                familyId: familyId,
                appointmentId: apptId,
              ),
        ),
      );
    } else {
      Navigator.pushNamed(
        ctx,
        '/appointmentDetail',
        arguments: {'appointmentId': apptId, 'familyId': familyId},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    final String familyId = args['familyId'];
    final now = DateTime.now();
    final appointmentsRef = FirebaseFirestore.instance
        .collection('families')
        .doc(familyId)
        .collection('appointments');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Appointments'),
          actions: [
            IconButton(
              onPressed: () {
                if (userRole == 'Doctor') {
                  Navigator.pushNamed(
                    context,
                    Routes.doctorAddAppointment,
                    arguments: familyId,
                  );
                } else {
                  Navigator.pushNamed(
                    context,
                    '/addAppointment',
                    arguments: familyId,
                  );
                }
              },
              icon: const Icon(Icons.add),
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: const [Tab(text: 'List'), Tab(text: 'Calendar')],
          ),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: appointmentsRef.snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final allDocs = snapshot.data!.docs;
            _appointmentEvents.clear();
            for (var d in allDocs) {
              final dt = _getAppointmentDate(d.data() as Map<String, dynamic>);
              if (dt == null) continue;
              // Normalize the date to remove time components for consistent keys
              final key = DateTime(dt.year, dt.month, dt.day);
              _appointmentEvents.putIfAbsent(key, () => []).add(d);
            }

            return TabBarView(
              controller: _tabController,
              children: [
                // ────────── LIST TAB ──────────
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => setState(() => showUpcoming = true),
                          child: Text(
                            'Upcoming',
                            style: TextStyle(
                              fontWeight:
                                  showUpcoming
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() => showUpcoming = false),
                          child: Text(
                            'Past',
                            style: TextStyle(
                              fontWeight:
                                  showUpcoming
                                      ? FontWeight.normal
                                      : FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children:
                            allDocs
                                .where((doc) {
                                  final dt = _getAppointmentDate(
                                    doc.data() as Map<String, dynamic>,
                                  );
                                  if (dt == null) return false;
                                  return showUpcoming
                                      ? dt.isAfter(now)
                                      : dt.isBefore(now);
                                })
                                .map((doc) {
                                  final data =
                                      doc.data() as Map<String, dynamic>;
                                  final dt = _getAppointmentDate(data);
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      title: Text(
                                        'Patient: ${data['patientName'] ?? 'Unknown'}',
                                      ),
                                      subtitle:
                                          dt != null
                                              ? Text(
                                                DateFormat(
                                                  'dd/MM/yyyy • HH:mm',
                                                ).format(dt),
                                              )
                                              : null,
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (userRole == 'Doctor')
                                            const Icon(Icons.edit, size: 18),
                                          const Icon(
                                            Icons.arrow_forward_ios,
                                            size: 16,
                                          ),
                                        ],
                                      ),
                                      onTap:
                                          () => _openNotesOrDetails(
                                            context,
                                            familyId,
                                            doc.id,
                                          ),
                                    ),
                                  );
                                })
                                .toList(),
                      ),
                    ),
                  ],
                ),

                // ────────── CALENDAR TAB ──────────
                Column(
                  children: [
                    TableCalendar(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2100, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate:
                          (day) => isSameDay(day, _selectedDay),
                      eventLoader: (day) {
                        // Normalize the day to match map keys
                        final normalizedDay = DateTime(
                          day.year,
                          day.month,
                          day.day,
                        );
                        return _appointmentEvents[normalizedDay] ?? [];
                      },
                      onDaySelected: (selected, focused) {
                        setState(() {
                          // Normalize the selected day to remove time components
                          _selectedDay = DateTime(
                            selected.year,
                            selected.month,
                            selected.day,
                          );
                          _focusedDay = focused;
                        });
                      },
                      calendarStyle: const CalendarStyle(
                        todayDecoration: BoxDecoration(
                          color: Colors.orange,
                          shape: BoxShape.circle,
                        ),
                        selectedDecoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: () {
                          // Get the selected date, fallback to focused day
                          final selectedDate = _selectedDay ?? _focusedDay;
                          // Normalize to match map keys
                          final normalizedDate = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                            selectedDate.day,
                          );

                          final dayAppointments =
                              _appointmentEvents[normalizedDate];

                          if (dayAppointments == null ||
                              dayAppointments.isEmpty) {
                            return [
                              const Center(child: Text('No appointments')),
                            ];
                          }

                          return dayAppointments.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final dt = _getAppointmentDate(data);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(
                                  'Patient: ${data['patientName'] ?? 'Unknown'}',
                                ),
                                subtitle:
                                    dt != null
                                        ? Text(
                                          DateFormat(
                                            'dd/MM/yyyy • HH:mm',
                                          ).format(dt),
                                        )
                                        : null,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (userRole == 'Doctor')
                                      const Icon(Icons.edit, size: 18),
                                    const Icon(
                                      Icons.arrow_forward_ios,
                                      size: 16,
                                    ),
                                  ],
                                ),
                                onTap:
                                    () => _openNotesOrDetails(
                                      context,
                                      familyId,
                                      doc.id,
                                    ),
                              ),
                            );
                          }).toList();
                        }(),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
