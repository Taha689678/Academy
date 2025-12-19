import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/course.dart'; // Ensure correct path
import '../providers/course_provider.dart';

class AddCourseScreen extends StatefulWidget {
  final Course? course; // If provided, we are in 'Edit' mode

  const AddCourseScreen({super.key, this.course});

  @override
  State<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends State<AddCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController();
  final _priceController = TextEditingController();
  final _targetCollegeController = TextEditingController();
  
  // Design Variables
  String _selectedLevel = 'Intermediate';
  final List<String> _levels = [
    'Matric', 'FSc Part 1', 'FSc Part 2', 'Entry Test', 
    'Cadet Prep', 'O-Level', 'A-Level', 'Beginner', 
    'Intermediate', 'Advanced', 'Expert'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.course != null) {
      _loadCourseData();
    }
  }

  void _loadCourseData() {
    final course = widget.course!;
    _titleController.text = course.title;
    _descriptionController.text = course.description;
    _durationController.text = course.durationWeeks.toString();
    _priceController.text = course.price.toString();
    _targetCollegeController.text = course.targetCollege;
    // Ensure selected level exists in list, fallback to default if not
    if (_levels.contains(course.level)) {
      _selectedLevel = course.level;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _priceController.dispose();
    _targetCollegeController.dispose();
    super.dispose();
  }

  Future<void> _saveCourse() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      // Build Course Object
      final courseData = Course(
        id: widget.course?.id ?? '', // ID ignored for new courses (auto-generated)
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        level: _selectedLevel,
        durationWeeks: int.tryParse(_durationController.text) ?? 0,
        price: double.tryParse(_priceController.text) ?? 0.0,
        targetCollege: _targetCollegeController.text.trim(),
        instructorId: user.uid,
        instructorName: user.displayName ?? 'Unknown Instructor',
        // In a real app, you'd upload an image and get a URL. 
        // For now, use a placeholder or keep existing if editing.
        thumbnailUrl: widget.course?.thumbnailUrl ?? 'https://via.placeholder.com/400x200?text=Course+Thumbnail',
        imageUrl: widget.course?.imageUrl,
        createdAt: widget.course?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        studentsEnrolled: widget.course?.studentsEnrolled ?? 0,
        rating: widget.course?.rating ?? 0.0,
      );

      final provider = Provider.of<CourseProvider>(context, listen: false);

      if (widget.course == null) {
        // Create
        await provider.addCourse(courseData);
        _showSuccessSnackbar('Course created successfully!');
      } else {
        // Update
        await provider.updateCourse(courseData);
        _showSuccessSnackbar('Course updated successfully!');
      }

      if (mounted) Navigator.pop(context);

    } catch (e) {
      _showErrorDialog(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Okay'))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.course != null;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Course' : 'Create New Course'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionTitle('Basic Information'),
              const SizedBox(height: 16),
              
              // Title
              TextFormField(
                controller: _titleController,
                decoration: _inputDecoration('Course Title', Icons.title),
                validator: (v) => v!.isEmpty ? 'Title is required' : null,
              ),
              const SizedBox(height: 16),
              
              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: _inputDecoration('Description', Icons.description),
                maxLines: 4,
                validator: (v) => v!.isEmpty ? 'Description is required' : null,
              ),
              const SizedBox(height: 16),

              _buildSectionTitle('Course Details'),
              const SizedBox(height: 16),

              // Level Dropdown
              DropdownButtonFormField<String>(
                value: _selectedLevel,
                decoration: _inputDecoration('Difficulty Level', Icons.bar_chart),
                items: _levels.map((level) => DropdownMenuItem(
                  value: level,
                  child: Text(level),
                )).toList(),
                onChanged: (val) => setState(() => _selectedLevel = val!),
              ),
              const SizedBox(height: 16),

              // Duration
              TextFormField(
                controller: _durationController,
                decoration: _inputDecoration('Duration (Weeks)', Icons.timer),
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'Duration is required' : null,
              ),
              const SizedBox(height: 16),

              // Target College
              TextFormField(
                controller: _targetCollegeController,
                decoration: _inputDecoration('Target College / Audience', Icons.school),
                validator: (v) => v!.isEmpty ? 'Target audience is required' : null,
              ),
              const SizedBox(height: 16),

               // Price
              TextFormField(
                controller: _priceController,
                decoration: _inputDecoration('Price (PKR)', Icons.attach_money),
                keyboardType: TextInputType.number,
                 validator: (v) {
                  if (v == null || v.isEmpty) return 'Price is required';
                  if (double.tryParse(v) == null) return 'Invalid price';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Action Button
              ElevatedButton(
                onPressed: _isLoading ? null : _saveCourse,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator.adaptive() 
                  : Text(isEditing ? 'Update Course' : 'Create Course'),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
