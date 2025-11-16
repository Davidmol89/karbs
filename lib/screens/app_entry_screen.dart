import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:karbs/screens/complete_profile_screen.dart';
import 'package:karbs/screens/onboarding_screen.dart';
import 'package:karbs/screens/home_screen.dart';
import 'package:karbs/screens/login_screen.dart';

class AppEntryScreen extends StatefulWidget {
  const AppEntryScreen({super.key});

  @override
  State<AppEntryScreen> createState() => _AppEntryScreenState();
}

class _AppEntryScreenState extends State<AppEntryScreen> {
  bool _isLoading = true;
  bool _showOnboarding = false;
  bool _showCompleteProfile = false;

  @override
  void initState() {
    super.initState();
    _checkFlow();
  }

  Future<void> _checkFlow() async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;

    final isFirstTime = prefs.getBool('isFirstTime') ?? true;

    if (user == null) {
      setState(() {
        _showOnboarding = isFirstTime;
        _showCompleteProfile = false;
        _isLoading = false;
      });
      await prefs.setBool('isFirstTime', false);
      return;
    }

    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    final data = doc.data();

    final isIncomplete = data == null ||
        data['name'] == null || data['name'].toString().isEmpty ||
        data['lastName'] == null || data['lastName'].toString().isEmpty ||
        data['country'] == null || data['country'].toString().isEmpty ||
        data['birthDate'] == null ||
        data['consentTerms'] != true ||
        data['consentPrivacy'] != true;

    final hasGlucoseLimits = data != null &&
        data['hypoglycemiaLimit'] != null &&
        data['hyperglycemiaLimit'] != null;

    if (isFirstTime) {
      await prefs.setBool('isFirstTime', false);

      if (isIncomplete) {
        setState(() {
          _showCompleteProfile = true;
          _isLoading = false;
        });
      } else if (!hasGlucoseLimits) {
        setState(() {
          _showOnboarding = true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _showOnboarding = false;
          _showCompleteProfile = false;
          _isLoading = false;
        });
      }
    } else {
      setState(() {
        _showCompleteProfile = isIncomplete;
        _showOnboarding = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return const LoginScreen();
    if (_showCompleteProfile) return const CompleteProfileScreen();
    if (_showOnboarding) return const OnboardingScreen();
    return const HomeScreen();
  }
}
