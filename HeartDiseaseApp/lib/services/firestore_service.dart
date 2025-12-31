/*import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mirah/models/medication.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Appointment>> getAppointments(String userId) {
    return _db.collection('appointments')
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => Appointment.fromFirestore(doc.data()))
          .toList());
  }
}*/
