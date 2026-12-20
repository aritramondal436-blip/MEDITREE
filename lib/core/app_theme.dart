import 'package:flutter/material.dart';

abstract final class AppColors {
  static const royal = Color(0xFF1D4ED8);
  static const royalDark = Color(0xFF1636A0);
  static const sky = Color(0xFF38BDF8);
  static const ink = Color(0xFF14243A);
  static const muted = Color(0xFF6B7C8F);
  static const subtle = Color(0xFF94A3B8);
  static const background = Color(0xFFE8FFF7);
  static const softBlue = Color(0xFFEAF7F2);
  static const border = Color(0xFFDCEFE7);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF2028);
  static const dangerLight = Color(0xFFFF6B6B);
  static const purple = Color(0xFF7555E8);
  static const teal = Color(0xFF14B8A6);
  static const orange = Color(0xFFF97316);
  static const mint = Color(0xFFB8F3E5);
  static const aquaLight = Color(0xFFD7F8EE);
  static const mintLight = Color(0xFFB8F3E5);
  static const turquoise = Color(0xFF34D6B5);
  static const freshGreen = Color(0xFF10B981);
  static const mutedNavy = Color(0xFF5F7085);
  static const deepTeal = Color(0xFF0E9F7A);
  static const aquaMist = Color(0xFFF2FFFB);
  static const verifiedBlue = Color(0xFF3B82F6);
  static const purpleLight = Color(0xFFA694F2);

  static const primaryMint = Color(0xFFB8F3E5);
  static const emerald = Color(0xFF10B981);
  static const bgMint = Color(0xFFE8FFF7);
  static const cardWhite = Color(0xFFFFFFFF);
  static const ambulanceRed = Color(0xFFEF2028);
  static const doctorPurple = Color(0xFF7555E8);
  static const hospitalBlue = Color(0xFF12A9E8);
  static const pharmacyGreen = Color(0xFF10B981);
  static const heroCta = Color(0xFF086F78);
  static const deepEmerald = Color(0xFF078C68);
  static const freshGreenBright = Color(0xFF20B98C);
  static const darkNavy = Color(0xFF123A43);
}

abstract final class AppShadows {
  static const soft = [
    BoxShadow(color: Color(0x121D4ED8), blurRadius: 24, offset: Offset(0, 12)),
  ];

  static const card = [
    BoxShadow(color: Color(0x0F0F172A), blurRadius: 20, offset: Offset(0, 8)),
  ];

  static const floating = [
    BoxShadow(color: Color(0x2E1D4ED8), blurRadius: 26, offset: Offset(0, 14)),
  ];
}

abstract final class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Roboto',
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: AppColors.royal,
            brightness: Brightness.light,
          ).copyWith(
            primary: AppColors.royal,
            onPrimary: Colors.white,
            secondary: AppColors.sky,
            onSecondary: AppColors.ink,
            surface: Colors.white,
            onSurface: AppColors.ink,
            error: AppColors.danger,
          ),
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: _textTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: const TextStyle(
          color: AppColors.subtle,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.royal, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.royal,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.royal,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.royal,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    return base.copyWith(
      displaySmall: base.displaySmall?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
        fontSize: 34,
        letterSpacing: -1.1,
        height: 1.12,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
        fontSize: 26,
        letterSpacing: -0.7,
        height: 1.15,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
        fontSize: 22,
        letterSpacing: -0.5,
        height: 1.2,
      ),
      titleLarge: base.titleLarge?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
        fontSize: 18,
        letterSpacing: -0.35,
      ),
      titleMedium: base.titleMedium?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
        fontSize: 15,
        letterSpacing: -0.15,
      ),
      titleSmall: base.titleSmall?.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        color: AppColors.ink,
        fontSize: 15,
        height: 1.5,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        color: AppColors.muted,
        fontSize: 13,
        height: 1.5,
      ),
      bodySmall: base.bodySmall?.copyWith(
        color: AppColors.muted,
        fontSize: 11.5,
        height: 1.4,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 13,
        letterSpacing: 0.1,
      ),
    );
  }
}

Route<T> premiumRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.035),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
