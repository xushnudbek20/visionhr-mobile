import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF365CF5);
  static const Color navy = Color(0xFF101B45);
  static const Color cyan = Color(0xFF74E3F5);
  static const Color surface = Color(0xFFF4F6FC);
  static const Color onSurface = Color(0xFF192345);
  static const Color secondary = Color(0xFF72809D);
  static const Color primaryFixed = Color(0xFFE8EEFF);
  static const Color error = Color(0xFFE11D48);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF3155E7), Color(0xFF6383FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF111D4B), Color(0xFF2843A2), Color(0xFF3F68E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F000000),
      blurRadius: 12,
      offset: Offset(0, 2),
    ),
  ];
}
