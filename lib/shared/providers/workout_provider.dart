import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/models/exercise_model.dart';

class WorkoutPlanNotifier extends StateNotifier<List<ExerciseModel>> {
  WorkoutPlanNotifier() : super([]);

  void setPlan(List<ExerciseModel> newPlan) {
    state = List.from(newPlan);
  }

  void addExercise(ExerciseModel exercise) {
    if (!state.any((e) => e.id == exercise.id)) {
      state = [...state, exercise];
    }
  }

  void removeExercise(ExerciseModel exercise) {
    state = state.where((e) => e.id != exercise.id).toList();
  }

  void clearPlan() {
    state = [];
  }
}

final workoutPlanProvider = StateNotifierProvider<WorkoutPlanNotifier, List<ExerciseModel>>((ref) {
  return WorkoutPlanNotifier();
});
