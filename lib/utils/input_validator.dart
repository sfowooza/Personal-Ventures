/// Input validation utilities for secure data handling
///
/// This class provides validation methods for user inputs to prevent
/// injection attacks, ensure data integrity, and maintain security.
class InputValidator {
  // Private constructor to prevent instantiation
  InputValidator._();

  /// Validate and sanitize a Google Sheets title
  ///
  /// Google Sheets titles have the following restrictions:
  /// - Must be 1-100 characters long
  /// - Cannot be empty or null
  /// - Cannot contain only whitespace
  /// - Cannot contain special characters that might cause issues
  ///
  /// Returns null if validation fails, otherwise returns the sanitized title
  static String? validateSheetTitle(String? title) {
    if (title == null) {
      return null;
    }

    final trimmedTitle = title.trim();

    // Check if empty
    if (trimmedTitle.isEmpty) {
      return null;
    }

    // Check length (Google Sheets allows up to 100 characters)
    if (trimmedTitle.length > 100) {
      return trimmedTitle.substring(0, 100).trim();
    }

    // Remove potentially dangerous characters
    // Google Sheets allows most characters, but we'll sanitize for safety
    final sanitized = trimmedTitle
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '') // Remove control characters
        .trim();

    // Final check to ensure we still have a valid title
    if (sanitized.isEmpty) {
      return null;
    }

    return sanitized;
  }

  /// Validate email address format
  static bool isValidEmail(String email) {
    if (email.isEmpty) return false;

    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  /// Validate currency code
  static bool isValidCurrencyCode(String code) {
    if (code.isEmpty || code.length != 3) return false;

    final currencyRegex = RegExp(r'^[A-Z]{3}$');
    return currencyRegex.hasMatch(code);
  }

  /// Sanitize text input to prevent injection attacks
  static String sanitizeTextInput(String input) {
    if (input.isEmpty) return input;

    return input
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '') // Remove control characters
        .trim();
  }

  /// Validate monetary amount
  static bool isValidAmount(double amount) {
    return amount >= 0 && amount <= 999999999999.99;
  }

  /// Validate date range
  static bool isValidDateRange(DateTime start, DateTime end) {
    return start.isBefore(end) || start.isAtSameMomentAs(end);
  }
}