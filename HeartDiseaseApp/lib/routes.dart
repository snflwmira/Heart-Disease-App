import 'package:flutter/material.dart';
import 'package:mirah/screens/home_screen.dart';
import 'package:mirah/screens/login_screen.dart';
import 'package:mirah/screens/profile_screen.dart';
import 'package:mirah/screens/appointment_list.dart';
import 'package:mirah/screens/medication_list.dart';
import 'package:mirah/screens/record_screen.dart';
import 'package:mirah/screens/add_medication_screen.dart';
import 'package:mirah/screens/add_appointment_screen.dart';
import 'package:mirah/screens/signup_screen.dart';
import 'package:mirah/screens/doctor_dashboard.dart';
import 'package:mirah/screens/patientlist_screen.dart';
import 'package:mirah/screens/patientdetail_screen.dart';
import 'package:mirah/screens/doctoraddapp.dart';
import 'package:mirah/screens/appointment_patient.dart';
import 'package:mirah/screens/reminder_screen.dart';
import 'package:mirah/screens/notificationscreen.dart';

class Routes {
  // Defining route names
  static const String signUp = '/signUp';
  static const String login = '/login';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String appointmentList = '/appointments';
  static const String medicationList = '/medications';
  static const String record = '/record';
  static const String addAppointment = '/addAppointment';
  static const String addMedication = '/addMedication';
  static const String doctorDashboard = '/doctorDashboard';
  static const String patientList = '/patientList';
  static const String patientDetail = '/patientDetail';
  static const String doctorAddAppointment = '/doctorAddAppointment';
  static const String appointmentPatient = '/appointmentPatient';
  static const String reminder = '/reminder';
  static const String notification = '/notification';

  // Map to define routes and their associated screens
  static final Map<String, WidgetBuilder> routes = {
    login: (context) => LoginScreen(),
    signUp: (context) => SignUpScreen(),
    home: (context) => HomeScreen(),
    profile: (context) => ProfileScreen(),
    appointmentList: (context) => AppointmentListScreen(),
    medicationList: (context) => MedicationListScreen(),
    record: (context) => MedicationListScreen(),

    // ✅ Fixed: Extract familyCode from navigation arguments
    addAppointment: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      String familyCode = '';

      if (args is String) {
        familyCode = args;
      } else if (args is Map && args.containsKey('familyCode')) {
        familyCode = args['familyCode'] as String;
      }

      return AddAppointmentScreen(familyCode: familyCode);
    },

    addMedication: (context) => AddMedicationScreen(),
    doctorDashboard: (context) => DoctorDashboard(),
    patientList: (context) => PatientListScreen(),
    patientDetail: (context) => PatientDetailScreen(),

    // ✅ Fixed: Extract familyCode for doctor appointments too
    doctorAddAppointment: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      String familyCode = '';

      if (args is String) {
        familyCode = args;
      } else if (args is Map && args.containsKey('familyCode')) {
        familyCode = args['familyCode'] as String;
      }

      // Pass familyCode to DoctorAddAppointmentScreen if it accepts it
      // If not, you may need to modify that screen too
      return const DoctorAddAppointmentScreen();
    },

    appointmentPatient: (context) => const AppointmentPatientScreen(),
    notification: (context) => const NotificationsScreen(),

    reminder: (context) {
      // Extract familyCode from arguments passed on navigation
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      final familyCode =
          args != null && args.containsKey('familyCode')
              ? args['familyCode'] as String
              : '';
      return ReminderScreen(familyCode: familyCode);
    },
  };
}
