import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:mirah/models/user.dart'
    as model; // Import your custom User model
import 'package:mirah/services/auth_service.dart';

class UserProvider with ChangeNotifier {
  model.User? _user; // Use model.User for your custom User class
  final AuthService _authService = AuthService();

  model.User? get user => _user;

  // Check the current user's authentication state
  Future<void> checkUserAuthState() async {
    firebase_auth.User? currentUser =
        await _authService
            .getCurrentUser(); // Use firebase_auth.User for Firebase's User
    if (currentUser != null) {
      _user = model.User(
        id: currentUser.uid,
        name: currentUser.displayName ?? '',
        email: currentUser.email ?? '',
        role: 'unknown', // You can update this as per your role logic
      );
      notifyListeners(); // Update UI if user data changes
    } else {
      _user = null;
    }
  }

  // Log in the user
  Future<void> loginUser(String email, String password) async {
    try {
      firebase_auth.User? firebaseUser = await _authService.signIn(
        email,
        password,
      );
      if (firebaseUser != null) {
        _user = model.User(
          id: firebaseUser.uid,
          name: firebaseUser.displayName ?? '',
          email: firebaseUser.email ?? '',
          role: 'unknown', // Set your logic for role
        );
        notifyListeners();
      }
    } catch (e) {
      print('Login error: $e');
    }
  }

  // Log out the user
  Future<void> logoutUser() async {
    await _authService.signOut();
    _user = null;
    notifyListeners();
  }
}
