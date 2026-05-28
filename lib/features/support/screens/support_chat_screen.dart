import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../shared/providers/user_provider.dart';
import '../../../core/services/support_chat_service.dart';

class SupportChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String chatUsername;
  final bool isAdminRole;

  const SupportChatScreen({
    super.key,
    required this.chatId,
    required this.chatUsername,
    required this.isAdminRole,
  });

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _chatService = SupportChatService.instance;

  @override
  void initState() {
    super.initState();
    _markRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _markRead() {
    _chatService.markAsRead(widget.chatId, widget.isAdminRole);
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _handleSend() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final currentUser = ref.read(userProvider);
    final senderId = widget.isAdminRole ? 'support_admin' : currentUser.id;
    final senderName = widget.isAdminRole ? 'Destek Ekibi' : currentUser.username;

    _messageController.clear();
    _scrollToBottom();

    await _chatService.sendMessage(
      widget.chatId,
      senderId,
      senderName,
      text,
      widget.isAdminRole,
    );

    _markRead();
    
    // Smooth delay before autoscroll again
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final currentUser = ref.watch(userProvider);
    final isDark = theme.isDarkMode;

    final primaryColor = theme.primaryColor;
    final secondaryColor = theme.secondaryColor;

    final senderId = widget.isAdminRole ? 'support_admin' : currentUser.id;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: theme.textColor),
        centerTitle: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: widget.isAdminRole
                    ? Colors.blueAccent.withValues(alpha: 0.1)
                    : Colors.amber.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.isAdminRole ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
                color: widget.isAdminRole ? Colors.blueAccent : Colors.amber,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.chatUsername,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: theme.textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.isAdminRole ? 'Müşteri Destek Odası' : 'Destek Canlı Sohbet',
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.subtextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: theme.borderColor, height: 1),
        ),
      ),
      body: Column(
        children: [
          // 1. MESSAGES LIST AREA
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _chatService.streamMessages(widget.chatId),
              builder: (context, snapshot) {
                // For broadcast streams we may never see 'waiting' — show immediately
                if (!snapshot.hasData) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 48,
                            color: theme.subtextColor.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.isAdminRole
                                ? 'Bu kullanıcı ile sohbet başlatın.'
                                : 'Destek ekibine mesaj atın! Sorularınızı veya adres bilgilerinizi buraya yazabilirsiniz.',
                            style: TextStyle(
                              color: theme.subtextColor,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (snapshot.data!.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 48,
                            color: theme.subtextColor.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.isAdminRole
                                ? 'Bu kullanıcı ile sohbet başlatın.'
                                : 'Destek ekibine mesaj atın! Sorularınızı veya adres bilgilerinizi buraya yazabilirsiniz.',
                            style: TextStyle(
                              color: theme.subtextColor,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final messages = snapshot.data!;
                
                // Trigger auto-scroll on frame complete
                WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                return ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg['senderId'] == senderId;
                    
                    // Parse timestamp to human readable time
                    String timeLabel = "";
                    try {
                      final dt = DateTime.parse(msg['timestamp'] as String);
                      timeLabel = "${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
                    } catch (_) {}

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14.0),
                      child: Row(
                        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isMe) ...[
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: widget.isAdminRole
                                    ? primaryColor.withValues(alpha: 0.2)
                                    : Colors.blueAccent.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  msg['username'].substring(0, 1).toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: widget.isAdminRole ? primaryColor : Colors.blueAccent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                gradient: isMe
                                    ? LinearGradient(
                                        colors: [primaryColor, secondaryColor],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                color: isMe
                                    ? null
                                    : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(20),
                                  topRight: const Radius.circular(20),
                                  bottomLeft: isMe ? const Radius.circular(20) : Radius.zero,
                                  bottomRight: isMe ? Radius.zero : const Radius.circular(20),
                                ),
                                border: isMe
                                    ? null
                                    : Border.all(
                                        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.06),
                                      ),
                              ),
                              child: Column(
                                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                children: [
                                  if (!isMe)
                                    Text(
                                      msg['username'],
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: widget.isAdminRole ? primaryColor : Colors.blueAccent,
                                      ),
                                    ),
                                  if (!isMe) const SizedBox(height: 3),
                                  Text(
                                    msg['message'],
                                    style: TextStyle(
                                      color: isMe ? Colors.black : theme.textColor,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    timeLabel,
                                    style: TextStyle(
                                      fontSize: 8,
                                      color: isMe ? Colors.black54 : theme.subtextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isMe) const SizedBox(width: 36),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          
          // 2. INPUT CHAT CONTROLLER
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: BoxDecoration(
              color: theme.cardColor,
              border: Border.all(color: theme.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F0F0F) : Colors.black.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                    child: TextField(
                      controller: _messageController,
                      style: TextStyle(color: theme.textColor, fontSize: 13),
                      cursorColor: primaryColor,
                      maxLines: null,
                      onSubmitted: (_) => _handleSend(),
                      decoration: InputDecoration(
                        hintText: widget.isAdminRole ? 'Cevabınızı yazın...' : 'Destek ekibine yazın...',
                        hintStyle: TextStyle(
                          color: theme.subtextColor.withValues(alpha: 0.5),
                          fontSize: 12,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _handleSend,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryColor, secondaryColor],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.black,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
