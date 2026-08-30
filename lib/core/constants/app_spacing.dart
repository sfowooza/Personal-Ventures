import 'package:flutter/material.dart';

/// Shared spacing scale for consistent layout across the app.
///
/// Usage:
/// ```dart
/// SizedBox(height: AppSpacing.md)  // instead of SizedBox(height: 12)
/// EdgeInsets.all(AppSpacing.lg)    // instead of EdgeInsets.all(16)
/// ```
class AppSpacing {
  AppSpacing._();

  // Vertical / horizontal spacing
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  // Common SizedBox shortcuts
  static const SizedBox xsBox = SizedBox(height: xs);
  static const SizedBox smBox = SizedBox(height: sm);
  static const SizedBox mdBox = SizedBox(height: md);
  static const SizedBox lgBox = SizedBox(height: lg);
  static const SizedBox xlBox = SizedBox(height: xl);
  static const SizedBox xxlBox = SizedBox(height: xxl);
}

/// Shared border radius scale for consistent corner rounding.
///
/// Usage:
/// ```dart
/// BorderRadius.circular(AppBorderRadius.lg)  // instead of BorderRadius.circular(16)
/// ```
class AppBorderRadius {
  AppBorderRadius._();

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;

  // Common BorderRadius shortcuts
  static const BorderRadius xsR = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smR = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdR = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgR = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlR = BorderRadius.all(Radius.circular(xl));
}
