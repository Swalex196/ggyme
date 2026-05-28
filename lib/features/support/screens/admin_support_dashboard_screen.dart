import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/services/support_chat_service.dart';
import '../../../core/services/user_auth_service.dart';
import '../../../shared/models/user_model.dart';
import 'support_chat_screen.dart';

class AdminSupportDashboardScreen extends ConsumerStatefulWidget {
  const AdminSupportDashboardScreen({super.key});

  @override
  ConsumerState<AdminSupportDashboardScreen> createState() => _AdminSupportDashboardScreenState();
}

class _AdminSupportDashboardScreenState extends ConsumerState<AdminSupportDashboardScreen>
    with SingleTickerProviderStateMixin {
  final _chatService = SupportChatService.instance;
  late TabController _tabController;

  // Search filter for all registered athletes
  final _searchController = TextEditingController();
  String _searchQuery = '';
  List<UserModel> _allUsers = [];
  bool _isLoadingUsers = true;

  // Lottery content editing
  final _prizeController = TextEditingController(text: '🏆 Optimum Gold Standard Whey + Shaker');
  final _lotteryDescController = TextEditingController(
    text: 'Ay sonunda ilk 3 sıradaki üyelere doğrudan teslim edilir! 1000+ puan barajını geçen tüm VIP üyeler ise sürpriz supplement seti çekilişine katılır.',
  );
  bool _isEditingLottery = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUsers();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _prizeController.dispose();
    _lotteryDescController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      final list = await UserAuthService.instance.loadAllUsers();
      setState(() {
        _allUsers = list;
        _isLoadingUsers = false;
      });
    } catch (_) {
      setState(() {
        _isLoadingUsers = false;
      });
    }
  }

  void _confirmBan(BuildContext context, String reportedId, String reportedUsername, String reportId) {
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
                const Icon(Icons.gavel_rounded, color: Colors.redAccent, size: 52),
                const SizedBox(height: 16),
                Text(
                  "Kullanıcıyı Yasakla (Ban)",
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  "'$reportedUsername' isimli sporcuyu kalıcı olarak engellemek istediğinize emin misiniz? Bu kullanıcının uygulamaya erişimi derhal sonlandırılacaktır.",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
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
                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.pop(context); // close dialog

                          await _chatService.banUser(reportedId);
                          await _chatService.resolveReport(reportId);

                          messenger.showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.check_circle_rounded, color: Colors.black),
                                  const SizedBox(width: 12),
                                  Text(
                                    '$reportedUsername engellendi ve rapor kapatıldı.',
                                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                  ),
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
                              "Banla",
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
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final primaryColor = theme.primaryColor;
    final secondaryColor = theme.secondaryColor;
    final isDark = theme.isDarkMode;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: theme.textColor),
        centerTitle: false,
        title: Text(
          '👑 Yönetici Paneli',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: theme.textColor,
            letterSpacing: -0.5,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primaryColor,
          labelColor: primaryColor,
          unselectedLabelColor: theme.subtextColor,
          labelStyle: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Destek Talepleri'),
            Tab(text: 'Şikayet Raporları'),
            Tab(text: 'Çekiliş Yönetimi'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── SEKME 1: DESTEK TALEPLERİ (CHATS) ─────────────────────────────
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _chatService.streamChats(),
            builder: (context, snapshot) {
              // Broadcast streams may not emit 'waiting' — show data immediately
              if (!snapshot.hasData) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.mark_chat_read_rounded, size: 48, color: theme.subtextColor.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        'Bekleyen destek talebi bulunmuyor.',
                        style: TextStyle(color: theme.subtextColor, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              final chats = snapshot.data!;

              if (chats.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.mark_chat_read_rounded, size: 48, color: theme.subtextColor.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        'Bekleyen destek talebi bulunmuyor.',
                        style: TextStyle(color: theme.subtextColor, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                itemCount: chats.length,
                itemBuilder: (context, index) {
                  final chat = chats[index];
                  final hasUnread = chat['unreadByAdmin'] == true;

                  // Parse ISO string for a clean relative/direct time indicator
                  String timeStr = "";
                  try {
                    final dt = DateTime.parse(chat['lastMessageTime'] as String);
                    timeStr = "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
                  } catch (_) {}

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: hasUnread 
                          ? primaryColor.withValues(alpha: 0.05) 
                          : theme.cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: hasUnread 
                            ? primaryColor.withValues(alpha: 0.25) 
                            : theme.borderColor,
                        width: hasUnread ? 1.5 : 1.0,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SupportChatScreen(
                              chatId: chat['userId'] as String,
                              chatUsername: chat['username'] as String,
                              isAdminRole: true,
                            ),
                          ),
                        );
                      },
                      leading: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: hasUnread 
                              ? primaryColor.withValues(alpha: 0.15) 
                              : Colors.white.withValues(alpha: 0.03),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.forum_rounded,
                          color: hasUnread ? primaryColor : theme.textColor.withValues(alpha: 0.6),
                          size: 20,
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat['username'] as String? ?? 'Bilinmeyen Kullanıcı',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: theme.textColor,
                              ),
                            ),
                          ),
                          if (hasUnread)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: primaryColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryColor.withValues(alpha: 0.4),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          chat['lastMessage'] as String? ?? 'Boş mesaj.',
                          style: TextStyle(
                            color: theme.subtextColor,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      trailing: Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 10,
                          color: theme.subtextColor.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),

          // ── SEKME 2: HİLE BİLDİRİMLERİ (REPORTS) ─────────────────────────
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _chatService.streamReports(),
            builder: (context, snapshot) {
              // Broadcast streams may not emit 'waiting' — show data immediately
              if (!snapshot.hasData) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 48, color: Colors.greenAccent.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        'Şüpheli veya şikayet kaydı bulunmuyor.',
                        style: TextStyle(color: theme.subtextColor, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              final reports = snapshot.data!;

              if (reports.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 48, color: Colors.greenAccent.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        'Şüpheli veya şikayet kaydı bulunmuyor.',
                        style: TextStyle(color: theme.subtextColor, fontSize: 13),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final report = reports[index];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.report_problem_rounded, color: Colors.redAccent, size: 16),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "🚨 Şüpheli: ${report['reportedUsername']}",
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    "Şikayetçi: ${report['reporterUsername']} • Sebep: ${report['reason']}",
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: theme.subtextColor,
                                    ),
                                  ),
                                  Text(
                                    "reportedId: ${report['reportedId']}",
                                    style: TextStyle(
                                      fontSize: 8,
                                      color: theme.subtextColor.withValues(alpha: 0.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: Colors.white10, height: 1),
                        const SizedBox(height: 12),
                        Text(
                          "Detaylar:\n${report['details']}",
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        
                        // Action Buttons: Puanı Sıfırla & Banla & Raporu Kapat
                        Row(
                          children: [
                            // 1. Puanı Sıfırla
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  await _chatService.resetUserPoints(report['reportedId'] as String);
                                  await _chatService.resolveReport(report['id'] as String);

                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(Icons.replay_rounded, color: Colors.black),
                                          const SizedBox(width: 12),
                                          Text(
                                            "${report['reportedUsername']} puanı sıfırlandı ve rapor kapatıldı.",
                                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: Colors.white,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      "Puanı Sıfırla",
                                      style: TextStyle(
                                        color: Colors.amber,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            
                            // 2. Banla
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _confirmBan(
                                  context,
                                  report['reportedId'] as String,
                                  report['reportedUsername'] as String,
                                  report['id'] as String,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      "Banla",
                                      style: TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            
                            // 3. Raporu Sil (Kapat)
                            GestureDetector(
                              onTap: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                await _chatService.resolveReport(report['id'] as String);

                                messenger.showSnackBar(
                                  SnackBar(
                                    content: const Row(
                                      children: [
                                        Icon(Icons.delete_rounded, color: Colors.black),
                                        SizedBox(width: 12),
                                        Text(
                                          "Rapor silindi.",
                                          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: Colors.white,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white12),
                                ),
                                child: Icon(
                                  Icons.delete_forever_rounded,
                                  color: theme.textColor.withValues(alpha: 0.6),
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),

          // ── SEKME 3: ÇEKİLİŞ YÖNETİMİ (LOTTERY) ─────────────────────────
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. ÖDÜL VE DÖNEM BİLGİSİ (Aura Card)
                StreamBuilder<Map<String, dynamic>?>(
                  stream: _chatService.streamLottery(),
                  builder: (context, snapshot) {
                    final lottery = snapshot.data;
                    final hasWinner = lottery != null;

                    return Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: hasWinner
                              ? [const Color(0xFF1C1300), const Color(0xFF0F0B00)]
                              : [const Color(0xFF111111), const Color(0xFF0A0A0A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: hasWinner ? Colors.amber.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.04),
                          width: 1.5,
                        ),
                        boxShadow: [
                          if (hasWinner)
                            BoxShadow(
                              color: Colors.amber.withValues(alpha: 0.06),
                              blurRadius: 30,
                              spreadRadius: 2,
                            ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: hasWinner ? Colors.amber.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.03),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              hasWinner ? Icons.emoji_events_rounded : Icons.confirmation_number_rounded,
                              color: hasWinner ? Colors.amber : theme.textColor.withValues(alpha: 0.6),
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "AYLIK BÜYÜK SPOR ÇEKİLİŞİ",
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Editable prize display
                          if (_isEditingLottery) ...[
                            const SizedBox(height: 12),
                            const Divider(color: Colors.white10, height: 1),
                            const SizedBox(height: 16),
                            // Prize name field
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                              ),
                              child: TextField(
                                controller: _prizeController,
                                style: const TextStyle(color: Colors.amber, fontSize: 13, fontWeight: FontWeight.bold),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  hintText: 'Ödül adı (örn: 🏆 Whey Protein)',
                                  hintStyle: TextStyle(color: Colors.white30, fontSize: 12),
                                  labelText: 'Ödül',
                                  labelStyle: TextStyle(color: Colors.amber, fontSize: 11),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Description field
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: TextField(
                                controller: _lotteryDescController,
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  hintText: 'Çekiliş açıklaması...',
                                  hintStyle: TextStyle(color: Colors.white30, fontSize: 11),
                                  labelText: 'Açıklama',
                                  labelStyle: TextStyle(color: Colors.white38, fontSize: 11),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Save button
                            GestureDetector(
                              onTap: () {
                                setState(() => _isEditingLottery = false);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: const Text('Çekiliş içeriği güncellendi!', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                                  backgroundColor: Colors.white,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ));
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                                ),
                                child: const Center(
                                  child: Text('Kaydet', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 13)),
                                ),
                              ),
                            ),
                          ] else ...[
                            Text(
                              _prizeController.text,
                              style: const TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            // Edit content button
                            GestureDetector(
                              onTap: () => setState(() => _isEditingLottery = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.white12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.edit_rounded, size: 12, color: Colors.white38),
                                    SizedBox(width: 4),
                                    Text('Ödülü Düzenle', style: TextStyle(color: Colors.white38, fontSize: 10)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          const Divider(color: Colors.white10, height: 1),
                          const SizedBox(height: 24),

                          if (!hasWinner) ...[
                            const Text(
                              "Çekiliş Henüz Yapılmadı",
                              style: TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _lotteryDescController.text,
                              style: const TextStyle(color: Colors.white30, fontSize: 10),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            GestureDetector(
                              onTap: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final result = await _chatService.drawLottery(_prizeController.text.trim().isEmpty ? '🏆 Ödül' : _prizeController.text.trim());
                                if (result != null) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Row(
                                        children: [
                                          const Icon(Icons.stars_rounded, color: Colors.black),
                                          const SizedBox(width: 12),
                                          Text(
                                            'Tebrikler! Kazanan: @${result['winnerUsername']}',
                                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                      backgroundColor: Colors.white,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                  );
                                  _loadUsers(); // reload users list
                                } else {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: const Text('Çekiliş için uygun katılımcı bulunamadı.'),
                                      backgroundColor: Colors.redAccent,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                  );
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [primaryColor, secondaryColor],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: primaryColor.withValues(alpha: 0.2),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    "Çekilişi Başlat (Rastgele Kazanan Seç)",
                                    style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            Text(
                              "KAZANAN SPORCU BELİRLENDİ!",
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.greenAccent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                "👑 @${lottery['winnerUsername']}",
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.amber,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                // Tebrik Mesajı Gönder
                                Expanded(
                                  flex: 2,
                                  child: GestureDetector(
                                    onTap: () async {
                                      final messenger = ScaffoldMessenger.of(context);
                                      final navigator = Navigator.of(context);
                                      final winnerId = lottery['winnerId'] as String;
                                      final winnerName = lottery['winnerUsername'] as String;

                                      final congratMsg = "Tebrikler! 🎉 Bu ayki '🏆 Optimum Gold Standard Whey + Shaker' çekilişimizi kazandınız! Hediyenizi kargolayabilmemiz için lütfen ad, soyad, telefon ve kargo adres bilgilerinizi bu sohbet üzerinden bize iletin. Keyifli antrenmanlar! 💪";

                                      await _chatService.sendMessage(
                                        winnerId,
                                        'support_admin',
                                        'Destek Ekibi',
                                        congratMsg,
                                        true, // is admin sender
                                      );

                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: const Text('Tebrik mesajı başarıyla gönderildi!'),
                                          backgroundColor: Colors.green,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        ),
                                      );

                                      // Open the support chat for this user
                                      if (mounted) {
                                        navigator.push(
                                          MaterialPageRoute(
                                            builder: (context) => SupportChatScreen(
                                              chatId: winnerId,
                                              chatUsername: winnerName,
                                              isAdminRole: true,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.greenAccent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.send_rounded, color: Colors.black, size: 14),
                                          SizedBox(width: 6),
                                          Text(
                                            "Tebrik Et ve Yaz",
                                            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Çekilişi Sıfırla
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () async {
                                      final messenger = ScaffoldMessenger.of(context);
                                      await _chatService.resetLottery();
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Çekiliş başarıyla sıfırlandı.'),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                      _loadUsers();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          "Sıfırla",
                                          style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 11),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 28),

                // 2. KAYITLI SPORCULAR NICKNAME ARAMA VE SOHBET BAŞLATMA
                Text(
                  "Tüm Kayıtlı Sporcular",
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),

                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: TextStyle(color: theme.textColor, fontSize: 13),
                    cursorColor: primaryColor,
                    decoration: InputDecoration(
                      hintText: 'Sporcu ara (Nickname/E-posta)...',
                      hintStyle: TextStyle(
                        color: theme.subtextColor.withValues(alpha: 0.4),
                        fontSize: 12,
                      ),
                      prefixIcon: Icon(Icons.search_rounded, color: theme.subtextColor.withValues(alpha: 0.6), size: 18),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                if (_isLoadingUsers)
                  const Center(child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: CircularProgressIndicator(),
                  ))
                else ...[
                  // Filter the users based on search query (excluding guest / self admins to clean search results)
                  Builder(
                    builder: (context) {
                      final filteredList = _allUsers.where((u) {
                        final nickname = u.username.toLowerCase();
                        final email = u.email.toLowerCase();
                        return (nickname.contains(_searchQuery) || email.contains(_searchQuery)) &&
                            u.id != 'guest' &&
                            nickname != 'süper admin';
                      }).toList();

                      if (filteredList.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Text(
                              'Aranan kriterlere uygun sporcu bulunamadı.',
                              style: TextStyle(color: theme.subtextColor, fontSize: 12),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredList.length,
                        itemBuilder: (context, idx) {
                          final user = filteredList[idx];

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: theme.cardColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: theme.borderColor),
                            ),
                            child: Row(
                              children: [
                                // Mini avatar
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Color(user.primaryColorHex), Color(user.secondaryColorHex)],
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      user.username.isNotEmpty ? user.username[0].toUpperCase() : '?',
                                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (user.isVip) const Text('👑 ', style: TextStyle(fontSize: 10)),
                                          Flexible(
                                            child: Text(
                                              user.username,
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: user.isVip ? const Color(0xFFFFD700) : theme.textColor,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        'Rütbe: ${user.rank} • Puan: ${user.points}',
                                        style: TextStyle(fontSize: 10, color: theme.subtextColor),
                                      ),
                                    ],
                                  ),
                                ),
                                // Chat button
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => SupportChatScreen(
                                          chatId: user.id,
                                          chatUsername: user.username,
                                          isAdminRole: true,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: primaryColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.chat_bubble_outline_rounded, color: primaryColor, size: 12),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Sohbet',
                                          style: TextStyle(
                                            color: primaryColor,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
