import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design system colors and typography for LIAR — The Game of Bluff.
/// Dark mode only. All colors and tokens follow the exact mood-board specification.

class AppColors {
  // Background colors
  static const Color bgPrimary = Color(0xFF0A0918); // Near-black, indigo-tinted
  static const Color bgSecondary = Color(0xFF14122B); // Elevated panels
  static const Color surface = Color(0xFF1A1836); // Solid surfaces, headers

  // Glass effect colors
  static const Color glassLight = Color.fromARGB(18, 147, 112, 255); // rgba(147,112,255,0.07)
  static const Color glassBorder = Color.fromARGB(41, 167, 139, 250); // rgba(167,139,250,0.16)

  // Gradient accent colors
  static const Color accentStart = Color(0xFF4F46E5); // Blue gradient start
  static const Color accentEnd = Color(0xFF7C3AED); // Purple gradient end
  static const Color accentHighlight = Color(0xFFA78BFA); // Active icons, outlines

  // Status colors
  static const Color success = Color(0xFF22C55E); // Online status, "Ready"
  static const Color dangerStart = Color(0xFFF43F5E); // Red-pink gradient start
  static const Color dangerEnd = Color(0xFFDC2626); // Red gradient end

  // Special colors
  static const Color gold = Color(0xFFFACC15); // Badges, crowns
  static const Color goldGlow = Color(0xFFF59E0B); // Gold glow
  static const Color cyan = Color(0xFF38BDF8); // Secondary timer rings

  // Text colors
  static const Color textPrimary = Color(0xFFFFFFFF); // Titles, values
  static const Color textSecondary = Color(0xFFA5A3C4); // Subtitles (lavender-tinted)

  // Card face colors
  static const Color cardFace = Color(0xFFF8F7F2); // Realistic card front (off-white)
  static const Color cardInkBlack = Color(0xFF111827); // Spade / Club ink
  static const Color cardInkRed = Color(0xFFDC2626); // Heart / Diamond ink

  // Rarity colors
  static const Color rarityCommon = Color(0xFF6B7280); // Gray
  static const Color rarityRare = Color(0xFF3B82F6); // Blue
  static const Color rarityEpic = Color(0xFFA78BFA); // Light purple
  static const Color rarityLegendary = Color(0xFFFACC15); // Gold

  // Opacity helper for glass effect (background track)
  static const Color progressTrack = Color.fromARGB(20, 255, 255, 255); // rgba(255,255,255,.08)
}

class AppTypography {
  static TextStyle headingXLarge(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 48,
      fontWeight: FontWeight.w900,
      color: AppColors.textPrimary,
      letterSpacing: 0,
    );
  }

  static TextStyle headingLarge(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 36,
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
      letterSpacing: 0,
    );
  }

  static TextStyle headingMedium(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
      letterSpacing: 0,
    );
  }

  static TextStyle headingSmall(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
      letterSpacing: 0,
    );
  }

  static TextStyle bodyLarge(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      letterSpacing: 0,
    );
  }

  static TextStyle bodyMedium(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
      letterSpacing: 0,
    );
  }

  static TextStyle bodySmall(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      letterSpacing: 0,
    );
  }

  static TextStyle labelLarge(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      letterSpacing: 1.5,
      textBaseline: TextBaseline.alphabetic,
    );
  }

  static TextStyle labelMedium(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      letterSpacing: 1.0,
      textBaseline: TextBaseline.alphabetic,
    );
  }

  static TextStyle labelSmall(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      letterSpacing: 1.5,
      textBaseline: TextBaseline.alphabetic,
    );
  }

  // Secondary text variants
  static TextStyle bodyLargeSecondary(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
      letterSpacing: 0,
    );
  }

  static TextStyle bodyMediumSecondary(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: AppColors.textSecondary,
      letterSpacing: 0,
    );
  }

  static TextStyle bodySmallSecondary(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.textSecondary,
      letterSpacing: 0,
    );
  }
}

// Gradients
class AppGradients {
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.accentStart, // #4F46E5
      AppColors.accentEnd, // #7C3AED
    ],
  );

  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.dangerStart, // #F43F5E
      AppColors.dangerEnd, // #DC2626
    ],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.goldGlow, // #F59E0B
      AppColors.gold, // #FACC15
    ],
  );
}

// Shadows
class AppShadows {
  // Neon glow for primary buttons
  static const List<BoxShadow> neonGlow = [
    BoxShadow(
      color: Color.fromARGB(115, 124, 58, 237), // rgba(124,58,237,.45)
      blurRadius: 24,
      spreadRadius: 0,
    ),
  ];

  // Card drop shadow
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color.fromARGB(25, 0, 0, 0),
      blurRadius: 16,
      offset: Offset(0, 8),
    ),
  ];

  // Elevated surface shadow
  static const List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: Color.fromARGB(30, 0, 0, 0),
      blurRadius: 24,
      offset: Offset(0, 12),
    ),
  ];
}

// Radii
class AppRadii {
  static const double large = 24.0; // Primary buttons, cards, glass panels
  static const double medium = 18.0; // Medium components
  static const double small = 12.0; // Small buttons, inputs
  static const double rounded = 4.0; // Minimal rounding
}

// Sizes
class AppSizes {
  // Button heights
  static const double buttonHeightPrimary = 56.0;
  static const double buttonHeightMedium = 48.0;
  static const double buttonHeightSmall = 40.0;

  // Icon sizes
  static const double iconXLarge = 48.0;
  static const double iconLarge = 32.0;
  static const double iconMedium = 24.0;
  static const double iconSmall = 16.0;

  // Avatar sizes
  static const double avatarXLarge = 96.0;
  static const double avatarLarge = 64.0;
  static const double avatarMedium = 48.0;
  static const double avatarSmall = 32.0;

  // Spacing
  static const double spacingXXS = 2.0;
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;
  static const double spacingXXL = 48.0;
}

// Durations for animations
class AppDurations {
  static const Duration short = Duration(milliseconds: 300);
  static const Duration medium = Duration(milliseconds: 500);
  static const Duration long = Duration(milliseconds: 800);
  static const Duration extraLong = Duration(milliseconds: 1200);
}

// Theme data
ThemeData createAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bgPrimary,
    canvasColor: AppColors.bgPrimary,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accentStart,
      onPrimary: AppColors.textPrimary,
      secondary: AppColors.accentEnd,
      onSecondary: AppColors.textPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      background: AppColors.bgPrimary,
      onBackground: AppColors.textPrimary,
      error: AppColors.dangerStart,
      onError: AppColors.textPrimary,
    ),
    textTheme: TextTheme(
      displayLarge: GoogleFonts.inter(
        fontSize: 48,
        fontWeight: FontWeight.w900,
        color: AppColors.textPrimary,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
      displaySmall: GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      headlineSmall: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: 1.0,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bgPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      titleTextStyle: GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.bgSecondary,
      selectedItemColor: AppColors.accentEnd,
      unselectedItemColor: AppColors.textSecondary,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.glassLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.glassBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.accentHighlight),
      ),
      hintStyle: GoogleFonts.inter(
        color: AppColors.textSecondary,
        fontSize: 16,
      ),
    ),
  );
}
