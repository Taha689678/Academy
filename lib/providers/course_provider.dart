import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course.dart';

class CourseProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- Streams ---

  Stream<List<Course>> get allCoursesStream {
    return _firestore
        .collection('courses')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Course.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  Stream<List<Course>> getCoursesByTeacherStream(String teacherId) {
    return _firestore
        .collection('courses')
        .where('instructorId', isEqualTo: teacherId)
        .snapshots()
        .map((snapshot) {
          final courses = snapshot.docs
              .map((doc) => Course.fromFirestore(doc.data(), doc.id))
              .toList();
          // Sort client-side since compound query order might be limited without index
          courses.sort((a, b) => (b.createdAt ?? DateTime.now())
              .compareTo(a.createdAt ?? DateTime.now()));
          return courses;
        });
  }

  // --- CRUD Operations ---

  // Create
  Future<void> addCourse(Course course) async {
    try {
      await _firestore.collection('courses').add(course.toFirestore());
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding course: $e');
      rethrow;
    }
  }

  // Update
  Future<void> updateCourse(Course course) async {
    try {
      await _firestore
          .collection('courses')
          .doc(course.id)
          .update(course.toFirestore());
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating course: $e');
      rethrow;
    }
  }

  // Delete
  Future<void> deleteCourse(String courseId) async {
    try {
      await _firestore.collection('courses').doc(courseId).delete();
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting course: $e');
      rethrow;
    }
  }
}
