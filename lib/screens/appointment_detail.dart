import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppointmentDetailScreen extends StatelessWidget {
  final Map<String, dynamic> appointmentData;

  const AppointmentDetailScreen({Key? key, required this.appointmentData})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final doctorName = appointmentData['doctorName'] ?? 'Unknown Doctor';
    final patientName = appointmentData['patientName'] ?? 'Unknown Patient';
    final appointmentDateTime =
        appointmentData['appointmentDateTime'] as DateTime;
    final notes = appointmentData['notes'] ?? 'No notes available.';
    final location = appointmentData['location'] ?? 'No location specified.';
    final status = appointmentData['status'] ?? 'scheduled';

    return Scaffold(
      appBar: AppBar(title: const Text('Appointment Details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Doctor: $doctorName',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Patient: $patientName',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Date & Time: ${DateFormat('dd/MM/yyyy – hh:mm a').format(appointmentDateTime)}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text('Location: $location', style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Text('Status: $status', style: const TextStyle(fontSize: 16)),
              const Divider(height: 32),
              const Text(
                'Doctor\'s Notes:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(notes, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}
