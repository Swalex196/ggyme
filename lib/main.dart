import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/auth/screens/login_screen.dart';
import 'package:firebase_core/firebase_core.dart';

import 'core/theme/theme_provider.dart';
import 'shared/providers/user_provider.dart';
import 'core/services/mock_exercise_service.dart';
import 'core/services/user_auth_service.dart';

import 'features/support/screens/suspended_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyAhF54IE_QELslKnOO6eXd2Waa5T5_64aQ",
        authDomain: "gymapp-6b583.firebaseapp.com",
        projectId: "gymapp-6b583",
        storageBucket: "gymapp-6b583.firebasestorage.app",
        messagingSenderId: "709766921072",
        appId: "1:709766921072:web:e4dd25aa0dda9f9c54ce35",
        measurementId: "G-SBR17F4ZWZ",
      ),
    );
    await MockExerciseService.seedExercisesToFirestore();
  } catch (e) {
    debugPrint("Firebase initialization failed: $e");
  }
  // Clean up any leftover mock/fake users from old local storage
  await UserAuthService.instance.purgeOldMockUsers();
  // ProviderScope: Riverpod'un tüm uygulamayı dinlemesini sağlayan ana yapıdır.
  runApp(const ProviderScope(child: GymApp()));
}

class GymApp extends ConsumerWidget {
  const GymApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final user = ref.watch(userProvider);

    final primaryColor = Color(user.primaryColorHex);
    final secondaryColor = Color(user.secondaryColorHex);

    // Sync user colors into theme provider when user data changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentTheme = ref.read(themeProvider);
      if (currentTheme.primaryColor != primaryColor ||
          currentTheme.secondaryColor != secondaryColor) {
        ref.read(themeProvider.notifier).setDoubleColor(
              primaryColor,
              secondaryColor,
              currentTheme.paletteName,
            );
      }
    });

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GGyme',
      builder: (context, child) {
        if (user.isBanned) {
          return const SuspendedScreen();
        }
        return child!;
      },
      theme: ThemeData(
        brightness: theme.isDarkMode ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: theme.isDarkMode ? Brightness.dark : Brightness.light,
        ).copyWith(
          secondary: secondaryColor,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: theme.backgroundColor,
      ),
      // Tasarladığımız giriş ekranını başlangıç sayfası (home) olarak belirliyoruz
      home: const LoginScreen(),
    );
  }
}