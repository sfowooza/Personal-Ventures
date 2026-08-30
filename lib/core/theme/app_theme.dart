import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/colors.dart';
import 'sleek_page_transitions.dart';

class AppTheme {
  // Primary Colors - Ventures Brand Color
  static const Color venturesPrimary = Color(0xFF1B17FF);
  static const Color venturesSecondary = Color(0xFF6C68FF);

  // Extended Color Palette
  static const Color accentBlue = Color(0xFF4FC3F7);
  static const Color accentPurple = Color(0xFF7C4DFF);
  static const Color accentTeal = Color(0xFF00E5FF);
  static const Color accentAmber = Color(0xFFFFD54F);
  static const Color accentPink = Color(0xFFFF4081);
  static const Color accentCyan = Color(0xFF00E5FF);

  // Gradient Definitions
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1B17FF), Color(0xFF6C68FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF00C853), Color(0xFF69F0AE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warningGradient = LinearGradient(
    colors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient errorGradient = LinearGradient(
    colors: [Color(0xFFFF5252), Color(0xFFFF8A80)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient incomeGradient = LinearGradient(
    colors: [Color(0xFF1B17FF), Color(0xFF5C59FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient expenseGradient = LinearGradient(
    colors: [Color(0xFFFF5252), Color(0xFFFF8A80)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient savingsGradient = LinearGradient(
    colors: [Color(0xFF00C853), Color(0xFF69F0AE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient investmentGradient = LinearGradient(
    colors: [Color(0xFF9C27B0), Color(0xFFE1BEE7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Glassmorphism Colors
  static const Color glassLight = Color(0x1AFFFFFF);
  static const Color glassMedium = Color(0x33FFFFFF);
  static const Color glassDark = Color(0x4DFFFFFF);
  static const Color glassBorder = Color(0x33FFFFFF);

  // Category Accent Colors
  static const Color categoryFamily = Color(0xFFE91E63);
  static const Color categoryPersonal = Color(0xFF9C27B0);
  static const Color categoryBusiness = Color(0xFF3F51B5);
  static const Color categoryEducation = Color(0xFF2196F3);
  static const Color categoryHealthcare = Color(0xFFF44336);
  static const Color categoryTransport = Color(0xFFFF9800);
  static const Color categoryUtilities = Color(0xFF607D8B);
  static const Color categoryFood = Color(0xFFFFEB3B);
  static const Color categoryEntertainment = Color(0xFFE040FB);
  static const Color categoryShopping = Color(0xFF00BCD4);
  static const Color categoryInvestment = Color(0xFF4CAF50);
  static const Color categoryCharity = Color(0xFF8BC34A);
  static const Color categoryTaxes = Color(0xFF795548);
  static const Color categoryInsurance = Color(0xFF009688);
  static const Color categoryDebt = Color(0xFFFF5722);

  // Elevation System
  static const double elevationNone = 0;
  static const double elevationLow = 2;
  static const double elevationMedium = 6;
  static const double elevationHigh = 12;
  static const double elevationVeryHigh = 20;

  // Shadow Definitions — strong enough to be visible
  static List<BoxShadow> shadowNone = [];
  static List<BoxShadow> shadowLow = [
    BoxShadow(
      color: Color(0x1A000000),
      offset: Offset(0, 1),
      blurRadius: 3,
      spreadRadius: 0,
    ),
  ];
  static List<BoxShadow> shadowMedium = [
    BoxShadow(
      color: Color(0x29000000),
      offset: Offset(0, 2),
      blurRadius: 6,
      spreadRadius: 1,
    ),
  ];
  static List<BoxShadow> shadowHigh = [
    BoxShadow(
      color: Color(0x33000000),
      offset: Offset(0, 4),
      blurRadius: 12,
      spreadRadius: 2,
    ),
  ];
  static List<BoxShadow> shadowVeryHigh = [
    BoxShadow(
      color: Color(0x40000000),
      offset: Offset(0, 8),
      blurRadius: 20,
      spreadRadius: 4,
    ),
  ];

  // Typography Extensions
  static const FontWeight fontWeightThin = FontWeight.w100;
  static const FontWeight fontWeightExtraLight = FontWeight.w200;
  static const FontWeight fontWeightLight = FontWeight.w300;
  static const FontWeight fontWeightRegular = FontWeight.w400;
  static const FontWeight fontWeightMedium = FontWeight.w500;
  static const FontWeight fontWeightSemiBold = FontWeight.w600;
  static const FontWeight fontWeightBold = FontWeight.w700;
  static const FontWeight fontWeightExtraBold = FontWeight.w800;
  static const FontWeight fontWeightBlack = FontWeight.w900;

  // Custom Text Styles
  static const TextStyle displayLarge = TextStyle(
    fontSize: 57,
    fontWeight: fontWeightRegular,
    letterSpacing: -0.25,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 45,
    fontWeight: fontWeightRegular,
  );

  static const TextStyle displaySmall = TextStyle(
    fontSize: 36,
    fontWeight: fontWeightRegular,
  );

  static const TextStyle headlineLarge = TextStyle(
    fontSize: 32,
    fontWeight: fontWeightRegular,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 28,
    fontWeight: fontWeightRegular,
  );

  static const TextStyle headlineSmall = TextStyle(
    fontSize: 24,
    fontWeight: fontWeightRegular,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 22,
    fontWeight: fontWeightSemiBold,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: fontWeightMedium,
    letterSpacing: 0.15,
  );

  static const TextStyle titleSmall = TextStyle(
    fontSize: 14,
    fontWeight: fontWeightMedium,
    letterSpacing: 0.1,
  );

  static const TextStyle labelLarge = TextStyle(
    fontSize: 14,
    fontWeight: fontWeightMedium,
    letterSpacing: 0.1,
  );

  static const TextStyle labelMedium = TextStyle(
    fontSize: 12,
    fontWeight: fontWeightMedium,
    letterSpacing: 0.5,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: fontWeightMedium,
    letterSpacing: 0.5,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: fontWeightRegular,
    letterSpacing: 0.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: fontWeightRegular,
    letterSpacing: 0.25,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: fontWeightRegular,
    letterSpacing: 0.4,
  );

  // Animated Text Styles
  static const TextStyle animatedHeading = TextStyle(
    fontSize: 24,
    fontWeight: fontWeightBold,
    letterSpacing: -0.5,
  );

  static const TextStyle animatedSubtitle = TextStyle(
    fontSize: 16,
    fontWeight: fontWeightSemiBold,
    letterSpacing: 0.25,
  );

  // Surface Opacity Levels for Glass Effect
  static const double glassOpacityLight = 0.06;
  static const double glassOpacityMedium = 0.12;
  static const double glassOpacityDark = 0.24;

  // Animation Durations
  static const Duration fastAnimation = Duration(milliseconds: 150);
  static const Duration normalAnimation = Duration(milliseconds: 300);
  static const Duration slowAnimation = Duration(milliseconds: 600);
  static const Duration verySlowAnimation = Duration(milliseconds: 900);

  // Easing Curves
  static const Curve easeOutCurve = Curves.easeOut;
  static const Curve easeInOutCurve = Curves.easeInOut;
  static const Curve bounceInCurve = Curves.bounceOut;
  static const Curve elasticCurve = Curves.elasticOut;

  // Page Transitions
  static Widget slideUpTransition(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    const begin = Offset(0.0, 1.0);
    const end = Offset.zero;
    const curve = easeOutCurve;

    var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
    var offsetAnimation = animation.drive(tween);

    return SlideTransition(
      position: offsetAnimation,
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  static Widget slideRightTransition(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    // Incoming page slides in from the left with fade + subtle scale.
    const begin = Offset(-1.0, 0.0);
    const end = Offset.zero;
    const curve = Curves.easeOutCubic;

    var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
    var offsetAnimation = animation.drive(tween);

    // Outgoing page slides right with parallax + slight fade.
    final secondaryTween = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.3, 0.0),
    ).chain(CurveTween(curve: curve));
    final secondaryOffset = secondaryAnimation.drive(secondaryTween);
    final secondaryFade = Tween<double>(begin: 1.0, end: 0.7)
        .chain(CurveTween(curve: Curves.easeOut));
    final secondaryOpacity = secondaryAnimation.drive(secondaryFade);

    return SlideTransition(
      position: secondaryOffset,
      child: FadeTransition(
        opacity: secondaryOpacity,
        child: SlideTransition(
          position: offsetAnimation,
          child: FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: curve),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  static Widget fadeInTransition(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.95, end: 1.0).animate(animation),
        child: child,
      ),
    );
  }

  static Widget scaleTransition(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: animation, curve: easeInOutCurve),
      ),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  // Light Theme
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SleekPageTransitionsBuilder(),
        TargetPlatform.iOS: SleekPageTransitionsBuilder(),
      },
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: venturesPrimary,
      brightness: Brightness.light,
      primary: venturesPrimary,
      secondary: venturesSecondary,
      error: AppColors.primaryRed,
      surface: Colors.white,
      onSurface: AppColors.grey900,
      onSurfaceVariant: AppColors.grey700,
      outline: AppColors.grey400,
      outlineVariant: AppColors.grey300,
    ),
    textTheme: GoogleFonts.interTextTheme(),
    appBarTheme: AppBarTheme(
      elevation: elevationNone,
      centerTitle: true,
      backgroundColor: Colors.white,
      foregroundColor: AppColors.grey900,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: fontWeightSemiBold,
        color: AppColors.grey900,
      ),
      iconTheme: IconThemeData(color: AppColors.grey900),
    ),
    cardTheme: CardThemeData(
      elevation: elevationLow,
      color: Colors.white,
      shadowColor: Color(0x33000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.grey200, width: 0.5),
      ),
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 0),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.grey100,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.grey300, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.grey300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: venturesPrimary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primaryRed, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primaryRed, width: 2),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: venturesPrimary,
      foregroundColor: Colors.white,
      elevation: elevationMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: venturesPrimary,
        foregroundColor: Colors.white,
        elevation: elevationLow,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: venturesPrimary,
        side: BorderSide(color: venturesPrimary, width: 2),
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: venturesPrimary,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: venturesPrimary,
      unselectedItemColor: AppColors.grey600,
      type: BottomNavigationBarType.fixed,
      elevation: elevationHigh,
      selectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: fontWeightSemiBold,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: fontWeightMedium,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: venturesPrimary,
      unselectedLabelColor: AppColors.grey600,
      indicatorColor: venturesPrimary,
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: fontWeightSemiBold,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: fontWeightMedium,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.grey900,
      contentTextStyle: GoogleFonts.inter(
        color: Colors.white,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.grey300,
      thickness: 1,
      space: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.grey100,
      selectedColor: venturesPrimary.withOpacity(0.2),
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: fontWeightMedium,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      side: BorderSide.none,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: venturesPrimary,
      linearTrackColor: AppColors.grey200,
      circularTrackColor: AppColors.grey200,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return venturesPrimary;
        }
        return AppColors.grey400;
      }),
      trackColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return venturesPrimary.withOpacity(0.5);
        }
        return AppColors.grey300;
      }),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return venturesPrimary;
        }
        return Colors.transparent;
      }),
      checkColor: MaterialStateProperty.all(Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return venturesPrimary;
        }
        return AppColors.grey400;
      }),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: venturesPrimary,
      inactiveTrackColor: AppColors.grey200,
      thumbColor: venturesPrimary,
      overlayColor: venturesPrimary.withOpacity(0.2),
    ),
    iconTheme: IconThemeData(
      color: AppColors.grey900,
    ),
  );
}