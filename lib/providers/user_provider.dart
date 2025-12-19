import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/user_model.dart';
import '../firebase_options.dart';

class UserProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- Streams (READ Operations) ---

  Stream<List<UserModel>> get studentsStream {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'student')
        .snapshots()
        .map((snapshot) {
      final users = snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();

      // Ensure safe sorting of nullable DateTime fields
      users.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return users;
    });
  }

  Stream<List<UserModel>> get teachersStream {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .snapshots()
        .map((snapshot) {
      final users = snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();

      // Ensure safe sorting of nullable DateTime fields
      users.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return users;
    });
  }

  Stream<List<UserModel>> get allUsersStream {
    return _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final users = snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();

      // Ensure safe sorting of nullable DateTime fields
      users.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return users;
    });
  }

  // --- CRUD Operations ---

  // Add User (CREATE Auth + Firestore)
  Future<void> addUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    FirebaseApp? secondaryApp;
    try {
      // Safely check for existing secondary app instance
      try {
        secondaryApp = Firebase.app('SecondaryApp');
      } catch (e) {
        // Initialize the secondary app instance for creating a user
        secondaryApp = await Firebase.initializeApp(
          name: 'SecondaryApp',
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }

      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp!);

      // 1. Create user in Firebase Auth
      final userCredential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      // 2. Create user document in Firestore (using main app's Firestore)
      final newUser = UserModel(
        uid: uid,
        email: email,
        fullName: fullName,
        phone: phone,
        role: role,
        createdAt: DateTime.now(),
        status: 'active',
      );

      await _firestore.collection('users').doc(uid).set(newUser.toMap());

      // 3. Cleanup: Sign out the secondary user
      await secondaryAuth.signOut();

      notifyListeners();

    } catch (e) {
      // Re-throw exceptions for UI handling (e.g., email-already-in-use)
      rethrow;
    }
  }

  // Update User
  Future<void> updateUser(UserModel user) async {
    await _firestore.collection('users').doc(user.uid).update(user.toMap());
    notifyListeners();
  }

  // Delete User (Firestore only for this layer)
  Future<void> deleteUser(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
    notifyListeners();
  }
}