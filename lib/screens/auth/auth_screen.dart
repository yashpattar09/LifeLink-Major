// ============================================================
// lib/screens/auth/auth_screen.dart
// Combined Login + Sign Up screen with Firebase Auth
// ============================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../providers/auth_provider.dart' as app_auth;
import '../main_shell.dart';

class AuthScreen extends StatefulWidget {
  /// If true, show Sign Up tab first; otherwise show Login tab.
  final bool initialSignUp;

  const AuthScreen({super.key, this.initialSignUp = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ── Login form state ─────────────────────────────────────────
  final _loginFormKey = GlobalKey<FormState>();
  final _loginEmailCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();
  bool _loginPasswordVisible = false;

  // ── Sign Up form state ───────────────────────────────────────
  final _signUpFormKey = GlobalKey<FormState>();
  final _signUpNameCtrl = TextEditingController();
  final _signUpEmailCtrl = TextEditingController();
  final _signUpPasswordCtrl = TextEditingController();
  final _signUpConfirmCtrl = TextEditingController();
  final _signUpAgeCtrl = TextEditingController();
  final _signUpHeightCtrl = TextEditingController();
  final _signUpWeightCtrl = TextEditingController();
  final _signUpEmergencyCtrl = TextEditingController();
  bool _signUpPasswordVisible = false;
  bool _confirmPasswordVisible = false;
  String? _selectedGender;
  String? _selectedBloodGroup;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialSignUp ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _signUpNameCtrl.dispose();
    _signUpEmailCtrl.dispose();
    _signUpPasswordCtrl.dispose();
    _signUpConfirmCtrl.dispose();
    _signUpAgeCtrl.dispose();
    _signUpHeightCtrl.dispose();
    _signUpWeightCtrl.dispose();
    _signUpEmergencyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Teal header curve
          _buildHeaderCurve(),

          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildTabBar(),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildLoginTab(),
                      _buildSignUpTab(),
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

  // ─── Header gradient curve ────────────────────────────────────

  Widget _buildHeaderCurve() {
    return ClipPath(
      clipper: _HeaderClipper(),
      child: Container(
        height: 220,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryStart, AppColors.primaryEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              // Back button
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // App name + icon
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 10),
              Text(
                'LifeLink',
                style: AppTextStyles.greetingName.copyWith(fontSize: 30),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Your health, connected.',
            style: AppTextStyles.greeting.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ─── Tab bar ─────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: AppColors.shadow, blurRadius: 10),
          ],
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle:
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          unselectedLabelStyle:
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          indicator: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryStart, AppColors.primaryEnd],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          tabs: const [
            Tab(text: 'Sign In'),
            Tab(text: 'Sign Up'),
          ],
        ),
      ),
    );
  }

  // ─── Login Tab ────────────────────────────────────────────────

  Widget _buildLoginTab() {
    return Consumer<app_auth.AuthProvider>(
      builder: (context, auth, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Form(
            key: _loginFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome back!', style: AppTextStyles.sectionTitle),
                const SizedBox(height: 4),
                Text(
                  'Sign in to continue monitoring your health.',
                  style: AppTextStyles.bodyRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 28),

                // Email field
                _buildTextField(
                  controller: _loginEmailCtrl,
                  label: 'Email Address',
                  hint: 'you@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),

                const SizedBox(height: 16),

                // Password field
                _buildTextField(
                  controller: _loginPasswordCtrl,
                  label: 'Password',
                  hint: '••••••••',
                  icon: Icons.lock_outlined,
                  obscure: !_loginPasswordVisible,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _loginPasswordVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => setState(
                      () => _loginPasswordVisible = !_loginPasswordVisible,
                    ),
                  ),
                  validator: _validatePassword,
                ),

                const SizedBox(height: 10),

                // Forgot password
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _forgotPassword(auth),
                    child: Text(
                      'Forgot Password?',
                      style: AppTextStyles.sectionLink.copyWith(fontSize: 13),
                    ),
                  ),
                ),

                // Error message
                if (auth.errorMessage != null)
                  _buildErrorBanner(auth.errorMessage!),

                const SizedBox(height: 8),

                // Sign In button
                _buildPrimaryButton(
                  label: 'Sign In',
                  isLoading: auth.isLoading,
                  onTap: () => _handleLogin(auth),
                ),

                const SizedBox(height: 20),

                // Switch to sign up
                _buildSwitchPrompt(
                  question: "Don't have an account?",
                  action: 'Create one',
                  onTap: () => _tabController.animateTo(1),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Sign Up Tab ─────────────────────────────────────────────

  Widget _buildSignUpTab() {
    return Consumer<app_auth.AuthProvider>(
      builder: (context, auth, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Form(
            key: _signUpFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create Account', style: AppTextStyles.sectionTitle),
                const SizedBox(height: 4),
                Text(
                  'Start your health journey with LifeLink today.',
                  style: AppTextStyles.bodyRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 28),

                // Full name
                _buildTextField(
                  controller: _signUpNameCtrl,
                  label: 'Full Name',
                  hint: 'Sarah Johnson',
                  icon: Icons.person_outline_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Name is required'
                      : null,
                ),

                const SizedBox(height: 16),

                // Email
                _buildTextField(
                  controller: _signUpEmailCtrl,
                  label: 'Email Address',
                  hint: 'you@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),

                const SizedBox(height: 16),

                // Password
                _buildTextField(
                  controller: _signUpPasswordCtrl,
                  label: 'Password',
                  hint: '••••••••',
                  icon: Icons.lock_outlined,
                  obscure: !_signUpPasswordVisible,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _signUpPasswordVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => setState(
                      () => _signUpPasswordVisible = !_signUpPasswordVisible,
                    ),
                  ),
                  validator: _validatePassword,
                ),

                const SizedBox(height: 16),

                // Confirm password
                _buildTextField(
                  controller: _signUpConfirmCtrl,
                  label: 'Confirm Password',
                  hint: '••••••••',
                  icon: Icons.lock_outline_rounded,
                  obscure: !_confirmPasswordVisible,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _confirmPasswordVisible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => setState(
                      () => _confirmPasswordVisible = !_confirmPasswordVisible,
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty)
                      return 'Please confirm password';
                    if (v != _signUpPasswordCtrl.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // ── Health Profile Section ──────────────────────
                _buildSectionHeader(
                    'Health Profile', Icons.health_and_safety_outlined),
                const SizedBox(height: 16),

                // Age
                _buildTextField(
                  controller: _signUpAgeCtrl,
                  label: 'Age',
                  hint: '25',
                  icon: Icons.cake_outlined,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Age is required';
                    final age = int.tryParse(v.trim());
                    if (age == null || age < 1 || age > 120)
                      return 'Enter a valid age';
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Gender dropdown
                _buildDropdownField(
                  label: 'Gender',
                  icon: Icons.wc_outlined,
                  value: _selectedGender,
                  items: const ['Male', 'Female', 'Other', 'Prefer not to say'],
                  onChanged: (v) => setState(() => _selectedGender = v),
                  validator: (v) => v == null ? 'Please select gender' : null,
                ),

                const SizedBox(height: 16),

                // Height
                _buildTextField(
                  controller: _signUpHeightCtrl,
                  label: 'Height (cm)',
                  hint: '170',
                  icon: Icons.height_outlined,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty)
                      return 'Height is required';
                    final h = double.tryParse(v.trim());
                    if (h == null || h < 50 || h > 250)
                      return 'Enter a valid height in cm';
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Weight
                _buildTextField(
                  controller: _signUpWeightCtrl,
                  label: 'Weight (kg)',
                  hint: '65.5',
                  icon: Icons.monitor_weight_outlined,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty)
                      return 'Weight is required';
                    final w = double.tryParse(v.trim());
                    if (w == null || w < 1 || w > 500)
                      return 'Enter a valid weight in kg';
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Blood Group dropdown
                _buildDropdownField(
                  label: 'Blood Group',
                  icon: Icons.bloodtype_outlined,
                  value: _selectedBloodGroup,
                  items: const [
                    'A+',
                    'A-',
                    'B+',
                    'B-',
                    'AB+',
                    'AB-',
                    'O+',
                    'O-'
                  ],
                  onChanged: (v) => setState(() => _selectedBloodGroup = v),
                  validator: (v) =>
                      v == null ? 'Please select blood group' : null,
                ),

                const SizedBox(height: 16),

                // Emergency Contact
                _buildTextField(
                  controller: _signUpEmergencyCtrl,
                  label: 'Emergency Contact Number',
                  hint: '+91 9876543210',
                  icon: Icons.emergency_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty)
                      return 'Emergency contact is required';
                    return null;
                  },
                ),

                const SizedBox(height: 8),

                // Error message
                if (auth.errorMessage != null)
                  _buildErrorBanner(auth.errorMessage!),

                const SizedBox(height: 16),

                // Create Account button
                _buildPrimaryButton(
                  label: 'Create Account',
                  isLoading: auth.isLoading,
                  onTap: () => _handleSignUp(auth),
                ),

                const SizedBox(height: 20),

                // Switch to login
                _buildSwitchPrompt(
                  question: 'Already have an account?',
                  action: 'Sign In',
                  onTap: () => _tabController.animateTo(0),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Reusable widgets ─────────────────────────────────────────

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.cardTitle.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          validator: validator,
          style: AppTextStyles.bodyRegular,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.bodyRegular.copyWith(
              color: AppColors.textSecondary.withOpacity(0.6),
            ),
            prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.textSecondary.withOpacity(0.15),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.8),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withOpacity(0.6),
          elevation: 2,
          shadowColor: AppColors.primary.withOpacity(0.4),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.errorText.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchPrompt({
    required String question,
    required String action,
    required VoidCallback onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          question,
          style: AppTextStyles.bodyRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(action, style: AppTextStyles.sectionLink),
        ),
      ],
    );
  }

  // ─── Actions ─────────────────────────────────────────────────

  Future<void> _handleLogin(app_auth.AuthProvider auth) async {
    auth.clearError();
    if (!_loginFormKey.currentState!.validate()) return;
    final success = await auth.signIn(
      email: _loginEmailCtrl.text,
      password: _loginPasswordCtrl.text,
    );
    if (success && mounted) {
      // Navigate to home, clear entire nav stack
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    }
  }

  Future<void> _handleSignUp(app_auth.AuthProvider auth) async {
    auth.clearError();
    if (!_signUpFormKey.currentState!.validate()) return;
    final success = await auth.signUp(
      email: _signUpEmailCtrl.text,
      password: _signUpPasswordCtrl.text,
      displayName: _signUpNameCtrl.text,
      age: int.tryParse(_signUpAgeCtrl.text.trim()) ?? 0,
      gender: _selectedGender ?? '',
      height: double.tryParse(_signUpHeightCtrl.text.trim()) ?? 0,
      weight: double.tryParse(_signUpWeightCtrl.text.trim()) ?? 0,
      bloodGroup: _selectedBloodGroup ?? '',
      emergencyContact: _signUpEmergencyCtrl.text.trim(),
    );
    if (success && mounted) {
      // Navigate to home, clear entire nav stack
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (route) => false,
      );
    }
  }

  Future<void> _forgotPassword(app_auth.AuthProvider auth) async {
    final email = _loginEmailCtrl.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your email first, then tap Forgot Password.'),
          backgroundColor: AppColors.primary,
        ),
      );
      return;
    }
    final sent = await auth.sendPasswordReset(email);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sent
                ? 'Password reset link sent to $email'
                : (auth.errorMessage ?? 'Failed to send reset email'),
          ),
          backgroundColor: sent ? AppColors.statusGood : Colors.redAccent,
        ),
      );
    }
  }

  // ─── Reusable section header ──────────────────────────────────

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryStart, AppColors.primaryEnd],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        Text(title, style: AppTextStyles.sectionTitle.copyWith(fontSize: 15)),
      ],
    );
  }

  // ─── Dropdown field ───────────────────────────────────────────

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.cardTitle.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  BorderSide(color: AppColors.textSecondary.withOpacity(0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.8),
            ),
          ),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
          validator: validator,
          hint: Text(
            'Select $label',
            style: AppTextStyles.bodyRegular.copyWith(
              color: AppColors.textSecondary.withOpacity(0.6),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Validators ───────────────────────────────────────────────

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(v.trim())) return 'Please enter a valid email';
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }
}

// ── Custom clipper for header wave ──────────────────────────────

class _HeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 50);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 20,
      size.width,
      size.height - 50,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_HeaderClipper oldClipper) => false;
}
