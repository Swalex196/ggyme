import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/services/user_auth_service.dart';
import '../../../core/services/support_chat_service.dart';
import '../../../shared/models/user_model.dart';
import '../../../shared/providers/user_provider.dart';
import '../../../shared/widgets/user_avatar.dart';

import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TopFragScreen extends ConsumerStatefulWidget {
  const TopFragScreen({super.key});

  @override
  ConsumerState<TopFragScreen> createState() => _TopFragScreenState();
}

class _TopFragScreenState extends ConsumerState<TopFragScreen>
    with SingleTickerProviderStateMixin {
  List<UserModel> _allUsers = [];
  bool _isLoading = true;
  late AnimationController _animController;
  StreamSubscription<QuerySnapshot>? _leaderboardSubscription;
  Timer? _countdownTimer;
  String _timeRemaining = "";

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _setupLeaderboardListener();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _leaderboardSubscription?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _updateTimeRemaining();
    _countdownTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        setState(() {
          _updateTimeRemaining();
        });
      }
    });
  }

  void _updateTimeRemaining() {
    final now = DateTime.now();
    // End of the current month calculation
    final endOfMonth = DateTime(now.year, now.month + 1, 1).subtract(const Duration(seconds: 1));
    final diff = endOfMonth.difference(now);

    if (diff.isNegative) {
      _timeRemaining = "Süre Doldu!";
    } else {
      final days = diff.inDays;
      final hours = diff.inHours % 24;
      final minutes = diff.inMinutes % 60;
      _timeRemaining = "${days}g ${hours}s ${minutes}d";
    }
  }

  void _setupLeaderboardListener() {
    _leaderboardSubscription?.cancel();
    try {
      if (Firebase.apps.isNotEmpty) {
        setState(() => _isLoading = true);
        _leaderboardSubscription = FirebaseFirestore.instance
            .collection('users')
            .orderBy('points', descending: true)
            .snapshots()
            .listen((snapshot) {
          final users = snapshot.docs
              .map((doc) => UserModel.fromJson(doc.data()))
              .where((u) => !u.isAdmin && !u.isBanned && u.id != 'guest')
              .toList();
          if (mounted) {
            setState(() {
              _allUsers = users;
              _isLoading = false;
            });
            _animController.forward(from: 0);
          }
        }, onError: (e) {
          debugPrint("Firestore stream error, falling back: $e");
          _loadLeaderboardFallback();
        });
        return;
      }
    } catch (e) {
      debugPrint("Firebase not active, falling back: $e");
    }
    _loadLeaderboardFallback();
  }

  Future<void> _loadLeaderboardFallback() async {
    setState(() => _isLoading = true);
    final allUsers = await UserAuthService.instance.loadAllUsers();
    final users = allUsers
        .where((u) => !u.isAdmin && !u.isBanned && u.id != 'guest')
        .toList()
      ..sort((a, b) => b.points.compareTo(a.points));
    if (mounted) {
      setState(() {
        _allUsers = users;
        _isLoading = false;
      });
      _animController.forward(from: 0);
    }
  }

  Future<void> _loadLeaderboard() async {
    _setupLeaderboardListener();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final currentUser = ref.watch(userProvider);
    final bgColor = theme.backgroundColor;
    final primaryColor = theme.primaryColor;
    final secondaryColor = theme.secondaryColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadLeaderboard,
          color: primaryColor,
          backgroundColor: theme.cardColor,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '🏆 Top Frag',
                              style: GoogleFonts.poppins(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: theme.textColor,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Text(
                              'En çok puan kazanan oyuncular',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _loadLeaderboard,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: primaryColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Icon(
                            Icons.refresh_rounded,
                            color: primaryColor,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              if (!_isLoading)
                SliverToBoxAdapter(
                  child: _buildRewardPoolCard(theme, primaryColor, secondaryColor, currentUser),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),

              // Top 3 Podium
              if (!_isLoading && _allUsers.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _buildPodium(
                      theme: theme,
                      primaryColor: primaryColor,
                      secondaryColor: secondaryColor,
                      currentUserId: currentUser.id,
                    ),
                  ),
                ),

              // Rank list header and spacing
              if (!_isLoading && _allUsers.length > 3) ...[
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      children: [
                        Container(
                          width: 3,
                          height: 16,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [primaryColor, secondaryColor],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Tüm Sıralama',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.textColor,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ] else if (!_isLoading && _allUsers.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],

              // Rank list (position 4 and beyond)
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_allUsers.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.leaderboard_rounded,
                            size: 64,
                            color: theme.subtextColor.withValues(alpha: 0.4)),
                        const SizedBox(height: 16),
                        Text(
                          'Henüz oyuncu yok.',
                          style: TextStyle(color: theme.subtextColor),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final idx = i + 3; // starts from position 4 (index 3)
                        if (idx >= _allUsers.length) return null;
                        final user = _allUsers[idx];
                        final isMe = user.id == currentUser.id;

                        return TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: Duration(milliseconds: 400 + i * 60),
                          curve: Curves.easeOutCubic,
                          builder: (context, val, child) {
                            return Transform.translate(
                              offset: Offset(0, 30 * (1 - val)),
                              child: Opacity(opacity: val, child: child),
                            );
                          },
                          child: _buildRankRow(
                            rank: idx + 1,
                            user: user,
                            isMe: isMe,
                            primaryColor: primaryColor,
                            theme: theme,
                          ),
                        );
                      },
                      childCount:
                          (_allUsers.length - 3).clamp(0, _allUsers.length),
                    ),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPodium({
    required AppThemeState theme,
    required Color primaryColor,
    required Color secondaryColor,
    required String currentUserId,
  }) {
    final top3 = _allUsers.take(3).toList();

    // Reorder for visual podium: 2nd, 1st, 3rd
    Widget? firstPlace =
        top3.isNotEmpty ? _buildPodiumCard(0, top3[0], theme, primaryColor, secondaryColor, currentUserId) : null;
    Widget? secondPlace =
        top3.length > 1 ? _buildPodiumCard(1, top3[1], theme, primaryColor, secondaryColor, currentUserId) : null;
    Widget? thirdPlace =
        top3.length > 2 ? _buildPodiumCard(2, top3[2], theme, primaryColor, secondaryColor, currentUserId) : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (secondPlace != null) Expanded(child: secondPlace),
        if (firstPlace != null) Expanded(child: firstPlace),
        if (thirdPlace != null) Expanded(child: thirdPlace),
      ],
    );
  }

  Widget _buildPodiumCard(
    int rank,
    UserModel user,
    AppThemeState theme,
    Color primaryColor,
    Color secondaryColor,
    String currentUserId,
  ) {
    final isFirst = rank == 0;
    final isMe = user.id == currentUserId;

    final medals = ['🥇', '🥈', '🥉'];
    final heights = [185.0, 150.0, 135.0];
    final gradients = [
      [const Color(0xFFFFD700), const Color(0xFFFF8C00)],
      [const Color(0xFFE8E8E8), const Color(0xFFB0B0B0)],
      [const Color(0xFFCD7F32), const Color(0xFF8B4513)],
    ];

    return GestureDetector(
      onTap: () => _showPublicProfileSheet(context, user, isMe, primaryColor, theme),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: Duration(milliseconds: 600 + rank * 100),
        curve: Curves.easeOutBack,
        builder: (context, val, child) {
          return Transform.scale(scale: val, child: child);
        },
        child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradients[rank],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: gradients[rank][0].withValues(alpha: 0.35),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: Text(
              rank == 0 ? '👑 #1' : '#${rank + 1}',
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: rank == 0 ? Colors.black : (rank == 1 ? Colors.black87 : Colors.white),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.all(12),
            height: heights[rank],
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  user.isVip 
                      ? const Color(0xFFFFD700).withValues(alpha: isMe ? 0.35 : 0.22)
                      : gradients[rank][0].withValues(alpha: isMe ? 0.35 : 0.18),
                  user.isVip
                      ? const Color(0xFFFFA500).withValues(alpha: isMe ? 0.2 : 0.1)
                      : gradients[rank][1].withValues(alpha: isMe ? 0.2 : 0.08),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(isFirst ? 24 : 20)),
              border: Border.all(
                color: user.isVip
                    ? const Color(0xFFFFD700).withValues(alpha: 0.7)
                    : (isMe
                        ? primaryColor.withValues(alpha: 0.5)
                        : gradients[rank][0].withValues(alpha: 0.3)),
                width: isMe || user.isVip ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Profile photo / avatar
                UserAvatar(
                  photoUrl: user.photoUrl,
                  username: user.username,
                  primaryColorHex: user.primaryColorHex,
                  secondaryColorHex: user.secondaryColorHex,
                  size: isFirst ? 54 : 44,
                  fontSize: isFirst ? 20 : 16,
                  isVip: user.isVip,
                ),
                const SizedBox(height: 6),
                Text(medals[rank], style: TextStyle(fontSize: isFirst ? 24 : 20)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (user.isVip) const Text('👑 ', style: TextStyle(fontSize: 10)),
                    Flexible(
                      child: Text(
                        user.username,
                        style: GoogleFonts.poppins(
                          fontSize: isFirst ? 11 : 10,
                          fontWeight: FontWeight.w700,
                          color: user.isVip ? const Color(0xFFFFD700) : theme.textColor,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${user.points} P',
                  style: TextStyle(
                    fontSize: 10,
                    color: user.isVip ? const Color(0xFFFFD700) : gradients[rank][0],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isMe)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Sen',
                      style: TextStyle(
                        fontSize: 8,
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildRewardPoolCard(
    AppThemeState theme,
    Color primaryColor,
    Color secondaryColor,
    UserModel currentUser,
  ) {
    final isDark = theme.isDarkMode;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark 
              ? [const Color(0xFF1E1500), const Color(0xFF120E00)]
              : [const Color(0xFFFFFDF0), const Color(0xFFFFF9D6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: isDark ? 0.05 : 0.08),
            blurRadius: 24,
            spreadRadius: 2,
          )
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Colors.amber, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'AYLIK ÖDÜL HAVUZU',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Colors.amber,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer_rounded, color: Colors.redAccent, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      _timeRemaining,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '🏆 Optimum Gold Standard Whey + Shaker',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ay sonunda ilk 3 sıradaki üyelere doğrudan teslim edilir! 1000+ puan barajını geçen tüm VIP üyeler ise sürpriz supplement seti çekilişine katılır.',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white54 : Colors.black54,
              height: 1.4,
            ),
          ),
          const Divider(color: Colors.white12, height: 28, thickness: 1.0),
          _buildParticipationSection(context, theme, primaryColor, secondaryColor, currentUser),
        ],
      ),
    );
  }

  void _showTicketDialog(BuildContext context, UserModel user, AppThemeState theme, Color primaryColor) {
    final ticketCode = "GYM-${user.id.substring(0, 4).toUpperCase()}-${(1234 + user.points).toString()}";

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: StreamBuilder<Map<String, dynamic>?>(
            stream: SupportChatService.instance.streamLottery(),
            builder: (context, snapshot) {
              final lottery = snapshot.data;
              final hasWinner = lottery != null;

              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF151515),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: hasWinner 
                        ? (lottery['winnerId'] == user.id ? Colors.greenAccent.withValues(alpha: 0.4) : Colors.amber.withValues(alpha: 0.3))
                        : Colors.amber.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: hasWinner
                          ? (lottery['winnerId'] == user.id ? Colors.greenAccent.withValues(alpha: 0.08) : Colors.amber.withValues(alpha: 0.08))
                          : Colors.amber.withValues(alpha: 0.08),
                      blurRadius: 40,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasWinner ? Icons.emoji_events_rounded : Icons.stars_rounded,
                      color: hasWinner 
                          ? (lottery['winnerId'] == user.id ? Colors.greenAccent : Colors.amber)
                          : Colors.amber,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      hasWinner ? "ÇEKİLİŞ SONUCU" : "ÇEKİLİŞ BİLETİNİZ",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Winner dynamic banner display!
                    if (hasWinner) ...[
                      if (lottery['winnerId'] == user.id)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.greenAccent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.3)),
                          ),
                          child: const Column(
                            children: [
                              Text(
                                '🎉 TEBRİKLER! KAZANDINIZ!',
                                style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Bu ayın ödül talihlisi siz oldunuz! Kargo adres bilgilerinizi Canlı Destek ekibine ileterek hediyenizi talep edebilirsiniz.',
                                style: TextStyle(color: Colors.white70, fontSize: 10),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.amber.withValues(alpha: 0.25)),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                '🏆 ÇEKİLİŞ TAMAMLANDI!',
                                style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Bu ayın şanslı kazananı: @${lottery['winnerUsername']}\nKatılımınız ve verdiğiniz mücadele için teşekkür ederiz!',
                                style: const TextStyle(color: Colors.white70, fontSize: 10),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                    ] else
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Text(
                          '🎫 Çekilişe katılımınız başarıyla onaylandı! Kazanan yakında açıklanacaktır.',
                          style: TextStyle(color: Colors.white70, fontSize: 10),
                          textAlign: TextAlign.center,
                        ),
                      ),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      decoration: BoxDecoration(
                        color: hasWinner 
                            ? (lottery['winnerId'] == user.id ? Colors.greenAccent.withValues(alpha: 0.03) : Colors.amber.withValues(alpha: 0.03))
                            : Colors.amber.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: hasWinner 
                              ? (lottery['winnerId'] == user.id ? Colors.greenAccent.withValues(alpha: 0.2) : Colors.amber.withValues(alpha: 0.2))
                              : Colors.amber.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "GGYME PRO",
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: hasWinner 
                                      ? (lottery['winnerId'] == user.id ? Colors.greenAccent : Colors.amber)
                                      : Colors.amber,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: hasWinner 
                                      ? (lottery['winnerId'] == user.id ? Colors.greenAccent.withValues(alpha: 0.15) : Colors.amber.withValues(alpha: 0.12))
                                      : Colors.greenAccent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: hasWinner 
                                        ? (lottery['winnerId'] == user.id ? Colors.greenAccent.withValues(alpha: 0.3) : Colors.amber.withValues(alpha: 0.25))
                                        : Colors.greenAccent.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  hasWinner 
                                      ? (lottery['winnerId'] == user.id ? "TALİHLİ" : "TAMAMLANDI")
                                      : "AKTİF KATILIMCI",
                                  style: TextStyle(
                                    fontSize: 8,
                                    color: hasWinner 
                                        ? (lottery['winnerId'] == user.id ? Colors.greenAccent : Colors.amber)
                                        : Colors.greenAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Divider(
                            color: hasWinner 
                                ? (lottery['winnerId'] == user.id ? Colors.greenAccent : Colors.amber)
                                : Colors.amber, 
                            height: 1, 
                            thickness: 0.5,
                          ),
                          const SizedBox(height: 16),
                          _buildTicketInfoRow("Katılımcı", user.username),
                          const SizedBox(height: 8),
                          _buildTicketInfoRow("Mevcut Puan", "${user.points} P"),
                          const SizedBox(height: 8),
                          _buildTicketInfoRow("Çekiliş Dönemi", "Mayıs 2026"),
                          const SizedBox(height: 16),
                          Divider(
                            color: hasWinner 
                                ? (lottery['winnerId'] == user.id ? Colors.greenAccent : Colors.amber)
                                : Colors.amber, 
                            height: 1, 
                            thickness: 0.5,
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: Column(
                              children: [
                                const Icon(Icons.qr_code_2_rounded, color: Colors.white70, size: 48),
                                const SizedBox(height: 6),
                                Text(
                                  ticketCode,
                                  style: GoogleFonts.sourceCodePro(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white70,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Center(
                          child: Text(
                            "Kapat",
                            style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTicketInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white38, fontSize: 11),
        ),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }

  void _showVipInstructionsSheet(BuildContext context, Color primaryColor, Color secondaryColor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(28),
          decoration: const BoxDecoration(
            color: Color(0xFF121212),
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Colors.amber,
                blurRadius: 40,
                spreadRadius: 2,
              )
            ]
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Icon(Icons.stars_rounded, color: Colors.amber, size: 56),
              const SizedBox(height: 16),
              Text(
                "VIP ÇEKİLİŞ KATILIMI",
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                "Aylık supplement çekilişine katılabilmek için:\n\n1. GGyme PRO üyesi olmalısınız.\n2. Bu ay en az 1000 antrenman puanı biriktirmelisiniz.\n\nVIP üye olmak için profil sekmesindeki 'Yükselt' butonunu kullanabilir, puanlarınızı dönüştürebilir veya hemen satın alabilirsiniz!",
                style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      "Anladım",
                      style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildParticipationSection(
    BuildContext context,
    AppThemeState theme,
    Color primaryColor,
    Color secondaryColor,
    UserModel user,
  ) {
    final isDark = theme.isDarkMode;

    if (!user.isVip) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_rounded, color: Colors.amber, size: 18),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Çekiliş katılımı VIP üyelere özeldir.',
                style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
            GestureDetector(
              onTap: () => _showVipInstructionsSheet(context, primaryColor, secondaryColor),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.25)),
                ),
                child: const Text(
                  'Nasıl Katılırım?',
                  style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (user.points < 1000) {
      final progress = (user.points / 1000).clamp(0.0, 1.0);
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Çekiliş Baraj İlerlemesi',
                  style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${user.points} / 1000 Puan',
                  style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.white10,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Çekilişe hak kazanmak için ${1000 - user.points} puan daha kazanmalısınız!',
              style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 10),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.greenAccent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.greenAccent.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, color: Colors.greenAccent, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ÇEKİLİŞ BİLETİNİZ AKTİF!',
                  style: TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold),
                ),
                Text(
                  '1000+ Barajını geçtiniz. Çekilişe otomatik katıldınız.',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 10),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showTicketDialog(context, user, theme, primaryColor),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.greenAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.25)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.confirmation_num_rounded, color: Colors.greenAccent, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'Bileti Gör',
                    style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context, UserModel reportedUser) {
    String selectedReason = 'Hileli Puan Kazanımı';
    final detailsController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF121212),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.25)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.redAccent.withValues(alpha: 0.08),
                      blurRadius: 40,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.report_problem_rounded, color: Colors.redAccent, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      "Haksız Rekabet Bildir",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "'${reportedUser.username}' hakkında şikayette bulunuyorsunuz.",
                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    
                    const Text('Şikayet Nedeni', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedReason,
                          dropdownColor: const Color(0xFF151515),
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          iconEnabledColor: Colors.amber,
                          items: <String>['Hileli Puan Kazanımı', 'Uygunsuz Kullanıcı Adı', 'Diğer'].map((String val) {
                            return DropdownMenuItem<String>(
                              value: val,
                              child: Text(val),
                            );
                          }).toList(),
                          onChanged: (newVal) {
                            if (newVal != null) {
                              setDialogState(() {
                                selectedReason = newVal;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    const Text('Açıklama / Detaylar', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: TextField(
                        controller: detailsController,
                        maxLines: 3,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: 'Hileli olduğunu düşündüğünüz durumları detaylandırın...',
                          hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E1E1E),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: const Center(
                                child: Text(
                                  "İptal",
                                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              final details = detailsController.text.trim();
                              if (details.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Lütfen detaylı bilgi yazın.')),
                                );
                                return;
                              }

                              final currentUser = ref.read(userProvider);
                              final messenger = ScaffoldMessenger.of(context);
                              Navigator.pop(context); // close report dialog

                              await SupportChatService.instance.submitReport(
                                reportedId: reportedUser.id,
                                reportedName: reportedUser.username,
                                reporterId: currentUser.id,
                                reporterName: currentUser.username,
                                reason: selectedReason,
                                details: details,
                              );

                              messenger.showSnackBar(
                                SnackBar(
                                  content: const Row(
                                    children: [
                                      Icon(Icons.check_circle_rounded, color: Colors.black),
                                      SizedBox(width: 12),
                                      Text('Şikayetiniz moderatör ekibine gönderilmiştir.', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  backgroundColor: Colors.white,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Center(
                                child: Text(
                                  "Raporla",
                                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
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
      },
    );
  }

  void _showPublicProfileSheet(
    BuildContext context,
    UserModel targetUser,
    bool isMe,
    Color primaryColor,
    AppThemeState theme,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF121212),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: targetUser.isVip 
                  ? const Color(0xFFFFD700).withValues(alpha: 0.25) 
                  : Colors.white.withValues(alpha: 0.05),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: targetUser.isVip 
                    ? const Color(0xFFFFD700).withValues(alpha: 0.05) 
                    : Colors.transparent,
                blurRadius: 40,
                spreadRadius: 5,
              )
            ]
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Avatar
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(targetUser.primaryColorHex),
                        Color(targetUser.secondaryColorHex),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: targetUser.isVip ? const Color(0xFFFFD700) : Colors.transparent,
                      width: targetUser.isVip ? 2.5 : 0.0,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      targetUser.username.isNotEmpty
                          ? targetUser.username[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 28,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Username & VIP Tag
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (targetUser.isVip) const Text('👑 ', style: TextStyle(fontSize: 16)),
                  Text(
                    targetUser.username,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: targetUser.isVip ? const Color(0xFFFFD700) : Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (targetUser.isVip) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.3)),
                      ),
                      child: const Text(
                        'PRO',
                        style: TextStyle(
                          fontSize: 8,
                          color: Color(0xFFFFD700),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${targetUser.rank} • Katılım: ${targetUser.createdAt}',
                style: TextStyle(color: theme.subtextColor, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              
              const SizedBox(height: 24),
              const Divider(color: Colors.white10, height: 1),
              const SizedBox(height: 24),
              
              // Grid metrics
              Row(
                children: [
                  Expanded(
                    child: _buildProfileMetricCard("Aktif Puan", "${targetUser.points} P", Colors.amber),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildProfileMetricCard("Ömür Boyu Puan", "${targetUser.lifetimePoints} P", const Color(0xFFFFD700)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildProfileMetricCard("Antrenman Serisi", "${targetUser.streakDays} Gün", primaryColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildProfileMetricCard("Kullanıcı Tipi", targetUser.isVip ? "VIP (PRO)" : "Standart", targetUser.isVip ? const Color(0xFFFFD700) : Colors.white60),
                  ),
                ],
              ),
              
              const SizedBox(height: 32),
              
              // Report Button (only if not me!)
              if (!isMe) ...[
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context); // close bottom sheet
                    _showReportDialog(context, targetUser);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.2)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.report_problem_rounded, color: Colors.redAccent, size: 16),
                        SizedBox(width: 8),
                        Text(
                          '🚨 Haksız Rekabet Bildir / Rapor Et',
                          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Kapat", style: TextStyle(color: Colors.white30, fontSize: 12)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileMetricCard(String label, String val, Color accent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
          const SizedBox(height: 6),
          Text(
            val,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankRow({
    required int rank,
    required UserModel user,
    required bool isMe,
    required Color primaryColor,
    required AppThemeState theme,
  }) {
    return GestureDetector(
      onTap: () => _showPublicProfileSheet(context, user, isMe, primaryColor, theme),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
        color: isMe
            ? primaryColor.withValues(alpha: 0.1)
            : (user.isVip ? const Color(0xFFFFD700).withValues(alpha: 0.03) : theme.cardColor),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isMe
              ? primaryColor.withValues(alpha: 0.3)
              : (user.isVip ? const Color(0xFFFFD700).withValues(alpha: 0.2) : theme.borderColor),
          width: isMe || user.isVip ? 1.5 : 1.0,
        ),
        boxShadow: [
          if (user.isVip)
            BoxShadow(
              color: const Color(0xFFFFD700).withValues(alpha: 0.04),
              blurRadius: 10,
            )
        ]
      ),
      child: Row(
        children: [
          // Rank number
          SizedBox(
            width: 32,
            child: Text(
              '#$rank',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isMe ? primaryColor : (user.isVip ? const Color(0xFFFFD700) : theme.subtextColor),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Avatar
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(user.primaryColorHex),
                  Color(user.secondaryColorHex),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: user.isVip ? const Color(0xFFFFD700) : Colors.transparent,
                width: user.isVip ? 1.5 : 0.0,
              ),
            ),
            child: Center(
              child: Text(
                user.username.isNotEmpty
                    ? user.username[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Name & rank
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (user.isVip) const Text('👑 ', style: TextStyle(fontSize: 12)),
                    Text(
                      user.username,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: user.isVip ? const Color(0xFFFFD700) : theme.textColor,
                      ),
                    ),
                    if (user.isVip) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.3), width: 0.5),
                        ),
                        child: const Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 8,
                            color: Color(0xFFFFD700),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    if (isMe && !user.isVip) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Sen',
                          style: TextStyle(
                            fontSize: 9,
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${user.rank} • ${user.streakDays} günlük seri',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.subtextColor,
                  ),
                ),
              ],
            ),
          ),
          // Points
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${user.points}',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isMe ? primaryColor : (user.isVip ? const Color(0xFFFFD700) : theme.textColor),
                ),
              ),
              Text(
                'puan',
                style: TextStyle(
                  fontSize: 10,
                  color: theme.subtextColor,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}
