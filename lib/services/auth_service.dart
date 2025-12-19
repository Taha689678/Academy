import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign Up with Email & Password
  Future<User?> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String role = 'student',
  }) async {
    try {
      // 1. Create User in Firebase Auth
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
        email: email,
        password: password,
      ).timeout(const Duration(seconds: 15));

      final User? user = userCredential.user;

      if (user != null) {
        // 2. Save User Data to Firestore
        await _saveUserData(user, fullName, role, phone);
        
        // 3. Send Verification Email
        if (!user.emailVerified) {
          await user.sendEmailVerification();
        }
        return user;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  // Save User Data
  Future<void> _saveUserData(User user, String fullName, String role, String? phone) async {
    try {
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'fullName': fullName,
        'role': role,
        'phone': phone,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'active',
        'emailVerified': user.emailVerified,
      }).timeout(const Duration(seconds: 10));
    } catch (e) {
      // If Firestore save fails, we might want to delete the Auth user to prevent "orphan" accounts
      // or just throw logic to let the user retry.
      // For now, rethrow so the UI knows.
      throw 'Failed to save user profile: $e';
    }
  }

  // Login
  Future<User?> login(String email, String password) async {
    try {
      final  result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Error Handler
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already in use. Please sign in instead.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      default:
        return 'Authentication failed: ${e.message}';
    }
  }
}
