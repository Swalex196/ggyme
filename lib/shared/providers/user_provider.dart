import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../../core/utils/point_calculator.dart';
import '../../core/services/user_auth_service.dart';

// Tüm uygulamadan erişebileceğimiz global hafıza merkezi (Provider)
final userProvider = StateNotifierProvider<UserNotifier, UserModel>((ref) {
  final notifier = UserNotifier();
  notifier.restoreSession(); // Restore any saved session asynchronously
  return notifier;
});

// Kullanıcı verisini ve puan durumunu yöneten sınıf
class UserNotifier extends StateNotifier<UserModel> {
  final _authService = UserAuthService.instance;

  // Varsayılan boş kullanıcı ile başlatıyoruz
  UserNotifier() : super(
      UserModel(
        id: 'guest',
        username: 'Misafir',
        email: 'guest@app.com',
        password: '',
        points: 0,
      )
  );

  /// Restores the active session if SharedPreferences has a remembered user
  Future<void> restoreSession() async {
    final activeId = await _authService.getActiveSession();
    if (activeId == null) return; // stay as guest
    final users = await _authService.loadAllUsers();
    if (users.isEmpty) return;
    final found = users.where((u) => u.id == activeId).toList();
    if (found.isNotEmpty) {
      state = found.first;
    }
  }

  /// Logs in a user by validating credentials (Read CRUD)
  Future<bool> login(String email, String password) async {
    final user = await _authService.authenticate(email, password);
    if (user != null) {
      state = user;
      return true;
    }
    return false;
  }

  /// Registers a new user account (Create CRUD)
  Future<void> register(String username, String email, String password) async {
    final newUser = await _authService.registerUser(username, email, password);
    state = newUser;
  }

  /// Updates profile credentials such as username, email, and password (Update CRUD)
  Future<void> updateProfile({
    required String username,
    required String email,
    required String password,
  }) async {
    final updated = state.copyWith(
      username: username,
      email: email,
      password: password,
    );
    await _authService.saveUser(updated);
    state = updated;
  }

  /// Converts 5000 points from monthly balance to permanently unlock VIP
  Future<bool> convertPointsToVip() async {
    if (state.points >= 5000) {
      final updated = state.copyWith(
        points: state.points - 5000,
        isVip: true,
      );
      state = updated;
      await _authService.saveUser(updated);
      return true;
    }
    return false;
  }

  /// Updates active user custom theme colors (Update CRUD)
  Future<void> updateThemeColors(int primaryHex, int secondaryHex) async {
    final updated = state.copyWith(
      primaryColorHex: primaryHex,
      secondaryColorHex: secondaryHex,
    );
    state = updated;
    await _authService.saveUser(updated);
  }

  /// Updates the user's profile photo URL after uploading to Firebase Storage
  Future<void> updatePhotoUrl(String url) async {
    final updated = state.copyWith(photoUrl: url);
    await _authService.saveUser(updated);
    state = updated;
  }

  /// Deletes the currently logged in account (Delete CRUD)
  Future<void> deleteAccount() async {
    await _authService.deleteUser(state.id);
    await logout(); // Reset state and return to default
  }

  /// Logs out the user and clears remembered session (Logout)
  Future<void> logout() async {
    await _authService.clearActiveSession();
    final users = await _authService.loadAllUsers();
    
    if (users.isNotEmpty) {
      state = users.first;
    } else {
      state = UserModel(
        id: 'guest',
        username: 'Misafir',
        email: 'guest@app.com',
        password: '',
        points: 0,
      );
    }
  }

  // Uygulamanın herhangi bir yerinden çağırabileceğimiz puan ekleme fonksiyonu
  void addPoints(int earnedPoints) {
    // 1. Aylık ve ömür boyu puanları arttır
    final newPoints = state.points + earnedPoints;
    final newLifetimePoints = state.lifetimePoints + earnedPoints;

    // 2. PointCalculator'ı kullanarak yeni rütbeyi ve VIP durumunu ÖMÜR BOYU PUAN üzerinden hesapla
    final newRank = PointCalculator.calculateRank(newLifetimePoints);
    final isVip = state.isVip || PointCalculator.checkVipStatus(newLifetimePoints);

    // 3. Modeli copyWith ile güncelle
    final updated = state.copyWith(
      points: newPoints,
      lifetimePoints: newLifetimePoints,
      rank: newRank,
      isVip: isVip,
    );
    state = updated;
    _authService.saveUser(updated); // Sync with SharedPreferences
  }

  // Kullanıcının streak (seri) gününü bir arttıran fonksiyon
  void incrementStreak() {
    final updated = state.copyWith(
      streakDays: state.streakDays + 1,
    );
    state = updated;
    _authService.saveUser(updated); // Sync with SharedPreferences
  }

  // Kullanıcının kişisel günlük limitlerini güncelleyen fonksiyon
  void updateLimits(int maxExercises, int maxTime) {
    final updated = state.copyWith(
      maxDailyExercises: maxExercises,
      maxDailyTimeMinutes: maxTime,
    );
    state = updated;
    _authService.saveUser(updated); // Sync with SharedPreferences
  }
}