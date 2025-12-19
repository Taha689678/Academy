import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

// Enum to manage the state of the login process (Email/Password or Phone/OTP)
enum AuthMethod { email, phone }

// Enum to track the phase of Phone Authentication
enum PhoneAuthPhase { input, otpSent, verifying }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controllers and Keys for Email/Password
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKeyEmail = GlobalKey<FormState>(); // Use specific key for email form

  // Controllers and Keys for Phone/OTP
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _formKeyPhone = GlobalKey<FormState>(); // Use specific key for phone form

  // State Management
  AuthMethod _currentMethod = AuthMethod.email;
  PhoneAuthPhase _phonePhase = PhoneAuthPhase.input;
  String _verificationId = '';
  int? _resendToken; // For OTP resend mechanism

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _hasValidationError = false; // Tracks general form validation failure

  // Focus Nodes
  final _focusNodeEmail = FocusNode();
  final _focusNodePassword = FocusNode();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _focusNodeEmail.dispose();
    _focusNodePassword.dispose();
    super.dispose();
  }

  // --- Auth Logic: Email/Password ---

  Future<void> _loginEmail() async {
    if (!_formKeyEmail.currentState!.validate()) {
      setState(() => _hasValidationError = true);
      return;
    }

    setState(() {
      _isLoading = true;
      _hasValidationError = false;
    });

    try {
      FocusScope.of(context).unfocus();

      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = userCredential.user;
      if (user != null && !user.emailVerified) {
        // Sign out user who hasn't verified email
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          setState(() => _isLoading = false);
          _showVerificationDialog(user);
        }
        return;
      }

      _showSuccessFeedback('Welcome back to Ali Academy!');
      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/auth_handler');
      }
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      _showErrorDialog('Connection Error',
          'Unable to connect to the server. Please check your internet connection.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --- Auth Logic: Phone/OTP (Restored) ---

  Future<void> _startPhoneAuth() async {
    if (!_formKeyPhone.currentState!.validate()) {
      setState(() => _hasValidationError = true);
      return;
    }

    // Check Firebase Billing status before proceeding (User must link billing)
    // NOTE: This check is conceptual; Firebase throws an internal error if billing is disabled.
    // We proceed and handle the error, which is the user's cue to enable billing.

    setState(() {
      _isLoading = true;
      _hasValidationError = false;
    });

    try {
      FocusScope.of(context).unfocus();
      final phoneNumber = _phoneController.text.trim();

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-sign in on Android
          await FirebaseAuth.instance.signInWithCredential(credential);
          _navigateToDashboard();
        },
        verificationFailed: (FirebaseAuthException e) {
          _handleAuthError(e);
          setState(() {
            _phonePhase = PhoneAuthPhase.input;
            _isLoading = false;
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          if (mounted) {
            setState(() {
              _verificationId = verificationId;
              _resendToken = resendToken;
              _phonePhase = PhoneAuthPhase.otpSent;
              _isLoading = false;
            });
            _showSuccessSnackbar('OTP sent to $phoneNumber!');
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // This fires when the auto-retrieval times out, but SMS may still arrive.
          if (mounted) {
            setState(() {
              _verificationId = verificationId;
              _isLoading = false;
            });
          }
        },
        forceResendingToken: _resendToken,
      );
    } on FirebaseAuthException catch (e) {
      // Catch specific errors like invalid format or quota exceeded
      _handleAuthError(e);
      setState(() => _isLoading = false);
    } catch (e) {
      _showErrorDialog('Error', 'Failed to send OTP. Check phone number format and Firebase billing.');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (!_formKeyPhone.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _phonePhase = PhoneAuthPhase.verifying;
    });

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: _otpController.text.trim(),
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      _navigateToDashboard();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-verification-code') {
        _showErrorDialog('Verification Failed', 'The code you entered is invalid. Please try again.');
      } else {
        _handleAuthError(e);
      }
      setState(() {
        _isLoading = false;
        _phonePhase = PhoneAuthPhase.otpSent; // Stay on OTP screen
      });
    } catch (e) {
      _showErrorDialog('Error', 'Could not verify OTP.');
      setState(() {
        _isLoading = false;
        _phonePhase = PhoneAuthPhase.otpSent;
      });
    }
  }

  void _navigateToDashboard() {
    if (mounted) {
      _showSuccessFeedback('Welcome back to Ali Academy!');
      // This routes to AuthStateHandler which determines the final dashboard
      Navigator.pushReplacementNamed(context, '/auth_handler');
    }
  }

  // --- UI and Helper Methods ---

  void _handleAuthError(FirebaseAuthException e) {
    String title = 'Login Failed';
    String message;

    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        message = 'Invalid credentials. Check your email or password.';
        break;
      case 'invalid-email':
        message = 'Please enter a valid email address.';
        break;
      case 'network-request-failed':
        message = 'Network connection failed. Please check your internet.';
        break;
      case 'invalid-phone-number':
        message = 'The phone number format is invalid. Use international format (+XX...).';
        break;
      case 'too-many-requests':
        message = 'Too many attempts. Try again later or reset your password.';
        break;
      case 'quota-exceeded':
        message = 'SMS Quota exceeded. Please try again later or check Firebase billing.';
        break;
      default:
        message = 'An unexpected error occurred: ${e.message}';
    }
    _showErrorDialog(title, message);
  }

  void _showSuccessFeedback(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline_rounded,
                color: Theme.of(context).colorScheme.error),
            const SizedBox(width: 12),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK',
                style: TextStyle(color: Theme.of(context).colorScheme.primary)),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  void _showVerificationDialog(User user) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Verify Your Email'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A verification link has been sent to your email address. '
                  'Please check your inbox (and spam folder) and click the link to verify your account.',
            ),
            const SizedBox(height: 12),
            Text(
              user.email ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                if (mounted) Navigator.pop(context);
                await user.sendEmailVerification();
                _showSuccessSnackbar('Verification email resent! Check your inbox.');

              } catch (e) {
                _showErrorDialog('Error', 'Failed to resend email. Please try again.');
              }
            },
            child: const Text('Resend Email'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Future<void> _showPasswordResetDialog() async {
    final email = _emailController.text.trim();
    String resetEmail = email;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Enter your email address to receive a password reset link:'),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: email,
                onChanged: (value) => resetEmail = value,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: const Icon(Icons.email_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                keyboardType: TextInputType.emailAddress,
                autofocus: email.isEmpty,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (resetEmail.isEmpty) return;

              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(
                  email: resetEmail.trim(),
                );
                if (mounted) Navigator.pop(context);
                _showSuccessSnackbar('Password reset email sent! Check your inbox.');
              } on FirebaseAuthException catch(e) {
                _handleAuthError(e);
              } catch (e) {
                _showErrorDialog('Reset Failed',
                    'Unable to send reset email. Please check the email address.');
              }
            },
            child: const Text('Send Link'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // --- Validators ---

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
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

  // RESTORED: Phone Validators
  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }
    // Basic international phone format validation (starting with + and min length)
    if (!value.startsWith('+')) {
      return 'Must start with country code (e.g., +923xx)';
    }
    if (value.length < 10) {
      return 'Phone number seems too short';
    }
    return null;
  }

  String? _validateOtp(String? value) {
    if (value == null || value.isEmpty) {
      return 'OTP is required';
    }
    if (value.length != 6) {
      return 'OTP must be 6 digits';
    }
    return null;
  }

  // --- UI Builders ---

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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // Back Button (only show if not root)
                  if (isNarrow && Navigator.of(context).canPop())
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      padding: const EdgeInsets.all(8),
                      visualDensity: VisualDensity.compact,
                    ),

                  // Add spacing back if no back button
                  if (!isNarrow || !Navigator.of(context).canPop())
                    const SizedBox(height: 40),

                  // Header Section
                  _buildHeaderSection(context),
                  const SizedBox(height: 40),

                  // Restored Method Switcher
                  _buildMethodSwitcher(context),
                  const SizedBox(height: 24),

                  // Login Form (switched based on method/phase)
                  Form(
                    key: _currentMethod == AuthMethod.email ? _formKeyEmail : _formKeyPhone,
                    child: _currentMethod == AuthMethod.email
                        ? _buildEmailLoginForm(context)
                        : _buildPhoneAuthForm(context),
                  ),

                  SizedBox(height: _hasValidationError ? 8 : 24),

                  // Validation Error Banner
                  if (_hasValidationError) _buildValidationErrorBanner(context),
                  if (_hasValidationError) const SizedBox(height: 16),

                  // Action Buttons
                  _buildActionButtons(context),
                  const SizedBox(height: 32),

                  // Divider
                  _buildDivider(context),
                  const SizedBox(height: 24),

                  // Footer
                  _buildFooter(context),
                  const SizedBox(height: 32), // Padding for bottom of scroll view
                ],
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
          'Welcome Back',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onBackground,
          ),
        ),
        const SizedBox(height: 8),

        // Subtitle
        Text(
          'Sign in to continue your learning journey at Ali Academy',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onBackground.withOpacity(0.7),
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // RESTORED: Method Switcher
  Widget _buildMethodSwitcher(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(child: _buildAuthMethodButton(
            context,
            AuthMethod.email,
            Icons.email_rounded,
            'Email/Password',
          )),
          Expanded(child: _buildAuthMethodButton(
            context,
            AuthMethod.phone,
            Icons.phone_android_rounded,
            'Phone/OTP',
          )),
        ],
      ),
    );
  }

  Widget _buildAuthMethodButton(
      BuildContext context,
      AuthMethod method,
      IconData icon,
      String label,
      ) {
    final isSelected = _currentMethod == method;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () {
        setState(() {
          _currentMethod = method;
          _hasValidationError = false;
          _phonePhase = PhoneAuthPhase.input; // Reset phone flow
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: isSelected ? Border.all(color: colorScheme.primary, width: 1.5) : null,
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailLoginForm(BuildContext context) {
    return Column(
      children: [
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
          textInputAction: TextInputAction.done,
          validator: _validatePassword,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          onFieldSubmitted: (_) => _loginEmail(),
        ),
        const SizedBox(height: 16),

        // Remember Me & Forgot Password
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Remember Me
            Row(
              children: [
                Transform.scale(
                  scale: 0.9,
                  child: Checkbox(
                    value: _rememberMe,
                    onChanged: (value) => setState(() => _rememberMe = value ?? false),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline.withOpacity(0.5),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'Remember me',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            // Forgot Password
            TextButton(
              onPressed: _showPasswordResetDialog,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              child: Text(
                'Forgot Password?',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // RESTORED: Phone Auth Form
  Widget _buildPhoneAuthForm(BuildContext context) {
    switch (_phonePhase) {
      case PhoneAuthPhase.input:
        return Column(
          children: [
            TextFormField(
              controller: _phoneController,
              decoration: _buildInputDecoration(context, 'Phone Number (e.g., +923001234567)', Icons.phone_android_rounded),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              validator: _validatePhone,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onFieldSubmitted: (_) => _startPhoneAuth(),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
              ],
            ),
            const SizedBox(height: 16),
            // Note: Phone auth does not use Remember Me/Forgot Password widgets.
          ],
        );

      case PhoneAuthPhase.otpSent:
      case PhoneAuthPhase.verifying:
        return Column(
          children: [
            Text(
              'Enter the 6-digit code sent to ${_phoneController.text.trim()}:',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _otpController,
              decoration: _buildInputDecoration(context, 'Verification Code', Icons.dialpad_rounded),
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [
                LengthLimitingTextInputFormatter(6),
                FilteringTextInputFormatter.digitsOnly,
              ],
              validator: _validateOtp,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              onFieldSubmitted: (_) => _verifyOtp(),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _isLoading ? null : () {
                // Allows user to restart the phone input process
                setState(() => _phonePhase = PhoneAuthPhase.input);
              },
              child: const Text('Change Phone Number'),
            ),
            TextButton(
              onPressed: _isLoading ? null : _startPhoneAuth, // Use original method for resend
              child: const Text('Resend Code'),
            ),
          ],
        );
    }
  }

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

  Widget _buildValidationErrorBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_rounded,
              color: Theme.of(context).colorScheme.onErrorContainer, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Please fix the errors above to continue',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    // Dynamic Button Text based on Auth Method and Phase
    final buttonText = _currentMethod == AuthMethod.email
        ? 'Sign In'
        : (_phonePhase == PhoneAuthPhase.input ? 'Send OTP' : 'Verify & Sign In');

    final action = _currentMethod == AuthMethod.email
        ? _loginEmail
        : (_phonePhase == PhoneAuthPhase.input ? _startPhoneAuth : _verifyOtp);

    return Column(
      children: [
        // Primary Action Button (Sign In / Send OTP / Verify)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : action,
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
                : Text(
              buttonText,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Secondary Action Button (Sign Up)
        // Only show if we are on the initial input screen for either method
        if (_currentMethod == AuthMethod.email || _phonePhase == PhoneAuthPhase.input)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _isLoading
                  ? null
                  : () => Navigator.pushReplacementNamed(context, '/signup'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
                side: BorderSide(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                ),
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Create New Account',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'or',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Column(
      children: [
        Text(
          'By continuing, you agree to our Terms of Service and Privacy Policy',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.7),
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),

        // Academy Info
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.school_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Ali Academy - Excellence in Cadet College & FSC Preparation',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}