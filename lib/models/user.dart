class User {
  final String id;
  final String name;
  final String email;
  final String role; // Patient, Caregiver, or Doctor

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  // Convert a Firestore document to a User object
  factory User.fromFirestore(Map<String, dynamic> data) {
    return User(
      id: data['id'] ?? '',
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? '',
    );
  }

  // Convert a User object to Firestore data
  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'email': email, 'role': role};
  }
}
