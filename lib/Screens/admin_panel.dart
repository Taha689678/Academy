import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

// FIX: Use explicit imports with 'as' for type safety
import '../models/course.dart' as models;
import 'course_detail.dart' as detail;

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  int _selectedIndex = 0;
  late AnimationController _animationController;

  // List to hold fetched data for the Users tab
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    )..forward();

    _loadUsers();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // --- 1. FIRESTORE READ OPERATION FOR USERS ---

  Future<void> _loadUsers() async {
    try {
      final snapshot = await _firestore.collection('users')
          .orderBy('createdAt', descending: true)
          .get();
      if (mounted) {
        setState(() {
          _users = snapshot.docs.map((doc) => {
            'name': doc.data()['fullName'] ?? 'N/A',
            'email': doc.data()['email'] ?? 'N/A',
            'role': doc.data()['role'] ?? 'student',
            'status': doc.data()['status'] ?? 'Active',
            // Safely extract and format Timestamp
            'joinDate': (doc.data()['createdAt'] as Timestamp?)?.toDate().toString().split(' ')[0] ?? 'N/A',
            'uid': doc.id,
          }).toList();
        });
      }
    } catch (e) {
      print('Error loading users: $e');
    }
  }


  // --- 2. FIRESTORE CRUD OPERATIONS FOR COURSES ---

  void _addNewCourse() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final durationController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        title: const Text('Add New Course (CREATE)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: titleController, decoration: const InputDecoration(labelText: 'Course Title')),
              const SizedBox(height: 16),
              TextFormField(controller: descController, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
              const SizedBox(height: 16),
              TextFormField(
                controller: durationController,
                decoration: const InputDecoration(labelText: 'Duration (weeks)'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (titleController.text.isEmpty || durationController.text.isEmpty) return;
              Navigator.pop(context);

              final newCourse = models.Course(
                id: '',
                title: titleController.text.trim(),
                description: descController.text.trim(),
                level: 'Intermediate',
                durationWeeks: int.tryParse(durationController.text) ?? 10,
                targetCollege: 'All Colleges',
                price: 0.0, // Default price
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );

              await _firestore.collection('courses').add(newCourse.toFirestore());
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Course added successfully!')),
              );
            },
            child: const Text('Add Course'),
          ),
        ],
      ),
    );
  }

  void _editCourse(models.Course course) {
    final titleController = TextEditingController(text: course.title);
    final descController = TextEditingController(text: course.description);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        title: Text('Edit Course: ${course.title} (UPDATE)'),
        content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(controller: titleController, decoration: const InputDecoration(labelText: 'Course Title')),
                  const SizedBox(height: 16),
                  TextFormField(controller: descController, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
                ]
            )
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (titleController.text.isEmpty) return;
              Navigator.pop(context);

              await _firestore.collection('courses').doc(course.id).update({
                'title': titleController.text.trim(),
                'description': descController.text.trim(),
                'updatedAt': FieldValue.serverTimestamp(),
              });

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('"${course.title}" updated.'),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
              );
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(models.Course course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        title: const Text('Delete Course (DELETE)'),
        content: Text('Are you sure you want to delete "${course.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              // DELETE operation
              await _firestore.collection('courses').doc(course.id).delete();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('"${course.title}" deleted.'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }


  // --- 3. FIRESTORE CRUD OPERATIONS FOR USERS (Simulated via dialogs) ---

  void _showAddUserForm() {
    // ... (Add User Form dialog remains the same, implementation hooks remain as TO DOs for Firebase Auth/Database interaction)
    _showComingSoon('Add User Logic (Firebase Auth & Firestore CREATE)');
  }

  // --- UI Build Methods ---

  Widget _buildUserDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTab(int crossAxisCount) {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section
          Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.admin_panel_settings,
                      size: 30,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, Administrator! 🎯',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage Ali Academy efficiently',
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Statistics Grid
          Text(
            'Overview',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.2,
            children: [
              _buildStatCard(
                'Total Students',
                '1,234',
                Icons.people,
                colorScheme.primary,
              ),
              _buildStatCard(
                'Active Teachers',
                '45',
                Icons.school,
                colorScheme.secondary,
              ),
              _buildStatCard(
                'Courses',
                '28',
                Icons.library_books_rounded,
                colorScheme.tertiary,
              ),
              _buildStatCard(
                'Revenue',
                'Rs. 1.2M',
                Icons.attach_money,
                Colors.green,
              ),
            ],
          ),

          const SizedBox(height: 28),

          // Quick Actions
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildActionCard(
                'Add User',
                Icons.person_add,
                colorScheme.primary,
                _showAddUserForm,
              ),
              _buildActionCard(
                'Create Course',
                Icons.add_circle,
                Colors.green,
                _addNewCourse,
              ),
              _buildActionCard(
                'Analytics',
                Icons.analytics,
                Colors.orange,
                _showAnalytics,
              ),
              _buildActionCard(
                'Settings',
                Icons.settings,
                Colors.grey,
                _showSettings,
              ),
            ],
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildCoursesTab(int crossAxisCount) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Manage Courses',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              FilledButton.icon(
                onPressed: _addNewCourse,
                icon: const Icon(Icons.add),
                label: const Text('Add Course'),
              ),
            ],
          ),
        ),
        Expanded(
          // --- FIRESTORE STREAM BUILDER FOR COURSE LISTING (READ) ---
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('courses').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No courses found in database.'));
              }

              // Map Firestore documents to our Course model
              final courses = snapshot.data!.docs.map((doc) {
                return models.Course.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
              }).toList();


              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: courses.length,
                itemBuilder: (context, index) {
                  final course = courses[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            course.levelEmoji ?? '📖',
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                      title: Text(
                        course.title ?? 'Untitled Course',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        '${course.studentsEnrolled ?? 0} students • ${course.durationWeeks ?? 0} weeks',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _editCourse(course), // CRUD UPDATE
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _showDeleteConfirmation(course), // CRUD DELETE
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => detail.CourseDetailScreen(course: course),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildUsersTab() {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Manage Users',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              FilledButton.icon(
                onPressed: _showAddUserForm,
                icon: const Icon(Icons.person_add),
                label: const Text('Add User'),
              ),
            ],
          ),
        ),
        Expanded(
          // --- USER LISTING (READ - Using FutureBuilder/Load on refresh) ---
          child: RefreshIndicator(
            onRefresh: _loadUsers,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _users.length,
              itemBuilder: (context, index) {
                final user = _users[index];
                final isActive = user['status'] == 'Active';
                final roleColor = _getRoleColor(user['role']);

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: CircleAvatar(
                      backgroundColor: roleColor.withOpacity(0.2),
                      child: Text(
                        user['name'].split(' ').map((e) => e[0]).join(),
                        style: TextStyle(
                          color: roleColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(user['name']),
                    subtitle: Text('${user['email']} • ${user['role']}'),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? roleColor.withOpacity(0.1)
                            : colorScheme.outline.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user['status'],
                        style: TextStyle(
                          color: isActive
                              ? roleColor
                              : colorScheme.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    onTap: () => _showUserDetails(user), // User READ/Detail
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String title,
      String value,
      IconData icon,
      Color color,
      ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 24,
                color: color,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
      String title,
      IconData icon,
      Color color,
      VoidCallback onTap,
      ) {
    return SizedBox(
      width: 150,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: color,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Utility Methods ---

  void _showUserDetails(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        surfaceTintColor: Theme.of(context).colorScheme.surface,
        title: Text('User Details: ${user['name']}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildUserDetailRow('Email', user['email']),
              _buildUserDetailRow('Role', user['role']),
              _buildUserDetailRow('Status', user['status']),
              _buildUserDetailRow('Join Date', user['joinDate']),
              const Divider(height: 24),
              Text(
                'Actions',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                // In production: pass user['uid'] to a navigation route for editing
                onPressed: () => _showComingSoon('Edit User'),
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Edit Profile (CRUD UPDATE)'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                // In production: pass user['uid'] to a delete function
                onPressed: () => _showComingSoon('Delete User'),
                icon: const Icon(Icons.delete, size: 18),
                label: const Text('Delete User (CRUD DELETE)'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAnalytics() {
    _showComingSoon('Analytics Dashboard');
  }

  void _showSettings() {
    _showComingSoon('Settings Panel');
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature is coming soon!'),
        backgroundColor: Theme.of(context).colorScheme.secondary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _getRoleColor(String? role) {
    if (role == null) return Colors.grey;
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.red;
      case 'teacher':
        return Colors.blue;
      case 'student':
        return Colors.green;
      case 'parent':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth > 800;
        final crossAxisCount = isLargeScreen ? 4 : 2;
        final colorScheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Admin Panel'),
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Logout',
                onPressed: () => Navigator.pop(context), // Should navigate to /home or /login
              ),
            ],
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: [
              _buildDashboardTab(crossAxisCount),
              _buildCoursesTab(crossAxisCount), // Pass crossAxisCount for courses list
              _buildUsersTab(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) => setState(() => _selectedIndex = index),
            backgroundColor: colorScheme.surface,
            indicatorColor: colorScheme.primary.withOpacity(0.1),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.library_books_outlined),
                selectedIcon: Icon(Icons.library_books),
                label: 'Courses',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'Users',
              ),
            ],
          ),
          floatingActionButton: _selectedIndex == 1
              ? FloatingActionButton(
            onPressed: _addNewCourse,
            backgroundColor: colorScheme.primary,
            child: Icon(Icons.add, color: colorScheme.onPrimary),
          )
              : null,
        );
      },
    );
  }
}