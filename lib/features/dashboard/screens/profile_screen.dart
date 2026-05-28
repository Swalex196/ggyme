import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/providers/user_provider.dart';
import '../../../shared/models/user_model.dart';
import '../../../core/services/user_auth_service.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../auth/screens/login_screen.dart';
import '../../support/screens/support_chat_screen.dart';
import '../../support/screens/admin_support_dashboard_screen.dart';
import '../../../core/services/support_chat_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  double _primaryHue = 120.0; 
  double _secondaryHue = 220.0;

  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  
  bool _isEditingProfile = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(userProvider);
    _usernameController = TextEditingController(text: user.username);
    _emailController = TextEditingController(text: user.email);
    _passwordController = TextEditingController(text: user.password);

    final primaryHsv = HSVColor.fromColor(Color(user.primaryColorHex));
    final secondaryHsv = HSVColor.fromColor(Color(user.secondaryColorHex));
    _primaryHue = primaryHsv.hue;
    _secondaryHue = secondaryHsv.hue;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _syncProfileFields() {
    final user = ref.read(userProvider);
    _usernameController.text = user.username;
    _emailController.text = user.email;
    _passwordController.text = user.password;
  }

  Future<void> _pickAndUploadPhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (picked == null) return;

      setState(() => _isUploadingPhoto = true);

      final user = ref.read(userProvider);
      String? finalUrl;

      // 1. Try Firebase Storage first (only if available)
      try {
        if (Firebase.apps.isNotEmpty) {
          final file = File(picked.path);
          final storageRef = FirebaseStorage.instance
              .ref()
              .child('profile_photos/${user.id}.jpg');
          await storageRef.putFile(file).timeout(const Duration(seconds: 10));
          finalUrl = await storageRef.getDownloadURL();
        }
      } catch (storageErr) {
        debugPrint('Firebase Storage unavailable, using local: $storageErr');
      }

      // 2. Fallback: Convert to Base64 string for direct Firestore sync and cross-user visibility!
      if (finalUrl == null) {
        try {
          final file = File(picked.path);
          final bytes = await file.readAsBytes();
          final base64Str = base64Encode(bytes);
          finalUrl = 'data:image/jpeg;base64,$base64Str';
        } catch (base64Err) {
          debugPrint('Base64 encoding failed: $base64Err');
        }
      }

      // 3. Last fallback: copy to local app documents directory
      if (finalUrl == null) {
        try {
          final appDir = await getApplicationDocumentsDirectory();
          final localPath = '${appDir.path}/profile_${user.id}.jpg';
          await File(picked.path).copy(localPath);
          finalUrl = localPath;
        } catch (localErr) {
          debugPrint('Local copy also failed: $localErr');
        }
      }

      if (finalUrl != null) {
        await ref.read(userProvider.notifier).updatePhotoUrl(finalUrl);
        if (mounted) {
          messenger.showSnackBar(SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_rounded, color: Colors.black),
              SizedBox(width: 10),
              Text('Profil fotoğrafı güncellendi!',
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ]),
            backgroundColor: Colors.white,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ));
        }
      } else {
        if (mounted) {
          messenger.showSnackBar(SnackBar(
            content: const Text('Fotoğraf kaydedilemedi.'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(
          content: Text('Hata: ${e.toString()}'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ));
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  void _saveProfile() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lütfen tüm alanları doldurun.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
      return;
    }

    try {
      await ref.read(userProvider.notifier).updateProfile(
        username: username,
        email: email,
        password: password,
      );

      setState(() {
        _isEditingProfile = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.black),
                SizedBox(width: 12),
                Text('Profiliniz başarıyla güncellendi!', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ],
            ),
            backgroundColor: Colors.white,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
    } catch (e) {
      _syncProfileFields(); // Reset input fields to revert invalid changes visually
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceAll("Exception: ", ""),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
    }
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF121212),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.redAccent.withValues(alpha: 0.25)),
              boxShadow: [
                BoxShadow(
                  color: Colors.redAccent.withValues(alpha: 0.08),
                  blurRadius: 40,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 52),
                const SizedBox(height: 16),
                Text(
                  "Hesabı Kalıcı Olarak Sil!",
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  "Bu işlemi gerçekleştirdiğinizde hesabınız, kazandığınız tüm puanlar, rütbeniz ve antrenman seriniz kalıcı olarak silinecektir. Bu işlem geri alınamaz.\n\nDevam etmek istiyor musunuz?",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E1E),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Center(
                            child: Text(
                              "İptal",
                              style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final navigator = Navigator.of(context);
                          navigator.pop(); // Pop dialog
                          await ref.read(userProvider.notifier).deleteAccount();
                          navigator.pushAndRemoveUntil(
                            MaterialPageRoute(builder: (context) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Center(
                            child: Text(
                              "Hesabı Sil",
                              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleLogout() async {
    await ref.read(userProvider.notifier).logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  void _showVipUpgradeSheet(BuildContext context, Color primaryColor, Color secondaryColor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF121212),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.25), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.withValues(alpha: 0.08),
                blurRadius: 40,
                spreadRadius: 5,
              )
            ]
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Icon(Icons.stars_rounded, color: Colors.amber, size: 64),
              const SizedBox(height: 16),
              Text(
                "GGyme PRO",
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                "Sınırları aşın ve tarzınızı antrenmanınıza yansıtın!",
                style: TextStyle(color: Colors.white60, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              _buildVipBenefitRow(Icons.palette_rounded, "Tüm Premium Renk Temaları", "6+ özenle seçilmiş göz alıcı harmonik renk paketleri."),
              const SizedBox(height: 16),
              _buildVipBenefitRow(Icons.tune_rounded, "Özel Çift Renk Tasarımcısı", "Kendi renklerinizi ton çubuklarıyla sınırsızca belirleyin."),
              const SizedBox(height: 16),
              _buildVipBenefitRow(Icons.workspace_premium_rounded, "Liderlikte VIP Statüsü", "Top Frag arenasındaki isminizde altın VIP tacı ve özel rozet."),
              const SizedBox(height: 16),
              _buildVipBenefitRow(Icons.offline_bolt_rounded, "Sınırsız Günlük Egzersiz", "Hedef sınırlarını aşan sınırsız sayıda egzersiz planlayın."),
              
              const SizedBox(height: 32),
              
              // ── SEÇENEK A: PREMIUM SATIN ALIM ─────────────────────────
              const Text(
                "YÖNTEM A: PREMIUM SATIN ALIM",
                style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  final currentUser = ref.read(userProvider);
                  final updatedUser = currentUser.copyWith(isVip: true);
                  
                  // Manually save modified VIP model to Firestore
                  await UserAuthService.instance.saveUser(updatedUser);
                  await ref.read(userProvider.notifier).restoreSession(); // Hot sync local Riverpod state
                  
                  messenger.showSnackBar(
                    SnackBar(
                      content: const Row(
                        children: [
                          Icon(Icons.stars_rounded, color: Colors.amber),
                          SizedBox(width: 12),
                          Text('Tebrikler! Artık PRO Üyesiniz. Tüm özellikler açıldı!', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      backgroundColor: Colors.white,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withValues(alpha: 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ]
                  ),
                  child: Center(
                    child: Text(
                      "₺249.99 / ay • Hemen VIP Ol",
                      style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // ── SEÇENEK B: SADAKAT PUANI DÖNÜŞÜMÜ (ÜCRETSİZ) ──────────────────
              const Text(
                "YÖNTEM B: SADAKAT PUANI DÖNÜŞÜMÜ (ÜCRETSİZ)",
                style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
              const SizedBox(height: 8),
              _buildPointsConversionArea(),
              
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Daha Sonra", style: TextStyle(color: Colors.white30, fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPointsConversionArea() {
    final user = ref.read(userProvider);
    final currentPoints = user.points;
    final targetPoints = 5000;
    final progress = (currentPoints / targetPoints).clamp(0.0, 1.0);
    final hasEnoughPoints = currentPoints >= targetPoints;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sadakat İlerlemesi',
                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              Text(
                '$currentPoints / $targetPoints Puan',
                style: TextStyle(
                  color: hasEnoughPoints ? Colors.greenAccent : Colors.amber,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(hasEnoughPoints ? Colors.greenAccent : Colors.amber),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: !hasEnoughPoints 
                ? null 
                : () async {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    final success = await ref.read(userProvider.notifier).convertPointsToVip();
                    
                    if (success) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Icon(Icons.stars_rounded, color: Colors.amber),
                              SizedBox(width: 12),
                              Text('Harika! 5000 Puan dönüştürüldü ve VIP açıldı! 👑', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          backgroundColor: Colors.white,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      );
                    }
                  },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: hasEnoughPoints 
                    ? Colors.greenAccent.withValues(alpha: 0.2) 
                    : Colors.white10,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasEnoughPoints 
                      ? Colors.greenAccent.withValues(alpha: 0.4) 
                      : Colors.transparent,
                ),
              ),
              child: Center(
                child: Text(
                  hasEnoughPoints ? "5000 Puan ile VIP'ye Dönüştür" : "Yetersiz Puan (Egzersiz Yaparak Biriktir)",
                  style: TextStyle(
                    color: hasEnoughPoints ? Colors.greenAccent : Colors.white24,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVipBenefitRow(IconData icon, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.amber, size: 18),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 2),
              Text(desc, style: const TextStyle(color: Colors.white54, fontSize: 11, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVipMembershipCard(UserModel user, bool isDark, Color primaryAccent, Color secondaryAccent) {
    final hasVip = user.isVip;

    if (hasVip) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E1600), Color(0xFF120D00)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withValues(alpha: 0.05),
              blurRadius: 20,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.stars_rounded, color: Colors.amber, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GGyme PRO',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Aktif Üyelik • Tüm Sınırlar Kaldırıldı',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.check_circle_rounded, color: Colors.amber, size: 22),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF131313) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05),
          ),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 15,
                offset: const Offset(0, 6),
              )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.stars_rounded, color: Colors.amber, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GGyme PRO',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tema kilitlerini kaldırın ve VIP olun!',
                    style: TextStyle(
                      color: isDark ? Colors.white30 : Colors.black45,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _showVipUpgradeSheet(context, primaryAccent, secondaryAccent),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Yükselt',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final user = ref.watch(userProvider);
    final isDark = theme.isDarkMode;

    final primaryAccent = Color(user.primaryColorHex);
    final secondaryAccent = Color(user.secondaryColorHex);

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profil ve Ayarlar',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : Colors.black,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Kişisel hedeflerinizi ve görsel stilinizi yönetin.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white38 : Colors.black45,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: _handleLogout,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.2)),
                      ),
                      child: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 18),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF131313) : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05),
                  ),
                  boxShadow: [
                    if (!isDark)
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      )
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
                          child: Stack(
                            children: [
                              UserAvatar(
                                photoUrl: user.photoUrl,
                                username: user.username,
                                primaryColorHex: user.primaryColorHex,
                                secondaryColorHex: user.secondaryColorHex,
                                size: 72,
                                fontSize: 28,
                                isVip: user.isVip,
                              ),
                              if (_isUploadingPhoto)
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: primaryAccent,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: isDark ? const Color(0xFF131313) : Colors.white, width: 2),
                                    ),
                                    child: const Icon(Icons.camera_alt_rounded, color: Colors.black, size: 12),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.username,
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFD700).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      'Rütbe: ${user.rank} (${user.points} P)',
                                      style: const TextStyle(
                                        color: Color(0xFFFFD700),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _isEditingProfile = !_isEditingProfile;
                                        if (_isEditingProfile) {
                                          _syncProfileFields();
                                        }
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: primaryAccent.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: primaryAccent.withValues(alpha: 0.3)),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _isEditingProfile ? Icons.close_rounded : Icons.edit_rounded, 
                                            size: 10, 
                                            color: primaryAccent,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            _isEditingProfile ? 'Kapat' : 'Düzenle',
                                            style: TextStyle(
                                              color: primaryAccent,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '🔥 ${user.streakDays} Günlük Antrenman Serisi',
                                style: TextStyle(
                                  color: isDark ? Colors.white54 : Colors.black54,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    
                    if (_isEditingProfile) ...[
                      const Divider(color: Colors.white10, height: 32),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildProfileTextField(
                            controller: _usernameController,
                            label: 'Kullanıcı Adı',
                            icon: Icons.person_outline_rounded,
                            activeColor: primaryAccent,
                          ),
                          const SizedBox(height: 12),
                          _buildProfileTextField(
                            controller: _emailController,
                            label: 'E-posta Adresi',
                            icon: Icons.alternate_email_rounded,
                            keyboardType: TextInputType.emailAddress,
                            activeColor: primaryAccent,
                          ),
                          const SizedBox(height: 12),
                          _buildProfileTextField(
                            controller: _passwordController,
                            label: 'Yeni Şifre',
                            icon: Icons.lock_outline_rounded,
                            obscureText: true,
                            activeColor: primaryAccent,
                          ),
                          const SizedBox(height: 20),
                          GestureDetector(
                            onTap: _saveProfile,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [primaryAccent, secondaryAccent],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryAccent.withValues(alpha: 0.15),
                                    blurRadius: 10,
                                  )
                                ],
                              ),
                              child: const Center(
                                child: Text(
                                  'Profili Kaydet',
                                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),
              _buildVipMembershipCard(user, isDark, primaryAccent, secondaryAccent),
              const SizedBox(height: 28),

              _buildSectionHeader('Canlı Destek & Moderasyon', isDark),
              const SizedBox(height: 12),
              _buildSupportSectionCard(user, isDark, primaryAccent, secondaryAccent),
              const SizedBox(height: 28),

              _buildSectionHeader('Görsel Tasarım & Tema', isDark),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF131313) : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Karanlık Obsidian Tema',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              isDark ? 'Obsidian siyah arayüz aktif' : 'Buzlu beyaz arayüz aktif',
                              style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11),
                            ),
                          ],
                        ),
                        Switch(
                          value: isDark,
                          activeThumbColor: primaryAccent,
                          activeTrackColor: primaryAccent.withValues(alpha: 0.3),
                          onChanged: (val) {
                            ref.read(themeProvider.notifier).setThemeMode(val);
                          },
                        ),
                      ],
                    ),

                    const Divider(color: Colors.white12, height: 28),

                    Text(
                      'Hazır Tema Paketleri (2 Renkli)',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 55,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: colorPresets.length,
                        itemBuilder: (context, index) {
                          final preset = colorPresets[index];
                          final isSel = theme.paletteName == preset.name;
                          final isLocked = preset.name != 'Neon Blast' && !user.isVip;
                          return Padding(
                            padding: const EdgeInsets.only(right: 12.0),
                            child: GestureDetector(
                              onTap: () {
                                if (isLocked) {
                                  _showVipUpgradeSheet(context, preset.primary, preset.secondary);
                                  return;
                                }
                                ref.read(themeProvider.notifier).setDoubleColor(preset.primary, preset.secondary, preset.name);
                                ref.read(userProvider.notifier).updateThemeColors(preset.primary.toARGB32(), preset.secondary.toARGB32());
                                setState(() {
                                  _primaryHue = HSVColor.fromColor(preset.primary).hue;
                                  _secondaryHue = HSVColor.fromColor(preset.secondary).hue;
                                });
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [preset.primary, preset.secondary],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    if (isSel)
                                      BoxShadow(
                                        color: preset.primary.withValues(alpha: 0.4),
                                        blurRadius: 12,
                                        spreadRadius: 2,
                                      )
                                  ],
                                  border: Border.all(
                                    color: isSel
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.15),
                                    width: isSel ? 2 : 1,
                                  ),
                                ),
                                child: isSel
                                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                                    : (isLocked
                                        ? const Icon(Icons.lock_rounded, color: Colors.white70, size: 16)
                                        : null),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const Divider(color: Colors.white12, height: 28),

                    Stack(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Özel Çift Renk Tasarımcısı',
                                      style: TextStyle(
                                        color: isDark ? Colors.white : Colors.black,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const Text(
                                      'Gelişmiş iki renkli gradient oluşturun',
                                      style: TextStyle(color: Colors.white38, fontSize: 11),
                                    ),
                                  ],
                                ),
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [
                                        HSVColor.fromAHSV(1.0, _primaryHue, 0.8, 0.9).toColor(),
                                        HSVColor.fromAHSV(1.0, _secondaryHue, 0.8, 0.9).toColor(),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: HSVColor.fromAHSV(1.0, _primaryHue, 0.8, 0.9).toColor().withValues(alpha: 0.3),
                                        blurRadius: 10,
                                      )
                                    ],
                                    border: Border.all(color: Colors.white38),
                                  ),
                                ),
                              ],
                            ),
                            
                            const SizedBox(height: 16),
                            
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('1. Renk (Primary):', style: TextStyle(color: Colors.white60, fontSize: 12)),
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: HSVColor.fromAHSV(1.0, _primaryHue, 0.8, 0.9).toColor(),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _primaryHue,
                              min: 0.0,
                              max: 360.0,
                              activeColor: HSVColor.fromAHSV(1.0, _primaryHue, 0.8, 0.9).toColor(),
                              inactiveColor: isDark ? Colors.white10 : Colors.black26,
                              onChanged: (val) {
                                setState(() {
                                  _primaryHue = val;
                                });
                                final primaryColor = HSVColor.fromAHSV(1.0, _primaryHue, 0.8, 0.9).toColor();
                                final secondaryColor = HSVColor.fromAHSV(1.0, _secondaryHue, 0.8, 0.9).toColor();
                                ref.read(themeProvider.notifier).setDoubleColor(primaryColor, secondaryColor, 'Özel Tema');
                                ref.read(userProvider.notifier).updateThemeColors(primaryColor.toARGB32(), secondaryColor.toARGB32());
                              },
                            ),
                            
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('2. Renk (Secondary):', style: TextStyle(color: Colors.white60, fontSize: 12)),
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: HSVColor.fromAHSV(1.0, _secondaryHue, 0.8, 0.9).toColor(),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _secondaryHue,
                              min: 0.0,
                              max: 360.0,
                              activeColor: HSVColor.fromAHSV(1.0, _secondaryHue, 0.8, 0.9).toColor(),
                              inactiveColor: isDark ? Colors.white10 : Colors.black26,
                              onChanged: (val) {
                                setState(() {
                                  _secondaryHue = val;
                                });
                                final primaryColor = HSVColor.fromAHSV(1.0, _primaryHue, 0.8, 0.9).toColor();
                                final secondaryColor = HSVColor.fromAHSV(1.0, _secondaryHue, 0.8, 0.9).toColor();
                                ref.read(themeProvider.notifier).setDoubleColor(primaryColor, secondaryColor, 'Özel Tema');
                                ref.read(userProvider.notifier).updateThemeColors(primaryColor.toARGB32(), secondaryColor.toARGB32());
                              },
                            ),
                            
                            const SizedBox(height: 8),
                            Center(
                              child: Text(
                                'Seçilen Çift: ${user.primaryColorHex == 0xFF4ADE80 && user.secondaryColorHex == 0xFF3B82F6 ? "Neon Blast" : theme.paletteName}',
                                style: TextStyle(
                                  color: isDark ? Colors.white38 : Colors.black38,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!user.isVip)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.lock_rounded, color: Colors.amber, size: 28),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Özel Tasarımcı PRO Üyelere Özeldir",
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  GestureDetector(
                                    onTap: () => _showVipUpgradeSheet(context, primaryAccent, secondaryAccent),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        "PRO'ya Yükselt",
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 36),

              Center(
                child: GestureDetector(
                  onTap: _confirmDeleteAccount,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.2)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Hesabı Kalıcı Olarak Sil',
                          style: TextStyle(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white60 : Colors.black54,
        ),
      ),
    );
  }

  Widget _buildProfileTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    required Color activeColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        cursorColor: activeColor,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white30, fontSize: 12),
          floatingLabelStyle: TextStyle(color: activeColor, fontSize: 12),
          prefixIcon: Icon(icon, color: Colors.white38, size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildSupportSectionCard(UserModel user, bool isDark, Color primaryAccent, Color secondaryAccent) {
    if (user.isAdmin) {
      return StreamBuilder<List<Map<String, dynamic>>>(
        stream: SupportChatService.instance.streamChats(),
        builder: (context, snapshot) {
          int unreadCount = 0;
          if (snapshot.hasData) {
            unreadCount = snapshot.data!.where((c) => c['unreadByAdmin'] == true).length;
          }

          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF151515), Color(0xFF0F0F0F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: unreadCount > 0 ? Colors.amber.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.05),
                width: 1.5,
              ),
              boxShadow: [
                if (unreadCount > 0)
                  BoxShadow(
                    color: Colors.amber.withValues(alpha: 0.05),
                    blurRadius: 20,
                  )
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.amber, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Yönetici Kontrol Paneli',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unreadCount > 0 
                            ? '$unreadCount yeni destek/şikayet talebi var!' 
                            : 'Sohbet talepleri ve şikayetleri yönetin.',
                        style: TextStyle(
                          color: unreadCount > 0 ? Colors.amber : Colors.white54,
                          fontSize: 11,
                          fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AdminSupportDashboardScreen()),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Yönet',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } else {
      return StreamBuilder<List<Map<String, dynamic>>>(
        stream: SupportChatService.instance.streamChats(),
        builder: (context, snapshot) {
          bool hasUnread = false;
          if (snapshot.hasData) {
            final myRoom = snapshot.data!.firstWhere(
              (c) => c['userId'] == user.id,
              orElse: () => <String, dynamic>{},
            );
            hasUnread = myRoom['unreadByUser'] == true;
          }

          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131313) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: hasUnread ? primaryAccent.withValues(alpha: 0.3) : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05)),
                width: 1.5,
              ),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  )
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: hasUnread ? primaryAccent.withValues(alpha: 0.15) : Colors.blueAccent.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: hasUnread ? primaryAccent : Colors.blueAccent,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Canlı Destek & İletişim',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasUnread 
                            ? 'Destek ekibinden yeni bir cevabınız var!' 
                            : 'Bir sorunuz mu var veya hediye mi kazandınız? Yazın!',
                        style: TextStyle(
                          color: hasUnread ? primaryAccent : (isDark ? Colors.white30 : Colors.black45),
                          fontSize: 11,
                          fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SupportChatScreen(
                          chatId: user.id,
                          chatUsername: 'Destek Ekibi',
                          isAdminRole: false,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryAccent, secondaryAccent],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Mesaj Yaz',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }
  }
}
