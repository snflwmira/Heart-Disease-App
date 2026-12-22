import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ListOfFamilies extends StatelessWidget {
  Future<Map<String, List<Map<String, dynamic>>>>
  getPatientsGroupedByFamily() async {
    final snapshot =
        await FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'Patient')
            .get();

    Map<String, List<Map<String, dynamic>>> families = {};

    for (var doc in snapshot.docs) {
      var data = doc.data();
      String familyCode = data['familyCode'] ?? 'Unknown';

      if (!families.containsKey(familyCode)) {
        families[familyCode] = [];
      }
      families[familyCode]!.add(data);
    }

    return families;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F4EF),
      appBar: AppBar(
        title: const Text('Families'),
        backgroundColor: Colors.brown[100],
      ),
      body: FutureBuilder(
        future: getPatientsGroupedByFamily(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.isEmpty)
            return Center(child: Text("No patients found"));

          final families =
              snapshot.data as Map<String, List<Map<String, dynamic>>>;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: families.length,
            itemBuilder: (context, index) {
              String familyCode = families.keys.elementAt(index);
              int count = families[familyCode]!.length;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown[100],
                  ),
                  onPressed: () {
                    // Optionally navigate to a family details screen
                  },
                  child: Text('FAMILY ($familyCode) - $count patients'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
