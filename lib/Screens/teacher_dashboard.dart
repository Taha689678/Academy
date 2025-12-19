import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// FIX: Use explicit imports with 'as' for type safety
import 'package:provider/provider.dart';
import '../models/course.dart' as models;
import '../providers/course_provider.dart';
import 'course_card.dart'; // Provides CompactCourseCard
import 'course_detail.dart' as detail;
import 'add_course_screen.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({Key? key}) : super(key: key);

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Teacher data
  String teacherName = 'Teacher';
  String teacherEmail = '';
  String teacherId = '';
  int totalClasses = 0;
  int totalStudents = 0;
  int pendingAssignments = 0;
  int upcomingClasses = 0;
  int unreadMessages = 0;
  double averageRating = 4.8;
  bool isLoading = true;
  bool _isRefreshing = false;
  int _selectedIndex = 0;

  // Teacher's courses - FIX: Use explicit model reference
  List<models.Course> teacherCourses = [];
  List<Map<String, dynamic>> recentActivity = [];
  List<Map<String, dynamic>> upcomingSchedule = [];

  @override
  void initState() {
    super.initState();
    _loadTeacherData();
  }

  /// Load teacher data from Firestore
  Future<void> _loadTeacherData() async {
    try {
      if (mounted) setState(() => isLoading = true);

      final User? user = _auth.currentUser;
      if (user == null) {
        _handleNotAuthenticated();
        return;
      }

      teacherId = user.uid;
      teacherEmail = user.email ?? '';

      await _loadTeacherProfile(user);
      await _loadTeacherCourses();
      await _loadRecentActivity();
      await _loadUpcomingSchedule();

    } catch (e) {
      debugPrint('❌ Error loading teacher data: $e');
      _showErrorSnackbar('Failed to load dashboard data');
      await _loadDemoData();
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  /// Load teacher profile from Firestore
  Future<void> _loadTeacherProfile(User user) async {
    try {
      final teacherDoc = await _firestore
          .collection('teachers')
          .doc(user.uid)
          .get();

      if (teacherDoc.exists) {
        final data = teacherDoc.data()!;
        if (mounted) {
          setState(() {
            teacherName = data['fullName'] ?? user.displayName ?? 'Teacher';
            totalClasses = (data['totalClasses'] ?? 0).toInt();
            totalStudents = (data['totalStudents'] ?? 0).toInt();
            pendingAssignments = (data['pendingAssignments'] ?? 0).toInt();
            averageRating = (data['averageRating'] ?? 4.8).toDouble();
          });
        }
      } else {
        await _createTeacherDocument(user);
      }
    } catch (e) {
      debugPrint('❌ Error loading teacher profile: $e');
    }
  }

  /// Create teacher document in Firestore
  Future<void> _createTeacherDocument(User user) async {
    try {
      await _firestore.collection('teachers').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'fullName': user.displayName ?? 'Teacher',
        'role': 'teacher',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'totalClasses': 0,
        'totalStudents': 0,
        'pendingAssignments': 0,
        'averageRating': 4.8,
        'status': 'active',
        'specialization': 'General',
        'bio': 'Experienced educator at Ali Academy',
      });
    } catch (e) {
      debugPrint('❌ Error creating teacher document: $e');
    }
  }

  /// Load teacher's courses
  Future<void> _loadTeacherCourses() async {
    try {
      final sampleCourses = _getSampleCourses();
      if (mounted) {
        setState(() {
          // Use null-aware checks on dynamic properties from the model
          teacherCourses = sampleCourses
              .where((course) => course.instructorName?.contains(teacherName.split(' ').first) ?? false)
              .toList();
          totalClasses = teacherCourses.length;
          // Calculate total students safely
          totalStudents = teacherCourses.fold(0, (sum, course) => sum + (course.studentsEnrolled ?? 0));
        });
      }
    } catch (e) {
      debugPrint('❌ Error loading teacher courses: $e');
    }
  }

  /// Load recent activity
  Future<void> _loadRecentActivity() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    setState(() {
      recentActivity = [
        {
          'title': 'Assignment Graded',
          'description': 'Mathematics Assignment - Class 9A',
          'time': '2 hours ago',
          'icon': Icons.assignment_turned_in_rounded,
          'color': Colors.green,
        },
        {
          'title': 'New Student Enrolled',
          'description': 'Ali Khan - Cadet Preparation',
          'time': 'Yesterday',
          'icon': Icons.person_add_rounded,
          'color': Colors.blue,
        },
        {
          'title': 'Class Scheduled',
          'description': 'Physics - FSC Part 1',
          'time': '2 days ago',
          'icon': Icons.schedule_rounded,
          'color': Colors.orange,
        },
        {
          'title': 'Parent Meeting',
          'description': 'Progress discussion scheduled',
          'time': '3 days ago',
          'icon': Icons.people_alt_rounded,
          'color': Colors.purple,
        },
      ];
    });
  }

  /// Load upcoming schedule
  Future<void> _loadUpcomingSchedule() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    setState(() {
      upcomingSchedule = [
        {
          'title': 'Physics Lecture',
          'time': 'Today, 10:00 AM',
          'class': 'FSC Part 1 - Section A',
          'type': 'live_class',
        },
        {
          'title': 'Office Hours',
          'time': 'Today, 2:00 PM',
          'class': 'Student Consultation',
          'type': 'office_hours',
        },
        {
          'title': 'Assignment Due',
          'time': 'Tomorrow, 11:59 PM',
          'class': 'Mathematics - Class 9A',
          'type': 'assignment',
        },
        {
          'title': 'Parent Meeting',
          'time': 'Friday, 4:00 PM',
          'class': 'Progress Review',
          'type': 'meeting',
        },
      ];
      upcomingClasses = upcomingSchedule
          .where((item) => item['type'] == 'live_class')
          .length;
    });
  }

  /// Load demo data as fallback
  Future<void> _loadDemoData() async {
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    setState(() {
      teacherName = 'Demo Teacher';
      teacherEmail = 'teacher@aliacademy.com';
      teacherCourses = _getSampleCourses().take(3).toList();
      totalClasses = 5;
      totalStudents = 45;
      pendingAssignments = 12;
      upcomingClasses = 3;
      unreadMessages = 5;
      averageRating = 4.8;
    });
  }

  /// Get sample courses
  List<models.Course> _getSampleCourses() {
    // Note: Course model uses doubles for price/rating, ensures consistency
    return [
      models.Course(
        id: '1',
        title: 'Physics - Advanced Level',
        description: 'Comprehensive physics course covering mechanics, thermodynamics, and modern physics.',
        level: 'FSC Part 2',
        durationWeeks: 14,
        studentsEnrolled: 200,
        rating: 4.6,
        targetCollege: 'All Colleges',
        instructorId: 'teacher_1',
        instructorName: 'Dr. Hassan Ali',
        price: 16000.0,
        subjects: ['Mechanics', 'Thermodynamics', 'Optics'],
        isFeatured: true,
      ),
      models.Course(
        id: '2',
        title: 'Mathematics - Intermediate Level',
        description: 'Complete mathematics course covering algebra, geometry, and advanced problem solving.',
        level: 'FSC Part 1',
        durationWeeks: 16,
        studentsEnrolled: 250,
        rating: 4.8,
        targetCollege: 'All Colleges',
        instructorId: 'teacher_2',
        instructorName: 'Prof. Ahmed Khan',
        price: 15000.0,
        subjects: ['Algebra', 'Geometry', 'Calculus'],
        isFeatured: true,
      ),
    ];
  }

  /// Handle not authenticated state
  void _handleNotAuthenticated() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pushReplacementNamed('/login');
    });
  }

  /// Show error message
  void _showErrorSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline_rounded,
                color: Theme.of(context).colorScheme.onError, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Refresh data
  Future<void> _refreshData() async {
    if (_isRefreshing || !mounted) return;
    setState(() => _isRefreshing = true);
    await _loadTeacherData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    if (isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator.adaptive(
                valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
              ),
              const SizedBox(height: 20),
              Text(
                'Loading Teacher Dashboard...',
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.background,
      appBar: AppBar(
        title: Text(
          'Teacher Dashboard',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh_rounded,
              color: _isRefreshing
                  ? colorScheme.primary.withOpacity(0.5)
                  : colorScheme.primary,
            ),
            tooltip: 'Refresh Data',
            onPressed: _isRefreshing ? null : _refreshData,
          ),
          // Messages/Notifications Icon
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications_outlined, color: colorScheme.primary),
                tooltip: 'Notifications',
                onPressed: () => _showComingSoonDialog('Notifications'),
              ),
              if (unreadMessages > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      unreadMessages.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          // Profile Menu Button
          PopupMenuButton<String>(
            icon: CircleAvatar(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              child: Text(
                teacherName.isNotEmpty ? teacherName[0].toUpperCase() : 'T',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            onSelected: (value) {
              if (value == 'logout') {
                _handleLogout();
              } else if (value == 'profile') {
                _showComingSoonDialog('Teacher Profile');
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    const Icon(Icons.person_rounded, size: 20),
                    const SizedBox(width: 8),
                    const Text('My Profile'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded, size: 20, color: Colors.red),
                    const SizedBox(width: 8),
                    const Text(
                      'Logout',
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBody() {
    // Use LayoutBuilder for responsiveness across different tabs
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth > 800;
        final padding = isLargeScreen ? 32.0 : 20.0;
        final crossAxisCount = isLargeScreen ? 4 : 2;

        switch (_selectedIndex) {
          case 0:
            return _buildHomeTab(padding, crossAxisCount);
          case 1:
            return _buildClassesTab(padding);
          case 2:
            return _buildScheduleTab(padding);
          case 3:
            return _buildAnalyticsTab(padding, crossAxisCount);
          default:
            return _buildHomeTab(padding, crossAxisCount);
        }
      },
    );
  }

  Widget _buildHomeTab(double padding, int crossAxisCount) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      color: Theme.of(context).colorScheme.primary,
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeSection(),
            const SizedBox(height: 24),
            _buildStatisticsGrid(crossAxisCount),
            const SizedBox(height: 24),
            _buildQuickActionsGrid(crossAxisCount),
            const SizedBox(height: 24),
            if (upcomingSchedule.isNotEmpty) ...[
              _buildUpcomingSchedule(),
              const SizedBox(height: 24),
            ],
            if (recentActivity.isNotEmpty) _buildRecentActivity(),
            SizedBox(height: 60), // Space for bottom bar visibility
          ],
        ),
      ),
    );
  }

  Widget _buildClassesTab(double padding) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Classes',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${teacherCourses.length} active courses • ${totalStudents} total students',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<models.Course>>(
            stream: Provider.of<CourseProvider>(context, listen: false)
                .getCoursesByTeacherStream(teacherId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final courses = snapshot.data ?? [];

              if (courses.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 64,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No classes assigned yet',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.all(padding),
                itemCount: courses.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: CompactCourseCard(
                      course: courses[index],
                      onTap: () => _navigateToCourseDetail(courses[index]),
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

  Widget _buildScheduleTab(double padding) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Teaching Schedule',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Upcoming classes and appointments',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: upcomingSchedule.isEmpty
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.schedule_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(height: 16),
                Text(
                  'No upcoming schedule',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
              : ListView.builder(
            padding: EdgeInsets.all(padding),
            itemCount: upcomingSchedule.length,
            itemBuilder: (context, index) {
              final item = upcomingSchedule[index];
              return _buildScheduleItem(item, index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab(double padding, int crossAxisCount) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Teaching Analytics',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          // Use GridView.count for large screen layout for better density
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: crossAxisCount > 2 ? 2 : 1, // Max 2 columns here
            childAspectRatio: isSmallScreen(context) ? 3.5 : 5.0,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildAnalyticsCard(
                'Student Performance',
                'View detailed performance analytics for your classes',
                Icons.trending_up_rounded,
                Colors.green,
                    () => _showComingSoonDialog('Student Analytics'),
              ),
              _buildAnalyticsCard(
                'Assignment Statistics',
                'Track assignment completion and grading trends',
                Icons.assignment_rounded,
                Colors.orange,
                    () => _showComingSoonDialog('Assignment Analytics'),
              ),
              _buildAnalyticsCard(
                'Attendance Reports',
                'View class attendance and participation data',
                Icons.people_alt_rounded,
                Colors.blue,
                    () => _showComingSoonDialog('Attendance Reports'),
              ),
              _buildAnalyticsCard(
                'Revenue Overview',
                'Track earnings and payment history',
                Icons.attach_money_rounded,
                Colors.purple,
                    () => _showComingSoonDialog('Revenue Analytics'),
              ),
            ],
          ),
          SizedBox(height: 60),
        ],
      ),
    );
  }

  bool isSmallScreen(BuildContext context) {
    return MediaQuery.of(context).size.width < 600;
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            child: Text(
              teacherName.isNotEmpty ? teacherName[0].toUpperCase() : 'T',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, $teacherName! 👨‍🏫',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Ready to inspire your students today?',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Colors.amber[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        averageRating.toStringAsFixed(1),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Teacher Rating',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsGrid(int crossAxisCount) {
    final stats = [
      {
        'label': 'My Classes',
        'value': totalClasses.toString(),
        'icon': Icons.school_rounded,
        'color': Theme.of(context).colorScheme.primary,
        'subtitle': 'Active courses',
      },
      {
        'label': 'Students',
        'value': totalStudents.toString(),
        'icon': Icons.people_alt_rounded,
        'color': Theme.of(context).colorScheme.secondary,
        'subtitle': 'Total enrolled',
      },
      {
        'label': 'Pending',
        'value': pendingAssignments.toString(),
        'icon': Icons.assignment_rounded,
        'color': Colors.orange,
        'subtitle': 'To be graded',
      },
      {
        'label': 'Upcoming',
        'value': upcomingClasses.toString(),
        'icon': Icons.schedule_rounded,
        'color': Colors.purple,
        'subtitle': 'Classes this week',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overview',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,

            childAspectRatio: 0.9, // Made cards even taller to prevent 5.1px overflow
          ),
          itemCount: stats.length,
          itemBuilder: (context, index) {
            final stat = stats[index];
            return _buildStatCard(
              stat['label'] as String,
              stat['value'] as String,
              stat['icon'] as IconData,
              stat['color'] as Color,
              stat['subtitle'] as String,
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, String subtitle) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsGrid(int crossAxisCount) {
    final actions = [
      {
        'icon': Icons.add_circle_rounded,
        'title': 'Create Class',
        'subtitle': 'New course material',
        'color': Theme.of(context).colorScheme.primary,
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddCourseScreen()),
        ),
      },
      {
        'icon': Icons.assignment_rounded,
        'title': 'Create Test',
        'subtitle': 'New assessment',
        'color': Theme.of(context).colorScheme.secondary,
        'onTap': () => _showComingSoonDialog('Test Creator'),
      },
      {
        'icon': Icons.people_rounded,
        'title': 'Students',
        'subtitle': 'Manage students',
        'color': Colors.orange,
        'onTap': () => _showComingSoonDialog('Student Management'),
      },
      {
        'icon': Icons.analytics_rounded,
        'title': 'Reports',
        'subtitle': 'View analytics',
        'color': Colors.purple,
        'onTap': () => setState(() => _selectedIndex = 3),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,

            childAspectRatio: 1.0, // Made cards taller (1.2 -> 1.0) to prevent vertical overflow
          ),
          itemCount: actions.length,
          itemBuilder: (context, index) {
            final action = actions[index];
            return _buildActionCard(
              action['icon'] as IconData,
              action['title'] as String,
              action['subtitle'] as String,
              action['color'] as Color,
              action['onTap'] as VoidCallback,
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionCard(IconData icon, String title, String subtitle, Color color, VoidCallback onTap) {
    return Material(
      borderRadius: BorderRadius.circular(16),
      color: Theme.of(context).colorScheme.surface,
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingSchedule() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upcoming Schedule',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          // Ensure map uses the correct index or a unique key if needed
          ...upcomingSchedule.take(2).map((item) => _buildScheduleItem(item, upcomingSchedule.indexOf(item))).toList(),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => setState(() => _selectedIndex = 2),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('View Full Schedule'),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleItem(Map<String, dynamic> item, int index) {
    final icon = _getScheduleIcon(item['type'] as String);
    final color = _getScheduleColor(item['type'] as String);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'] as String,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item['class'] as String,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            item['time'] as String,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Activity',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          ...recentActivity.map((activity) => _buildActivityItem(activity)).toList(),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (activity['color'] as Color).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              activity['icon'] as IconData,
              size: 20,
              color: activity['color'] as Color,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['title'] as String,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activity['description'] as String,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            activity['time'] as String,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsCard(String title, String description, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      borderRadius: BorderRadius.circular(16),
      color: Theme.of(context).colorScheme.surface,
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) => setState(() => _selectedIndex = index),
      backgroundColor: Theme.of(context).colorScheme.surface,
      indicatorColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school_rounded),
          label: 'Classes',
        ),
        NavigationDestination(
          icon: Icon(Icons.schedule_outlined),
          selectedIcon: Icon(Icons.schedule_rounded),
          label: 'Schedule',
        ),
        NavigationDestination(
          icon: Icon(Icons.analytics_outlined),
          selectedIcon: Icon(Icons.analytics_rounded),
          label: 'Analytics',
        ),
      ],
    );
  }

  void _navigateToCourseDetail(models.Course course) {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        // FIX: Use explicit detail reference
        builder: (context) => detail.CourseDetailScreen(course: course),
      ),
    );
  }

  IconData _getScheduleIcon(String type) {
    switch (type) {
      case 'live_class':
        return Icons.video_call_rounded;
      case 'office_hours':
        return Icons.person_rounded;
      case 'assignment':
        return Icons.assignment_rounded;
      case 'meeting':
        return Icons.people_alt_rounded;
      default:
        return Icons.event_rounded;
    }
  }

  Color _getScheduleColor(String type) {
    switch (type) {
      case 'live_class':
        return Colors.blue;
      case 'office_hours':
        return Colors.green;
      case 'assignment':
        return Colors.orange;
      case 'meeting':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  void _showComingSoonDialog(String feature) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.construction_rounded,
                color: Theme.of(context).colorScheme.secondary),
            const SizedBox(width: 12),
            Text(feature),
          ],
        ),
        content: Text(
          'The $feature feature is currently under development. '
              'It will be available in the next update!',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  /// Handle user logout
  Future<void> _handleLogout() async {
    try {
      await _auth.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    } catch (e) {
      debugPrint('❌ Error logging out: $e');
      _showErrorSnackbar('Failed to log out. Please try again.');
    }
  }
}