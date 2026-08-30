class AppConstants {
  // App Info
  static const String appName = 'Inome';
  // Version is read at runtime via package_info_plus in settings_screen.dart.
  // This constant is a fallback only and should match pubspec.yaml.
  static const String appVersion = '1.0.1';

  // Storage Keys
  static const String keyIsLoggedIn = 'is_logged_in';
  static const String keyHasCompletedOnboarding = 'has_completed_onboarding';
  static const String keySelectedCurrency = 'selected_currency';
  static const String keySelectedTheme = 'selected_theme';

  // Default Values
  static const String defaultCurrency = 'UGX'; // Ugandan Shilling
  static const int pinLength = 4;
  static const int maxPinAttempts = 3;

  // Date Formats
  static const String dateFormatDisplay = 'MMM dd, yyyy';
  static const String dateFormatStorage = 'yyyy-MM-dd';
  static const String dateFormatMonthYear = 'MMMM yyyy';
  static const String dateFormatShort = 'MMM dd';
  static const String dateFormatTime = 'HH:mm';

  // Animation Durations
  static const int animationDurationShort = 200;
  static const int animationDurationMedium = 300;
  static const int animationDurationLong = 500;

  // Pagination
  static const int defaultPageSize = 20;

  // File Limits
  static const int maxFileSize = 10 * 1024 * 1024; // 10MB
  static const List<String> supportedImageFormats = ['jpg', 'jpeg', 'png'];
  static const List<String> supportedDocumentFormats = ['pdf', 'doc', 'docx'];

  // Financial Thresholds
  static const double healthySavingsRate = 0.20; // 20%
  static const double healthyDebtToIncomeRatio = 0.36; // 36%
  static const double emergencyFundMonths = 6;

  // Budget Alerts
  static const double budgetWarningThreshold = 0.80; // 80%
  static const double budgetCriticalThreshold = 1.0; // 100%
}

class DatabaseConstants {
  static const String databaseName = 'inome_db';
  static const int databaseVersion = 1;
  static const int maxInsightsAge = 30; // days
}

class SecurityConstants {
  static const int minPasswordLength = 8;
  static const int encryptionKeySize = 32;
  static const int ivLength = 16;
  static const String saltKey = 'inome_salt';
  static const String masterKeyKey = 'inome_master_key';
}
