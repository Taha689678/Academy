import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Added for SystemNavigator
import 'package:firebase_auth/firebase_auth.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  // Color variables (will be initialized in build)
  late Color _primaryColor;
  late Color _onPrimaryColor;
  late Color _secondaryColor;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    // Navigation check moved to didChangeDependencies/build to ensure theme is loaded
    // This is safer as initState runs before context is fully available.
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize navigation check here, after theme is available
    _checkAuthAndNavigate();
  }

  /// Initialize professional animations
  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 0.8, curve: Curves.elasticOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
      ),
    );

    _animationController.forward();
  }

  /// Check authentication state and navigate accordingly
  Future<void> _checkAuthAndNavigate() async {
    try {
      // Add a minimum splash time for better UX
      await Future.wait([
        _performInitialChecks(),
        Future.delayed(const Duration(seconds: 2)), // Minimum splash time
      ]);

      if (!mounted) return;

      // Navigate to home, which delegates the final role check to main.dart's AuthStateHandler
      // This is the correct flow for an app using AuthStateHandler
      Navigator.of(context).pushReplacementNamed('/home');

    } catch (e) {
      debugPrint('❌ Splash screen navigation error: $e');
      if (mounted) {
        _showErrorAndRetry(e.toString());
      }
    }
  }

  /// Perform initial app checks
  Future<void> _performInitialChecks() async {
    try {
      // Wait for the Firebase Auth state to settle
      await FirebaseAuth.instance.authStateChanges().first;

      // Simulate other necessary checks (e.g., configurations loaded)
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (e) {
      debugPrint('⚠️ Initial check warning: $e');
      // Continue even if checks fail
    }
  }

  /// Show error screen and retry option
  void _showErrorAndRetry(String error) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.red),
            SizedBox(width: 12),
            Text('Connection Error'),
          ],
        ),
        content: Text(
          'Unable to connect to the server. Please check your internet connection.\n\nError: $error',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            // FIX: Use SystemNavigator.pop() to safely exit the app
            onPressed: () => SystemNavigator.pop(),
            child: const Text('Exit'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _checkAuthAndNavigate();
            },
            child: const Text('Retry'),
          ),
        ],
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
    // Initialize color variables from the theme
    final colorScheme = Theme.of(context).colorScheme;
    _primaryColor = colorScheme.primary;
    _onPrimaryColor = colorScheme.onPrimary;
    _secondaryColor = colorScheme.secondary;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _primaryColor.withOpacity(0.9),
              _primaryColor,
              _primaryColor.withOpacity(0.8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SlideTransition(
              position: _slideAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Animated Logo
                        _buildAnimatedLogo(),
                        const SizedBox(height: 40),

                        // App Title
                        _buildAppTitle(),
                        const SizedBox(height: 16),

                        // Tagline
                        _buildTagline(),
                        const SizedBox(height: 40),

                        // Loading Progress
                        _buildLoadingProgress(),

                        // Spacer for bottom content
                        const Expanded(child: SizedBox()),

                        // Bottom Info
                        _buildBottomInfo(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Animated Logo with professional design
  Widget _buildAnimatedLogo() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _onPrimaryColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: _secondaryColor,
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(
        Icons.school_outlined,
        size: 64,
        color: _primaryColor,
      ),
    );
  }

  /// App Title with professional typography
  Widget _buildAppTitle() {
    return Column(
      children: [
        Text(
          'Ali Academy',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w800,
            color: _onPrimaryColor,
            letterSpacing: 1.2,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 4,
          width: 100,
          decoration: BoxDecoration(
            color: _secondaryColor,
            borderRadius: BorderRadius.circular(2),
            gradient: LinearGradient(
              colors: [
                _secondaryColor,
                _secondaryColor.withOpacity(0.7),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Professional tagline
  Widget _buildTagline() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Text(
        'Excellence in Cadet College & FSC Preparation',
        style: TextStyle(
          fontSize: 16,
          color: _onPrimaryColor.withOpacity(0.9),
          fontWeight: FontWeight.w500,
          height: 1.5,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  /// Enhanced loading progress with animation
  Widget _buildLoadingProgress() {
    return Column(
      children: [
        SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator.adaptive(
            strokeWidth: 3,
            valueColor: AlwaysStoppedAnimation<Color>(_onPrimaryColor),
            backgroundColor: _onPrimaryColor.withOpacity(0.2),
          ),
        ),
        const SizedBox(height: 20),
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return LinearProgressIndicator(
              value: _animationController.value,
              backgroundColor: _onPrimaryColor.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(_secondaryColor),
              minHeight: 4,
              borderRadius: BorderRadius.circular(2),
            );
          },
        ),
        const SizedBox(height: 16),
        Text(
          'Preparing your learning environment...',
          style: TextStyle(
            fontSize: 14,
            color: _onPrimaryColor.withOpacity(0.8),
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  /// Bottom information section
  Widget _buildBottomInfo() {
    return Column(
      children: [
        // Features
        _buildFeatureHighlights(),
        const SizedBox(height: 32),

        // Copyright
        Text(
          '© ${DateTime.now().year} Ali Academy. All rights reserved.',
          style: TextStyle(
            fontSize: 12,
            color: _onPrimaryColor.withOpacity(0.6),
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 8),

        // Version info
        Text(
          'v1.0.0 • Production',
          style: TextStyle(
            fontSize: 11,
            color: _onPrimaryColor.withOpacity(0.5),
          ),
        ),
      ],
    );
  }

  /// Feature highlights with icons
  Widget _buildFeatureHighlights() {
    final features = [
      {'icon': Icons.verified_user_rounded, 'text': 'Expert Faculty'},
      {'icon': Icons.auto_awesome_rounded, 'text': 'Quality Education'},
      {'icon': Icons.trending_up_rounded, 'text': 'Proven Results'},
      {'icon': Icons.access_time_rounded, 'text': 'Flexible Schedule'},
    ];

    return Wrap(
      spacing: 20,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: features.map((feature) {
        return _buildFeatureChip(
          icon: feature['icon'] as IconData,
          text: feature['text'] as String,
        );
      }).toList(),
    );
  }

  /// Individual feature chip
  Widget _buildFeatureChip({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _onPrimaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _onPrimaryColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: _secondaryColor,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: _onPrimaryColor.withOpacity(0.9),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}