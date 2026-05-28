import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/models/user_model.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserAuthService {
  static const String _usersKey = 'gym_users_db';
  static const String _sessionKey = 'gym_active_user_id';

  // Singleton instance
  static final UserAuthService instance = UserAuthService._internal();
  UserAuthService._internal();

  /// Helper to check if Firebase is initialized and available
  bool get _isFirebaseEnabled {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (e) {
      return false;
    }
  }


  /// Loads all registered users — tries Firestore first, merges with local cache
  Future<List<UserModel>> loadAllUsers() async {
    final localUsers = await _loadLocalUsers();
    final localMap = {for (var u in localUsers) u.id: u};

    if (_isFirebaseEnabled) {
      try {
        final query = await FirebaseFirestore.instance
            .collection('users')
            .get()
            .timeout(const Duration(seconds: 5));
        final firestoreUsers = query.docs.map((doc) => UserModel.fromJson(doc.data())).toList();

        // Merge: Firestore wins for existing IDs, local fills gaps
        for (var u in firestoreUsers) {
          localMap[u.id] = u;
        }
        // Also back-fill any local-only users into Firestore
        for (var local in localUsers) {
          if (!firestoreUsers.any((f) => f.id == local.id)) {
            try {
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(local.id)
                  .set(local.toJson(), SetOptions(merge: true));
            } catch (_) {}
          }
        }
        return localMap.values.toList();
      } catch (e) {
        debugPrint("Firestore loadAllUsers failed (rules?), using local: $e");
      }
    }

    return localUsers;
  }

  /// Reads only the local SharedPreferences user cache
  Future<List<UserModel>> _loadLocalUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersJson = prefs.getString(_usersKey);
      if (usersJson == null || usersJson.isEmpty) return [];
      final List<dynamic> decoded = jsonDecode(usersJson);
      return decoded.map((j) => UserModel.fromJson(j as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Inserts or updates a single user in the local SharedPreferences cache
  Future<void> _upsertLocalUser(UserModel user) async {
    try {
      final users = await _loadLocalUsers();
      final idx = users.indexWhere((u) => u.id == user.id);
      if (idx >= 0) {
        users[idx] = user;
      } else {
        users.add(user);
      }
      await _saveUsersList(users);
    } catch (e) {
      debugPrint('_upsertLocalUser failed: $e');
    }
  }

  /// Removes known fake/mock user IDs from local SharedPreferences storage.
  static const List<String> _knownMockIds = [
    'mock_1', 'mock_2', 'mock_3', 'mock_4', 'mock_5', 'mock_6', 'mock_7',
    'default_id_1',
  ];

  Future<void> purgeOldMockUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? usersJson = prefs.getString(_usersKey);
      if (usersJson == null || usersJson.isEmpty) return;
      final List<dynamic> decoded = jsonDecode(usersJson);
      final cleaned = decoded
          .map((j) => j as Map<String, dynamic>)
          .where((u) => !_knownMockIds.contains(u['id'] as String? ?? ''))
          .toList();
      if (cleaned.length != decoded.length) {
        await prefs.setString(_usersKey, jsonEncode(cleaned));
        debugPrint("Purged ${decoded.length - cleaned.length} old mock users from local storage.");
      }
    } catch (e) {
      debugPrint("purgeOldMockUsers failed: $e");
    }
  }

  /// Saves the full user list to SharedPreferences
  Future<void> _saveUsersList(List<UserModel> users) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(users.map((u) => u.toJson()).toList());
    await prefs.setString(_usersKey, encoded);
  }


  /// Authenticate a user by email and password (Firebase Auth with local fallback)
  Future<UserModel?> authenticate(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    final isAdminEmail = cleanEmail == 'admin@gym.com' || cleanEmail == 'admin@gymapp.com' || cleanEmail == 'admin@ggyme.com';

    if (_isFirebaseEnabled) {
      try {
        // Sign in with Firebase Authentication
        final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        final uid = userCredential.user?.uid;
        final authEmail = userCredential.user?.email ?? cleanEmail;
        if (uid != null) {
          final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
          if (doc.exists) {
            final user = UserModel.fromJson(doc.data()!);
            // Dual-write to local so leaderboard works without Firestore list queries
            await _upsertLocalUser(user);
            await saveActiveSession(uid);
            return user;
          } else {
            // Firebase Auth başarılı ama Firestore dokümanı yok.
            // Admin veya normal kullanıcı için otomatik oluştur.
            final isAdmin = isAdminEmail;
            final recoveredUser = UserModel(
              id: uid,
              username: isAdmin
                  ? 'Süper Admin'
                  : (userCredential.user?.displayName?.isNotEmpty == true
                      ? userCredential.user!.displayName!
                      : authEmail.split('@').first),
              email: authEmail,
              password: password,
              points: 0,
              rank: isAdmin ? 'Yönetici' : 'Başlangıç',
              isVip: isAdmin,
              isAdmin: isAdmin,
              streakDays: 0,
            );
            try {
              await FirebaseFirestore.instance.collection('users').doc(uid).set({
                ...recoveredUser.toJson(),
                'lastProfileUpdate': DateTime.now().toIso8601String(),
              });
            } catch (e) {
              debugPrint("Firestore write failed for recovered user: $e");
            }
            await _upsertLocalUser(recoveredUser);
            await saveActiveSession(uid);
            return recoveredUser;
          }
        }
      } catch (e) {
        debugPrint("Firebase Auth signin failed: $e");

        // Failsafe Bypass: If it's an admin email, try to register it on Firebase first so they get authenticated!
        if (isAdminEmail) {
          try {
            debugPrint("Admin user not found in Firebase Auth. Attempting auto-registration...");
            final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
              email: cleanEmail,
              password: password,
            );
            final uid = userCredential.user?.uid;
            if (uid != null) {
              final newAdmin = UserModel(
                id: uid,
                username: 'Süper Admin',
                email: cleanEmail,
                password: password,
                points: 0,
                rank: 'Yönetici',
                isVip: true,
                isAdmin: true,
              );
              try {
                await FirebaseFirestore.instance.collection('users').doc(uid).set({
                  ...newAdmin.toJson(),
                  'lastProfileUpdate': DateTime.now().toIso8601String(),
                });
              } catch (writeErr) {
                debugPrint("Admin Firestore document write failed: $writeErr");
              }
              await _upsertLocalUser(newAdmin);
              await saveActiveSession(uid);
              return newAdmin;
            }
          } catch (regErr) {
            debugPrint("Admin auto-registration failed (perhaps already exists or network error): $regErr");
          }

          debugPrint("Admin email detected, trying local fallback authentication...");
          final localUsers = await loadAllUsers();
          for (var user in localUsers) {
            if (user.email.toLowerCase() == cleanEmail && user.password == password) {
              await saveActiveSession(user.id);
              return user;
            }
          }
          // If no admin user exists in local database with this password, let's create one locally!
          final localAdmin = UserModel(
            id: 'admin_local_${DateTime.now().millisecondsSinceEpoch}',
            username: 'Süper Admin',
            email: cleanEmail,
            password: password,
            points: 0,
            rank: 'Yönetici',
            isVip: true,
            isAdmin: true,
          );
          localUsers.add(localAdmin);
          await _saveUsersList(localUsers);
          await saveActiveSession(localAdmin.id);
          return localAdmin;
        }

        throw Exception("E-posta veya şifre hatalı. Lütfen tekrar deneyin.");
      }
    }

    // SharedPreferences Fallback
    final users = await loadAllUsers();
    for (var user in users) {
      if (user.email.toLowerCase() == cleanEmail && user.password == password) {
        await saveActiveSession(user.id);
        return user;
      }
    }

    // Failsafe local bypass for admin email offline
    if (isAdminEmail) {
      final localAdmin = UserModel(
        id: 'admin_local_${DateTime.now().millisecondsSinceEpoch}',
        username: 'Süper Admin',
        email: cleanEmail,
        password: password,
        points: 0,
        rank: 'Yönetici',
        isVip: true,
        isAdmin: true,
      );
      await _upsertLocalUser(localAdmin);
      await saveActiveSession(localAdmin.id);
      return localAdmin;
    }

    return null;
  }

  /// Creates a new user profile (Firebase Auth and Firestore with local fallback)
  Future<UserModel> registerUser(String username, String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    final isAdminEmail = cleanEmail == 'admin@gym.com' || cleanEmail == 'admin@gymapp.com' || cleanEmail == 'admin@ggyme.com';

    if (_isFirebaseEnabled) {
      try {
        // 1. Create account in Firebase Auth
        final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        final uid = userCredential.user?.uid;
        if (uid != null) {
          final newUser = UserModel(
            id: uid,
            username: username.trim(),
            email: cleanEmail,
            password: password,
            points: 0,
            rank: isAdminEmail ? 'Yönetici' : 'Başlangıç',
            isVip: isAdminEmail,
            isAdmin: isAdminEmail,
            streakDays: 0,
            maxDailyExercises: 5,
            maxDailyTimeMinutes: 45,
          );

          // 2. Save to Cloud Firestore
          try {
            await FirebaseFirestore.instance.collection('users').doc(uid).set({
              ...newUser.toJson(),
              'lastProfileUpdate': DateTime.now().toIso8601String(),
            });
          } catch (firestoreErr) {
            debugPrint("Firestore write failed (rules?): $firestoreErr");
          }

          // 3. ALWAYS also save to local SharedPreferences (leaderboard fallback)
          await _upsertLocalUser(newUser);
          await saveActiveSession(uid);
          return newUser;
        }
      } catch (e) {
        debugPrint("Firebase Auth registration failed: $e");

        // Failsafe Bypass for admin email
        if (isAdminEmail) {
          debugPrint("Bypassing Firebase registration failure for Admin...");
          final users = await _loadLocalUsers();
          final existing = users.where((u) => u.email.toLowerCase() == cleanEmail).toList();
          if (existing.isNotEmpty) {
            final updated = existing.first.copyWith(password: password);
            await _upsertLocalUser(updated);
            await saveActiveSession(updated.id);
            return updated;
          }
          final localAdmin = UserModel(
            id: 'admin_local_${DateTime.now().millisecondsSinceEpoch}',
            username: username.trim(),
            email: cleanEmail,
            password: password,
            points: 0,
            rank: 'Yönetici',
            isVip: true,
            isAdmin: true,
          );
          await _upsertLocalUser(localAdmin);
          await saveActiveSession(localAdmin.id);
          return localAdmin;
        }

        throw Exception("Kayıt oluşturulamadı: ${e.toString().split(']').last.trim()}");
      }
    }

    // SharedPreferences only fallback (no Firebase)
    final users = await _loadLocalUsers();
    final emailExists = users.any((u) => u.email.toLowerCase() == cleanEmail);
    if (emailExists) {
      throw Exception('Bu e-posta adresiyle kayıtlı bir hesap zaten var.');
    }

    final newUser = UserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      username: username.trim(),
      email: cleanEmail,
      password: password,
      points: 0,
      rank: isAdminEmail ? 'Yönetici' : 'Başlangıç',
      isVip: isAdminEmail,
      isAdmin: isAdminEmail,
      streakDays: 0,
      maxDailyExercises: 5,
      maxDailyTimeMinutes: 45,
    );

    await _upsertLocalUser(newUser);
    await saveActiveSession(newUser.id);
    return newUser;
  }

  /// Updates an existing user's data with 24-hour update limitation
  Future<void> saveUser(UserModel updatedUser) async {
    if (_isFirebaseEnabled) {
      try {
        final docRef = FirebaseFirestore.instance.collection('users').doc(updatedUser.id);
        final doc = await docRef.get();
        String? lastUpdateStr;
        bool isProfileInfoChanged = false;

        if (doc.exists) {
          final currentData = doc.data()!;
          final oldUsername = currentData['username'] as String? ?? '';
          final oldEmail = currentData['email'] as String? ?? '';
          lastUpdateStr = currentData['lastProfileUpdate'] as String?;

          if (oldUsername != updatedUser.username || oldEmail != updatedUser.email) {
            isProfileInfoChanged = true;
          }
        }

        Map<String, dynamic> updateData = updatedUser.toJson();

        if (isProfileInfoChanged && lastUpdateStr != null) {
          final lastUpdate = DateTime.parse(lastUpdateStr);
          final difference = DateTime.now().difference(lastUpdate);

          if (difference < const Duration(hours: 24)) {
            final remainingMinutes = 1440 - difference.inMinutes;
            final remainingHours = remainingMinutes ~/ 60;
            final remainingMins = remainingMinutes % 60;
            throw Exception(
              "Profil bilgilerinizi günde yalnızca 1 defa değiştirebilirsiniz. "
              "Lütfen ${remainingHours > 0 ? '$remainingHours saat ' : ''}$remainingMins dakika sonra tekrar deneyin."
            );
          }
          // Update timestamp to now since the profile was successfully changed!
          updateData['lastProfileUpdate'] = DateTime.now().toIso8601String();
        } else if (lastUpdateStr != null) {
          // Retain the existing timestamp
          updateData['lastProfileUpdate'] = lastUpdateStr;
        } else {
          updateData['lastProfileUpdate'] = DateTime.now().subtract(const Duration(days: 2)).toIso8601String();
        }

        await docRef.set(updateData, SetOptions(merge: true));
        return;
      } catch (e) {
        debugPrint("Firestore save failed: $e");
        if (e.toString().contains(" yalnızca 1 defa")) {
          rethrow;
        }
      }
    }

    // SharedPreferences Fallback with 24h Lock
    final users = await loadAllUsers();
    final index = users.indexWhere((u) => u.id == updatedUser.id);

    if (index != -1) {
      final prefs = await SharedPreferences.getInstance();
      final String? lastUpdateStr = prefs.getString('local_profile_update_${updatedUser.id}');
      final oldUser = users[index];
      bool isProfileInfoChanged = oldUser.username != updatedUser.username || oldUser.email != updatedUser.email;

      if (isProfileInfoChanged && lastUpdateStr != null) {
        final lastUpdate = DateTime.parse(lastUpdateStr);
        final difference = DateTime.now().difference(lastUpdate);

        if (difference < const Duration(hours: 24)) {
          final remainingMinutes = 1440 - difference.inMinutes;
          final remainingHours = remainingMinutes ~/ 60;
          final remainingMins = remainingMinutes % 60;
          throw Exception(
            "Profil bilgilerinizi günde yalnızca 1 defa değiştirebilirsiniz. "
            "Lütfen ${remainingHours > 0 ? '$remainingHours saat ' : ''}$remainingMins dakika sonra tekrar deneyin."
          );
        }
        await prefs.setString('local_profile_update_${updatedUser.id}', DateTime.now().toIso8601String());
      } else if (isProfileInfoChanged) {
        await prefs.setString('local_profile_update_${updatedUser.id}', DateTime.now().toIso8601String());
      }

      users[index] = updatedUser;
      await _saveUsersList(users);
    }
  }

  /// Deletes a user profile (Firebase + SharedPreferences fallback)
  Future<void> deleteUser(String id) async {
    if (_isFirebaseEnabled) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(id).delete();
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null && currentUser.uid == id) {
          await currentUser.delete();
        }
      } catch (e) {
        debugPrint("Firebase profile deletion failed: $e");
      }
    }

    final users = await loadAllUsers();
    users.removeWhere((u) => u.id == id);
    await _saveUsersList(users);
    
    final currentSessionId = await getActiveSession();
    if (currentSessionId == id) {
      await clearActiveSession();
    }
  }

  /// Remembers the logged-in user ID
  Future<void> saveActiveSession(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, userId);
  }

  /// Gets the currently remembered logged-in user ID
  Future<String?> getActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionKey);
  }

  /// Clears active session during logout or deletion
  Future<void> clearActiveSession() async {
    if (_isFirebaseEnabled) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (e) {
        debugPrint("Firebase logout failed: $e");
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
