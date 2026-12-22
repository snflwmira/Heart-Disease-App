import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DoctorAddAppointmentScreen extends StatefulWidget {
  const DoctorAddAppointmentScreen({Key? key}) : super(key: key);

  @override
  State<DoctorAddAppointmentScreen> createState() =>
      _DoctorAddAppointmentScreenState();
}

class _DoctorAddAppointmentScreenState
    extends State<DoctorAddAppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _locationController = TextEditingController();

  DateTime? _selectedDateTime;
  String? _selectedPatientId;
  String? _selectedPatientName;
  String? _doctorName;
  bool _isLoading = false;
  List<Map<String, dynamic>> _familyPatients = [];

  @override
  void initState() {
    super.initState();
    _loadDoctorInfo();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final familyId = ModalRoute.of(context)!.settings.arguments as String;
    _loadFamilyPatients(familyId);
  }

  Future<void> _loadDoctorInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();
      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        setState(() {
          _doctorName =
              userData['name'] ?? userData['displayName'] ?? 'Unknown Doctor';
        });
      }
    }
  }

  Future<void> _loadFamilyPatients(String familyId) async {
    try {
      final querySnapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .where('familyCode', isEqualTo: familyId)
              .where('role', isEqualTo: 'Patient')
              .get();

      final querySnapshot2 =
          await FirebaseFirestore.instance
              .collection('users')
              .where('currentFamilyCode', isEqualTo: familyId)
              .where('role', isEqualTo: 'Patient')
              .get();

      final querySnapshot3 =
          await FirebaseFirestore.instance
              .collection('users')
              .where('family_code', isEqualTo: familyId)
              .where('role', isEqualTo: 'Patient')
              .get();

      final List<Map<String, dynamic>> patients = [];
      final Set<String> addedIds = {};

      for (final query in [querySnapshot, querySnapshot2, querySnapshot3]) {
        for (final doc in query.docs) {
          if (!addedIds.contains(doc.id)) {
            final data = doc.data() as Map<String, dynamic>;
            patients.add({
              'id': doc.id,
              'name': data['name'] ?? data['displayName'] ?? 'Unknown Patient',
              'email': data['email'] ?? '',
            });
            addedIds.add(doc.id);
          }
        }
      }

      setState(() {
        _familyPatients = patients;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading patients: $e')));
    }
  }

  Future<void> _selectDateTime() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (pickedTime != null) {
        setState(() {
          _selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _saveAppointment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date and time')),
      );
      return;
    }
    if (_selectedPatientId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a patient')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final familyId = ModalRoute.of(context)!.settings.arguments as String;
      final user = FirebaseAuth.instance.currentUser;

      String appointmentDate =
          '${_selectedDateTime!.year}-${_selectedDateTime!.month.toString().padLeft(2, '0')}-${_selectedDateTime!.day.toString().padLeft(2, '0')}';
      String appointmentTime =
          '${_selectedDateTime!.hour.toString().padLeft(2, '0')}:${_selectedDateTime!.minute.toString().padLeft(2, '0')}';

      final appointmentData = {
        // Keep both for compatibility
        'timestamp': Timestamp.fromDate(_selectedDateTime!),
        'appointmentDateTime': Timestamp.fromDate(
          _selectedDateTime!,
        ), // Add this field
        'appointmentDate': appointmentDate,
        'appointmentTime': appointmentTime,
        'patientName': _selectedPatientName!,
        'patientId': _selectedPatientId!,
        'doctorName': _doctorName ?? 'Unknown Doctor',
        'doctorId': user?.uid ?? '',
        'doctorUid': user?.uid ?? '',
        'doctorAlertStatus': 'pending',
        'location': _locationController.text.trim(),
        'notes': _notesController.text.trim(),
        'createdByDoctor': true,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'scheduled',
      };

      // Add appointment to the family's appointments collection
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyId)
          .collection('appointments')
          .add(appointmentData);

      // Add notification
      await FirebaseFirestore.instance
          .collection('families')
          .doc(familyId)
          .collection('notifications')
          .add({
            'message':
                '📅 New appointment on $appointmentDate at $appointmentTime with Dr. ${_doctorName ?? ''}.',
            'timestamp': FieldValue.serverTimestamp(),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment scheduled successfully!')),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error scheduling appointment: $e')),
      );
      print('Error details: $e'); // Add this for debugging
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule Patient Appointment'),
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text(
                'Select Patient',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedPatientId,
                items:
                    _familyPatients.map((patient) {
                      return DropdownMenuItem<String>(
                        value: patient['id'],
                        child: Text(patient['name']),
                      );
                    }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedPatientId = value;
                    _selectedPatientName =
                        _familyPatients.firstWhere(
                          (p) => p['id'] == value,
                        )['name'];
                  });
                },
                validator:
                    (value) => value == null ? 'Please select a patient' : null,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 20),
              const Text(
                'Date & Time',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _selectDateTime,
                child: Text(
                  _selectedDateTime == null
                      ? 'Select Date & Time'
                      : '${_selectedDateTime!.day}/${_selectedDateTime!.month}/${_selectedDateTime!.year} at ${_selectedDateTime!.hour.toString().padLeft(2, '0')}:${_selectedDateTime!.minute.toString().padLeft(2, '0')}',
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveAppointment,
                  child:
                      _isLoading
                          ? const CircularProgressIndicator()
                          : const Text('Schedule Appointment'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
