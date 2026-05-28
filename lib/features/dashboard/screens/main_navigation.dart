import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/theme_provider.dart';
import '../../workout/screens/education_screen.dart';
import '../../arena/screens/top_frag_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const MainNavigationScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<MainNavigationScreen> createState() => MainNavigationScreenState();
}

class MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  void switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);

    final List<Widget> screens = [
      const DashboardScreen(),
      const EducationScreen(),
      const TopFragScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: Stack(
        children: [
          // Render active screen
          IndexedStack(
            index: _currentIndex,
            children: screens,
          ),

          // Floating Premium Bottom Navigation Bar with frosted glass
          Positioned(
            left: 20,
            right: 20,
            bottom: 24,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF131313).withValues(alpha: 0.85)
                        : const Color(0xFFFFFFFF).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: theme.isDarkMode
                          ? theme.primaryColor.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.05),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.primaryColor.withValues(alpha: theme.isDarkMode ? 0.08 : 0.04),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      )
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNavItem(
                        index: 0,
                        icon: Icons.fitness_center_rounded,
                        label: 'Antrenman',
                        theme: theme,
                      ),
                      _buildNavItem(
                        index: 1,
                        icon: Icons.menu_book_rounded,
                        label: 'Eğitim',
                        theme: theme,
                      ),
                      _buildNavItem(
                        index: 2,
                        icon: Icons.leaderboard_rounded,
                        label: 'Top Frag',
                        theme: theme,
                      ),
                      _buildNavItem(
                        index: 3,
                        icon: Icons.person_rounded,
                        label: 'Profil',
                        theme: theme,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required AppThemeState theme,
  }) {
    final isSelected = _currentIndex == index;
    final isDark = theme.isDarkMode;

    return GestureDetector(
      onTap: () => setState(() {
        _currentIndex = index;
      }),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.primaryColor.withValues(alpha: isDark ? 0.12 : 0.09)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: theme.primaryColor.withValues(alpha: 0.2))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? theme.primaryColor
                  : (isDark ? Colors.white38 : Colors.black38),
              size: 20,
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: theme.primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
