import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../shared/providers/user_provider.dart';
import '../../dashboard/screens/main_navigation.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> with TickerProviderStateMixin {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  // Entrance Animations
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Background Pulse Animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.fastOutSlowIn,
    ));

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fadeController.forward();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fadeController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (username.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      setState(() {
        _errorMessage = 'Lütfen tüm alanları doldurun.';
      });
      return;
    }

    if (password != confirmPassword) {
      setState(() {
        _errorMessage = 'Şifreler eşleşmiyor.';
      });
      return;
    }

    if (password.length < 4) {
      setState(() {
        _errorMessage = 'Şifre en az 4 karakter olmalıdır.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(userProvider.notifier).register(username, email, password);
      
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeUser = ref.watch(userProvider);
    final primaryColor = Color(activeUser.primaryColorHex);
    final secondaryColor = Color(activeUser.secondaryColorHex);

    return Scaffold(
      backgroundColor: const Color(0xFF000000), // Pure black backdrop
      body: Stack(
        children: [
          // 1. DYNAMIC NEON GLOW EFFECTS (Pulse)
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Stack(
                children: [
                  // Glowing neon primary (top left)
                  Positioned(
                    top: -100 * _pulseAnimation.value,
                    left: -100 * _pulseAnimation.value,
                    child: Container(
                      width: 320 * _pulseAnimation.value,
                      height: 320 * _pulseAnimation.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withValues(alpha: 0.15),
                            blurRadius: 100,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Glowing neon secondary (bottom right)
                  Positioned(
                    bottom: -120 * _pulseAnimation.value,
                    right: -100 * _pulseAnimation.value,
                    child: Container(
                      width: 340 * _pulseAnimation.value,
                      height: 340 * _pulseAnimation.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: secondaryColor.withValues(alpha: 0.12),
                            blurRadius: 110,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // 2. MAIN REGISTRATION CARD
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),
                        
                        // Sleek Return button
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.03),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        Text(
                          'Yeni Hesap Oluştur',
                          style: AppTextStyles.heading1.copyWith(
                            fontSize: 28, 
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                            color: Colors.white,
                          ),
                        ),
                        
                        const SizedBox(height: 6),
                        
                        Text(
                          'Arenaya katıl, rütbeni ve kaslarını geliştir!',
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.white38, 
                            fontSize: 13,
                          ),
                        ),
                        
                        const SizedBox(height: 28),

                        // ERROR MESSAGE PANEL IF PRESENT
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: const TextStyle(color: Color(0xFFEF4444), fontSize: 13, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // GLASSMORPHIC CARD PANEL
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: const Color(0xFF111111).withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Username Input
                                  _buildPremiumInputField(
                                    controller: _usernameController,
                                    hintText: 'Kullanıcı adı',
                                    icon: Icons.person_outline_rounded,
                                    activeColor: primaryColor,
                                  ),
                                  
                                  const SizedBox(height: 14),

                                  // Email Input
                                  _buildPremiumInputField(
                                    controller: _emailController,
                                    hintText: 'E-posta adresi',
                                    icon: Icons.alternate_email_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    activeColor: primaryColor,
                                  ),
                                  
                                  const SizedBox(height: 14),

                                  // Password Input
                                  _buildPremiumInputField(
                                    controller: _passwordController,
                                    hintText: 'Şifre',
                                    icon: Icons.lock_outline_rounded,
                                    obscureText: true,
                                    activeColor: primaryColor,
                                  ),
                                  
                                  const SizedBox(height: 14),

                                  // Confirm Password Input
                                  _buildPremiumInputField(
                                    controller: _confirmPasswordController,
                                    hintText: 'Şifre tekrar',
                                    icon: Icons.lock_clock_outlined,
                                    obscureText: true,
                                    activeColor: primaryColor,
                                  ),
                                  
                                  const SizedBox(height: 32),

                                  // Kayıt Ol Capsule Gradient Button
                                  _isLoading
                                      ? const Center(child: CircularProgressIndicator(color: Colors.white))
                                      : GestureDetector(
                                          onTap: _handleRegister,
                                          child: Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(vertical: 16),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [primaryColor, secondaryColor],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                              borderRadius: BorderRadius.circular(30),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: primaryColor.withValues(alpha: 0.25),
                                                  blurRadius: 15,
                                                  offset: const Offset(0, 4),
                                                )
                                              ],
                                            ),
                                            child: const Center(
                                              child: Text(
                                                'Kayıt Ol',
                                                style: TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 15,
                                                  letterSpacing: -0.3,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 32),

                        // Login Link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Zaten hesabın var mı? ',
                              style: AppTextStyles.caption.copyWith(fontSize: 13, color: Colors.white30),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.pop(context);
                              },
                              child: Text(
                                'Giriş Yap',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 13, 
                                  color: Colors.white, 
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    required Color activeColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        cursorColor: activeColor,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
          prefixIcon: Icon(icon, color: Colors.white.withValues(alpha: 0.3), size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}
