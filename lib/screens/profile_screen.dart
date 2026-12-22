import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatefulWidget {
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;

  String name = "Loading...";
  String email = "Loading...";
  String dob = "Loading...";
  String gender = "Loading...";

  bool _loadingData = true;

  @override
  void initState() {
    super.initState();
    _getUserInfo();
  }

  Future<void> _getUserInfo() async {
    User? user = _auth.currentUser;

    if (user != null) {
      print("Fetching user info...");

      try {
        DocumentSnapshot doc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();

        if (doc.exists) {
          setState(() {
            name = doc['name'] ?? "Not Available";
            email = doc['email'] ?? "Not Available";
            dob = doc['dob'] ?? "Not Available";
            gender = doc['gender'] ?? "Not Available";
            _loadingData = false;
          });
        } else {
          print("User data does not exist in Firestore");
          setState(() {
            name = "No Data Found";
            email = "";
            dob = "";
            gender = "";
            _loadingData = false;
          });
        }
      } catch (e) {
        print("Error fetching user info: $e");
        setState(() {
          name = "Error loading data";
          email = "";
          dob = "";
          gender = "";
          _loadingData = false;
        });
      }
    } else {
      print("No user is signed in");
      setState(() {
        name = "User not signed in";
        email = "";
        dob = "";
        gender = "";
        _loadingData = false;
      });
    }
  }

  Future<void> _logOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      // Navigate to login and remove all previous routes so back button won't work
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (e) {
      print("Logout error: $e");
      // Optionally show an error dialog/snackbar here
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Profile"),
        backgroundColor: Color(0xFF8B4513),
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child:
            _loadingData
                ? Center(child: CircularProgressIndicator())
                : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.brown,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    SizedBox(height: 16),
                    Text("Name: $name", style: TextStyle(fontSize: 18)),
                    SizedBox(height: 8),
                    Text("Email: $email", style: TextStyle(fontSize: 18)),
                    SizedBox(height: 8),
                    Text("Date of Birth: $dob", style: TextStyle(fontSize: 18)),
                    SizedBox(height: 8),
                    Text("Gender: $gender", style: TextStyle(fontSize: 18)),
                    SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () => _logOut(context),
                      child: Text("Log Out"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF8B4513),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
      ),
    );
  }
}
