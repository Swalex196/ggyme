import 'package:flutter_riverpod/flutter_riverpod.dart';

class CompletedExercisesNotifier extends StateNotifier<Set<String>> {
  CompletedExercisesNotifier() : super(<String>{});

  void markAsCompleted(String id) {
    state = {...state, id};
  }

  void markMultipleAsCompleted(List<String> ids) {
    state = {...state, ...ids};
  }

  bool isCompleted(String id) {
    return state.contains(id);
  }

  void clearAll() {
    state = <String>{};
  }
}

final completedExercisesProvider =
    StateNotifierProvider<CompletedExercisesNotifier, Set<String>>((ref) {
  return CompletedExercisesNotifier();
});
