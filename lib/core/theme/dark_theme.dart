import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/colors.dart';
import 'app_theme.dart';
import 'sleek_page_transitions.dart';

class AppDarkTheme {
  // True Black OLED Option
  static const Color oledBlack = Color(0xFF000000);
  static const Color oledSurface = Color(0xFF0A0A0A);
  static const Color oledCard = Color(0xFF111111);

  // Dark-specific Gradients
  static const LinearGradient darkPrimaryGradient = LinearGradient(
    colors: [Color(0xFF5C59FF), Color(0xFF1B17FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkSuccessGradient = LinearGradient(
    colors: [Color(0xFF69F0AE), Color(0xFF00C853)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkWarningGradient = LinearGradient(
    colors: [Color(0xFFFFB74D), Color(0xFFFF9800)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkErrorGradient = LinearGradient(
    colors: [Color(0xFFFF8A80), Color(0xFFFF5252)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Dark Glassmorphism Colors
  static const Color darkGlassLight = Color(0x0A000000);
  static const Color darkGlassMedium = Color(0x15000000);
  static const Color darkGlassDark = Color(0x20000000);
  static const Color darkGlassBorder = Color(0x1FFFFFFF);

  // Dark Shadow Definitions (glowing effect)
  static List<BoxShadow> darkShadowNone = [];
  static List<BoxShadow> darkShadowLow = [
    BoxShadow(
      color: Color(0x0A000000),
      offset: Offset(0, 1),
      blurRadius: 2,
      spreadRadius: 0,
    ),
  ];
  static List<BoxShadow> darkShadowMedium = [
    BoxShadow(
      color: Color(0x15000000),
      offset: Offset(0, 2),
      blurRadius: 4,
      spreadRadius: 1,
    ),
  ];
  static List<BoxShadow> darkShadowHigh = [
    BoxShadow(
      color: Color(0x20000000),
      offset: Offset(0, 4),
      blurRadius: 8,
      spreadRadius: 2,
    ),
  ];
  static List<BoxShadow> darkShadowGlow = [
    BoxShadow(
      color: Color(0x1F5C59FF),
      offset: Offset(0, 0),
      blurRadius: 20,
      spreadRadius: 0,
    ),
  ];

  // Reduced Eye Strain Colors
  static const Color reducedStrainBackground = Color(0xFF0A0A0A);
  static const Color reducedStrainSurface = Color(0xFF161616);
  static const Color reducedStrainCard = Color(0xFF1E1E1E);
  static const Color reducedStrainText = Color(0xFFEEEEEE);
  static const Color reducedStrainTextSecondary = Color(0xFFB0B0B0);

  // Dark Category Accent Colors (optimized for dark mode)
  static const Color darkCategoryFamily = Color(0xFFF06292);
  static const Color darkCategoryPersonal = Color(0xFFBA68C8);
  static const Color darkCategoryBusiness = Color(0xFF7986CB);
  static const Color darkCategoryEducation = Color(0xFF64B5F6);
  static const Color darkCategoryHealthcare = Color(0xFFEF5350);
  static const Color darkCategoryTransport = Color(0xFFFFB74D);
  static const Color darkCategoryUtilities = Color(0xFF90A4AE);
  static const Color darkCategoryFood = Color(0xFFFFE082);
  static const Color darkCategoryEntertainment = Color(0xFFE040FB);
  static const Color darkCategoryShopping = Color(0xFF4DD0E1);
  static const Color darkCategoryInvestment = Color(0xFF81C784);
  static const Color darkCategoryCharity = Color(0xFFAED581);
  static const Color darkCategoryTaxes = Color(0xFFA1887F);
  static const Color darkCategoryInsurance = Color(0xFF4DB6AC);
  static const Color darkCategoryDebt = Color(0xFFFF7043);

  // Dark Mode Text Styles
  static const TextStyle darkDisplayLarge = TextStyle(
    fontSize: 57,
    fontWeight: AppTheme.fontWeightRegular,
    letterSpacing: -0.25,
    color: reducedStrainText,
  );

  static const TextStyle darkDisplayMedium = TextStyle(
    fontSize: 45,
    fontWeight: AppTheme.fontWeightRegular,
    color: reducedStrainText,
  );

  static const TextStyle darkDisplaySmall = TextStyle(
    fontSize: 36,
    fontWeight: AppTheme.fontWeightRegular,
    color: reducedStrainText,
  );

  static const TextStyle darkHeadlineLarge = TextStyle(
    fontSize: 32,
    fontWeight: AppTheme.fontWeightRegular,
    color: reducedStrainText,
  );

  static const TextStyle darkHeadlineMedium = TextStyle(
    fontSize: 28,
    fontWeight: AppTheme.fontWeightRegular,
    color: reducedStrainText,
  );

  static const TextStyle darkHeadlineSmall = TextStyle(
    fontSize: 24,
    fontWeight: AppTheme.fontWeightRegular,
    color: reducedStrainText,
  );

  static const TextStyle darkTitleLarge = TextStyle(
    fontSize: 22,
    fontWeight: AppTheme.fontWeightSemiBold,
    color: reducedStrainText,
  );

  static const TextStyle darkTitleMedium = TextStyle(
    fontSize: 16,
    fontWeight: AppTheme.fontWeightMedium,
    letterSpacing: 0.15,
    color: reducedStrainText,
  );

  static const TextStyle darkTitleSmall = TextStyle(
    fontSize: 14,
    fontWeight: AppTheme.fontWeightMedium,
    letterSpacing: 0.1,
    color: reducedStrainText,
  );

  static const TextStyle darkBodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: AppTheme.fontWeightRegular,
    letterSpacing: 0.5,
    color: reducedStrainTextSecondary,
  );

  static const TextStyle darkBodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: AppTheme.fontWeightRegular,
    letterSpacing: 0.25,
    color: reducedStrainTextSecondary,
  );

  static const TextStyle darkBodySmall = TextStyle(
    fontSize: 12,
    fontWeight: AppTheme.fontWeightRegular,
    letterSpacing: 0.4,
    color: reducedStrainTextSecondary,
  );

  // Dark Animated Text Styles
  static const TextStyle darkAnimatedHeading = TextStyle(
    fontSize: 24,
    fontWeight: AppTheme.fontWeightBold,
    letterSpacing: -0.5,
    color: reducedStrainText,
  );

  static const TextStyle darkAnimatedSubtitle = TextStyle(
    fontSize: 16,
    fontWeight: AppTheme.fontWeightSemiBold,
    letterSpacing: 0.25,
    color: reducedStrainTextSecondary,
  );

  // Dark Theme
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SleekPageTransitionsBuilder(),
        TargetPlatform.iOS: SleekPageTransitionsBuilder(),
      },
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primaryGreen,
      brightness: Brightness.dark,
      primary: AppColors.primaryGreenLight,
      secondary: AppColors.secondaryGreen,
      error: AppColors.primaryRedLight,
      surface: AppColors.surfaceDark,
      onSurface: AppColors.grey100,
      onSurfaceVariant: AppColors.grey400,
      background: reducedStrainBackground,
      onBackground: reducedStrainText,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    scaffoldBackgroundColor: reducedStrainBackground,
    appBarTheme: AppBarTheme(
      elevation: AppTheme.elevationNone,
      centerTitle: true,
      backgroundColor: reducedStrainSurface,
      foregroundColor: reducedStrainText,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: AppTheme.fontWeightSemiBold,
        color: reducedStrainText,
      ),
      iconTheme: IconThemeData(color: reducedStrainText),
    ),
    cardTheme: CardThemeData(
      elevation: AppTheme.elevationNone,
      color: reducedStrainCard,
      shadowColor: Color(0x12000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(color: AppColors.grey700, width: 1),
      ),
      margin: EdgeInsets.symmetric(vertical: AppTheme.spaceSm, horizontal: 0),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.grey800,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: AppColors.grey600, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: AppColors.grey600, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: AppColors.primaryGreenLight, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: AppColors.primaryRedLight, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: AppColors.primaryRedLight, width: 2),
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppTheme.spaceLg,
        vertical: AppTheme.spaceLg,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primaryGreen,
      foregroundColor: Colors.white,
      elevation: AppTheme.elevationLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: AppTheme.elevationNone,
        shadowColor: const Color(0x1A000000),
        minimumSize: const Size(64, AppTheme.buttonHeight),
        padding: EdgeInsets.symmetric(
          horizontal: AppTheme.spaceXl,
          vertical: AppTheme.spaceLg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryGreenLight,
        side: BorderSide(color: AppColors.primaryGreenLight, width: 1.5),
        minimumSize: const Size(64, AppTheme.buttonHeight),
        padding: EdgeInsets.symmetric(
          horizontal: AppTheme.spaceXl,
          vertical: AppTheme.spaceLg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryGreenLight,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: reducedStrainSurface,
      selectedItemColor: AppColors.primaryGreenLight,
      unselectedItemColor: AppColors.grey500,
      type: BottomNavigationBarType.fixed,
      elevation: AppTheme.elevationHigh,
      selectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: AppTheme.fontWeightSemiBold,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: AppTheme.fontWeightMedium,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.primaryGreenLight,
      unselectedLabelColor: AppColors.grey500,
      indicatorColor: AppColors.primaryGreenLight,
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: AppTheme.fontWeightSemiBold,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: AppTheme.fontWeightMedium,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: reducedStrainCard,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: reducedStrainCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.grey800,
      contentTextStyle: GoogleFonts.inter(
        color: Colors.white,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.grey700,
      thickness: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.grey800,
      selectedColor: AppColors.primaryGreen.withOpacity(0.3),
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: AppTheme.fontWeightMedium,
        color: AppColors.grey100,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      side: BorderSide(color: AppColors.grey600),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.primaryGreenLight,
      linearTrackColor: AppColors.grey700,
      circularTrackColor: AppColors.grey700,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen;
        }
        return AppColors.grey500;
      }),
      trackColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen.withOpacity(0.5);
        }
        return AppColors.grey700;
      }),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen;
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
          return AppColors.primaryGreen;
        }
        return AppColors.grey500;
      }),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primaryGreenLight,
      inactiveTrackColor: AppColors.grey700,
      thumbColor: AppColors.primaryGreenLight,
      overlayColor: AppColors.primaryGreen.withOpacity(0.2),
    ),
    iconTheme: IconThemeData(
      color: AppColors.grey100,
    ),
  );

  // OLED Theme (True Black for OLED displays)
  static ThemeData oledTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SleekPageTransitionsBuilder(),
        TargetPlatform.iOS: SleekPageTransitionsBuilder(),
      },
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primaryGreen,
      brightness: Brightness.dark,
      primary: AppColors.primaryGreenLight,
      secondary: AppColors.secondaryGreen,
      error: AppColors.primaryRedLight,
      surface: oledSurface,
      onSurface: reducedStrainText,
      onSurfaceVariant: reducedStrainTextSecondary,
      background: oledBlack,
      onBackground: reducedStrainText,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    scaffoldBackgroundColor: oledBlack,
    appBarTheme: AppBarTheme(
      elevation: AppTheme.elevationNone,
      centerTitle: true,
      backgroundColor: oledSurface,
      foregroundColor: reducedStrainText,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: AppTheme.fontWeightSemiBold,
        color: reducedStrainText,
      ),
      iconTheme: IconThemeData(color: reducedStrainText),
    ),
    cardTheme: CardThemeData(
      elevation: AppTheme.elevationNone,
      color: oledCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(color: AppColors.grey800, width: 1),
      ),
      margin: EdgeInsets.symmetric(vertical: AppTheme.spaceSm, horizontal: 0),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.grey800,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: AppColors.primaryGreenLight, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        borderSide: BorderSide(color: AppColors.primaryRedLight, width: 2),
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: AppTheme.spaceLg,
        vertical: AppTheme.spaceLg,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primaryGreen,
      foregroundColor: Colors.white,
      elevation: AppTheme.elevationLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: AppTheme.elevationNone,
        shadowColor: const Color(0x1A000000),
        minimumSize: const Size(64, AppTheme.buttonHeight),
        padding: EdgeInsets.symmetric(
          horizontal: AppTheme.spaceXl,
          vertical: AppTheme.spaceLg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryGreenLight,
        side: BorderSide(color: AppColors.primaryGreenLight, width: 1.5),
        minimumSize: const Size(64, AppTheme.buttonHeight),
        padding: EdgeInsets.symmetric(
          horizontal: AppTheme.spaceXl,
          vertical: AppTheme.spaceLg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryGreenLight,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: oledSurface,
      selectedItemColor: AppColors.primaryGreenLight,
      unselectedItemColor: AppColors.grey500,
      type: BottomNavigationBarType.fixed,
      elevation: AppTheme.elevationHigh,
      selectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: AppTheme.fontWeightSemiBold,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: AppTheme.fontWeightMedium,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.primaryGreenLight,
      unselectedLabelColor: AppColors.grey500,
      indicatorColor: AppColors.primaryGreenLight,
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: AppTheme.fontWeightSemiBold,
      ),
      unselectedLabelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: AppTheme.fontWeightMedium,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: oledCard,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: oledCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.grey800,
      contentTextStyle: GoogleFonts.inter(
        color: Colors.white,
        fontSize: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.grey700,
      thickness: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.grey800,
      selectedColor: AppColors.primaryGreen.withOpacity(0.3),
      labelStyle: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: AppTheme.fontWeightMedium,
        color: reducedStrainText,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      side: BorderSide(color: AppColors.grey600),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: AppColors.primaryGreenLight,
      linearTrackColor: AppColors.grey700,
      circularTrackColor: AppColors.grey700,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen;
        }
        return AppColors.grey500;
      }),
      trackColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen.withOpacity(0.5);
        }
        return AppColors.grey700;
      }),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.selected)) {
          return AppColors.primaryGreen;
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
          return AppColors.primaryGreen;
        }
        return AppColors.grey500;
      }),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.primaryGreenLight,
      inactiveTrackColor: AppColors.grey700,
      thumbColor: AppColors.primaryGreenLight,
      overlayColor: AppColors.primaryGreen.withOpacity(0.2),
    ),
    iconTheme: IconThemeData(
      color: reducedStrainText,
    ),
  );
}
