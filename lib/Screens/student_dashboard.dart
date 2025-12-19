import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

// FIX: Use explicit imports with 'as' to match main.dart pattern and resolve conflicts
import '../models/course.dart' as models;
import '../providers/theme_provider.dart' as providers;
import 'course_detail.dart' as detail;
import 'course_card.dart'; // Provides CompactCourseCard

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard>
    with SingleTickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Animation controllers
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Student data
  String studentName = 'Student';
  String studentEmail = '';
  int enrolledCourses = 0;
  int completedCourses = 0;
  int inProgressCourses = 0;
  double overallProgress = 0.0;
  bool isLoading = true;
  int _currentNavIndex = 0;
  DateTime? _memberSince;

  // Courses data - FIX: Use explicit model reference
  List<models.Course> allCourses = [];
  List<models.Course> enrolledCoursesList = [];
  List<models.Course> recommendedCourses = [];
  List<models.Course> featuredCourses = [];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadStudentData();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _animationController.forward();
  }

  Future<void> _loadStudentData() async {
    try {
      if (mounted) setState(() => isLoading = true);

      final User? user = _auth.currentUser;

      if (user == null) {
        await _loadDemoData(isInitial: true);
        return;
      }

      await _loadUserData(user);
      await _loadCoursesData();

    } catch (e) {
      debugPrint('❌ Error loading student data: $e');
      if (mounted) _showErrorSnackbar('Running in Demo Mode');
      await _loadDemoData();
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _loadUserData(User user) async {
    try {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        final userData = userDoc.data()!;
        if (mounted) {
          setState(() {
            // Null safety applied
            studentName = userData['fullName'] ?? user.displayName ?? 'Student';
            studentEmail = user.email ?? '';
            _memberSince = (userData['createdAt'] as Timestamp?)?.toDate();
            final enrolled = userData['enrolledCourses'] as List<dynamic>? ?? [];
            enrolledCourses = enrolled.length;
          });
        }
      } else {
        await _createUserDocument(user);
      }
    } catch (e) {
      debugPrint('❌ Error loading user data: $e');
    }
  }

  Future<void> _createUserDocument(User user) async {
    try {
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'fullName': user.displayName ?? 'Student',
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'enrolledCourses': [],
        'status': 'active',
      });
    } catch (e) {
      debugPrint('❌ Error creating user document: $e');
    }
  }

  Future<void> _loadCoursesData() async {
    try {
      await _loadDemoData();
    } catch (e) {
      debugPrint('❌ Error loading courses: $e');
      await _loadDemoData();
    }
  }

  Future<void> _loadDemoData({bool isInitial = false}) async {
    if (!isInitial) await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    final user = _auth.currentUser;
    setState(() {
      studentName = user?.displayName ?? 'Demo Student';
      studentEmail = user?.email ?? 'student@aliacademy.com';
      allCourses = _getSampleCourses();

      // Using null-aware operators for safety
      featuredCourses = allCourses.where((course) => course.isFeatured ?? false).toList();
      recommendedCourses = allCourses
          .where((course) => (course.rating ?? 0.0) >= 4.5 || (course.isPopular ?? false))
          .take(3)
          .toList();

      enrolledCoursesList = allCourses.take(2).toList();
      enrolledCourses = enrolledCoursesList.length;

      if (enrolledCoursesList.isNotEmpty) {
        completedCourses = enrolledCoursesList.where((course) => (course.rating ?? 0.0) >= 4.8).length;
        inProgressCourses = enrolledCoursesList.length - completedCourses;
        overallProgress = (completedCourses / enrolledCoursesList.length) * 100;
      } else {
        completedCourses = 0;
        inProgressCourses = 0;
        overallProgress = 0.0;
      }

      _memberSince ??= DateTime.now().subtract(const Duration(days: 90));
    });
  }

  List<models.Course> _getSampleCourses() {
    return [
      models.Course(
        id: '1',
        title: 'Mathematics - Intermediate Level',
        description: 'Complete mathematics course covering algebra, geometry, and advanced problem solving.',
        level: 'FSC Part 1',
        durationWeeks: 16,
        studentsEnrolled: 250,
        rating: 4.8,
        targetCollege: 'All Colleges',
        instructorId: 'teacher_1',
        instructorName: 'Prof. Ahmad Khan',
        price: 15000.0,
        subjects: ['Algebra', 'Geometry', 'Calculus'],
        isFeatured: true,
        isPopular: true,
        thumbnailUrl: 'https://images.unsplash.com/photo-1635070041078-e363dbe005cb?w=400&h=200&fit=crop',
      ),
      models.Course(
        id: '2',
        title: 'English & Essay Writing',
        description: 'Master English comprehension, grammar, and essay writing skills.',
        level: 'FSC Part 1',
        durationWeeks: 12,
        studentsEnrolled: 180,
        rating: 4.7,
        targetCollege: 'All Colleges',
        instructorId: 'teacher_2',
        instructorName: 'Ms. Fatima Noor',
        price: 12000.0,
        subjects: ['Grammar', 'Essay Writing', 'Comprehension'],
        isFeatured: true,
        isPopular: true,
        thumbnailUrl: 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?w=400&h=200&fit=crop',
      ),
      models.Course(
        id: '3',
        title: 'Physics 101: Mechanics and Waves',
        description: 'A foundational course covering classical mechanics and wave phenomena.',
        level: 'FSC Part 1',
        durationWeeks: 10,
        studentsEnrolled: 300,
        rating: 4.9,
        targetCollege: 'All Colleges',
        instructorId: 'teacher_3',
        instructorName: 'Dr. Saima Iqbal',
        price: 18000.0,
        subjects: ['Mechanics', 'Waves', 'Thermodynamics'],
        isFeatured: false,
        isPopular: true,
        thumbnailUrl: 'https://images.unsplash.com/photo-1579762715118-a6211833e203?w=400&h=200&fit=crop',
      ),
    ];
  }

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

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout from your account?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      try {
        await _auth.signOut();
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
      } catch (e) {
        if (mounted) _showErrorSnackbar('Logout failed. Please try again.');
      }
    }
  }

  Future<void> _refreshData() async {
    await _loadStudentData();
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Courses'),
        content: TextField(
          decoration: InputDecoration(
            hintText: 'Search courses...',
            prefixIcon: const Icon(Icons.search_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onSubmitted: (value) {
            Navigator.pop(context);
            _showComingSoonSnackbar('Search feature');
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showComingSoonSnackbar('Search feature');
            },
            child: const Text('Search'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  void _showComingSoonSnackbar(String feature) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature is coming soon!'),
        backgroundColor: Theme.of(context).colorScheme.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isLoading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: FadeTransition(
          opacity: _fadeAnimation,
          child: const Text(
            'Student Dashboard',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          // FIX: Use explicit provider reference
          Consumer<providers.ThemeProvider>(
            builder: (context, themeProvider, _) {
              return IconButton(
                icon: Icon(
                  themeProvider.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: colorScheme.primary,
                ),
                onPressed: () => themeProvider.toggleTheme(),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.search_rounded, color: colorScheme.primary),
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: Icon(Icons.notifications_outlined, color: colorScheme.primary),
            onPressed: () => _showComingSoonSnackbar('Notifications'),
          ),
          IconButton(
            icon: Icon(Icons.logout_rounded, color: colorScheme.error),
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: _buildBodyForCurrentTab(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBodyForCurrentTab() {
    switch (_currentNavIndex) {
      case 0:
        return _buildHomeTab();
      case 1:
        return _buildCoursesTab();
      case 2:
        return _buildProfileTab();
      default:
        return _buildHomeTab();
    }
  }

  Widget _buildHomeTab() {
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return RefreshIndicator(
            onRefresh: _refreshData,
            color: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context).colorScheme.surface,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).padding.bottom + 80,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      _buildWelcomeSection(),
                      const SizedBox(height: 28),
                      _buildStatisticsGrid(),
                      const SizedBox(height: 28),
                      _buildFeaturedCourses(),
                      _buildRecommendedCourses(),
                      const SizedBox(height: 28),
                      _buildMyCoursesSection(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCoursesTab() {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Browse Courses',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${allCourses.length} courses available for you to explore',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: allCourses.isEmpty
                ? const Center(child: Text('No courses available'))
                : ListView.builder(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).padding.bottom + 20,
              ),
              itemCount: allCourses.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: CompactCourseCard(
                    course: allCourses[index],
                    onTap: () => _navigateToCourseDetail(allCourses[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTab() {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).padding.bottom + 80,
        ),
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildProfileHeader(),
            const SizedBox(height: 24),
            _buildProfileStats(),
            const SizedBox(height: 24),
            _buildProfileActions(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.symmetric(horizontal: 20),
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
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Text(
              studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, $studentName! 👋',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Continue your journey to academic excellence',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsGrid() {
    final List<Map<String, dynamic>> stats = [
      {
        'label': 'Enrolled',
        'value': enrolledCourses.toString(),
        'icon': Icons.bookmark_added_rounded,
        'color': Theme.of(context).colorScheme.primary,
      },
      {
        'label': 'Completed',
        'value': completedCourses.toString(),
        'icon': Icons.check_circle_rounded,
        'color': Theme.of(context).colorScheme.secondary,
      },
      {
        'label': 'In Progress',
        'value': inProgressCourses.toString(),
        'icon': Icons.trending_up_rounded,
        'color': Colors.orange,
      },
      {
        'label': 'Progress',
        'value': '${overallProgress.toStringAsFixed(0)}%',
        'icon': Icons.timeline_rounded,
        'color': Colors.purple,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Learning Statistics',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.85,
          ),
          itemCount: stats.length,
          itemBuilder: (context, index) {
            final stat = stats[index];
            return _buildStatCard(
              stat['label'] as String,
              stat['value'] as String,
              stat['icon'] as IconData,
              stat['color'] as Color,
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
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

  Widget _buildFeaturedCourses() {
    if (featuredCourses.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Featured Courses',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: ListView.builder(
            padding: const EdgeInsets.only(left: 20),
            scrollDirection: Axis.horizontal,
            itemCount: featuredCourses.length,
            itemBuilder: (context, index) {
              return Container(
                width: 280,
                margin: EdgeInsets.only(
                  right: index == featuredCourses.length - 1 ? 20 : 16,
                  bottom: 10,
                ),
                child: CompactCourseCard(
                  course: featuredCourses[index],
                  onTap: () => _navigateToCourseDetail(featuredCourses[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendedCourses() {
    if (recommendedCourses.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Recommended for You',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: ListView.builder(
            padding: const EdgeInsets.only(left: 20),
            scrollDirection: Axis.horizontal,
            itemCount: recommendedCourses.length,
            itemBuilder: (context, index) {
              return Container(
                width: 280,
                margin: EdgeInsets.only(
                  right: index == recommendedCourses.length - 1 ? 20 : 16,
                  bottom: 10,
                ),
                child: CompactCourseCard(
                  course: recommendedCourses[index],
                  onTap: () => _navigateToCourseDetail(recommendedCourses[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMyCoursesSection() {
    if (enrolledCoursesList.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(Icons.school_outlined,
                size: 64, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text(
              'No courses enrolled yet',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Browse our courses and start your learning journey',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => setState(() => _currentNavIndex = 1),
              // FIX 2: Removed manual TextStyle to prevent interpolation crash
              child: const Text(
                'Browse Courses',
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          // FIX 1: Ensure Row uses mainAxisAlignment.spaceBetween to manage spacing
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // FIX 1: Wrap Text in Expanded to prevent it taking infinite width (99k pixel overflow)
              Expanded(
                child: Text(
                  'My Enrolled Courses',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => setState(() => _currentNavIndex = 1),
                // FIX 2: Removed manual TextStyle to prevent interpolation crash
                child: const Text('View All'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: enrolledCoursesList.map((course) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: CompactCourseCard(
                  course: course,
                  onTap: () => _navigateToCourseDetail(course),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader() {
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 60,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Text(
              studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            studentName,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            studentEmail,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.school_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Student at Ali Academy',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileStats() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildProfileStatItem(
            'Member Since',
            _memberSince != null
                ? '${_memberSince!.day}/${_memberSince!.month}/${_memberSince!.year}'
                : '2024',
            Icons.calendar_month_rounded,
          ),
          const Divider(height: 32),
          _buildProfileStatItem(
            'Courses Enrolled',
            enrolledCourses.toString(),
            Icons.library_books_rounded,
          ),
          const Divider(height: 32),
          _buildProfileStatItem(
            'Courses Completed',
            completedCourses.toString(),
            Icons.verified_rounded,
          ),
          const Divider(height: 32),
          _buildProfileStatItem(
            'Overall Progress',
            '${overallProgress.toStringAsFixed(0)}%',
            Icons.timeline_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileStatItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileActions() {
    final List<Map<String, dynamic>> actions = [
      {
        'icon': Icons.edit_rounded,
        'title': 'Edit Profile',
        'onTap': () => _showComingSoonSnackbar('Edit Profile'),
      },
      {
        'icon': Icons.settings_rounded,
        'title': 'Settings',
        'onTap': () => _showComingSoonSnackbar('Settings'),
      },
      {
        'icon': Icons.help_rounded,
        'title': 'Help & Support',
        'onTap': () => _showHelpDialog(),
      },
      {
        'icon': Icons.logout_rounded,
        'title': 'Logout',
        'onTap': () => _handleLogout(),
        'color': Theme.of(context).colorScheme.error,
      },
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: actions.map<Widget>((action) {
        final Color? customColor = action['color'] as Color?;
        final defaultColor = Theme.of(context).colorScheme.onSurface;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: Icon(
              action['icon'] as IconData,
              color: customColor ?? Theme.of(context).colorScheme.primary,
            ),
            title: Text(
              action['title'] as String,
              style: TextStyle(
                color: customColor ?? defaultColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            onTap: action['onTap'] as VoidCallback,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: _currentNavIndex,
        onDestinationSelected: (index) => setState(() => _currentNavIndex = index),
        backgroundColor: Theme.of(context).colorScheme.surface,
        indicatorColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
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

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Help & Support'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Need assistance? We\'re here to help:',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              const _HelpItem(Icons.email_rounded, 'Email us at', 'support@aliacademy.com'),
              const SizedBox(height: 16),
              const _HelpItem(Icons.phone_rounded, 'Call us at', '+92 300 1234567'),
              const SizedBox(height: 16),
              const _HelpItem(Icons.location_on_rounded, 'Visit us at', 'Ali Academy, Peshawar'),
              const SizedBox(height: 16),
              const _HelpItem(Icons.schedule_rounded, 'Office Hours', 'Mon-Fri: 9 AM - 5 PM'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _HelpItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HelpItem(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}