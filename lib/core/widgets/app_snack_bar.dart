import 'package:flutter/material.dart';
import '../constants/colors.dart';

/// Centralized SnackBar helpers for consistent user feedback.
///
/// Usage:
/// ```dart
/// AppSnackBar.success(context, 'Transaction saved');
/// AppSnackBar.error(context, 'Failed to save');
/// AppSnackBar.info(context, 'Syncing with Odoo...');
/// ```
class AppSnackBar {
  AppSnackBar._();

  static void success(BuildContext context, String message) {
    _show(context, message, AppColors.statusSuccess);
  }

  static void error(BuildContext context, String message) {
    _show(context, message, AppColors.statusError);
  }

  static void info(BuildContext context, String message) {
    _show(context, message, AppColors.statusInfo);
  }

  static void warning(BuildContext context, String message) {
    _show(context, message, AppColors.statusWarning);
  }

  static void _show(BuildContext context, String message, Color color) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }
}
