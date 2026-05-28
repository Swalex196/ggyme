import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/providers/workout_provider.dart';
import '../../../shared/providers/completed_workout_provider.dart';
import '../../../shared/providers/user_provider.dart';
import '../../../core/theme/theme_provider.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> with TickerProviderStateMixin {
  late List<ExerciseModel> _exercises;
  int _currentExerciseIndex = 0;
  int _currentSet = 1;
  int get _totalSets => _exercises.isNotEmpty ? _exercises[_currentExerciseIndex].targetSets : 3;

  // Timer Variables
  Timer? _timer;
  int _secondsElapsed = 0; // total elapsed time
  int _setSecondsElapsed = 0; // current set elapsed time
  int _targetDurationSeconds = 30; // selected target duration in seconds
  bool _isRunning = false; // start paused so user can pick duration

  // Animation Controllers
  late AnimationController _radialController;
  late AnimationController _celebrationController;

  @override
  void initState() {
    super.initState();
    _exercises = ref.read(workoutPlanProvider);
    _startTimer();
    
    _radialController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 45), // Visual loop duration
    )..repeat();

    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _radialController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isRunning) {
        setState(() {
          _secondsElapsed++;
          _setSecondsElapsed++;
        });
      }
    });
  }

  void _toggleTimer() {
    setState(() {
      _isRunning = !_isRunning;
    });
  }

  String _formatTime(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    final String minutesStr = minutes.toString().padLeft(2, '0');
    final String secondsStr = seconds.toString().padLeft(2, '0');
    return "$minutesStr:$secondsStr";
  }

  void _nextSet() {
    if (_currentSet < _totalSets) {
      setState(() {
        _currentSet++;
        _setSecondsElapsed = 0;
        _isRunning = false; // Pause between sets
        _radialController.forward(from: 0.0);
      });
    } else {
      _nextExercise();
    }
  }

  void _nextExercise() {
    if (_currentExerciseIndex < _exercises.length - 1) {
      setState(() {
        _currentExerciseIndex++;
        _currentSet = 1;
        _setSecondsElapsed = 0;
        _isRunning = false; // Pause between exercises
        _radialController.forward(from: 0.0);
      });
    } else {
      // All exercises finished! Trigger celebration!
      _timer?.cancel();
      
      // 1. Calculate and award gamification points
      final totalPoints = _exercises.fold<int>(0, (sum, ex) => sum + ex.pointsAwarded);
      ref.read(userProvider.notifier).addPoints(totalPoints);
      
      // 2. Mark exercises completed today in completedExercisesProvider
      final exerciseIds = _exercises.map((ex) => ex.id).toList();
      ref.read(completedExercisesProvider.notifier).markMultipleAsCompleted(exerciseIds);
      
      // 3. Increment daily streak days!
      ref.read(userProvider.notifier).incrementStreak();

      _celebrationController.forward();
      setState(() {
        _isRunning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final primaryAccent = theme.primaryColor;
    if (_exercises.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.fitness_center_rounded, size: 60, color: Colors.white24),
              const SizedBox(height: 16),
              Text("Aktif Plan Bulunmuyor", style: AppTextStyles.heading2),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Geri Dön"),
              )
            ],
          ),
        ),
      );
    }

    final currentExercise = _exercises[_currentExerciseIndex];
    final bool isWithinWindow = _setSecondsElapsed >= (_targetDurationSeconds - 5) && 
                               _setSecondsElapsed <= (_targetDurationSeconds + 5);

    return Scaffold(
      backgroundColor: const Color(0xFF000000), // Deep obsidian background
      body: Stack(
        children: [
          // Background soft glowing orbs (Visual effects)
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: primaryAccent.withValues(alpha: 0.04), // soft green glow
                    blurRadius: 100,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.04), // soft blue glow
                    blurRadius: 100,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
          ),

          // Main Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Upper Control Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () {
                          // Show exit confirmation dialog
                          _showExitDialog();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF161616),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            "Aktif Antrenman",
                            style: AppTextStyles.caption.copyWith(fontSize: 11, color: Colors.white38),
                          ),
                          Text(
                            "${_currentExerciseIndex + 1} / ${_exercises.length} Hareket",
                            style: AppTextStyles.heading2.copyWith(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF161616),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                        ),
                        child: Text(
                          _formatTime(_secondsElapsed),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Massive Circular Glowing Timer (Visual masterpiece)
                  Center(
                    child: Container(
                      width: 230,
                      height: 230,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0F0F0F),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.02)),
                        boxShadow: [
                          BoxShadow(
                            color: primaryAccent.withValues(alpha: 0.05),
                            blurRadius: 30,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Dynamic circular indicator tied directly to set elapsed progress
                          SizedBox(
                            width: 210,
                            height: 210,
                            child: CircularProgressIndicator(
                              value: (_setSecondsElapsed / _targetDurationSeconds).clamp(0.0, 1.0),
                              strokeWidth: 4,
                              backgroundColor: Colors.white.withValues(alpha: 0.03),
                              valueColor: AlwaysStoppedAnimation<Color>(primaryAccent),
                            ),
                          ),
                          // Stats inside the circle
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "SET",
                                style: AppTextStyles.caption.copyWith(fontSize: 11, color: Colors.white38, letterSpacing: 1),
                              ),
                              Text(
                                "$_currentSet / $_totalSets",
                                style: GoogleFonts.poppins(
                                  fontSize: 48,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: primaryAccent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "SÜRE: $_setSecondsElapsed / $_targetDurationSeconds sn",
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 9,
                                    color: primaryAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Target Duration Pickers & Visual Locks
                  if (_setSecondsElapsed == 0) ...[
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "Hedef Süre Seçin: $_targetDurationSeconds Saniye",
                            style: AppTextStyles.caption.copyWith(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [15, 30, 45, 60, 90].map((duration) {
                              final isSelected = _targetDurationSeconds == duration;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _targetDurationSeconds = duration;
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 4),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected ? primaryAccent : const Color(0xFF161616),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected ? Colors.white24 : Colors.white.withValues(alpha: 0.05),
                                    ),
                                  ),
                                  child: Text(
                                    "${duration}s",
                                    style: TextStyle(
                                      color: isSelected ? Colors.black : Colors.white70,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          // Custom slider to set infinite seconds
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32.0),
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: primaryAccent,
                                inactiveTrackColor: Colors.white12,
                                thumbColor: Colors.white,
                                overlayColor: primaryAccent.withValues(alpha: 0.2),
                                valueIndicatorColor: primaryAccent,
                                valueIndicatorTextStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                              ),
                              child: Slider(
                                value: _targetDurationSeconds.toDouble(),
                                min: 10,
                                max: 120,
                                divisions: 22,
                                label: "$_targetDurationSeconds sn",
                                onChanged: (value) {
                                  setState(() {
                                    _targetDurationSeconds = value.round();
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.alarm_rounded, color: Colors.white54, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                "Hedef: $_targetDurationSeconds sn",
                                style: AppTextStyles.caption.copyWith(color: Colors.white54, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isWithinWindow 
                                  ? AppColors.success.withValues(alpha: 0.12)
                                  : Colors.white.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isWithinWindow 
                                    ? AppColors.success.withValues(alpha: 0.3) 
                                    : Colors.white.withValues(alpha: 0.05)
                              ),
                            ),
                            child: Text(
                              isWithinWindow
                                  ? "✓ TAMAMLAMA PENCERESİ AÇIK! Seti Bitirebilirsiniz."
                                  : (_setSecondsElapsed > _targetDurationSeconds + 5
                                      ? "⚠ Pencereyi Kaçırdınız! Lütfen seti sıfırlayın."
                                      : "Kalan: ${(_targetDurationSeconds - 5) - _setSecondsElapsed} sn (Hedef: ${_targetDurationSeconds - 5} - ${_targetDurationSeconds + 5} sn)"),
                              style: TextStyle(
                                color: isWithinWindow 
                                    ? AppColors.success 
                                    : (_setSecondsElapsed > _targetDurationSeconds + 5 ? AppColors.error : Colors.white70),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const Spacer(),

                  // Exercise Info Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF121212),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    currentExercise.name,
                                    style: AppTextStyles.heading1.copyWith(fontSize: 22, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    "Hedef Bölge: ${currentExercise.targetMuscle} • +${currentExercise.pointsAwarded} Puan",
                                    style: AppTextStyles.caption.copyWith(fontSize: 12, color: Colors.white54),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                currentExercise.difficulty,
                                style: TextStyle(
                                  color: currentExercise.difficulty == 'İleri'
                                      ? AppColors.error
                                      : (currentExercise.difficulty == 'Orta' ? Colors.orange : AppColors.success),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white12, height: 24),
                        Text(
                          currentExercise.description,
                          style: AppTextStyles.bodyText.copyWith(fontSize: 13, color: Colors.white70, height: 1.4),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Bottom Control Buttons
                  Row(
                    children: [
                      // Play / Pause Button
                      GestureDetector(
                        onTap: _toggleTimer,
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: _isRunning ? Colors.white.withValues(alpha: 0.04) : primaryAccent.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _isRunning ? Colors.white.withValues(alpha: 0.06) : primaryAccent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Icon(
                            _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: _isRunning ? Colors.white : primaryAccent,
                            size: 28,
                          ),
                        ),
                      ),
                      
                      // Set Reset Button (only shown once set has elapsed seconds)
                      if (_setSecondsElapsed > 0) ...[
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _setSecondsElapsed = 0;
                              _isRunning = false; // Pause so they can tweak duration if needed
                            });
                          },
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: const Color(0xFF161616),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                            ),
                            child: const Icon(
                              Icons.refresh_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(width: 16),
                      
                      // Main primary action button (only active when within bounds)
                      Expanded(
                        child: GestureDetector(
                          onTap: isWithinWindow ? _nextSet : null,
                          child: Opacity(
                            opacity: isWithinWindow ? 1.0 : 0.4,
                            child: Container(
                              height: 60,
                              decoration: BoxDecoration(
                                color: isWithinWindow ? Colors.white : const Color(0xFF1E1E1E),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: isWithinWindow ? Colors.white : Colors.white.withValues(alpha: 0.05),
                                ),
                                boxShadow: isWithinWindow ? [
                                  BoxShadow(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  ),
                                ] : [],
                              ),
                              child: Center(
                                child: Text(
                                  _currentSet == _totalSets && _currentExerciseIndex == _exercises.length - 1
                                      ? "Antrenmanı Bitir"
                                      : "Sonraki Set",
                                  style: TextStyle(
                                    color: isWithinWindow ? Colors.black : Colors.white38,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // Workout Completed Celebration Overlay (Visual spectacle!)
          ScaleTransition(
            scale: CurvedAnimation(
              parent: _celebrationController,
              curve: Curves.elasticOut,
            ),
            child: FadeTransition(
              opacity: _celebrationController,
              child: _buildCelebrationOverlay(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCelebrationOverlay() {
    // Calculate total points awarded
    final totalPoints = _exercises.fold<int>(0, (sum, ex) => sum + ex.pointsAwarded);

    return Container(
      color: Colors.black.withValues(alpha: 0.95),
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          decoration: BoxDecoration(
            color: const Color(0xFF121212),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.15)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                blurRadius: 40,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Color(0xFFFFD700),
                  size: 60,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "TEBRİKLER!",
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFFFD700),
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Bugünkü antrenmanını başarıyla tamamladın. Kendini bir üst seviyeye taşıdın!",
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyText.copyWith(color: Colors.white70, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 32),
              
              // Points award badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flash_on_rounded, color: Color(0xFFFFD700), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "+$totalPoints PUAN KAZANDIN",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
              
              // Go back capsule button
              GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Center(
                    child: Text(
                      "Arenaya Geri Dön",
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showExitDialog() {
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
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 40),
                const SizedBox(height: 16),
                Text(
                  "Antrenmandan Çıkılsın mı?",
                  style: AppTextStyles.heading2.copyWith(fontWeight: FontWeight.bold, fontSize: 18),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  "Mevcut ilerlemeniz ve harcadığınız süre sıfırlanacaktır. Çıkmak istediğinize emin misiniz?",
                  style: TextStyle(color: Colors.white54, fontSize: 13, height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text("Vazgeç", style: TextStyle(color: Colors.white.withValues(alpha: 0.6))),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          Navigator.pop(context); // close dialog
                          Navigator.pop(context); // exit screen
                        },
                        child: const Text("Çıkış Yap"),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }
}
