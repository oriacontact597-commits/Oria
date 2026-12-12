import 'package:flutter/material.dart';

class AppColors {
  // Primary (Figma: #1300C8)
  static const Color primary = Color(0xFF3148D8);
  static const Color primaryDark = Color(0xFF202B80);
  static const Color primaryLight = Color(0xFF5F73EE);

  // Accent
  static const Color accent = Color(0xFFFFA800);
  static const Color accentLight = Color(0xFFFFD166);

  // Backgrounds (Figma: #FCF8FF)
  static const Color background = Color(0xFFF5F7FC);
  static const Color backgroundGrey = Color(0xFFEDF1FA);
  static const Color backgroundBlue = Color(0xFF3148D8);

  // Text (Figma: titles #1A1A2E, body #454556)
  static const Color textDark = Color(0xFF17203C);
  static const Color textMedium = Color(0xFF535F79);
  static const Color textLight = Color(0xFFB0B7C3);
  static const Color textWhite = Color(0xFFFFFFFF);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  // Cards
  static const Color cardBorder = Color(0xFFE3E8F4);
  static const Color selectedCard = Color(0xFF3148D8);

  // Ajouts premium ChatGPT-style (réutilisent la palette existante)
  static const Color surfaceSubtle = Color(0xFFEDF1FA); // = backgroundGrey
  static const Color borderSubtle = Color(0xFFEDEDEF);
  static const Color gradientStart = Color(0xFF3133DD); // deep blue (ORIA)
  static const Color gradientEnd = Color(0xFF6A3DE8); // purple (ORIA)
  static const Color messageBubbleUser = Color(0xFF3133DD);
  static const Color messageBubbleAI = Color(0xFFEDF1FA);
}

/// Espacements partagés (réutilisables partout)
class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double radius = 16;
  static const double radiusLg = 24;
  static const double inputHeight = 54;
  static const double fabSize = 56;
}

/// Ombres partagées
class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];
  static const List<BoxShadow> elevated = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
}

class AppTextStyles {
  static const String fontFamily = 'Inter';
  static const String headingFontFamily = 'Poppins';

  // ─── Titres (Poppins) ──────────────────────────────────────────────────
  static const TextStyle displayLarge = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.textDark,
    height: 1.2,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: AppColors.textDark,
    height: 1.3,
  );

  static const TextStyle headingLarge = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
  );

  static const TextStyle headingMedium = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
  );

  static const TextStyle headingSmall = TextStyle(
    fontFamily: headingFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.textDark,
  );

  // ─── Corps (Inter) ─────────────────────────────────────────────────────
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textMedium,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textMedium,
  );

  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textDark,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textLight,
    letterSpacing: 0.5,
  );

  static const TextStyle buttonText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.textWhite,
  );
}

class AppTheme {
  static ThemeData get darkTheme => lightTheme.copyWith(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101525),
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primaryLight,
          secondary: AppColors.accent,
          surface: Color(0xFF171E31),
          error: AppColors.error,
        ),
        textTheme: ThemeData.dark().textTheme.apply(
              bodyColor: Colors.white,
              displayColor: Colors.white,
            ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFF171E31),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          contentTextStyle: TextStyle(
            color: Color(0xFFE1E5F0),
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 14,
          ),
        ),
        appBarTheme: lightTheme.appBarTheme.copyWith(
          backgroundColor: const Color(0xFF101525),
          foregroundColor: Colors.white,
          titleTextStyle: lightTheme.appBarTheme.titleTextStyle?.copyWith(
            color: Colors.white,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        cardTheme: const CardThemeData(color: Color(0xFF171E31)),
      );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.fontFamily,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.background,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textDark),
        titleTextStyle: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.textWhite,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: AppTextStyles.buttonText,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          textStyle: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        hintStyle:
            AppTextStyles.bodyMedium.copyWith(color: AppColors.textLight),
        labelStyle: AppTextStyles.label,
      ),
    );
  }
}
