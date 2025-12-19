import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();

  final _focusNodeName = FocusNode();
  final _focusNodeEmail = FocusNode();
  final _focusNodePhone = FocusNode();
  final _focusNodePassword = FocusNode();
  final _focusNodeConfirmPassword = FocusNode();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _selectedRole = 'student';
  String? _validationError;
  bool _termsAccepted = false;
  
  // Scoped error message for the banner
  String? _errorMessage;

  late TapGestureRecognizer _termsRecognizer;
  late TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    // Add focus listeners for better UX
    _focusNodeName.addListener(_onFocusChange);
    _focusNodeEmail.addListener(_onFocusChange);
    _focusNodePhone.addListener(_onFocusChange);
    _focusNodePassword.addListener(_onFocusChange);
    _focusNodeConfirmPassword.addListener(_onFocusChange);

    _termsRecognizer = TapGestureRecognizer()..onTap = () {
      debugPrint('Navigating to Terms of Service');
    };
    _privacyRecognizer = TapGestureRecognizer()..onTap = () {
      debugPrint('Navigating to Privacy Policy');
    };
  }

  void _onFocusChange() {
    if (!_focusNodeName.hasFocus || !_focusNodeEmail.hasFocus || !_focusNodePassword.hasFocus || !_focusNodeConfirmPassword.hasFocus) {
      if (_formKey.currentState != null && !_isLoading) {
        _formKey.currentState!.validate();
      }
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();

    _focusNodeName.dispose();
    _focusNodeEmail.dispose();
    _focusNodePhone.dispose();
    _focusNodePassword.dispose();
    _focusNodeConfirmPassword.dispose();

    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();

    super.dispose();
  }

  Future<void> _signup() async {
    // Hide keyboard
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() => _validationError = 'Please fix the errors in the form.');
      return;
    }

    if (!_termsAccepted) {
      setState(() => _validationError = 'Please accept the terms and conditions.');
      return;
    }

    setState(() {
      _isLoading = true;
      _validationError = null;
    });

    try {
      // 0. DIAGNOSTIC: Check actual internet connectivity
      debugPrint("Checking internet connectivity...");
      try {
        final response = await http.get(Uri.parse('https://www.google.com')).timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
           debugPrint("✅ Internet is accessible.");
        } else {
           debugPrint("⚠️ Internet check returned status: ${response.statusCode}");
        }
      } catch (e) {
        debugPrint("❌ Internet check FAILED: $e");
        throw Exception("Device has no internet access. Check your Wifi/Data.");
      }

      // 1. Create user with Firebase Auth (with timeout)
      debugPrint("Starting user creation...");
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      ).timeout(const Duration(seconds: 30));

      final user = userCredential.user!;
      debugPrint("User created: ${user.uid}");

      // 2. Save additional user data to Firestore (with timeout)
      debugPrint("Saving user data to Firestore...");
      await _saveUserDataToFirestore(user).timeout(const Duration(seconds: 30));
      debugPrint("User data saved.");

      // 3. Send email verification
      if (user.email != null) {
        // We don't await this or strictly require it to succeed for signup to "work"
        // But let's keep it robust.
        user.sendEmailVerification().catchError((e) => debugPrint("Email verification error: $e"));
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }

      // 4. Show success dialog
      await _showSuccessDialog(user);

    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _handleAuthError(e.code, e.message ?? 'Registration failed');
    } on FirebaseException catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showErrorDialog('Database Error',
          'Unable to save user data. Please try again.');
    } on TimeoutException {
      if (mounted) setState(() => _isLoading = false);
      _showErrorDialog('Request Timed Out',
          'The operation took too long. Please check your internet connection and try again.');
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      _showErrorDialog('Unexpected Error',
          'An unexpected error occurred: ${e.toString()}');
    }
  }

  Future<void> _saveUserDataToFirestore(User user) async {
    final userData = {
      'uid': user.uid,
      'email': user.email,
      'fullName': _fullNameController.text.trim(),
      'phone': _phoneController.text.trim().isNotEmpty
          ? _phoneController.text.trim()
          : null,
      'role': _selectedRole,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'emailVerified': user.emailVerified,
      'profileCompleted': true, // Assuming basic profile is complete on signup
      'status': 'active',
    };

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(userData, SetOptions(merge: true));
  }

  void _handleAuthError(String errorCode, String errorMessage) {
    String title = 'Registration Failed';
    String message;

    switch (errorCode) {
      case 'email-already-in-use':
        message = 'An account already exists with this email address. '
            'Would you like to sign in instead?';
        _showErrorDialogWithAction(title, message, 'Sign In', () {
          Navigator.pushReplacementNamed(context, '/login');
        });
        break;
      case 'weak-password':
        message = 'Password is too weak. Please use a stronger password (min 6 characters).';
        _showErrorDialog(title, message);
        break;
      case 'network-request-failed':
        message = 'Network connection failed. Please check your internet connection.';
        _showErrorDialog(title, message);
        break;
      default:
        message = 'Registration failed: $errorMessage';
        _showErrorDialog(title, message);
    }
  }

  Future<void> _showSuccessDialog(User user) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.celebration_rounded,
                color: Theme.of(context).colorScheme.secondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Welcome to Ali Academy!',
                style: TextStyle(fontSize: 18), // Ensure font size fits
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello ${_fullNameController.text.trim()}!',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Your account has been created successfully. A verification email has been sent to ${user.email}.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to login so user can sign in after checking email
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: const Text('Continue to Login'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline_rounded,
                color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 12),
            Expanded(child: Text(title)),
          ],
        ),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  void _showErrorDialogWithAction(
      String title,
      String message,
      String actionText,
      VoidCallback onAction,
      ) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline_rounded,
                color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 12),
            Expanded(child: Text(title)),
          ],
        ),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onAction();
            },
            child: Text(actionText),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  // Validation methods
  String? _validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Full name is required';
    }
    if (value.length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email address is required';
    }
    final emailRegex = RegExp(
        r'^[a-zA-Z0-9.!#$%&*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$'
    );
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value != null && value.isNotEmpty) {
      // Basic check for international format
      if (!value.startsWith('+') && value.trim().length > 0) {
        return 'If provided, phone must start with country code (+xx)';
      }
      if (value.replaceAll(RegExp(r'[^\d]'), '').length < 10) {
        return 'Phone number seems too short';
      }
    }
    return null; // Phone is optional
  }

  // --- UI Builders ---

  // Standard input decoration builder used across both login/signup
  InputDecoration _buildInputDecoration(
      BuildContext context,
      String label,
      IconData prefixIcon, {
        Widget? suffixIcon,
      }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      prefixIcon: Icon(prefixIcon,
          color: Theme.of(context).colorScheme.primary),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 2,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;
        final paddingHorizontal = isNarrow ? 24.0 : constraints.maxWidth * 0.15;

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.background,
          body: SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: paddingHorizontal, vertical: 8),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back Button
                    if (Navigator.of(context).canPop())
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                        padding: const EdgeInsets.all(8),
                        visualDensity: VisualDensity.compact,
                      ),

                    const SizedBox(height: 16),

                    // Header Section
                    _buildHeaderSection(context),
                    const SizedBox(height: 32),

                    // Registration Form
                    _buildRegistrationForm(context),
                    const SizedBox(height: 16),

                    // Terms and Conditions
                    _buildTermsCheckbox(context),
                    SizedBox(height: _validationError != null ? 8 : 16),

                    // Validation Error Display
                    if (_validationError != null) _buildErrorDisplay(context),
                    if (_validationError != null) const SizedBox(height: 16),

                    // Action Buttons
                    _buildActionButtons(context),
                    const SizedBox(height: 32),

                    // Footer
                    _buildFooter(context),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Logo
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primaryContainer,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.school_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(height: 24),

        // Title
        Text(
          'Join Ali Academy',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onBackground,
          ),
        ),
        const SizedBox(height: 8),

        // Subtitle
        Text(
          'Create your account and start your journey to academic excellence',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onBackground.withOpacity(0.7),
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildRegistrationForm(BuildContext context) {
    return Column(
      children: [
        // Full Name Field
        TextFormField(
          controller: _fullNameController,
          focusNode: _focusNodeName,
          decoration: _buildInputDecoration(context, 'Full Name', Icons.person_rounded),
          textInputAction: TextInputAction.next,
          validator: _validateName,
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
        const SizedBox(height: 16),

        // Email Field
        TextFormField(
          controller: _emailController,
          focusNode: _focusNodeEmail,
          decoration: _buildInputDecoration(context, 'Email Address', Icons.email_rounded),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: _validateEmail,
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
        const SizedBox(height: 16),

        // Phone Field (Optional)
        TextFormField(
          controller: _phoneController,
          focusNode: _focusNodePhone,
          decoration: _buildInputDecoration(context, 'Phone Number (Optional - e.g., +923xx)', Icons.phone_rounded),
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          validator: _validatePhone,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]'))],
        ),
        const SizedBox(height: 16),

        // Role Selection
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedRole,
              isExpanded: true,
              icon: Icon(Icons.arrow_drop_down_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 16,
              ),
              onChanged: (String? newValue) {
                setState(() => _selectedRole = newValue!);
              },
              items: const [
                DropdownMenuItem(
                  value: 'student',
                  child: Text('Student (Default)'),
                ),
                DropdownMenuItem(
                  value: 'teacher',
                  child: Text('Teacher / Faculty Member'),
                ),
                DropdownMenuItem(
                  value: 'parent',
                  child: Text('Parent / Guardian'),
                ),
                // Admin role usually restricted, kept for completeness
                DropdownMenuItem(
                  value: 'admin',
                  child: Text('Administrator'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Password Field
        TextFormField(
          controller: _passwordController,
          focusNode: _focusNodePassword,
          decoration: _buildInputDecoration(context, 'Password', Icons.lock_rounded,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          validator: _validatePassword,
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
        const SizedBox(height: 16),

        // Confirm Password Field
        TextFormField(
          controller: _confirmPasswordController,
          focusNode: _focusNodeConfirmPassword,
          decoration: _buildInputDecoration(context, 'Confirm Password', Icons.lock_outline_rounded,
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              onPressed: () =>
                  setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
            ),
          ),
          obscureText: _obscureConfirmPassword,
          textInputAction: TextInputAction.done,
          validator: _validateConfirmPassword,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          onFieldSubmitted: (_) => _signup(),
        ),
        const SizedBox(height: 16),

        // Password Requirements
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Password Requirements:',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              _buildRequirementItem('At least 6 characters long'),
              _buildRequirementItem('Should include letters and numbers'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRequirementItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsCheckbox(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.scale(
          scale: 0.9,
          child: Checkbox(
            value: _termsAccepted,
            onChanged: (value) => setState(() => _termsAccepted = value ?? false),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.5),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: RichText(
              text: TextSpan(
                text: 'I agree to the ',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
                children: [
                  TextSpan(
                    text: 'Terms of Service',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    recognizer: _termsRecognizer,
                  ),
                  TextSpan(
                    text: ' and ',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextSpan(
                    text: 'Privacy Policy',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    recognizer: _privacyRecognizer,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorDisplay(BuildContext context) {
    if (_validationError == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded,
              color: Theme.of(context).colorScheme.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _validationError!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        // Create Account Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _signup,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              elevation: 0,
              shadowColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _isLoading
                ? SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator.adaptive(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.onPrimary),
              ),
            )
                : const Text(
              'Create Account',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Already have account
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Already have an account?',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 4),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () => Navigator.pushReplacementNamed(context, '/login'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              child: Text(
                'Sign In',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Column(
      children: [
        // Academy Benefits
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_user_rounded,
                      color: Theme.of(context).colorScheme.secondary),
                  const SizedBox(width: 12),
                  Text(
                    'Why Join Ali Academy?',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildBenefitItem('Expert faculty for Cadet College preparation'),
              _buildBenefitItem('Comprehensive FSC curriculum'),
              _buildBenefitItem('Personalized learning paths'),
              _buildBenefitItem('Regular progress tracking and reports'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBenefitItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}