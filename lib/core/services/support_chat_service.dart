import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'user_auth_service.dart';

class SupportChatService {
  static final SupportChatService instance = SupportChatService._internal();
  SupportChatService._internal() {
    _initFallbacks();
  }

  bool _useLocalFallback = false;

  bool get _isFirebaseEnabled {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  bool get _shouldUseFirebase {
    return _isFirebaseEnabled && !_useLocalFallback;
  }

  // --- Fallback Local Data Store (for offline / non-Firebase mode) ---
  final List<Map<String, dynamic>> _localChats = [];
  final Map<String, List<Map<String, dynamic>>> _localMessages = {};
  final List<Map<String, dynamic>> _localReports = [];

  final StreamController<List<Map<String, dynamic>>> _chatsController = StreamController.broadcast(sync: true);
  final Map<String, StreamController<List<Map<String, dynamic>>>> _messagesControllers = {};
  final StreamController<List<Map<String, dynamic>>> _reportsController = StreamController.broadcast(sync: true);

  void _initFallbacks() {
    // No seed data — only real user interactions will appear in support chats and reports.
    _notifyChats();
    _notifyReports();
  }

  void _notifyChats() {
    _localChats.sort((a, b) => b['lastMessageTime'].toString().compareTo(a['lastMessageTime'].toString()));
    _chatsController.add(List.from(_localChats));
  }

  void _notifyMessages(String chatId) {
    if (!_messagesControllers.containsKey(chatId)) {
      _messagesControllers[chatId] = StreamController.broadcast(sync: true);
    }
    final msgs = _localMessages[chatId] ?? [];
    msgs.sort((a, b) => a['timestamp'].toString().compareTo(b['timestamp'].toString()));
    _messagesControllers[chatId]!.add(List.from(msgs));
  }

  void _notifyReports() {
    _localReports.sort((a, b) => b['timestamp'].toString().compareTo(a['timestamp'].toString()));
    _reportsController.add(List.from(_localReports));
  }

  // ==========================================
  // 💬 CHAT CHANNELS METHODS
  // ==========================================

  /// Send support message
  Future<void> sendMessage(String chatId, String senderId, String username, String text, bool senderIsAdmin) async {
    final now = DateTime.now();

    if (_shouldUseFirebase) {
      try {
        final chatRef = FirebaseFirestore.instance.collection('support_chats').doc(chatId);
        final messagesRef = chatRef.collection('messages');

        // Use Future.wait with a 2-second timeout instead of hanging transactions!
        await Future.wait([
          messagesRef.add({
            'senderId': senderId,
            'username': username,
            'message': text,
            'timestamp': FieldValue.serverTimestamp(),
          }).timeout(const Duration(seconds: 2)),

          chatRef.set({
            'id': chatId,
            'userId': senderIsAdmin ? chatId : senderId,
            'username': username,
            'lastMessage': text,
            'lastMessageTime': FieldValue.serverTimestamp(),
            'unreadByAdmin': !senderIsAdmin,
            'unreadByUser': senderIsAdmin,
          }, SetOptions(merge: true)).timeout(const Duration(seconds: 2)),
        ]);
        return;
      } catch (e) {
        debugPrint("Firestore sendMessage failed or timed out: $e. Falling back to local messaging!");
        _useLocalFallback = true;
      }
    }

    // Local Fallback Mode
    if (!_localMessages.containsKey(chatId)) {
      _localMessages[chatId] = [];
    }

    _localMessages[chatId]!.add({
      'senderId': senderId,
      'username': username,
      'message': text,
      'timestamp': now.toIso8601String(),
    });

    final roomIdx = _localChats.indexWhere((c) => c['id'] == chatId);
    final roomData = {
      'id': chatId,
      'userId': senderIsAdmin ? chatId : senderId,
      'username': senderIsAdmin ? _localChats.firstWhere((c) => c['id'] == chatId, orElse: () => {'username': username})['username'] : username,
      'lastMessage': text,
      'lastMessageTime': now.toIso8601String(),
      'unreadByAdmin': !senderIsAdmin,
      'unreadByUser': senderIsAdmin,
    };

    if (roomIdx != -1) {
      _localChats[roomIdx] = roomData;
    } else {
      _localChats.add(roomData);
    }

    _notifyMessages(chatId);
    _notifyChats();
  }

  /// Streams list of active chats (For Admin Panel)
  Stream<List<Map<String, dynamic>>> streamChats() {
    final controller = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    StreamSubscription? sub;
    
    controller.onListen = () {
      // Seed immediately with local chats to prevent any loading spinners!
      controller.add(List.from(_localChats));

      if (_shouldUseFirebase) {
        try {
          sub = FirebaseFirestore.instance
              .collection('support_chats')
              .orderBy('lastMessageTime', descending: true)
              .snapshots()
              .listen(
            (snapshot) {
              controller.add(snapshot.docs.map((doc) => doc.data()).toList());
            },
            onError: (error) {
              debugPrint("Firestore streamChats error: $error. Falling back to local!");
              _useLocalFallback = true;
              controller.add(List.from(_localChats));
              sub?.cancel();
              sub = _chatsController.stream.listen((localRooms) {
                controller.add(localRooms);
              });
              _notifyChats();
            },
          );
        } catch (e) {
          debugPrint("Firestore streamChats trigger fail: $e. Falling back to local!");
          _useLocalFallback = true;
          controller.add(List.from(_localChats));
        }
      } else {
        // Pipe local controller
        sub = _chatsController.stream.listen((localRooms) {
          controller.add(localRooms);
        });
        _notifyChats();
      }
    };
    
    controller.onCancel = () {
      sub?.cancel();
    };
    
    return controller.stream;
  }

  /// Streams active messages inside a chat room (For Chat Panel)
  Stream<List<Map<String, dynamic>>> streamMessages(String chatId) {
    final controller = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    StreamSubscription? sub;

    controller.onListen = () {
      // Seed immediately with local messages so the chat is loaded instantly!
      controller.add(_localMessages[chatId] ?? []);

      if (_shouldUseFirebase) {
        try {
          sub = FirebaseFirestore.instance
              .collection('support_chats')
              .doc(chatId)
              .collection('messages')
              .orderBy('timestamp', descending: false)
              .snapshots()
              .listen(
            (snapshot) {
              final msgs = snapshot.docs.map((doc) {
                final data = doc.data();
                final timestamp = data['timestamp'];
                String timeStr = DateTime.now().toIso8601String();
                if (timestamp is Timestamp) {
                  timeStr = timestamp.toDate().toIso8601String();
                }
                return {
                  'senderId': data['senderId'] as String,
                  'username': data['username'] as String,
                  'message': data['message'] as String,
                  'timestamp': timeStr,
                };
              }).toList();
              controller.add(msgs);
            },
            onError: (error) {
              debugPrint("Firestore streamMessages error: $error. Falling back to local!");
              _useLocalFallback = true;
              controller.add(_localMessages[chatId] ?? []);
              sub?.cancel();
              _messagesControllers.putIfAbsent(chatId, () => StreamController.broadcast(sync: true));
              sub = _messagesControllers[chatId]!.stream.listen((localMsgs) {
                controller.add(localMsgs);
              });
              _notifyMessages(chatId);
            },
          );
        } catch (e) {
          debugPrint("Firestore streamMessages trigger fail: $e. Using local fallback.");
          _useLocalFallback = true;
          controller.add(_localMessages[chatId] ?? []);
        }
      } else {
        // Pipe local messages controller
        _messagesControllers.putIfAbsent(chatId, () => StreamController.broadcast(sync: true));
        sub = _messagesControllers[chatId]!.stream.listen((localMsgs) {
          controller.add(localMsgs);
        });
        _notifyMessages(chatId);
      }
    };

    controller.onCancel = () {
      sub?.cancel();
    };

    return controller.stream;
  }

  /// Reset notification counts
  Future<void> markAsRead(String chatId, bool isAdmin) async {
    if (_shouldUseFirebase) {
      try {
        await FirebaseFirestore.instance.collection('support_chats').doc(chatId).update({
          if (isAdmin) 'unreadByAdmin': false,
          if (!isAdmin) 'unreadByUser': false,
        }).timeout(const Duration(seconds: 2));
        return;
      } catch (e) {
        debugPrint("Firestore markAsRead failed: $e. Using local!");
        _useLocalFallback = true;
      }
    }

    final idx = _localChats.indexWhere((c) => c['id'] == chatId);
    if (idx != -1) {
      if (isAdmin) _localChats[idx]['unreadByAdmin'] = false;
      if (!isAdmin) _localChats[idx]['unreadByUser'] = false;
      _notifyChats();
    }
  }

  // ==========================================
  // 🚨 REPORT & MODERATION SYSTEM METHODS
  // ==========================================

  /// Submit an unfair competition report
  Future<void> submitReport({
    required String reportedId,
    required String reportedName,
    required String reporterId,
    required String reporterName,
    required String reason,
    required String details,
  }) async {
    final now = DateTime.now();

    if (_shouldUseFirebase) {
      try {
        await FirebaseFirestore.instance.collection('reports').add({
          'reporterId': reporterId,
          'reporterUsername': reporterName,
          'reportedId': reportedId,
          'reportedUsername': reportedName,
          'reason': reason,
          'details': details,
          'timestamp': FieldValue.serverTimestamp(),
          'status': 'pending',
        }).timeout(const Duration(seconds: 2));
        return;
      } catch (e) {
        debugPrint("Firestore submitReport failed: $e. Using local!");
        _useLocalFallback = true;
      }
    }

    _localReports.add({
      'id': 'rep_${now.millisecondsSinceEpoch}',
      'reporterId': reporterId,
      'reporterUsername': reporterName,
      'reportedId': reportedId,
      'reportedUsername': reportedName,
      'reason': reason,
      'details': details,
      'timestamp': now.toIso8601String(),
      'status': 'pending',
    });
    _notifyReports();
  }

  /// Streams active moderation reports
  Stream<List<Map<String, dynamic>>> streamReports() {
    final controller = StreamController<List<Map<String, dynamic>>>.broadcast(sync: true);
    StreamSubscription? sub;

    controller.onListen = () {
      // Seed immediately with local reports
      controller.add(List.from(_localReports));

      if (_shouldUseFirebase) {
        try {
          sub = FirebaseFirestore.instance
              .collection('reports')
              .orderBy('timestamp', descending: true)
              .snapshots()
              .listen(
            (snapshot) {
              final reps = snapshot.docs.map((doc) {
                final data = doc.data();
                final t = data['timestamp'];
                String timeStr = DateTime.now().toIso8601String();
                if (t is Timestamp) {
                  timeStr = t.toDate().toIso8601String();
                }
                return {
                  'id': doc.id,
                  'reporterId': data['reporterId'] as String? ?? '',
                  'reporterUsername': data['reporterUsername'] as String? ?? '',
                  'reportedId': data['reportedId'] as String? ?? '',
                  'reportedUsername': data['reportedUsername'] as String? ?? '',
                  'reason': data['reason'] as String? ?? '',
                  'details': data['details'] as String? ?? '',
                  'timestamp': timeStr,
                  'status': data['status'] as String? ?? 'pending',
                };
              }).toList();
              controller.add(reps);
            },
            onError: (error) {
              debugPrint("Firestore streamReports error: $error. Falling back to local!");
              _useLocalFallback = true;
              controller.add(List.from(_localReports));
              sub?.cancel();
              sub = _reportsController.stream.listen((localReps) {
                controller.add(localReps);
              });
              _notifyReports();
            },
          );
        } catch (e) {
          debugPrint("Firestore streamReports trigger fail: $e. Falling back to local!");
          _useLocalFallback = true;
          controller.add(List.from(_localReports));
        }
      } else {
        // Pipe local reports controller
        sub = _reportsController.stream.listen((localReps) {
          controller.add(localReps);
        });
        _notifyReports();
      }
    };

    controller.onCancel = () {
      sub?.cancel();
    };

    return controller.stream;
  }

  /// Dismiss / Delete report
  Future<void> resolveReport(String reportId) async {
    if (_shouldUseFirebase) {
      try {
        await FirebaseFirestore.instance.collection('reports').doc(reportId).delete().timeout(const Duration(seconds: 2));
        return;
      } catch (e) {
        debugPrint("Firestore resolveReport failed: $e. Using local!");
        _useLocalFallback = true;
      }
    }

    _localReports.removeWhere((r) => r['id'] == reportId);
    _notifyReports();
  }

  /// Reset target user points to 0
  Future<void> resetUserPoints(String userId) async {
    if (_shouldUseFirebase) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).update({
          'points': 0,
        }).timeout(const Duration(seconds: 2));
        return;
      } catch (e) {
        debugPrint("Firestore resetUserPoints failed: $e. Using local!");
        _useLocalFallback = true;
      }
    }
    debugPrint("Offline: reset user points for $userId");
  }

  /// Permanently suspend / ban a cheating user
  Future<void> banUser(String userId) async {
    if (_shouldUseFirebase) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).update({
          'isBanned': true,
        }).timeout(const Duration(seconds: 2));
        return;
      } catch (e) {
        debugPrint("Firestore banUser failed: $e. Using local!");
        _useLocalFallback = true;
      }
    }
    debugPrint("Offline: banned user $userId");
  }

  // --- Dynamic Lottery Fields & Methods ---
  Map<String, dynamic>? _localLottery;
  final StreamController<Map<String, dynamic>?> _lotteryController = StreamController.broadcast(sync: true);

  /// Streams the current drawn lottery status
  Stream<Map<String, dynamic>?> streamLottery() {
    final controller = StreamController<Map<String, dynamic>?>.broadcast(sync: true);
    StreamSubscription? sub;

    controller.onListen = () {
      // Seed immediately with local lottery
      controller.add(_localLottery);

      if (_shouldUseFirebase) {
        try {
          sub = FirebaseFirestore.instance
              .collection('lottery')
              .doc('current')
              .snapshots()
              .listen(
            (doc) {
              controller.add(doc.exists ? doc.data() : null);
            },
            onError: (error) {
              debugPrint("Firestore streamLottery error: $error. Falling back to local!");
              _useLocalFallback = true;
              controller.add(_localLottery);
              sub?.cancel();
              sub = _lotteryController.stream.listen((localLott) {
                controller.add(localLott);
              });
              _lotteryController.add(_localLottery);
            },
          );
        } catch (e) {
          debugPrint("Firestore streamLottery trigger fail: $e. Falling back to local!");
          _useLocalFallback = true;
          controller.add(_localLottery);
        }
      } else {
        // Pipe local lottery controller
        sub = _lotteryController.stream.listen((localLott) {
          controller.add(localLott);
        });
        _lotteryController.add(_localLottery);
      }
    };

    controller.onCancel = () {
      sub?.cancel();
    };

    return controller.stream;
  }

  /// Reset the drawn lottery (Clear current winner)
  Future<void> resetLottery() async {
    if (_shouldUseFirebase) {
      try {
        await FirebaseFirestore.instance.collection('lottery').doc('current').delete().timeout(const Duration(seconds: 2));
        return;
      } catch (e) {
        debugPrint("Firestore resetLottery failed: $e. Falling back to local!");
        _useLocalFallback = true;
      }
    }
    _localLottery = null;
    _lotteryController.add(null);
  }

  /// Perform active lottery draw selecting a random eligible winner
  Future<Map<String, dynamic>?> drawLottery(String prize) async {
    final users = await UserAuthService.instance.loadAllUsers();

    // Filter eligible candidates: points >= 1000 and standard users (not admins)
    var candidates = users.where((u) => u.points >= 1000 && !u.isAdmin && !u.isBanned).toList();

    // Smart Fallback for testing: if no 1000+ points user exists, draw from points > 0 users
    if (candidates.isEmpty) {
      candidates = users.where((u) => u.points > 0 && !u.isAdmin && !u.isBanned).toList();
    }
    // Smart Fallback 2: draw from any standard users (except guest)
    if (candidates.isEmpty) {
      candidates = users.where((u) => !u.isAdmin && !u.isBanned && u.id != 'guest').toList();
    }

    if (candidates.isEmpty) {
      return null;
    }

    // Select random winner
    final winner = candidates[math.Random().nextInt(candidates.length)];
    final now = DateTime.now();

    final result = {
      'winnerId': winner.id,
      'winnerUsername': winner.username,
      'prize': prize,
      'drawTime': now.toIso8601String(),
    };

    if (_shouldUseFirebase) {
      try {
        await FirebaseFirestore.instance.collection('lottery').doc('current').set({
          'winnerId': winner.id,
          'winnerUsername': winner.username,
          'prize': prize,
          'drawTime': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 2));
        return result;
      } catch (e) {
        debugPrint("Firestore drawLottery failed: $e. Falling back to local!");
        _useLocalFallback = true;
      }
    }

    _localLottery = result;
    _lotteryController.add(result);
    return result;
  }
}
