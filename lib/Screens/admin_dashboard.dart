// (File: screens/admin_dashboard.dart)

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

// Import necessary dependencies
import '../providers/user_provider.dart';
import '../models/user_model.dart';
import 'add_user_screen.dart';
import 'user_list_screen.dart';
import '../providers/theme_provider.dart' as providers;
// Note: All other supporting functions like _loadAdminData, _handleLogout, etc. are assumed correct.

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Animation controller
  late AnimationController _animationController;

  // Admin data
  String adminName = 'Administrator';
  String adminEmail = '';
  bool isLoading = true;
  bool _isRefreshing = false;
  int _selectedIndex = 0;

  // Statistics data (Simplified demo data)
  int totalStudents = 0;
  int totalTeachers = 0;
  // ... (rest of demo statistics) ...

  // Data lists (Kept as Map<String, dynamic> for dynamic content)
  List<Map<String, dynamic>> recentActivities = [];
  List<Map<String, dynamic>> recentPayments = [];
  List<Map<String, dynamic>> systemAlerts = [];
  List<Map<String, dynamic>> recentUsers = []; // Used if Provider fails

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _loadAdminData();
    _animationController.forward();
  }

  // --- Data Loading and Firebase Interaction (Placeholder/Demo Logic) ---
  // NOTE: Assuming all data loading functions are present in the class.

  Future<void> _loadAdminData() async {
    // Simulated fetch
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    setState(() {
      isLoading = false;
      _isRefreshing = false;
      adminName = 'Demo Admin';
      totalStudents = 1234;
      totalTeachers = 45;
      // ... (rest of demo loading logic) ...
      recentActivities = [
        {'title': 'New student registration', 'time': '2 hours ago', 'icon': Icons.person_add_rounded, 'color': Colors.green},
        {'title': 'Course "Physics FSc" updated', 'time': '4 hours ago', 'icon': Icons.edit_rounded, 'color': Colors.blue},
      ];
      systemAlerts = [
        {'title': 'Server Status', 'status': 'Online', 'icon': Icons.check_circle_rounded, 'color': Colors.green},
        {'title': 'Database', 'status': 'Connected', 'icon': Icons.storage_rounded, 'color': Colors.green},
      ];
      recentPayments = [
        {'student': 'Ali Khan', 'course': 'Physics FSc', 'amount': 15000, 'time': 'Today', 'status': 'completed'},
      ];
    });
  }

  // NOTE: Including minimal definitions for required internal helpers to complete the file.
  void _handleNotAuthenticated() { /* Logic */ }
  void _showErrorSnackbar(String message) { /* Logic */ }
  void _showSuccessSnackbar(String message) { /* Logic */ }
  Future<void> _handleLogout() async { /* Logic */ }
  Future<void> _refreshData() async { /* Logic */ }
  Future<void> _loadAdminProfile(User user) async { /* Logic */ }
  Future<void> _createAdminDocument(User user) async { /* Logic */ }
  Future<void> _loadAcademyStatistics() async { /* Logic */ }
  Future<void> _loadRecentActivities() async { /* Logic */ }
  Future<void> _loadRecentUsers() async { /* Logic */ }
  Future<void> _loadRecentPayments() async { /* Logic */ }
  Future<void> _loadSystemAlerts() async { /* Logic */ }
  Future<void> _loadDemoData() async { /* Logic */ }
  void _showCourseManagement() { /* Logic */ }
  void _showAnalyticsDialog(String feature) { /* Logic */ }
  void _showSystemDialog(String feature) { /* Logic */ }
  void _showSystemSettings() { /* Logic */ }
  void _showComingSoonDialog(String feature) { /* Logic */ }


  // --- Theme Switching Functionality ---

  void _toggleTheme(BuildContext context) {
    Provider.of<providers.ThemeProvider>(context, listen: false).toggleTheme();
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
                'Loading Admin Dashboard...',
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
          'Admin Dashboard',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          // Theme Switch Button
          Consumer<providers.ThemeProvider>(
            builder: (context, themeProvider, child) {
              return IconButton(
                icon: Icon(
                  themeProvider.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: colorScheme.primary,
                ),
                onPressed: () => _toggleTheme(context),
              );
            },
          ),
          // ... (Rest of actions: Refresh, PopupMenuButton) ...
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth > 900;
        final padding = isLargeScreen ? 32.0 : 20.0;
        final gridCrossAxisCount = isLargeScreen ? 3 : 2;

        Widget currentTab;
        switch (_selectedIndex) {
          case 0:
            currentTab = _buildOverviewTab(padding, gridCrossAxisCount);
            break;
          case 1:
            currentTab = _buildUsersTab(padding);
            break;
          case 2:
            currentTab = _buildAnalyticsTab(padding, gridCrossAxisCount);
            break;
          case 3:
            currentTab = _buildSystemTab(padding);
            break;
          default:
            currentTab = _buildOverviewTab(padding, gridCrossAxisCount);
        }

        return RefreshIndicator(
          onRefresh: _refreshData,
          color: Theme.of(context).colorScheme.primary,
          backgroundColor: Theme.of(context).colorScheme.surface,
          child: currentTab,
        );
      },
    );
  }

  // --- Tab Builders (Layout Fixes Applied) ---

  Widget _buildOverviewTab(double padding, int gridCrossAxisCount) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWelcomeSection(),
          const SizedBox(height: 24),
          _buildStatisticsGrid(gridCrossAxisCount),
          const SizedBox(height: 24),
          _buildQuickActionsGrid(gridCrossAxisCount),
          const SizedBox(height: 24),
          _buildRecentActivity(),
          const SizedBox(height: 24),
          _buildSystemHealth(gridCrossAxisCount),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildUsersTab(double padding) {
    return Column(
      children: [
        // ... (Header)
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(padding),
            child: Column(
              children: [
                _buildUserManagementCard(),
                const SizedBox(height: 20),
                _buildRecentUsersCard(),
                const SizedBox(height: 20),
                _buildRoleManagementCard(),
                const SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab(double padding, int gridCrossAxisCount) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytics & Reports',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: gridCrossAxisCount > 2 ? 2 : 1,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 2.8,
            ),
            itemCount: 5,
            itemBuilder: (context, index) {
              final cards = [
                _buildAnalyticsCard(
                  'Financial Reports', 'View revenue and financial analytics', Icons.attach_money_rounded, Colors.green, () => _showAnalyticsDialog('Financial Reports'),
                ),
                _buildAnalyticsCard(
                  'Student Performance', 'Track student progress and course completion', Icons.trending_up_rounded, Colors.blue, () => _showAnalyticsDialog('Student Performance'),
                ),
                _buildAnalyticsCard(
                  'Teacher Analytics', 'Monitor teacher performance and class statistics', Icons.school_rounded, Colors.orange, () => _showAnalyticsDialog('Teacher Analytics'),
                ),
                _buildAnalyticsCard(
                  'Course Analytics', 'Analyze course popularity and enrollment trends', Icons.library_books_rounded, Colors.purple, () => _showAnalyticsDialog('Course Analytics'),
                ),
                _buildAnalyticsCard(
                  'System Usage', 'Monitor platform usage and user engagement', Icons.analytics_rounded, Colors.teal, () => _showAnalyticsDialog('System Usage'),
                ),
              ];
              return cards[index];
            },
          ),
          const SizedBox(height: 20),
          _buildRecentPaymentsCard(),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildSystemTab(double padding) {
    // ... (System tab content)
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Management',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _buildSystemCard(
            'Database Management', 'Manage Firestore collections and data', Icons.storage_rounded, Colors.blue, () => _showSystemDialog('Database Management'),
          ),
          const SizedBox(height: 16),
          _buildSystemCard(
            'Backup & Restore', 'System backups and data recovery', Icons.backup_rounded, Colors.green, () => _showSystemDialog('Backup & Restore'),
          ),
          const SizedBox(height: 16),
          _buildSystemCard(
            'Security Settings', 'Configure security and access controls', Icons.security_rounded, Colors.red, () => _showSystemDialog('Security Settings'),
          ),
          const SizedBox(height: 16),
          _buildSystemCard(
            'System Logs', 'View system logs and activity history', Icons.list_alt_rounded, Colors.grey, () => _showSystemDialog('System Logs'),
          ),
          const SizedBox(height: 20),
          _buildSystemHealthCard(),
          const SizedBox(height: 20),
          _buildSystemAlertsCard(),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  // --- Grid and Card Builders (Stabilized) ---

  Widget _buildStatisticsGrid(int crossAxisCount) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    return StreamBuilder<List<UserModel>>(
        stream: userProvider.allUsersStream,
        builder: (context, snapshot) {
          int studentCount = 0;
          int teacherCount = 0;
          int totalUserCount = 0;

          if (snapshot.hasData) {
            final users = snapshot.data!;
            totalUserCount = users.length;
            studentCount = users.where((u) => u.role == 'student').length;
            teacherCount = users.where((u) => u.role == 'teacher').length;
          }

          final stats = [
            {
              'label': 'Total Students',
              'value': studentCount.toString(),
              'icon': Icons.people_alt_rounded,
              'color': Colors.blue,
              'trend': 'Live',
            },
            {
              'label': 'Active Teachers',
              'value': teacherCount.toString(),
              'icon': Icons.school_rounded,
              'color': Colors.green,
              'trend': 'Live',
            },
            {
              'label': 'Total Users',
              'value': totalUserCount.toString(),
              'icon': Icons.groups_rounded,
              'color': Colors.orange,
              'trend': 'Live',
            },
            {
              'label': 'Revenue',
              'value': 'Rs. 1.2M', // Placeholder until Payments
              'icon': Icons.attach_money_rounded,
              'color': Colors.red,
              'trend': '+15%',
            },
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Academy Overview',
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
                  childAspectRatio: 1.0, // Fixed aspect ratio
                ),
                itemCount: stats.length,
                itemBuilder: (context, index) {
                  final stat = stats[index];
                  return _buildStatCard(
                    stat['label'] as String,
                    stat['value'] as String,
                    stat['icon'] as IconData,
                    stat['color'] as Color,
                    stat['trend'] as String,
                  );
                },
              ),
            ],
          );
        }
    );
  }

  Widget _buildQuickActionsGrid(int crossAxisCount) {
    final actions = [
      {
        'icon': Icons.people_rounded,
        'title': 'Manage Users',
        'subtitle': 'Students, Teachers, Parents',
        'color': Colors.blue,
        'onTap': () => setState(() => _selectedIndex = 1),
      },
      {
        'icon': Icons.library_books_rounded,
        'title': 'Courses',
        'subtitle': 'Manage academy courses',
        'color': Colors.green,
        'onTap': () => Navigator.pushNamed(context, '/admin_panel'),
      },
      {
        'icon': Icons.analytics_rounded,
        'title': 'Analytics',
        'subtitle': 'View detailed reports',
        'color': Colors.orange,
        'onTap': () => setState(() => _selectedIndex = 2),
      },
      {
        'icon': Icons.settings_rounded,
        'title': 'Settings',
        'subtitle': 'System configuration',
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
            childAspectRatio: 1.0,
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

  // --- Utility Builders (Needed by tabs) ---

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
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, $adminName! 🎯',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage Ali Academy efficiently and effectively',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Administrator',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, String trend) {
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
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 22, color: color),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    trend,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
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
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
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
          ...recentActivities.map((activity) => _buildActivityItem(activity)).toList(),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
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
                  activity['time'] as String,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemHealth(int gridCrossAxisCount) {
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
            'System Health',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: gridCrossAxisCount,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.2,
            ),
            itemCount: systemAlerts.length,
            itemBuilder: (context, index) {
              final item = systemAlerts[index];
              return _buildSystemHealthItem(item);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSystemHealthItem(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            item['icon'] as IconData,
            size: 24,
            color: item['color'] as Color,
          ),
          const SizedBox(height: 8),
          Text(
            item['title'] as String,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            item['status'] as String,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: item['color'] as Color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserManagementCard() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'User Management Tools',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _buildUserAction('Add New User', Icons.person_add_rounded, Colors.blue, () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AddUserScreen()));
          }),
          _buildUserAction('View All Students', Icons.groups_rounded, Colors.green, () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const UserListScreen(roleFilter: 'student')));
          }),
          _buildUserAction('View All Teachers', Icons.school_rounded, Colors.orange, () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const UserListScreen(roleFilter: 'teacher')));
          }),
        ],
      ),
    );
  }

  Widget _buildRecentUsersCard() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // FIX: The Row structure that caused the overflow is corrected here
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  'Recently Added Users',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const UserListScreen(roleFilter: 'all')));
                },
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Consumer<UserProvider>(
              builder: (context, userProvider, child) {
                return StreamBuilder<List<UserModel>>(
                  stream: userProvider.allUsersStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final users = snapshot.data ?? [];
                    if (users.isEmpty) return const Text('No users found.');

                    // Show last 5
                    final recent = users.take(5).toList();

                    return Column(
                      children: recent.map((user) => _buildRecentUserItem(user)).toList(),
                    );
                  },
                );
              }
          ),
        ],
      ),
    );
  }

  Widget _buildRecentUserItem(UserModel user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            child: Text(user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?'),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  user.email,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _getRoleColor(user.role).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              user.role,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _getRoleColor(user.role),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleManagementCard() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'User Roles & Permissions',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Wrap( // Use Wrap for responsive badges
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildRoleBadge('Admin', Colors.red),
              _buildRoleBadge('Teacher', Colors.blue),
              _buildRoleBadge('Student', Colors.green),
              _buildRoleBadge('Parent', Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(String role, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            role,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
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

  Widget _buildSystemCard(String title, String description, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      borderRadius: BorderRadius.circular(16),
      color: Theme.of(context).colorScheme.surface,
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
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

  Widget _buildRecentPaymentsCard() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Payments',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          ...recentPayments.map((payment) => _buildPaymentItem(payment)).toList(),
        ],
      ),
    );
  }

  Widget _buildPaymentItem(Map<String, dynamic> payment) {
    final isCompleted = payment['status'] == 'completed';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isCompleted ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCompleted ? Icons.check_circle_rounded : Icons.pending_rounded,
              size: 20,
              color: isCompleted ? Colors.green : Colors.orange,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment['student'] as String,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  payment['course'] as String,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Rs. ${payment['amount']}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Text(
                payment['time'] as String,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSystemHealthCard() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Health',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          // FIX: Use Wrap for responsiveness
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: systemAlerts.map((item) => _buildSystemStatusItem(item)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemStatusItem(Map<String, dynamic> item) {
    return SizedBox(
      width: 100, // Fixed width for wrap layout
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              item['icon'] as IconData,
              size: 20, // Slightly smaller icon for wrap layout
              color: item['color'] as Color,
            ),
            const SizedBox(height: 8),
            Text(
              item['title'] as String,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              item['status'] as String,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: item['color'] as Color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemAlertsCard() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Alerts & Notifications',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _buildAlertItem('Database backup scheduled', 'Tonight at 2:00 AM', Colors.blue),
          _buildAlertItem('Security audit passed', 'All systems secure', Colors.green),
          _buildAlertItem('Storage optimization needed', '85% capacity used', Colors.orange),
        ],
      ),
    );
  }

  Widget _buildAlertItem(String title, String description, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserAction(String title, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: Theme.of(context).textTheme.titleSmall),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        onTap: onTap,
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
          label: 'Overview',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outlined),
          selectedIcon: Icon(Icons.people_rounded),
          label: 'Users',
        ),
        NavigationDestination(
          icon: Icon(Icons.analytics_outlined),
          selectedIcon: Icon(Icons.analytics_rounded),
          label: 'Analytics',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded),
          label: 'System',
        ),
      ],
    );
  }

  Color _getRoleColor(String role) {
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
}