import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AddAppointmentScreen extends StatefulWidget {
  final String familyCode;
  const AddAppointmentScreen({super.key, required this.familyCode});

  @override
  State<AddAppointmentScreen> createState() => _AddAppointmentScreenState();
}

class _AddAppointmentScreenState extends State<AddAppointmentScreen> {
  // ─── controllers ────────────────────────────────────────────────────────────
  final _doctorNameCtr = TextEditingController();
  final _patientNameCtr = TextEditingController();
  final _appointmentDateCtr = TextEditingController();
  final _appointmentTimeCtr = TextEditingController();
  final _locationCtr = TextEditingController();
  final _notesCtr = TextEditingController();

  // ─── state ──────────────────────────────────────────────────────────────────
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _remindMe = false;

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  // ─── pickers ────────────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (d != null) {
      setState(() {
        _selectedDate = d;
        _appointmentDateCtr.text = '${d.year}-${d.month}-${d.day}';
      });
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (t != null) {
      setState(() {
        _selectedTime = t;
        _appointmentTimeCtr.text = t.format(context);
      });
    }
  }

  // ─── validation ─────────────────────────────────────────────────────────────
  bool _validate() {
    if (_doctorNameCtr.text.isEmpty ||
        _patientNameCtr.text.isEmpty ||
        _appointmentDateCtr.text.isEmpty ||
        _appointmentTimeCtr.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return false;
    }
    return true;
  }

  // ─── save ───────────────────────────────────────────────────────────────────
  Future<void> _saveAppointment() async {
    if (!_validate()) return;

    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not logged in')));
      return;
    }

    final dateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final apptData = {
      'doctorName': _doctorNameCtr.text.trim(),
      'patientName': _patientNameCtr.text.trim(),
      'appointmentDate': _appointmentDateCtr.text,
      'appointmentTime': _appointmentTimeCtr.text,
      'appointmentDateTime': Timestamp.fromDate(dateTime),
      'location': _locationCtr.text.trim(),
      'notes': _notesCtr.text.trim(),
      'remindMe': _remindMe,
      'reminderStatus': _remindMe ? 'pending' : 'none',
      'status': 'scheduled',
      'createdBy': user.uid,
      'timestamp': FieldValue.serverTimestamp(),
    };

    try {
      // 1️⃣  Save appointment
      await _db
          .collection('families')
          .doc(widget.familyCode)
          .collection('appointments')
          .add(apptData);

      // 2️⃣  Write notification
      await _db
          .collection('families')
          .doc(widget.familyCode)
          .collection('notifications')
          .add({
            'message':
                '📅 New appointment on ${_appointmentDateCtr.text} at ${_appointmentTimeCtr.text} with Dr. ${_doctorNameCtr.text.trim()}.',
            'timestamp': FieldValue.serverTimestamp(),
          });

      if (_remindMe) _showReminderInfoDialog();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
      _clearForm();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // ─── dialogs / helpers ──────────────────────────────────────────────────────
  void _showReminderInfoDialog() {
    showDialog<void>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('In‑App Reminders Enabled'),
            content: const Text(
              'One hour before the appointment, a repeating pop‑up will appear '
              'until you tap “Taken”.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  void _clearForm() {
    _doctorNameCtr.clear();
    _patientNameCtr.clear();
    _appointmentDateCtr.clear();
    _appointmentTimeCtr.clear();
    _locationCtr.clear();
    _notesCtr.clear();
    setState(() {
      _remindMe = false;
      _selectedDate = null;
      _selectedTime = null;
    });
  }

  // ─── UI widgets ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Appointment')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              _input(_doctorNameCtr, "Doctor's Name *", Icons.medical_services),
              const SizedBox(height: 16),
              _input(_patientNameCtr, "Patient Name *", Icons.person),
              const SizedBox(height: 16),
              _input(
                _appointmentDateCtr,
                "Appointment Date *",
                Icons.calendar_today,
                readOnly: true,
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),
              _input(
                _appointmentTimeCtr,
                "Appointment Time *",
                Icons.access_time,
                readOnly: true,
                onTap: _pickTime,
              ),
              const SizedBox(height: 16),
              _input(_locationCtr, "Location (optional)", Icons.location_on),
              const SizedBox(height: 16),
              _input(_notesCtr, "Notes (optional)", Icons.note, maxLines: 3),
              const SizedBox(height: 16),
              _remindSwitch(),
              const SizedBox(height: 32),
              _saveBtn(),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '* Required fields',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // reusable field
  Widget _input(
    TextEditingController c,
    String label,
    IconData icon, {
    bool readOnly = false,
    VoidCallback? onTap,
    int maxLines = 1,
  }) => TextField(
    controller: c,
    readOnly: readOnly,
    onTap: onTap,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    ),
  );

  Widget _remindSwitch() => Container(
    decoration: BoxDecoration(
      border: Border.all(color: Colors.grey.shade300),
      borderRadius: BorderRadius.circular(8),
    ),
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        const Icon(Icons.notifications),
        const SizedBox(width: 8),
        const Text('Remind Me', style: TextStyle(fontSize: 16)),
        const Spacer(),
        Switch(
          value: _remindMe,
          activeColor: Colors.deepPurple,
          onChanged: (v) => setState(() => _remindMe = v),
        ),
      ],
    ),
  );

  Widget _saveBtn() => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: _saveAppointment,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.deepPurple,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: const Text('Save Appointment', style: TextStyle(fontSize: 18)),
    ),
  );
}
