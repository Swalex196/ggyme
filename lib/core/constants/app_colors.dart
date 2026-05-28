import 'package:flutter/material.dart';

class AppColors {
  // Arka Plan ve Yüzey Renkleri (Koyu Tema)
  static const Color background = Color(0xFF121212); // Koyu siyah/gri arka plan
  static const Color surface = Color(0xFF1E1E1E);    // Kartların ve kutuların arka planı

  // Ana Renkler
  static const Color primary = Color(0xFF6C63FF);    // Temel mor/mavi vurgu rengi
  static const Color textPrimary = Colors.white;     // Ana metinler
  static const Color textSecondary = Colors.grey;    // Alt metinler

  // Rütbe ve VIP Renkleri (Gönderdiğin tasarıma uygun)
  static const Color iron = Color(0xFFA19D94);       // Demir
  static const Color bronze = Color(0xFFCD7F32);     // Bronz
  static const Color silver = Color(0xFFC0C0C0);     // Gümüş
  static const Color gold = Color(0xFFFFD700);       // Altın
  static const Color vip = Color(0xFF8A2BE2);        // VIP (Parlak Mor/Magenta)

  // Aksiyon Renkleri
  static const Color success = Color(0xFF4CAF50);    // Görev tamamlandı (Yeşil)
  static const Color error = Color(0xFFF44336);      // Hata (Kırmızı)
}