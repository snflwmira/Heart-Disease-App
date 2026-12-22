import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign up user and save info in Firestore
  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    String role = 'unknown', // Optional role field
  }) async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      User? user = userCredential.user;
      if (user != null) {
        // Save user details in Firestore
        await _firestore.collection('users').doc(user.uid).set({
          'name': name,
          'email': email,
          'role': role,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuthException during signUp: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      print('General exception during signUp: $e');
      return false;
    }
  }

  // Sign in user with email & password
  Future<User?> signIn(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuthException during signIn: ${e.code} - ${e.message}');
      return null;
    } catch (e) {
      print('General exception during signIn: $e');
      return null;
    }
  }

  // Sign out user
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get current user
  User? getCurrentUser() {
    return _auth.currentUser;
  }
}
