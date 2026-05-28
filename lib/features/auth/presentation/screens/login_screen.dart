import 'dart:io';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../shared/widgets/custom_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/supabase_service.dart';
import '../../../../core/models/user_profile.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────
  bool _isValidEmail(String email) {
    // Simple, permissive check — just needs @ and a dot after it
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
  }

  String _friendlyError(dynamic e) {
    // Real network errors
    if (e is SocketException) {
      return 'No internet connection. Please check your network and try again.';
    }
    final msg = e.toString().toLowerCase();
    if (msg.contains('failed host lookup') ||
        msg.contains('socketexception') ||
        msg.contains('no address associated')) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid_credentials') ||
        msg.contains('invalid email or password')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (msg.contains('email not confirmed') ||
        msg.contains('email_not_confirmed')) {
      return 'Email not verified yet. Please check your inbox and click the verification link, then try again.';
    }
    if (msg.contains('too many requests') ||
        msg.contains('rate_limit') ||
        msg.contains('429')) {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    if (msg.contains('user not found') || msg.contains('no user')) {
      return 'No account found with this email. Please sign up first.';
    }
    return 'Login failed. Please check your details and try again.';
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Login handler ─────────────────────────────────────────────────────────
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService.instance;
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      final response = await supabase.signIn(email: email, password: password);

      if (response.user == null) {
        _showError('Login failed — please check your credentials.');
        return;
      }

      // Try to load or create profile (non-blocking — don't fail login for this)
      try {
        var profile = await supabase.getCurrentUserProfile();
        if (profile == null) {
          final newProfile = UserProfile(
            id: response.user!.id,
            email: response.user!.email!,
            fullName: response.user!.userMetadata?['full_name'] ??
                email.split('@').first,
            role: UserRole.customer,
            isVerified: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          await supabase.createUserProfile(newProfile);
        }
      } catch (_) {
        // Profile error must never block login
      }

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/main');
      }
    } catch (e) {
      _showError(_friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Forgot password ───────────────────────────────────────────────────────
  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !_isValidEmail(email)) {
      _showError('Enter your email address above first, then tap Forgot Password.');
      return;
    }
    try {
      await SupabaseService.instance.client.auth.resetPasswordForEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Password reset link sent to $email'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      _showError('Could not send reset email: ${e.toString()}');
    }
  }

  // ── Resend verification email ────────────────────────────────────────────────
  Future<void> _resendVerification() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !_isValidEmail(email)) {
      _showError('Enter your email address above first, then tap Resend.');
      return;
    }
    try {
      await SupabaseService.instance.client.auth.resend(
        type: OtpType.signup,
        email: email,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Verification email resent to $email'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (e) {
      _showError('Could not resend: ${e.toString()}');
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textLight),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                SizedBox(
                  height: 180,
                  child: Lottie.asset(
                    'assets/animations/login.json',
                    fit: BoxFit.contain,
                    repeat: true,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Welcome Back',
                    style: AppTextStyles.displaySmall.copyWith(
                        color: AppColors.textLight),
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('Sign in to continue exploring',
                    style: AppTextStyles.bodyLarge.copyWith(
                        color: AppColors.textSubtle),
                    textAlign: TextAlign.center),
                const SizedBox(height: 40),

                // Email
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textLight),
                  decoration: _inputDecoration('Email', 'you@example.com',
                      Icons.email_outlined),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!_isValidEmail(v)) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Password
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleLogin(),
                  style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textLight),
                  decoration: _inputDecoration(
                    'Password', 'Enter your password', Icons.lock_outlined,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppColors.textSubtle,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Please enter your password';
                    if (v.length < 6) return 'Password must be at least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Sign In button
                CustomButton(
                  text: 'Sign In',
                  onPressed: _isLoading ? null : _handleLogin,
                  isLoading: _isLoading,
                  type: ButtonType.primary,
                  size: ButtonSize.large,
                  fullWidth: true,
                ),
                const SizedBox(height: 12),

                // Forgot Password
                TextButton(
                  onPressed: _handleForgotPassword,
                  child: Text('Forgot Password?',
                      style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.primary)),
                ),

                // Resend verification email
                TextButton(
                  onPressed: _resendVerification,
                  child: Text(
                    'Resend verification email',
                    style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSubtle),
                  ),
                ),

                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Don't have an account? ",
                        style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSubtle)),
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/signup'),
                      child: Text('Sign Up',
                          style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    String label,
    String hint,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle:
          AppTextStyles.bodyMedium.copyWith(color: AppColors.textSubtle),
      hintStyle:
          AppTextStyles.bodyMedium.copyWith(color: AppColors.textSubtle),
      prefixIcon: Icon(icon, color: AppColors.textSubtle),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.grey300)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.grey300)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.primary, width: 2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.error)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.error, width: 2)),
    );
  }
}
