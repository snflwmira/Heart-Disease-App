import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PatientListScreen extends StatelessWidget {
  const PatientListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String familyId =
        ModalRoute.of(context)!.settings.arguments as String;

    return Scaffold(
      appBar: AppBar(title: Text('Patients in Family ($familyId)')),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('users')
                .where('familyCode', isEqualTo: familyId)
                .where('role', isEqualTo: 'Patient') // 🔥 only patients
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("No patients found in this family"),
            );
          }

          final patients = snapshot.data!.docs;

          return ListView.builder(
            itemCount: patients.length,
            itemBuilder: (context, index) {
              final patient = patients[index].data() as Map<String, dynamic>;
              final name = patient['name'] ?? 'Unnamed';
              final email = patient['email'] ?? '';

              return ListTile(
                leading: const Icon(Icons.person),
                title: Text(name),
                subtitle: Text(email),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    '/patientDetail',
                    arguments: {
                      'userId': patients[index].id,
                      'familyId': familyId,
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
