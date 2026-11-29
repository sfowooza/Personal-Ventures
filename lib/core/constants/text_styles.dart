import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'colors.dart';

/// App type scale.
///
/// Wave 1 keeps every existing method/signature intact and only tightens
/// rhythm (letter spacing + line height) so headings read as display/headline
/// and long lists stay comfortable. Sizes and semantic colors are unchanged.
class AppTextStyles {
  // ── Scale tokens ─────────────────────────────────────────────
  static const double displaySize = 32;
  static const double headlineSize = 24;
  static const double titleSize = 16;
  static const double bodySize = 14;
  static const double labelSize = 12;

  static const double headingHeight = 1.2;
  static const double bodyHeight = 1.45;
  static const double labelHeight = 1.3;

  // ── Semantic roles ───────────────────────────────────────────
  /// Largest page-level statement (display).
  static TextStyle display(BuildContext context) => h1(context);

  /// Section headline.
  static TextStyle headline(BuildContext context) => h3(context);

  /// Card / list section title.
  static TextStyle sectionTitle(BuildContext context) => h5(context);

  /// Default reading text.
  static TextStyle body(BuildContext context) => bodyMedium(context);

  /// Supporting metadata / chip text.
  static TextStyle label(BuildContext context) => labelMedium(context);

  // Heading Styles
  static TextStyle h1(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: displaySize,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      height: 1.15,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle h2(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 28,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
      height: headingHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle h3(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: headlineSize,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: headingHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle h4(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      height: 1.25,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle h5(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.15,
      height: 1.3,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle h6(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: titleSize,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      height: 1.35,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  // Body Styles
  static TextStyle bodyLarge(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.1,
      height: bodyHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle bodyMedium(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: bodySize,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.1,
      height: bodyHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle bodySmall(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: labelSize,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.15,
      height: 1.4,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  // Label Styles
  static TextStyle labelLarge(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: bodySize,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
      height: labelHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle labelMedium(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: labelSize,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      height: labelHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle labelSmall(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.3,
      height: labelHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  // Caption Styles
  static TextStyle caption(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: labelSize,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.2,
      height: 1.4,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  // Button Styles
  static TextStyle button(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      color: Colors.white,
    );
  }

  static TextStyle buttonSmall(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: bodySize,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      color: Colors.white,
    );
  }

  // Currency/Amount Styles
  static TextStyle amountLarge(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 36,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      height: 1.1,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle amountMedium(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: headlineSize,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
      height: 1.15,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static TextStyle amountSmall(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: 1.2,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  // Colored Amount Styles (semantic colors unchanged)
  static TextStyle amountIncome(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: headlineSize,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      color: AppColors.incomeColor,
    );
  }

  static TextStyle amountExpense(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: headlineSize,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      color: AppColors.expenseColor,
    );
  }

  // Overline / Badge Styles
  static TextStyle overline(BuildContext context) {
    return GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.5,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }
}
