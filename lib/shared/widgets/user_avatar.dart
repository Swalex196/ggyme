import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';

/// Kullanıcı avatarı — profil fotoğrafı varsa gösterir (ağ URL veya yerel dosya),
/// yoksa gradient harfli avatar gösterir.
class UserAvatar extends StatelessWidget {
  final String? photoUrl;
  final String username;
  final int primaryColorHex;
  final int secondaryColorHex;
  final double size;
  final double fontSize;
  final bool isVip;

  const UserAvatar({
    super.key,
    required this.username,
    required this.primaryColorHex,
    required this.secondaryColorHex,
    this.photoUrl,
    this.size = 40,
    this.fontSize = 14,
    this.isVip = false,
  });

  bool get _isNetworkUrl =>
      photoUrl != null &&
      (photoUrl!.startsWith('http://') || photoUrl!.startsWith('https://'));

  bool get _isBase64 =>
      photoUrl != null &&
      photoUrl!.startsWith('data:image/');

  bool get _isLocalPath =>
      photoUrl != null &&
      !_isNetworkUrl &&
      !_isBase64;

  @override
  Widget build(BuildContext context) {
    final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';

    Widget imageWidget;

    if (_isBase64) {
      try {
        final base64String = photoUrl!.split(',').last;
        final bytes = base64Decode(base64String);
        imageWidget = ClipOval(
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, e, stack) => _buildInitialsAvatar(initial),
          ),
        );
      } catch (e) {
        imageWidget = _buildInitialsAvatar(initial);
      }
    } else if (_isLocalPath) {
      // Local file from device storage
      final file = File(photoUrl!.replaceFirst('file://', ''));
      if (file.existsSync()) {
        imageWidget = ClipOval(
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, e, stack) => _buildInitialsAvatar(initial),
          ),
        );
      } else {
        imageWidget = _buildInitialsAvatar(initial);
      }
    } else if (_isNetworkUrl) {
      // Firebase Storage or any HTTPS URL
      imageWidget = ClipOval(
        child: Image.network(
          photoUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, e, stack) => _buildInitialsAvatar(initial),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildInitialsAvatar(initial);
          },
        ),
      );
    } else {
      imageWidget = _buildInitialsAvatar(initial);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: isVip
            ? Border.all(color: const Color(0xFFFFD700), width: 2.5)
            : null,
        boxShadow: isVip
            ? [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                  blurRadius: 10,
                )
              ]
            : null,
      ),
      child: imageWidget,
    );
  }

  Widget _buildInitialsAvatar(String initial) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(primaryColorHex), Color(secondaryColorHex)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),
    );
  }
}
