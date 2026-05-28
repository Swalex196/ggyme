import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../shared/providers/user_provider.dart';
import '../../../shared/providers/workout_provider.dart';
import '../../../shared/providers/completed_workout_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../anatomy/screens/anatomy_screen.dart';
import '../../workout/screens/active_workout.dart';
import 'main_navigation.dart';
import '../../../core/services/mock_exercise_service.dart';
import '../../../shared/models/exercise_model.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final user = ref.watch(userProvider);
    final dailyWorkout = ref.watch(workoutPlanProvider);
    final completedSet = ref.watch(completedExercisesProvider);
    final isDark = theme.isDarkMode;
    final primaryAccent = theme.primaryColor;

    // Check if today's plan is completely finished
    final bool isAllCompleted = dailyWorkout.isNotEmpty && 
        dailyWorkout.every((ex) => completedSet.contains(ex.id));

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: AppBar(
        backgroundColor: theme.backgroundColor,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161616) : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
              ),
            ),
            child: Icon(
              Icons.fitness_center_rounded,
              color: isDark ? Colors.white : Colors.black87,
              size: 16,
            ),
          ),
        ),
        title: Text(
          'GGyme',
          style: AppTextStyles.heading2.copyWith(
            fontSize: 18, 
            fontWeight: FontWeight.bold, 
            letterSpacing: -0.3,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: () {
              context.findAncestorStateOfType<MainNavigationScreenState>()?.switchTab(2);
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF161616) : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
                ),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                color: isDark ? Colors.white : Colors.black87,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 16)
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome user header
                Text('Merhaba,', style: AppTextStyles.caption.copyWith(fontSize: 14, color: isDark ? Colors.white54 : Colors.black54)),
                Text(
                  user.username,
                  style: AppTextStyles.heading1.copyWith(
                    fontSize: 28, 
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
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
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                
                const SizedBox(height: 28),

                // Push Day / Category Subheader
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Günlük Hedef', 
                          style: AppTextStyles.heading2.copyWith(
                            fontWeight: FontWeight.bold, 
                            fontSize: 18,
                            color: isDark ? Colors.white : Colors.black,
                          )
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Süre Hedefi: ${user.maxDailyTimeMinutes} dk • Max Hareket: ${user.maxDailyExercises}', 
                          style: AppTextStyles.caption.copyWith(fontSize: 12, color: isDark ? Colors.white38 : Colors.black38),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () {
                        context.findAncestorStateOfType<MainNavigationScreenState>()?.switchTab(1);
                      },
                      child: Text(
                        'Egzersizler >',
                        style: AppTextStyles.caption.copyWith(
                          color: primaryAccent, 
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),

                // Cards Row (Streak and Anatomy Map - Wrapped in IntrinsicHeight with safe paddings)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Streak Card
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF161616) : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05),
                            ),
                            boxShadow: [
                              if (!isDark)
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Devam et!\nAntrenman serin büyüyor.',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 12, 
                                  color: isDark ? Colors.white54 : Colors.black54, 
                                  height: 1.3
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '${user.streakDays}',
                                    style: AppTextStyles.heading1.copyWith(
                                      fontSize: 40, 
                                      fontWeight: FontWeight.w900,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('günlük', style: AppTextStyles.caption.copyWith(fontSize: 10, color: isDark ? Colors.white38 : Colors.black38)),
                                      Text(
                                        'seri',
                                        style: TextStyle(
                                          color: isDark ? Colors.white.withValues(alpha: 0.9) : Colors.black87,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  )
                                ],
                              )
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(width: 16),
  
                      // Anatomy Map Navigation Card
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AnatomyScreen()),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF161616) : Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
                              ),
                              boxShadow: [
                                if (!isDark)
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.02),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: primaryAccent.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.accessibility_new_outlined,
                                    color: primaryAccent,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Vücut Haritası',
                                  style: AppTextStyles.heading2.copyWith(
                                    fontSize: 15, 
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                Text(
                                  'Plan Oluştur',
                                  style: AppTextStyles.caption.copyWith(
                                    color: primaryAccent, 
                                    fontSize: 11, 
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Premium Celebration Card when all exercises are finished today
                if (isAllCompleted) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: primaryAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: primaryAccent.withValues(alpha: 0.25)),
                      boxShadow: [
                        BoxShadow(
                          color: primaryAccent.withValues(alpha: 0.05),
                          blurRadius: 20,
                        )
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: primaryAccent.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.emoji_events_rounded, color: primaryAccent, size: 36),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "GÜNÜN KAHRAMANI! 🎉",
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: isDark ? Colors.white : Colors.black87,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Bugünkü antrenman planınızdaki tüm hareketleri başarıyla tamamlayarak limitlerinizi aştınız! Harika bir dinlenmeyi hak ettiniz.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12, 
                            color: isDark ? Colors.white70 : Colors.black54, 
                            height: 1.4
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
                
                // Hazır Antrenman Programları Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hazır Antrenman Programları',
                      style: AppTextStyles.heading2.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white60 : Colors.black54
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Hazır Antrenman Programları horizontal list
                SizedBox(
                  height: 142,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: MockExerciseService.getPresetWorkouts().length,
                    itemBuilder: (context, idx) {
                      final program = MockExerciseService.getPresetWorkouts()[idx];
                      final isHome = program.location == 'Ev';
                      final accent = isHome ? const Color(0xFF10B981) : const Color(0xFF3B82F6);

                      return GestureDetector(
                        onTap: () {
                          _showLoadProgramDialog(context, ref, program, theme);
                        },
                        child: Container(
                          width: 240,
                          margin: const EdgeInsets.only(right: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF161616) : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05),
                            ),
                            boxShadow: [
                              if (!isDark)
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: accent.withValues(alpha: 0.25)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(isHome ? Icons.home_rounded : Icons.fitness_center_rounded, size: 10, color: accent),
                                        const SizedBox(width: 4),
                                        Text(
                                          program.location,
                                          style: TextStyle(
                                            color: accent,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${program.durationMinutes} dk',
                                    style: TextStyle(
                                      color: isDark ? Colors.white38 : Colors.black45,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                program.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                program.focus,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: primaryAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    'Detayları İncele & Yükle',
                                    style: TextStyle(
                                      color: isDark ? Colors.white38 : Colors.black45,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_rounded, size: 10, color: isDark ? Colors.white38 : Colors.black45),
                                ],
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 28),
                
                Text(
                  'Bugünün Antrenmanı', 
                  style: AppTextStyles.heading2.copyWith(
                    fontWeight: FontWeight.bold, 
                    fontSize: 16, 
                    color: isDark ? Colors.white60 : Colors.black54
                  ),
                ),
                
                const SizedBox(height: 12),

                // List of Exercises
                if (dailyWorkout.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF161616) : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.05),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.calendar_today_rounded, color: isDark ? Colors.white24 : Colors.black26, size: 32),
                        const SizedBox(height: 12),
                        Text(
                          "Bugün için bir plan oluşturulmamış.",
                          style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Hemen Vücut Haritası sekmesine git ve kendi planlamanı yap!",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white30, fontSize: 11),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: dailyWorkout.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final exercise = dailyWorkout[index];
                      final bool isDone = completedSet.contains(exercise.id);

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          color: isDone 
                              ? (isDark ? const Color(0xFF131313).withValues(alpha: 0.5) : Colors.black.withValues(alpha: 0.03))
                              : (isDark ? const Color(0xFF161616) : Colors.white),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDone
                                ? Colors.transparent
                                : (isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.05)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDone 
                                    ? Colors.grey.withValues(alpha: 0.08)
                                    : primaryAccent.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.fitness_center_rounded, 
                                color: isDone ? Colors.grey : primaryAccent, 
                                size: 18
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    exercise.name,
                                    style: AppTextStyles.heading2.copyWith(
                                      fontSize: 15, 
                                      fontWeight: FontWeight.bold,
                                      color: isDone 
                                          ? Colors.grey 
                                          : (isDark ? Colors.white : Colors.black87),
                                      decoration: isDone ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                  Text(
                                    isDone ? "Bugün Tamamlandı ✓" : exercise.targetMuscle,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 11, 
                                      color: isDone ? Colors.grey : (isDark ? Colors.white38 : Colors.black38)
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isDone)
                              Icon(
                                Icons.check_circle_rounded,
                                color: primaryAccent,
                                size: 20,
                              )
                            else
                              Text(
                                exercise.difficulty == 'İleri' ? '4 set' : '3 set',
                                style: AppTextStyles.caption.copyWith(
                                  color: isDark ? Colors.white70 : Colors.black54,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                
                const SizedBox(height: 32),
                
                // Centered Capsule Pill White Button
                CustomButton(
                  text: dailyWorkout.isEmpty 
                      ? "Antrenman Planı Oluştur" 
                      : (isAllCompleted ? "Tebrikler! Bugün Bitti" : "Antrenmana Başla"),
                  isWhiteCapsule: true, // Matches premium screenshot design button
                  onPressed: isAllCompleted 
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text("Bugünkü antrenman planınızı zaten tamamladınız!"),
                              duration: const Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        }
                      : () {
                          if (dailyWorkout.isEmpty) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AnatomyScreen()),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const ActiveWorkoutScreen()),
                            );
                          }
                        },
                ),
                
                const SizedBox(height: 120), // Height padding for bottom nav space
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLoadProgramDialog(
    BuildContext context,
    WidgetRef ref,
    PresetWorkout program,
    AppThemeState theme,
  ) {
    final isDark = theme.isDarkMode;
    final primaryAccent = theme.primaryColor;

    showDialog(
      context: context,
      builder: (context) {
        final allExercises = MockExerciseService.getAllExercises();
        final List<ExerciseModel> routineExercises = program.exerciseIds
            .map<ExerciseModel>((id) => allExercises.firstWhere((e) => e.id == id))
            .toList();

        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF121212) : Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: primaryAccent.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: primaryAccent.withValues(alpha: 0.1),
                  blurRadius: 40,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (program.location == 'Ev' ? const Color(0xFF10B981) : const Color(0xFF3B82F6)).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        program.location,
                        style: TextStyle(
                          color: program.location == 'Ev' ? const Color(0xFF10B981) : const Color(0xFF3B82F6),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${program.durationMinutes} dakika',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  program.name,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : Colors.black,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  program.description,
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Egzersiz Listesi:',
                  style: TextStyle(
                    color: isDark ? Colors.white38 : Colors.black45,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  child: SingleChildScrollView(
                    child: Column(
                      children: routineExercises.map<Widget>((ex) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: primaryAccent.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.fitness_center_rounded, color: primaryAccent, size: 12),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  ex.name,
                                  style: TextStyle(
                                    color: isDark ? Colors.white : Colors.black87,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                ex.targetMuscle,
                                style: TextStyle(
                                  color: isDark ? Colors.white38 : Colors.black45,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          "İptal",
                          style: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        onTap: () {
                          ref.read(workoutPlanProvider.notifier).setPlan(routineExercises);
                          Navigator.pop(context);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.white,
                              content: Row(
                                children: [
                                  const Icon(Icons.check_circle, color: Colors.black),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      "${program.name} başarıyla yüklendi!",
                                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              duration: const Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.1),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Text(
                              "Programı Yükle",
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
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
}