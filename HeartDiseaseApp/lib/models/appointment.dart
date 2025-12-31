/*class Appointment {
  final String doctorName;
  final DateTime date;
  final String location;

  Appointment({required this.doctorName, required this.date, required this.location});

  // Convert a Firestore document to an Appointment object
  factory Appointment.fromFirestore(Map<String, dynamic> data) {
    return Appointment(
      doctorName: data['doctorName'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      location: data['location'] ?? '',
    );
  }

  // Convert an Appointment object to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'doctorName': doctorName,
      'date': date,
      'location': location,
    };
  }
}*/
