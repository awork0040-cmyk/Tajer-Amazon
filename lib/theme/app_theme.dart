import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════
/// App Theme — مصدر الألوان الموحد (داكن + فاتح)
/// ═══════════════════════════════════════════════════════════

/// الألوان الدلالية (موفرة عبر ThemeExtension)
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.orange,
    required this.green,
    required this.silver,
    required this.softWhite,
    required this.red,
  });

  final Color orange;
  final Color green;
  final Color silver;
  final Color softWhite;
  final Color red;

  @override
  AppColors copyWith({
    Color? orange,
    Color? green,
    Color? silver,
    Color? softWhite,
    Color? red,
  }) {
    return AppColors(
      orange: orange ?? this.orange,
      green: green ?? this.green,
      silver: silver ?? this.silver,
      softWhite: softWhite ?? this.softWhite,
      red: red ?? this.red,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      orange: Color.lerp(orange, other.orange, t)!,
      green: Color.lerp(green, other.green, t)!,
      silver: Color.lerp(silver, other.silver, t)!,
      softWhite: Color.lerp(softWhite, other.softWhite, t)!,
      red: Color.lerp(red, other.red, t)!,
    );
  }
}

/// ═══════════════════════════════════════════════════════════
/// لوحة الألوان — داكن (مطابقة 100% لـ constants.dart الحالي)
/// ═══════════════════════════════════════════════════════════
class DarkPalette {
  static const Color scaffoldBg = Color(0xFF0E1621);
  static const Color surface = Color(0xFF17212B);
  static const Color primary = Color(0xFF2AABEE);
  static const Color primaryDark = Color(0xFF1565C0);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF7F91A4);
  static const Color border = Color(0xFF30363D);
}

/// ═══════════════════════════════════════════════════════════
/// لوحة الألوان — فاتح (جديدة)
/// ═══════════════════════════════════════════════════════════
class LightPalette {
  static const Color scaffoldBg = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF2AABEE);
  static const Color primaryDark = Color(0xFF1565C0);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color border = Color(0xFFE0E0E0);
}

/// ═══════════════════════════════════════════════════════════
/// بناء الثيم — داكن
/// ═══════════════════════════════════════════════════════════
ThemeData buildDarkTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    snackBarTheme: const SnackBarThemeData(
      contentTextStyle: TextStyle(
          color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
    ),
    scaffoldBackgroundColor: DarkPalette.scaffoldBg,
    primaryColor: DarkPalette.primary,
    extensions: const [
      AppColors(
        orange: Color(0xFFF0883E),
        green: Color(0xFF3FB950),
        silver: Color(0xFFB0BEC5),
        softWhite: Color(0xFFE0E0E0),
        red: Color(0xFFE53935),
      ),
    ],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
        TargetPlatform.windows: ZoomPageTransitionsBuilder(),
      },
    ),
  );
}

/// ═══════════════════════════════════════════════════════════
/// بناء الثيم — فاتح
/// ═══════════════════════════════════════════════════════════
ThemeData buildLightTheme() {
  return ThemeData(
    brightness: Brightness.light,
    snackBarTheme: const SnackBarThemeData(
      contentTextStyle: TextStyle(
          color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
    ),
    scaffoldBackgroundColor: LightPalette.scaffoldBg,
    primaryColor: LightPalette.primary,
    extensions: const [
      AppColors(
        orange: Color(0xFFF0883E),
        green: Color(0xFF3FB950),
        silver: Color(0xFFB0BEC5),
        softWhite: Color(0xFFE0E0E0),
        red: Color(0xFFE53935),
      ),
    ],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
        TargetPlatform.windows: ZoomPageTransitionsBuilder(),
      },
    ),
  );
}

/// يغمّق الأحمر بالأشرطة السفلية حتى ينقرأ الخط الأبيض.
Color snackColor(Color c) =>
    c.r > 0.7 && c.g < 0.4 && c.b < 0.4 ? const Color(0xFFC62828) : c;
