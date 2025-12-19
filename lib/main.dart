import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

// FIX: Use explicit imports with 'as' to avoid naming conflicts
import 'models/course.dart' as models;
import 'providers/theme_provider.dart' as providers;
import 'providers/user_provider.dart' as user_provider;
import 'providers/course_provider.dart' as course_provider_lib; // Distinct alias

// Screens
import 'Screens/home.dart';
import 'Screens/login.dart';
import 'Screens/signup.dart';
import 'Screens/splash.dart';
import 'Screens/admin_dashboard.dart';
import 'Screens/admin_panel.dart';
import 'Screens/student_dashboard.dart';
import 'Screens/teacher_dashboard.dart';
import 'Screens/course_detail.dart' as detail;
import 'Screens/course_card.dart'; // Provides CompactCourseCard

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Run heavy initialization in isolate-friendly way
  await _configureApp();

  // FIX: This structure is correct for global Provider injection
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => providers.ThemeProvider()),
        ChangeNotifierProvider(create: (_) => user_provider.UserProvider()),
        ChangeNotifierProvider(create: (_) => course_provider_lib.CourseProvider()),
      ],
      child: const AliAcademyApp(),
    ),
  );
}

Future<void> _configureApp() async {
  // Force portrait on mobile only
  if (defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  // Set transparent system UI for modern look
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
    overlays: [SystemUiOverlay.top],
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize Firebase with error handling - run async to avoid blocking
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint("✅ Firebase initialized successfully");

    // Enable Firestore logging in debug mode
    if (kDebugMode) {
      FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: true);
    }
  } catch (e) {
    debugPrint("❌ Firebase initialization failed: $e");
  }
}

class AliAcademyApp extends StatelessWidget {
  const AliAcademyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // FIX: Use Consumer to listen to ThemeProvider
    return Consumer<providers.ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Ali Academy',
          debugShowCheckedModeBanner: false,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          themeMode: themeProvider.themeMode,
          // FIX: Start with SplashScreen to ensure minimum load time
          home: const SplashScreen(),
          routes: _buildRoutes(),
          builder: (context, child) {
            return GestureDetector(
              onTap: () {
                // Global focus management to dismiss keyboard
                FocusScopeNode currentFocus = FocusScope.of(context);
                if (!currentFocus.hasPrimaryFocus &&
                    currentFocus.focusedChild != null) {
                  FocusManager.instance.primaryFocus?.unfocus();
                }
              },
              child: child,
            );
          },
        );
      },
    );
  }

  ThemeData _buildLightTheme() {
    const primaryColor = Color(0xFF0066CC); // Blue
    const secondaryColor = Color(0xFF00C853); // Green

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        primary: primaryColor,
        secondary: secondaryColor,
        tertiary: const Color(0xFFFF9800), // Orange/Accent
        surface: Colors.white,
        background: Colors.grey[50],
      ),
      scaffoldBackgroundColor: Colors.grey[50],
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.black87,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: Colors.black87),
      ),
      // FIX: Use CardTheme constructor
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        surfaceTintColor: Colors.white,
        color: Colors.white,
        margin: const EdgeInsets.all(8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.grey[100],
        selectedColor: primaryColor.withOpacity(0.1),
        labelStyle: const TextStyle(fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.grey[200],
        thickness: 1,
        space: 0,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: Colors.white,
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    const primaryColor = Color(0xFF4DABF7); // Light Blue for contrast
    const secondaryColor = Color(0xFF00C853); // Green

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.dark,
        primary: primaryColor,
        secondary: secondaryColor,
        tertiary: const Color(0xFFFF9800),
        surface: const Color(0xFF1E1E1E),
        background: Colors.black,
      ),
      scaffoldBackgroundColor: Colors.black,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      // FIX: Use CardTheme constructor
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: const Color(0xFF1E1E1E),
        margin: const EdgeInsets.all(8),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2D2D2D),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[700]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.black, // Dark text on bright button
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Map<String, WidgetBuilder> _buildRoutes() {
    return {
      '/auth_handler': (context) => const AuthStateHandler(), // FIX: Added AuthHandler as route destination
      '/home': (context) => const HomeScreen(),
      '/login': (context) => const LoginScreen(),
      '/signup': (context) => const SignupScreen(),
      // '/splash': Handled by home property
      '/admin_dashboard': (context) => const AdminDashboard(),
      '/admin_panel': (context) => const AdminPanel(),
      '/student_dashboard': (context) => const StudentDashboard(),
      '/teacher_dashboard': (context) => const TeacherDashboard(),
    };
  }
}

// FIX: AuthStateHandler now manages initial navigation after the splash screen
class AuthStateHandler extends StatefulWidget {
  const AuthStateHandler({super.key});

  @override
  State<AuthStateHandler> createState() => _AuthStateHandlerState();
}

class _AuthStateHandlerState extends State<AuthStateHandler> {
  User? _currentUser;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    try {
      // FIX: Use delay only if user is logged in to fetch role quickly
      // Otherwise, the listener will handle the immediate state change

      FirebaseAuth.instance.authStateChanges().listen((User? user) {
        if (mounted) {
          setState(() {
            _currentUser = user;
            _isLoading = false;
            _errorMessage = null;
          });
        }
      });
    } catch (e) {
      debugPrint("❌ Auth initialization error: $e");
      if (mounted) {
        setState(() {
          _errorMessage = "Unable to connect to authentication service";
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildLoadingScreen() {
    // FIX: Using SplashScreen widget here to ensure smooth transition
    return const SplashScreen();
  }

  Widget _buildErrorScreen() {
    // ... (Error screen implementation remains the same) ...
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 24),
              Text(
                _errorMessage ?? 'An error occurred',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _initializeAuth,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry Connection'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _getUserRole(String userId) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      return userDoc.data()?['role'] as String?;
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // FIX: We need a slight delay before showing AuthState content to let the Splash Screen run fully.
    // However, since we start at SplashScreen, the AuthStateHandler is only reached AFTER the delay.

    if (_isLoading) {
      // If we somehow get here still loading, use a simple loading indicator
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_errorMessage != null) {
      return _buildErrorScreen();
    }

    if (_currentUser != null) {
      return FutureBuilder<String?>(
        future: _getUserRole(_currentUser!.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingScreen(); // Show Splash/Loading during role check
          }

          final userRole = snapshot.data ?? 'student';

          // FIX: Ensure redirection happens only once on initial build of the destination screen
          // We return the destination widget directly.
          switch (userRole.toLowerCase()) {
            case 'admin':
              return const AdminDashboard();
            case 'teacher':
              return const TeacherDashboard();
            default:
              return const StudentDashboard();
          }
        },
      );
    } else {
      // User not logged in, show the Home landing page.
      return const HomeScreen();
    }
  }
}

// Helper class for course navigation (Remains the same)
class CourseNavigator {
  // FIX: Use explicit model reference
  static void toCourseDetail(BuildContext context, models.Course course, {bool isEnrolled = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        // FIX: Use explicit detail screen reference
        builder: (context) => detail.CourseDetailScreen(
          course: course,
          isEnrolled: isEnrolled,
        ),
      ),
    );
  }

  static Future<void> showCourseList(BuildContext context, List<models.Course> courses) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Available Courses',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CompactCourseCard(
                          course: course,
                          onTap: () {
                            Navigator.pop(context);
                            toCourseDetail(context, course);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}