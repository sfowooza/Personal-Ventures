import 'package:flutter/material.dart';
import 'colors.dart';

/// Shared category color and icon helpers.
///
/// Eliminates the duplicate `_getCategoryColor` / `_getCategoryIcon` maps that
/// were copy-pasted across budgets, planning notes, transaction items, and
/// add-budget/add-note sheets. All screens MUST route through these helpers
/// so that category colours stay consistent app-wide.
class CategoryColors {
  CategoryColors._();

  /// Maps a budget/expense category string to its brand colour.
  ///
  /// Falls back to [AppColors.primary] (Ventures blue) for unknown categories.
  static Color colorFor(String? category) {
    if (category == null || category.isEmpty) return AppColors.primary;
    final map = _expenseCategoryColors;
    return map[category.toLowerCase()] ?? AppColors.primary;
  }

  /// Maps a budget/expense category string to its icon.
  static IconData iconFor(String? category) {
    if (category == null || category.isEmpty) return Icons.category;
    final map = _expenseCategoryIcons;
    return map[category.toLowerCase()] ?? Icons.category;
  }

  /// Maps a planning-note category string to its colour.
  static Color planningNoteColorFor(String? category) {
    if (category == null || category.isEmpty) return AppColors.primary;
    final map = _planningNoteColors;
    return map[category.toLowerCase()] ?? AppColors.primary;
  }

  /// Maps a planning-note category string to its icon.
  static IconData planningNoteIconFor(String? category) {
    if (category == null || category.isEmpty) return Icons.note_outlined;
    final map = _planningNoteIcons;
    return map[category.toLowerCase()] ?? Icons.note_outlined;
  }

  /// Stable colour palette used by the planning-notes screen when a category
  /// is free-form (not in the predefined list). Indexes by hashCode so the
  /// same category always gets the same colour.
  static Color stableColorFor(String category) {
    final index = category.hashCode.abs() % _stablePalette.length;
    return _stablePalette[index];
  }

  // ──────────────────────────────────────────────────────────────────────
  //  Expense / budget category maps
  // ──────────────────────────────────────────────────────────────────────
  static const Map<String, Color> _expenseCategoryColors = {
    'food': AppColors.primaryOrange, // orange — matches original #FF9800
    'transport': AppColors.primaryBlue, // blue — matches original #2196F3
    'utilities': AppColors.shoppingColor, // cyan — matches original #00BCD4
    'entertainment': AppColors.primaryPurple, // purple — matches original #9C27B0
    'shopping': AppColors.familyColor, // pink — matches original #E91E63
    'healthcare': AppColors.healthcareColor, // red — matches original #F44336
    'education': AppColors.businessColor, // indigo — matches original #3F51B5
    'family': AppColors.secondaryGreen, // green — matches original #4CAF50
    'business': AppColors.taxesColor, // brown — matches original #795548
    'other': AppColors.otherColor, // grey — matches original #9E9E9E
    'personal': AppColors.personalColor,
    'investment': AppColors.investmentCategoryColor,
    'charity': AppColors.charityColor,
    'taxes': AppColors.taxesColor,
    'insurance': AppColors.insuranceColor,
    'debt': AppColors.debtCategoryColor,
    // Uganda / East Africa specific
    'airtime': Color(0xFFFFC107),        // amber — phone/airtime
    'data': Color(0xFF00BCD4),           // cyan — internet/data
    'tvSubscription': Color(0xFF7C4DFF), // deep purple — DSTV/StarTimes
    'mobileMoneyFees': Color(0xFFFF5722), // deep orange — fees/taxes
    'schoolFees': Color(0xFF3F51B5),     // indigo — education
  };

  static const Map<String, IconData> _expenseCategoryIcons = {
    'food': Icons.restaurant,
    'transport': Icons.directions_car,
    'utilities': Icons.lightbulb,
    'entertainment': Icons.movie,
    'shopping': Icons.shopping_cart,
    'healthcare': Icons.local_hospital,
    'education': Icons.school,
    'family': Icons.family_restroom,
    'business': Icons.business,
    'other': Icons.category,
    'personal': Icons.person,
    'investment': Icons.trending_up,
    'charity': Icons.volunteer_activism,
    'taxes': Icons.receipt_long,
    'insurance': Icons.shield,
    'debt': Icons.account_balance,
    // Uganda / East Africa specific
    'airtime': Icons.phone_in_talk,
    'data': Icons.wifi,
    'tvSubscription': Icons.tv,
    'mobileMoneyFees': Icons.phone_iphone,
    'schoolFees': Icons.school,
  };

  // ──────────────────────────────────────────────────────────────────────
  //  Planning-note category maps
  // ──────────────────────────────────────────────────────────────────────
  static const Map<String, Color> _planningNoteColors = {
    'financial_goal': AppColors.secondaryGreen,
    'investment_plan': AppColors.primaryBlue,
    'savings_plan': AppColors.primaryPurple,
    'debt_management': AppColors.primaryRed,
    'expense_tracking': AppColors.primaryOrange,
    'general': AppColors.utilitiesColor,
  };

  static const Map<String, IconData> _planningNoteIcons = {
    'financial_goal': Icons.flag,
    'investment_plan': Icons.trending_up,
    'savings_plan': Icons.savings,
    'debt_management': Icons.account_balance,
    'expense_tracking': Icons.receipt_long,
    'general': Icons.note_outlined,
  };

  /// Stable palette for free-form categories (matches the old planning-notes
  /// screen palette so existing notes keep their colours).
  static const List<Color> _stablePalette = [
    AppColors.primary, // Ventures Blue
    AppColors.secondaryGreen, // Green
    AppColors.primaryOrange, // Orange
    AppColors.primaryPurple, // Purple
    AppColors.primaryRed, // Red
    AppColors.shoppingColor, // Cyan
    AppColors.foodColor, // Yellow
  ];
}
