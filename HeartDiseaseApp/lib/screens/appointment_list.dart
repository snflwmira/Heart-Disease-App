import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import 'appointment_detail.dart';

class ReminderManager {
  final Set<int> _scheduledIds = {};

  void scheduleReminder({
    required BuildContext context,
    required int id,
    required String title,
    required String body,
    required DateTime scheduledFor,
  }) {
    if (_scheduledIds.contains(id)) return;

    final now = DateTime.now();
    final duration = scheduledFor.difference(now);

    if (duration.isNegative) return;

    _scheduledIds.add(id);

    Future.delayed(duration, () {
      if (!context.mounted) return;

      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              title: Text(title),
              content: Text(body),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
      );

      _scheduledIds.remove(id);
    });
  }
}

class AppointmentListScreen extends StatefulWidget {
  const AppointmentListScreen({super.key});

  @override
  _AppointmentListScreenState createState() => _AppointmentListScreenState();
}

class _AppointmentListScreenState extends State<AppointmentListScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  DateTime _selectedDate = DateTime.now();
  Stream<QuerySnapshot>? _appointmentsStream;
  Map<DateTime, List<dynamic>> _events = {};
  CalendarFormat _calendarFormat = CalendarFormat.month;
  late Future<String?> _familyCodeFuture;
  final ReminderManager _reminderManager = ReminderManager();

  @override
  void initState() {
    super.initState();
    _familyCodeFuture = _getFamilyCode();
    _familyCodeFuture.then((code) {
      if (code != null) {
        setState(() {
          _appointmentsStream =
              _firestore
                  .collection('families')
                  .doc(code)
                  .collection('appointments')
                  .orderBy('appointmentDateTime', descending: false)
                  .snapshots();
        });
      }
    });
  }

  Future<String?> _getFamilyCode() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          String? familyCode =
              data['familyCode'] ??
              data['currentFamilyCode'] ??
              data['family_code'];

          print('User family code: $familyCode'); // Debug log
          return familyCode;
        }
      } catch (e) {
        print('Error getting family code: $e');
      }
    }
    return null;
  }

  DateTime _getAppointmentDateTime(Map<String, dynamic> data) {
    try {
      // Try appointmentDateTime first, then fall back to timestamp
      if (data['appointmentDateTime'] is Timestamp) {
        return (data['appointmentDateTime'] as Timestamp).toDate();
      } else if (data['timestamp'] is Timestamp) {
        return (data['timestamp'] as Timestamp).toDate();
      }

      // If neither exists, try to parse from date and time strings
      if (data['appointmentDate'] != null && data['appointmentTime'] != null) {
        String dateStr = data['appointmentDate'];
        String timeStr = data['appointmentTime'];

        // Parse date (format: yyyy-mm-dd)
        List<String> dateParts = dateStr.split('-');
        if (dateParts.length == 3) {
          // Parse time (format: hh:mm)
          List<String> timeParts = timeStr.split(':');
          if (timeParts.length == 2) {
            return DateTime(
              int.parse(dateParts[0]),
              int.parse(dateParts[1]),
              int.parse(dateParts[2]),
              int.parse(timeParts[0]),
              int.parse(timeParts[1]),
            );
          }
        }
      }

      print('Could not parse appointment datetime for data: $data');
      return DateTime.now();
    } catch (e) {
      print('Error parsing appointment datetime: $e');
      return DateTime.now();
    }
  }

  Map<DateTime, List<dynamic>> _createEventsMap(QuerySnapshot snapshot) {
    Map<DateTime, List<dynamic>> events = {};
    for (var doc in snapshot.docs) {
      var data = doc.data() as Map<String, dynamic>;
      try {
        DateTime appointmentDateTime = _getAppointmentDateTime(data);
        DateTime dateKey = DateTime(
          appointmentDateTime.year,
          appointmentDateTime.month,
          appointmentDateTime.day,
        );
        data['id'] = doc.id;
        data['appointmentDateTime'] = appointmentDateTime;
        events.putIfAbsent(dateKey, () => []).add(data);
      } catch (e) {
        print('Error processing appointment: ${doc.id} - $e');
      }
    }
    return events;
  }

  List<dynamic> _getAppointmentsForSelectedDate(QuerySnapshot snapshot) {
    List<dynamic> appointments = [];
    DateTime selectedDateKey = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    for (var doc in snapshot.docs) {
      var data = doc.data() as Map<String, dynamic>;
      try {
        DateTime appointmentDateTime = _getAppointmentDateTime(data);
        DateTime appointmentDateKey = DateTime(
          appointmentDateTime.year,
          appointmentDateTime.month,
          appointmentDateTime.day,
        );

        if (selectedDateKey == appointmentDateKey) {
          data['id'] = doc.id;
          data['appointmentDateTime'] = appointmentDateTime;
          appointments.add(data);
        }
      } catch (e) {
        print('Error filtering appointment: ${doc.id} - $e');
      }
    }

    appointments.sort((a, b) {
      DateTime timeA = a['appointmentDateTime'] ?? DateTime.now();
      DateTime timeB = b['appointmentDateTime'] ?? DateTime.now();
      return timeA.compareTo(timeB);
    });

    return appointments;
  }

  String _formatTime(DateTime dateTime) => DateFormat.jm().format(dateTime);
  String _formatDate(DateTime dateTime) =>
      DateFormat('dd/MM/yyyy').format(dateTime);

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'in_progress':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'in_progress':
        return 'In Progress';
      default:
        return 'Scheduled';
    }
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.calendar_today, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (subtitle.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(subtitle, style: const TextStyle(color: Colors.grey)),
            ),
        ],
      ),
    );
  }

  Widget _buildCalendar(Map<DateTime, List<dynamic>> events) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 3),
        ],
      ),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _selectedDate,
        calendarFormat: _calendarFormat,
        selectedDayPredicate: (day) => isSameDay(_selectedDate, day),
        onDaySelected:
            (selectedDay, focusedDay) =>
                setState(() => _selectedDate = selectedDay),
        onFormatChanged: (format) => setState(() => _calendarFormat = format),
        eventLoader: (day) {
          DateTime dateKey = DateTime(day.year, day.month, day.day);
          return events[dateKey] ?? [];
        },
        calendarStyle: const CalendarStyle(
          todayDecoration: BoxDecoration(
            color: Colors.orange,
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: Color(0xFF8B4513),
            shape: BoxShape.circle,
          ),
          markerDecoration: BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
          ),
        ),
        headerStyle: const HeaderStyle(
          formatButtonTextStyle: TextStyle(color: Color(0xFF8B4513)),
          formatButtonDecoration: BoxDecoration(
            border: Border.fromBorderSide(BorderSide(color: Color(0xFF8B4513))),
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          leftChevronIcon: Icon(Icons.chevron_left, color: Color(0xFF8B4513)),
          rightChevronIcon: Icon(Icons.chevron_right, color: Color(0xFF8B4513)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              final familyCode = await _familyCodeFuture;
              if (familyCode != null) {
                Navigator.pushNamed(
                  context,
                  '/addAppointment',
                  arguments: familyCode,
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Family code not found')),
                );
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<String?>(
        future: _familyCodeFuture,
        builder: (context, familySnapshot) {
          if (familySnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!familySnapshot.hasData || familySnapshot.data == null) {
            return _buildEmptyState(
              'Family code not found',
              'Please set up your family profile first',
            );
          }

          if (_appointmentsStream == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return StreamBuilder<QuerySnapshot>(
            stream: _appointmentsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Column(
                  children: [
                    _buildCalendar({}),
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                );
              }

              if (snapshot.hasError) {
                print('Stream error: ${snapshot.error}'); // Debug log
                return _buildEmptyState(
                  'Error loading appointments',
                  '${snapshot.error}',
                );
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                print('No appointments found in database'); // Debug log
                return Column(
                  children: [
                    _buildCalendar({}),
                    Expanded(
                      child: _buildEmptyState(
                        'No appointments found',
                        'Tap + to schedule your first appointment',
                      ),
                    ),
                  ],
                );
              }

              print(
                'Found ${snapshot.data!.docs.length} appointments',
              ); // Debug log

              _events = _createEventsMap(snapshot.data!);

              // Schedule reminders (popup) for upcoming appointments
              for (var doc in snapshot.data!.docs) {
                var data = doc.data() as Map<String, dynamic>;
                try {
                  DateTime appointmentDateTime = _getAppointmentDateTime(data);
                  final reminderTime = appointmentDateTime.subtract(
                    const Duration(minutes: 30),
                  );
                  if (reminderTime.isAfter(DateTime.now())) {
                    _reminderManager.scheduleReminder(
                      context: context,
                      id: doc.id.hashCode,
                      title: 'Appointment Reminder',
                      body:
                          'Visit Dr ${data['doctorName'] ?? ''} at ${DateFormat.jm().format(appointmentDateTime)}',
                      scheduledFor: reminderTime,
                    );
                  }
                } catch (e) {
                  print('Error scheduling reminder for ${doc.id}: $e');
                }
              }

              final appointments = _getAppointmentsForSelectedDate(
                snapshot.data!,
              );

              return Column(
                children: [
                  _buildCalendar(_events),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color: Colors.grey.shade100,
                    child: Text(
                      'Appointments for ${_formatDate(_selectedDate)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8B4513),
                      ),
                    ),
                  ),
                  Expanded(
                    child:
                        appointments.isEmpty
                            ? _buildEmptyState(
                              'No appointments for this date',
                              '',
                            )
                            : ListView.builder(
                              padding: const EdgeInsets.all(8),
                              itemCount: appointments.length,
                              itemBuilder: (context, index) {
                                Map<String, dynamic> appt = appointments[index];
                                DateTime appointmentTime =
                                    appt['appointmentDateTime'];

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) =>
                                                  AppointmentDetailScreen(
                                                    appointmentData: appt,
                                                  ),
                                        ),
                                      );
                                    },
                                    leading: const Icon(
                                      Icons.medical_services,
                                      color: Color(0xFF8B4513),
                                    ),
                                    title: Text(
                                      appt['doctorName'] ?? 'Unknown Doctor',
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (appt['patientName'] != null)
                                          Text(
                                            'Patient: ${appt['patientName']}',
                                          ),
                                        Text(
                                          'Time: ${_formatTime(appointmentTime)}',
                                        ),
                                        if (appt['location'] != null &&
                                            appt['location']
                                                .toString()
                                                .isNotEmpty)
                                          Text('Location: ${appt['location']}'),
                                        if (appt['notes'] != null &&
                                            appt['notes'].toString().isNotEmpty)
                                          Text('Notes: ${appt['notes']}'),
                                      ],
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(
                                          appt['status'] ?? 'scheduled',
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _getStatusText(
                                          appt['status'] ?? 'scheduled',
                                        ),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
