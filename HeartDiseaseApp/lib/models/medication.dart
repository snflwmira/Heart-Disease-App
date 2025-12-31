class Medication {
  final String name;
  final String dosage;
  final String frequency; // E.g., 'Twice a day'

  Medication({
    required this.name,
    required this.dosage,
    required this.frequency,
  });

  // Convert a Firestore document to a Medication object
  factory Medication.fromFirestore(Map<String, dynamic> data) {
    return Medication(
      name: data['name'] ?? '',
      dosage: data['dosage'] ?? '',
      frequency: data['frequency'] ?? '',
    );
  }

  // Convert a Medication object to Firestore data
  Map<String, dynamic> toMap() {
    return {'name': name, 'dosage': dosage, 'frequency': frequency};
  }
}
