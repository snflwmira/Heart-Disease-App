import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddMedicationScreen extends StatefulWidget {
  @override
  _AddMedicationScreenState createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _medicationCtr = TextEditingController();
  final _pillCountCtr = TextEditingController();
  final _dosageCtr = TextEditingController();
  final _timeCtr = TextEditingController();

  TimeOfDay? _selectedTime;
  bool _remindMe = false;
  bool _isLoading = false;

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  // ───────────────────────────────────────────── pick time
  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (t != null) {
      setState(() {
        _selectedTime = t;
        _timeCtr.text = t.format(context);
      });
    }
  }

  // ───────────────────────────────────────────── validation
  bool _valid() {
    if (_medicationCtr.text.isEmpty ||
        _pillCountCtr.text.isEmpty ||
        _dosageCtr.text.isEmpty ||
        _timeCtr.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Fill in all fields')));
      return false;
    }
    final pills = int.tryParse(_pillCountCtr.text);
    if (pills == null || pills <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter valid pill count')));
      return false;
    }
    if (_remindMe && _selectedTime == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pick reminder time')));
      return false;
    }
    return true;
  }

  // ───────────────────────────────────────────── save
  Future<void> _saveMedication() async {
    if (!_valid()) return;

    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not logged in')));
      return;
    }

    final familyCode = await _db
        .collection('users')
        .doc(user.uid)
        .get()
        .then((d) => d.data()?['familyCode'] as String?);

    if (familyCode == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Family code not found')));
      return;
    }

    final pillCount = int.parse(_pillCountCtr.text);

    // compute next reminder DateTime (today or tomorrow)
    DateTime? nextReminder;
    if (_remindMe && _selectedTime != null) {
      final now = DateTime.now();
      nextReminder = DateTime(
        now.year,
        now.month,
        now.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
      if (nextReminder.isBefore(now)) {
        nextReminder = nextReminder.add(const Duration(days: 1));
      }
    }

    final medData = {
      'medicationName': _medicationCtr.text.trim(),
      'pillCount': pillCount,
      'dosage': _dosageCtr.text.trim(),
      'reminderTime': _timeCtr.text,
      'remindMe': _remindMe,
      'reminderStatus': _remindMe ? 'pending' : 'none',
      'reminderDateTime':
          nextReminder != null ? Timestamp.fromDate(nextReminder) : null,
      'timestamp': FieldValue.serverTimestamp(),
      'userId': user.uid,
    };

    setState(() => _isLoading = true);
    try {
      // 1. save medication
      await _db
          .collection('families')
          .doc(familyCode)
          .collection('medications')
          .add(medData);

      // 2. write notification line
      await _db
          .collection('families')
          .doc(familyCode)
          .collection('notifications')
          .add({
            'message':
                '💊 Added medication: ${_medicationCtr.text.trim()} ($pillCount pills).',
            'timestamp': FieldValue.serverTimestamp(),
          });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Medication saved')));

      _clearForm();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _clearForm() {
    _medicationCtr.clear();
    _pillCountCtr.clear();
    _dosageCtr.clear();
    _timeCtr.clear();
    setState(() {
      _remindMe = false;
      _selectedTime = null;
    });
  }

  // ───────────────────────────────────────────── UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter Medication Details'),
        backgroundColor: const Color(0xFF8B4513),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              _field(_medicationCtr, 'Medication Name'),
              const SizedBox(height: 16),
              _field(
                _pillCountCtr,
                'Number of Pills',
                keyboard: TextInputType.number,
              ),
              const SizedBox(height: 16),
              _field(_dosageCtr, 'Dosage'),
              const SizedBox(height: 16),
              _field(_timeCtr, 'Time', readOnly: true, onTap: _pickTime),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'Remind Me',
                    style: TextStyle(color: Color(0xFF8B4513)),
                  ),
                  const Spacer(),
                  Switch(
                    value: _remindMe,
                    onChanged: (v) => setState(() => _remindMe = v),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                    onPressed: _saveMedication,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B4513),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Save Medication'),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType keyboard = TextInputType.text,
  }) => TextField(
    controller: c,
    readOnly: readOnly,
    onTap: onTap,
    keyboardType: keyboard,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: const OutlineInputBorder(),
    ),
  );
}
