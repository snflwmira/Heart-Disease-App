import 'package:flutter/material.dart';

class AddRecordScreen extends StatelessWidget {
  final TextEditingController _medicationController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add Medication Record'),
        backgroundColor: Color(0xFF8B4513), // Brown app bar
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Medication Name
            TextField(
              controller: _medicationController,
              decoration: InputDecoration(
                labelText: 'Medication Name',
                labelStyle: TextStyle(color: Color(0xFF8B4513)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),

            // Time Taken
            TextField(
              controller: _timeController,
              decoration: InputDecoration(
                labelText: 'Time Taken',
                labelStyle: TextStyle(color: Color(0xFF8B4513)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 32),

            // Save Button
            ElevatedButton(
              onPressed: () {
                // Save the record to the database
                // You can implement Firebase saving here

                // After saving, navigate back to the Record Screen
                Navigator.pop(context);
              },
              child: Text('Save'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF8B4513), // Brown button
                foregroundColor: Colors.white, // White text color
              ),
            ),
          ],
        ),
      ),
    );
  }
}
