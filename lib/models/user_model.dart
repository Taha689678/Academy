import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final String? phone;
  final String role; // 'student', 'teacher', 'admin', 'parent'
  final DateTime? createdAt;
  final String status; // 'active', 'inactive'
  final String? avatar;

  UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    this.phone,
    required this.role,
    this.createdAt,
    this.status = 'active',
    this.avatar,
  });

  factory UserModel.fromMap(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      email: data['email'] ?? '',
      fullName: data['fullName'] ?? '',
      phone: data['phone'],
      role: data['role'] ?? 'student',
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate() 
          : null,
      status: data['status'] ?? 'active',
      avatar: data['avatar'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'phone': phone,
      'role': role,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'status': status,
      'avatar': avatar,
    };
  }
}
