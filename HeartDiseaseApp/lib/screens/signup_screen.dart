import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'package:mirah/screens/doctor_dashboard.dart';

String generateFamilyCode(int length) {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  final rand = Random.secure();
  return List.generate(length, (_) => chars[rand.nextInt(chars.length)]).join();
}

class SignUpScreen extends StatefulWidget {
  @override
  _SignUpScreenState createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  final _genderController = TextEditingController();
  final _familyCodeController = TextEditingController();

  final _auth = FirebaseAuth.instance;

  bool joinExistingFamily = false;
  String? selectedRole; // Patient, Caregiver, Doctor
  bool _loading = false;

  // Validate family code exists in Firestore (only called during signup)
  Future<bool> _validateFamilyCode(String code) async {
    if (code.isEmpty) return false;

    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('families')
              .doc(code)
              .get();
      return doc.exists;
    } catch (e) {
      print('Error validating family code: $e');
      return false;
    }
  }

  Future<void> _signUp() async {
    // Basic validation
    if (_nameController.text.trim().isEmpty) {
      _showError('Please enter your full name');
      return;
    }

    if (_emailController.text.trim().isEmpty) {
      _showError('Please enter your email');
      return;
    }

    if (_passwordController.text.length < 6) {
      _showError('Password must be at least 6 characters');
      return;
    }

    if (_dobController.text.trim().isEmpty) {
      _showError('Please enter your date of birth');
      return;
    }

    if (_genderController.text.trim().isEmpty) {
      _showError('Please enter your gender');
      return;
    }

    if (selectedRole == null) {
      _showError('Please select your role');
      return;
    }

    if (joinExistingFamily && _familyCodeController.text.trim().isEmpty) {
      _showError('Please enter a family code');
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      // Create user account first
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      User? user = userCredential.user;

      if (user != null) {
        String familyCode;

        if (joinExistingFamily) {
          // Validate family code after user is created and authenticated
          String enteredCode = _familyCodeController.text.trim();
          bool isValid = await _validateFamilyCode(enteredCode);

          if (!isValid) {
            // Delete the user account if family code is invalid
            await user.delete();
            _showError('Invalid family code. Please check and try again.');
            return;
          }

          familyCode = enteredCode;
        } else {
          // Generate new family code
          familyCode = generateFamilyCode(6);

          // Create new family document
          await FirebaseFirestore.instance
              .collection('families')
              .doc(familyCode)
              .set({
                'createdAt': FieldValue.serverTimestamp(),
                'createdBy': user.uid,
              });
        }

        // Create user document
        Map<String, dynamic> userData = {
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'dob': _dobController.text.trim(),
          'gender': _genderController.text.trim(),
          'role': selectedRole,
          'familyCode': familyCode,
          'emailVerified': false,
          'createdAt': FieldValue.serverTimestamp(),
        };

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(userData);

        // Send email verification
        await user.sendEmailVerification();

        // Show success message
        _showSuccess(
          'Account created successfully! Please check your email to verify your account.',
        );

        // Navigate back to login screen
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Sign up failed';

      switch (e.code) {
        case 'weak-password':
          errorMessage = 'The password provided is too weak.';
          break;
        case 'email-already-in-use':
          errorMessage = 'An account already exists for this email.';
          break;
        case 'invalid-email':
          errorMessage = 'Please enter a valid email address.';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Email/password accounts are not enabled.';
          break;
        default:
          errorMessage = e.message ?? 'Sign up failed';
      }

      _showError(errorMessage);
    } catch (e) {
      print('Signup error: $e');
      _showError('An unexpected error occurred. Please try again.');
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _dobController.dispose();
    _genderController.dispose();
    _familyCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Sign Up"),
        backgroundColor: Colors.brown,
        foregroundColor: Colors.white,
      ),
      body:
          _loading
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.brown),
                    SizedBox(height: 16),
                    Text('Creating your account...'),
                  ],
                ),
              )
              : Padding(
                padding: EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 20),
                      Text(
                        'Create Your Account',
                        style: Theme.of(
                          context,
                        ).textTheme.headlineSmall?.copyWith(
                          color: Colors.brown,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 30),

                      // Personal Information
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      SizedBox(height: 16),

                      TextField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      SizedBox(height: 16),

                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock),
                          helperText: 'At least 6 characters',
                        ),
                      ),
                      SizedBox(height: 16),

                      TextField(
                        controller: _dobController,
                        decoration: InputDecoration(
                          labelText: 'Date of Birth (DD/MM/YYYY)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                      ),
                      SizedBox(height: 16),

                      TextField(
                        controller: _genderController,
                        decoration: InputDecoration(
                          labelText: 'Gender',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      SizedBox(height: 24),

                      // Role Selection
                      Text(
                        'Select your role:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 8),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: DropdownButton<String>(
                          value: selectedRole,
                          hint: Text("Choose your role"),
                          isExpanded: true,
                          underline: SizedBox(),
                          items:
                              ['Patient', 'Caregiver', 'Doctor']
                                  .map(
                                    (role) => DropdownMenuItem(
                                      value: role,
                                      child: Text(role),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedRole = value;
                            });
                          },
                        ),
                      ),
                      SizedBox(height: 24),

                      // Family Options
                      Text(
                        'Family Options:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  joinExistingFamily = false;
                                  _familyCodeController.clear();
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    !joinExistingFamily
                                        ? Colors.brown
                                        : Colors.grey.shade300,
                                foregroundColor:
                                    !joinExistingFamily
                                        ? Colors.white
                                        : Colors.black,
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: Text("Create New Family"),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  joinExistingFamily = true;
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    joinExistingFamily
                                        ? Colors.brown
                                        : Colors.grey.shade300,
                                foregroundColor:
                                    joinExistingFamily
                                        ? Colors.white
                                        : Colors.black,
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: Text("Join Existing"),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),

                      // Family Code Input
                      if (joinExistingFamily) ...[
                        TextField(
                          controller: _familyCodeController,
                          decoration: InputDecoration(
                            labelText: 'Family Code',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.family_restroom),
                            helperText: 'Enter the 6-character family code',
                          ),
                          textCapitalization: TextCapitalization.characters,
                        ),
                        SizedBox(height: 20),
                      ] else ...[
                        Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.brown.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.brown.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.brown),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'A new family code will be generated for you',
                                  style: TextStyle(
                                    color: Colors.brown.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 20),
                      ],

                      // Sign Up Button
                      ElevatedButton(
                        onPressed: _signUp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.brown,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 16),
                          textStyle: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: Text("Create Account"),
                      ),
                      SizedBox(height: 20),

                      // Login Link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Already have an account? "),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              "Sign In",
                              style: TextStyle(
                                color: Colors.brown,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
    );
  }
}
