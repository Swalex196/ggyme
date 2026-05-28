import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/mock_exercise_service.dart';
import '../../../shared/models/exercise_model.dart';
import '../../../shared/providers/workout_provider.dart';
import '../../../shared/providers/completed_workout_provider.dart';
import '../../../shared/providers/user_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../services/svg_parser.dart';

class TransformedMuscleGroup {
  final MuscleGroup group;
  final List<Path> paths;

  TransformedMuscleGroup({
    required this.group,
    required this.paths,
  });
}

class AnatomyScreen extends ConsumerStatefulWidget {
  const AnatomyScreen({super.key});

  @override
  ConsumerState<AnatomyScreen> createState() => _AnatomyScreenState();
}

class _AnatomyScreenState extends ConsumerState<AnatomyScreen> {
  late Future<Map<String, dynamic>> _svgDataFuture;
  MuscleGroup? _selectedMuscleGroup;
  final Set<String> _selectedExerciseIds = {};
  final Map<String, int> _selectedExerciseSets = {}; // Track custom target sets per exercise ID

  @override
  void initState() {
    super.initState();
    _svgDataFuture = SvgMuscleParser.parseMuscleMap('assets/maps/anatomi.svg');
    // Pre-populate with currently selected exercises in today's plan
    final currentPlan = ref.read(workoutPlanProvider);
    for (var ex in currentPlan) {
      _selectedExerciseIds.add(ex.id);
      _selectedExerciseSets[ex.id] = ex.targetSets;
    }
  }

  void _onMuscleTapped(MuscleGroup muscleGroup) {
    setState(() {
      if (_selectedMuscleGroup?.id == muscleGroup.id) {
        _selectedMuscleGroup = null; // Deselect if tapped again
      } else {
        _selectedMuscleGroup = muscleGroup;
      }
    });
  }

  /// Calculates muscle path colors matching the visual reference exactly
  Color _getMuscleColor(String label, bool isSelected, bool hasSelection, Color activePrimary, Color activeSecondary) {
    if (hasSelection) {
      if (!isSelected) {
        return const Color(0xFF1B1B1B); // Dimmed muscle color when another is selected
      }
    } else {
      // Default "Focus Zones" shown in the screenshot when nothing is manually selected
      if (label == 'gogus' || label == 'omuz') {
        return activePrimary; // Dynamic Primary Focus
      } else if (label == 'karınkası') {
        return activeSecondary; // Dynamic Secondary Focus
      } else if (label == 'ustbacak') {
        return activePrimary.withValues(alpha: 0.6); // Sunburst style blend
      }
      return const Color(0xFF262626); // Default Graphite background for other muscles
    }

    // Active colors matching Dribbble details
    switch (label) {
      case 'gogus':
      case 'omuz':
      case 'reardelt':
        return activePrimary;
      case 'karınkası':
      case 'simit':
        return activeSecondary;
      case 'ustbacak':
      case 'arkabacak':
      case 'kalf':
      case 'kalca':
        return activePrimary.withValues(alpha: 0.8);
      default:
        return activeSecondary.withValues(alpha: 0.85);
    }
  }

  Widget _buildSilhouetteCanvas(
    MuscleGroup? silhouette,
    List<MuscleGroup> muscles,
    Color primaryAccent,
    Color secondaryAccent,
  ) {
    return LayoutBuilder(
      builder: (layoutContext, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (size.width == 0 || size.height == 0) {
          return const SizedBox();
        }

        // Calculate actual bounding box of silhouette paths to center perfectly
        double minX = double.infinity;
        double maxX = double.negativeInfinity;
        double minY = double.infinity;
        double maxY = double.negativeInfinity;

        if (silhouette != null) {
          for (var mp in silhouette.paths) {
            final bounds = mp.path.getBounds();
            if (bounds.left < minX) minX = bounds.left;
            if (bounds.right > maxX) maxX = bounds.right;
            if (bounds.top < minY) minY = bounds.top;
            if (bounds.bottom > maxY) maxY = bounds.bottom;
          }
        }

        if (minX == double.infinity && muscles.isNotEmpty) {
          for (var group in muscles) {
            for (var mp in group.paths) {
              final bounds = mp.path.getBounds();
              if (bounds.left < minX) minX = bounds.left;
              if (bounds.right > maxX) maxX = bounds.right;
              if (bounds.top < minY) minY = bounds.top;
              if (bounds.bottom > maxY) maxY = bounds.bottom;
            }
          }
        }

        if (minX == double.infinity || maxX == double.negativeInfinity || 
            minY == double.infinity || maxY == double.negativeInfinity) {
          minX = 0;
          maxX = 210;
          minY = 0;
          maxY = 297;
        }

        final double contentWidth = maxX - minX;
        final double contentHeight = maxY - minY;

        // Scale content to fit available size (add 10% padding for visual safety)
        final double scaleX = size.width / contentWidth;
        final double scaleY = size.height / contentHeight;
        final double scale = (scaleX < scaleY ? scaleX : scaleY) * 0.90;

        final double contentCenterX = minX + contentWidth / 2;
        final double contentCenterY = minY + contentHeight / 2;

        final double offsetX = size.width / 2 - contentCenterX * scale;
        final double offsetY = size.height / 2 - contentCenterY * scale;

        final Matrix4 matrix = Matrix4.identity()
          ..translateByDouble(offsetX, offsetY, 0.0, 0.0)
          ..scaleByDouble(scale, scale, 1.0, 1.0);

        // Pre-transform silhouette paths
        List<Path> transformedSilhouette = [];
        if (silhouette != null) {
          transformedSilhouette = silhouette.paths
              .map((mp) => mp.path.transform(matrix.storage))
              .toList();
        }

        // Pre-transform interactive muscles
        List<TransformedMuscleGroup> transformedGroups = [];
        for (var group in muscles) {
          final List<Path> paths = group.paths
              .map((mp) => mp.path.transform(matrix.storage))
              .toList();
          transformedGroups.add(TransformedMuscleGroup(
            group: group,
            paths: paths,
          ));
        }

        return GestureDetector(
          onTapUp: (details) {
            final Offset touchPos = details.localPosition;
            for (var tg in transformedGroups.reversed) {
              for (var path in tg.paths) {
                if (path.contains(touchPos)) {
                  _onMuscleTapped(tg.group);
                  return;
                }
              }
            }
          },
          child: CustomPaint(
            painter: AnatomyPainter(
              transformedSilhouette: transformedSilhouette,
              transformedGroups: transformedGroups,
              selectedGroupId: _selectedMuscleGroup?.id,
              muscleColorGetter: (label, isSelected, hasSelection) => 
                  _getMuscleColor(label, isSelected, hasSelection, primaryAccent, secondaryAccent),
              primaryColor: primaryAccent,
              secondaryColor: secondaryAccent,
            ),
            size: Size.infinite,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final user = ref.watch(userProvider);
    final isDark = theme.isDarkMode;
    
    final primaryAccent = Color(user.primaryColorHex);
    final secondaryAccent = Color(user.secondaryColorHex);
    final bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _svgDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 16),
                  Text(
                    "Vücut Anatomisi Yükleniyor...",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 60),
                    const SizedBox(height: 16),
                    Text("Hata Oluştu", style: AppTextStyles.heading2),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data!;
          final MuscleGroup? silhouette = data['silhouette'];
          final List<MuscleGroup> muscles = data['muscles'];

          return SafeArea(
            child: Column(
              children: [
                // Custom Minimal Header matching the screenshot look
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF161616),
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
                      Column(
                        children: [
                          Text(
                            "Anatomi Tarayıcı",
                            style: AppTextStyles.heading2.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            "Odak Bölgeleri Aktif",
                            style: AppTextStyles.caption.copyWith(fontSize: 11, color: const Color(0xFF4ADE80)),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _selectedMuscleGroup = null),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF161616),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                          ),
                          child: Icon(
                            _selectedMuscleGroup != null ? Icons.refresh_rounded : Icons.info_outline_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: isLandscape
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Left: Interactive Muscle Silhouette Map (Centered)
                            Expanded(
                              flex: 9,
                              child: Container(
                                margin: const EdgeInsets.fromLTRB(20, 16, 10, 16),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF0C0C0C) : Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                                ),
                                child: _buildSilhouetteCanvas(silhouette, muscles, primaryAccent, secondaryAccent),
                              ),
                            ),
                            // Right: Side Panel mimicking the premium UX UI Reference
                            Expanded(
                              flex: 11,
                              child: Container(
                                margin: const EdgeInsets.fromLTRB(10, 16, 20, 16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF121212), // Sleek obsidian card surface
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                ),
                                child: _buildPremiumDetailsPanel(isLandscape),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            // Top: Interactive Muscle Silhouette Map (Centered and Enlarged)
                            Expanded(
                              flex: 9,
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                width: double.infinity,
                                child: _buildSilhouetteCanvas(silhouette, muscles, primaryAccent, secondaryAccent),
                              ),
                            ),
                            // Bottom: Bottom Panel mimicking the premium UX UI Reference
                            Expanded(
                              flex: 11,
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF121212), // Sleek obsidian card surface
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                ),
                                child: _buildPremiumDetailsPanel(false),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPremiumDetailsPanel(bool isLandscape) {
    final bool hasSelection = _selectedMuscleGroup != null;
    final String titleText = hasSelection ? _selectedMuscleGroup!.displayName : "Bugünkü İlerleme";
    final String categoryText = hasSelection ? _selectedMuscleGroup!.targetMuscle : "Tüm Vücut";

    // Mock progress data mimicking the screenshot's 'Sets until done' row
    final int doneSets = hasSelection ? (_selectedMuscleGroup!.label == 'gogus' ? 13 : 8) : 24;
    final int totalSets = hasSelection ? (_selectedMuscleGroup!.label == 'gogus' ? 16 : 12) : 36;
    
    final theme = ref.watch(themeProvider);
    // Pick core color for display based on focus zone
    Color accentColor = theme.primaryColor;
    if (hasSelection) {
      if (_selectedMuscleGroup!.label == 'karınkası') accentColor = const Color(0xFF3B82F6);
      if (_selectedMuscleGroup!.label.contains('bacak') || _selectedMuscleGroup!.label == 'kalca') {
        accentColor = const Color(0xFFEAB308);
      }
    }

    final List<ExerciseModel> exercises = hasSelection 
        ? MockExerciseService.getExercisesByTarget(_selectedMuscleGroup!.targetMuscle)
        : <ExerciseModel>[];

    final double horizontalPadding = isLandscape ? 16 : 24;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Panel Top Indicator (Only show in portrait sheet mode)
        if (!isLandscape)
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

        // Header Title Row
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: isLandscape ? 10 : 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: AppTextStyles.heading1.copyWith(
                      fontSize: isLandscape ? 18 : 22, 
                      fontWeight: FontWeight.bold
                    ),
                  ),
                  Text(
                    "Bölge: $categoryText",
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11, 
                      color: Colors.white54
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                ),
                child: Text(
                  "Hafta 2",
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10, 
                    fontWeight: FontWeight.bold, 
                    color: Colors.white70
                  ),
                ),
              ),
            ],
          ),
        ),

        // Focus Zone Progress Card (Visual matching the Dribbble Reference)
        Container(
          margin: EdgeInsets.symmetric(
            horizontal: isLandscape ? 16 : 20, 
            vertical: isLandscape ? 4 : 6
          ),
          padding: EdgeInsets.all(isLandscape ? 12 : 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A), // Dark contrast card
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.flash_on_rounded, size: 12, color: accentColor),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Gelişim Odağı",
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 11, 
                          fontWeight: FontWeight.bold, 
                          color: Colors.white
                        ),
                      ),
                    ],
                  ),
                  Text(
                    "$doneSets / $totalSets Set",
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11, 
                      color: accentColor, 
                      fontWeight: FontWeight.bold
                    ),
                  ),
                ],
              ),
              SizedBox(height: isLandscape ? 8 : 12),
              
              // Segmented premium progress bar mimicking Dribbble "sets until done"
              Row(
                children: List.generate(totalSets, (index) {
                  final bool isFilled = index < doneSets;
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 1.0),
                      decoration: BoxDecoration(
                        color: isFilled ? accentColor : Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),

        // Exercises Section Title
        if (hasSelection)
          Padding(
            padding: EdgeInsets.fromLTRB(horizontalPadding, isLandscape ? 8 : 12, horizontalPadding, 4),
            child: Text(
              "Egzersizler",
              style: AppTextStyles.heading2.copyWith(
                fontSize: 13, 
                fontWeight: FontWeight.bold, 
                color: Colors.white60
              ),
            ),
          ),

        // Dynamic Exercise List or Global State
        Expanded(
          child: hasSelection 
              ? (exercises.isEmpty ? _buildNoExercisesWidget() : _buildExerciseList(exercises, isLandscape))
              : _buildGlobalStatsPanel(isLandscape),
        ),
      ],
    );
  }

  Widget _buildGlobalStatsPanel(bool isLandscape) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isLandscape ? 16 : 20, 
        isLandscape ? 4 : 8, 
        isLandscape ? 16 : 20, 
        isLandscape ? 10 : 20
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMiniStatCard(
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xFFEF4444),
                  title: "Aktif Kalori",
                  value: "350 kcal",
                  isLandscape: isLandscape,
                ),
              ),
              SizedBox(width: isLandscape ? 8 : 12),
              Expanded(
                child: _buildMiniStatCard(
                  icon: Icons.timer_outlined,
                  color: const Color(0xFF3B82F6),
                  title: "Süre",
                  value: "45 dk",
                  isLandscape: isLandscape,
                ),
              ),
            ],
          ),
          SizedBox(height: isLandscape ? 10 : 16),
          // Set as Today's Workout Button (Sleek capsule design from the reference screenshot)
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: Colors.white,
                  content: const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.black),
                      SizedBox(width: 12),
                      Text(
                        "Günlük antrenman başarıyla ayarlandı!",
                        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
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
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: isLandscape ? 12 : 16),
              decoration: BoxDecoration(
                color: Colors.white, // Pure white premium button
                borderRadius: BorderRadius.circular(30), // Pill Capsule Shape
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.08),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  "Set as Today's workout",
                  style: TextStyle(
                    color: Colors.black, // Dark text contrast
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard({
    required IconData icon,
    required Color color,
    required String title,
    required String value,
    required bool isLandscape,
  }) {
    return Container(
      padding: EdgeInsets.all(isLandscape ? 12 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isLandscape ? 6 : 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: isLandscape ? 16 : 18),
          ),
          SizedBox(width: isLandscape ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title, 
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10, color: Colors.white54)
                ),
                Text(
                  value, 
                  style: AppTextStyles.heading2.copyWith(fontSize: isLandscape ? 14 : 16, fontWeight: FontWeight.bold)
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseList(List<ExerciseModel> exercises, bool isLandscape) {
    final theme = ref.watch(themeProvider);
    final isDark = theme.isDarkMode;
    final primaryAccent = theme.primaryColor;
    final completedSet = ref.watch(completedExercisesProvider);

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.fromLTRB(
              isLandscape ? 16 : 20, 
              4, 
              isLandscape ? 16 : 20, 
              10
            ),
            itemCount: exercises.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final exercise = exercises[index];
              final bool isSelected = _selectedExerciseIds.contains(exercise.id);
              final bool isDoneToday = completedSet.contains(exercise.id);
              
              return Container(
                decoration: BoxDecoration(
                  color: isDoneToday 
                      ? (isDark ? const Color(0xFF1A1A1A) : Colors.black.withValues(alpha: 0.05))
                      : (isDark ? const Color(0xFF161616) : Colors.white),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDoneToday
                        ? Colors.transparent
                        : (isSelected 
                            ? primaryAccent.withValues(alpha: 0.3)
                            : (isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.05))),
                  ),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDoneToday
                            ? Colors.grey.withValues(alpha: 0.1)
                            : (isSelected 
                                ? primaryAccent.withValues(alpha: 0.12)
                                : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04))),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.fitness_center_rounded, 
                        color: isDoneToday
                            ? Colors.grey
                            : (isSelected ? primaryAccent : (isDark ? Colors.white : Colors.black87)), 
                        size: 16,
                      ),
                    ),
                    title: Text(
                      exercise.name,
                      style: AppTextStyles.heading2.copyWith(
                        fontSize: 14, 
                        fontWeight: FontWeight.bold,
                        color: isDoneToday
                            ? Colors.grey
                            : (isSelected ? primaryAccent : (isDark ? Colors.white : Colors.black87)),
                      ),
                    ),
                    subtitle: Text(
                      isDoneToday
                          ? "Bugün Tamamlandı ✓"
                          : "${exercise.difficulty} • +${exercise.pointsAwarded} Puan",
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10, 
                        color: isDoneToday ? Colors.grey : (isDark ? Colors.white54 : Colors.black54),
                      ),
                    ),
                    trailing: isDoneToday
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: Colors.grey,
                            size: 18,
                          )
                        : (isSelected
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Minus Button
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        final currentSets = _selectedExerciseSets[exercise.id] ?? 3;
                                        if (currentSets > 1) {
                                          _selectedExerciseSets[exercise.id] = currentSets - 1;
                                        } else {
                                          _selectedExerciseIds.remove(exercise.id);
                                          _selectedExerciseSets.remove(exercise.id);
                                        }
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.05),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.remove, size: 14, color: Colors.white70),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "${_selectedExerciseSets[exercise.id] ?? 3} Set",
                                    style: TextStyle(
                                      color: primaryAccent,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Plus Button
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        final currentSets = _selectedExerciseSets[exercise.id] ?? 3;
                                        if (currentSets < 10) {
                                          _selectedExerciseSets[exercise.id] = currentSets + 1;
                                        }
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.05),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.add, size: 14, color: Colors.white70),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Check Circle to confirm selection
                                  Icon(Icons.check_circle_rounded, color: primaryAccent, size: 20),
                                ],
                              )
                            : Icon(
                                Icons.add_circle_outline_rounded,
                                color: isDark ? Colors.white30 : Colors.black38,
                                size: 18,
                              )),
                    onTap: isDoneToday 
                        ? () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text("Bu hareket bugün zaten tamamlandı, tekrar eklenemez."),
                                duration: const Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          }
                        : () {
                            final user = ref.read(userProvider);
                            if (!isSelected && _selectedExerciseIds.length >= user.maxDailyExercises) {
                              _showLimitReachedDialog(context, user.maxDailyExercises);
                            } else {
                              setState(() {
                                if (isSelected) {
                                  _selectedExerciseIds.remove(exercise.id);
                                  _selectedExerciseSets.remove(exercise.id);
                                } else {
                                  _selectedExerciseIds.add(exercise.id);
                                  _selectedExerciseSets[exercise.id] = 3; // Default sets configuration
                                }
                              });
                            }
                          },
                  ),
                ),
              );
            },
          ),
        ),
        
        // Save Plan Button
        Padding(
          padding: EdgeInsets.fromLTRB(
            isLandscape ? 16 : 20, 
            4, 
            isLandscape ? 16 : 20, 
            isLandscape ? 10 : 16
          ),
          child: GestureDetector(
            onTap: () {
              final allExercises = MockExerciseService.getAllExercises();
              final List<ExerciseModel> selectedPlan = [];
              for (var id in _selectedExerciseIds) {
                final ex = allExercises.firstWhere((e) => e.id == id);
                final int sets = _selectedExerciseSets[id] ?? 3;
                selectedPlan.add(ex.copyWith(targetSets: sets));
              }
              
              ref.read(workoutPlanProvider.notifier).setPlan(selectedPlan);
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: Colors.white,
                  content: const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.black),
                      SizedBox(width: 12),
                      Text(
                        "Antrenman planınız başarıyla güncellendi!",
                        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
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
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: isLandscape ? 12 : 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.08),
                    blurRadius: 15,
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  "Seçilenleri Bugünkü Plana Ekle",
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoExercisesWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.fitness_center_rounded, color: Colors.white24, size: 36),
            const SizedBox(height: 10),
            Text(
              "Hareket Bulunmuyor",
              style: AppTextStyles.heading2.copyWith(fontSize: 15, color: Colors.white60),
            ),
            const SizedBox(height: 4),
            Text(
              "Bu kas grubu için antrenman veritabanımızda henüz bir egzersiz eklenmemiş.",
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(fontSize: 11, color: Colors.white38),
            ),
          ],
        ),
      ),
    );
  }

  void _showLimitReachedDialog(BuildContext context, int limit) {
    showDialog(
      context: context,
      builder: (context) {
        final theme = ref.read(themeProvider);
        final isDark = theme.isDarkMode;
        final primaryAccent = theme.primaryColor;
        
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
                Icon(Icons.warning_amber_rounded, color: primaryAccent, size: 48),
                const SizedBox(height: 16),
                Text(
                  "Günlük Plan Sınırı!",
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  "Profilinizde ayarladığınız günlük egzersiz limitine ($limit hareket) ulaştınız. Bugünkü planınıza daha fazla hareket ekleyemezsiniz.\n\nLimiti arttırmak için Profil sekmesindeki sürgülü ayarı kullanabilirsiniz.",
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontSize: 13,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: primaryAccent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(
                      child: Text(
                        "Anlaşıldı",
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AnatomyPainter extends CustomPainter {
  final List<Path> transformedSilhouette;
  final List<TransformedMuscleGroup> transformedGroups;
  final String? selectedGroupId;
  final Color Function(String label, bool isSelected, bool hasSelection) muscleColorGetter;
  final Color primaryColor;
  final Color secondaryColor;

  AnatomyPainter({
    required this.transformedSilhouette,
    required this.transformedGroups,
    required this.selectedGroupId,
    required this.muscleColorGetter,
    required this.primaryColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Body Silhouette Backdrop (Sleek charcoal matching references)
    final Paint silhouetteFillPaint = Paint()
      ..color = const Color(0xFF131313) // Obsidian Silhouette background
      ..style = PaintingStyle.fill;

    final Paint silhouetteStrokePaint = Paint()
      ..color = const Color(0xFF222222) // Sharp subtle outline
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (var path in transformedSilhouette) {
      canvas.drawPath(path, silhouetteFillPaint);
      canvas.drawPath(path, silhouetteStrokePaint);
    }

    // 2. Draw Interactive Muscles with premium flat tones (lime green, neon blue, yellow)
    final bool hasSelection = selectedGroupId != null;

    for (var tg in transformedGroups) {
      final bool isSelected = selectedGroupId == tg.group.id;
      final Color muscleColor = muscleColorGetter(tg.group.label, isSelected, hasSelection);

      final Paint fillPaint = Paint()
        ..style = PaintingStyle.fill;

      if (isSelected) {
        // Create combined path bounding box to apply local gradient shader perfectly
        final Path combinedPath = Path();
        for (var p in tg.paths) {
          combinedPath.addPath(p, Offset.zero);
        }
        final rect = combinedPath.getBounds();
        fillPaint.shader = LinearGradient(
          colors: [primaryColor, secondaryColor],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(rect);
      } else {
        fillPaint.color = muscleColor;
      }

      final Paint strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 1.5 : 0.6
        ..color = isSelected 
            ? Colors.white.withValues(alpha: 0.9) // Clean sharp border for selected muscle
            : Colors.black.withValues(alpha: 0.4); // Dark subtle muscle separation line

      for (var path in tg.paths) {
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant AnatomyPainter oldDelegate) {
    return oldDelegate.selectedGroupId != selectedGroupId ||
        oldDelegate.transformedSilhouette != transformedSilhouette ||
        oldDelegate.transformedGroups != transformedGroups ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}