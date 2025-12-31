import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AppointmentNotesScreen extends StatefulWidget {
  final String familyId;
  final String appointmentId;

  const AppointmentNotesScreen({
    Key? key,
    required this.familyId,
    required this.appointmentId,
  }) : super(key: key);

  @override
  State<AppointmentNotesScreen> createState() => _AppointmentNotesScreenState();
}

class _AppointmentNotesScreenState extends State<AppointmentNotesScreen> {
  final TextEditingController _notesController = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadExistingNotes();
  }

  Future<void> _loadExistingNotes() async {
    final doc =
        await FirebaseFirestore.instance
            .collection('families')
            .doc(widget.familyId)
            .collection('appointments')
            .doc(widget.appointmentId)
            .get();

    final data = doc.data();
    if (data != null && data['notes'] != null) {
      _notesController.text = data['notes'];
    }

    setState(() {
      _loading = false;
    });
  }

  Future<void> _saveNotes() async {
    final notes = _notesController.text.trim();

    await FirebaseFirestore.instance
        .collection('families')
        .doc(widget.familyId)
        .collection('appointments')
        .doc(widget.appointmentId)
        .update({'notes': notes});

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Notes saved')));
      Navigator.pop(context); // return to previous screen
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Appointment Notes')),
      body:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Doctor Notes:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TextField(
                        controller: _notesController,
                        maxLines: null,
                        expands: true,
                        keyboardType: TextInputType.multiline,
                        decoration: InputDecoration(
                          hintText: 'Enter your notes here…',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _saveNotes,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Notes'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
