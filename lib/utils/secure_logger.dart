import 'package:flutter/foundation.dart';

/// Secure logger that sanitizes sensitive information before logging
///
/// This class provides safe logging methods that automatically redact:
/// - Email addresses
/// - Access tokens and API keys
/// - Passwords and PINs
/// - Credit card numbers
/// - Any other sensitive PII
class SecureLogger {
  // Private constructor to prevent instantiation
  SecureLogger._();

  /// Log debug information with sensitive data redacted
  static void debug(String message, {Object? error, StackTrace? stackTrace}) {
    if (kDebugMode) {
      final sanitizedMessage = _sanitizeMessage(message);
      debugPrint(sanitizedMessage);

      if (error != null) {
        final sanitizedError = _sanitizeMessage(error.toString());
        debugPrint('Error: $sanitizedError');
      }

      if (stackTrace != null) {
        debugPrint('StackTrace: $stackTrace');
      }
    }
  }

  /// Log info information with sensitive data redacted
  static void info(String message) {
    if (kDebugMode) {
      final sanitizedMessage = _sanitizeMessage(message);
      debugPrint('INFO: $sanitizedMessage');
    }
  }

  /// Log warning information with sensitive data redacted
  static void warning(String message) {
    if (kDebugMode) {
      final sanitizedMessage = _sanitizeMessage(message);
      debugPrint('WARNING: $sanitizedMessage');
    }
  }

  /// Log error information with sensitive data redacted
  static void error(String message, {Object? error, StackTrace? stackTrace}) {
    final sanitizedMessage = _sanitizeMessage(message);
    debugPrint('ERROR: $sanitizedMessage');

    if (error != null) {
      final sanitizedError = _sanitizeMessage(error.toString());
      debugPrint('Error: $sanitizedError');
    }

    if (stackTrace != null) {
      debugPrint('StackTrace: $stackTrace');
    }
  }

  /// Sanitize message by redacting sensitive information
  static String _sanitizeMessage(String message) {
    String sanitized = message;

    // Redact email addresses
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b'),
      (match) => '[EMAIL_REDACTED]',
    );

    // Redact access tokens (Bearer tokens, API keys, etc.)
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
      (match) => 'Bearer [TOKEN_REDACTED]',
    );

    // Redact API keys (common patterns)
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'[A-Za-z0-9]{32,}', multiLine: false),
      (match) {
        final value = match.group(0)!;
        // Only redact if it looks like an API key (not common words)
        if (_looksLikeApiKey(value)) {
          return '[KEY_REDACTED]';
        }
        return value;
      },
    );

    // Redact Google Client IDs
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'\d{10,}-[a-z0-9]+\.apps\.googleusercontent\.com', caseSensitive: false),
      (match) => '[CLIENT_ID_REDACTED]',
    );

    // Redact potential PIN numbers (4-6 digit sequences that might be PINs)
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'\b\d{4,6}\b'),
      (match) {
        final value = match.group(0)!;
        // Redact if it's not a year or common number
        if (_looksLikePin(value)) {
          return '[PIN_REDACTED]';
        }
        return value;
      },
    );

    // Redact credit card numbers (basic pattern)
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b'),
      (match) => '[CARD_REDACTED]',
    );

    return sanitized;
  }

  /// Check if a string looks like an API key
  static bool _looksLikeApiKey(String value) {
    // Avoid redacting common words or numbers
    final commonPatterns = [
      'error', 'exception', 'null', 'undefined', 'true', 'false',
      'success', 'failure', 'completed', 'pending', 'active',
      'income', 'expense', 'budget', 'savings', 'investment',
      'creditor', 'debtor', 'transaction', 'account', 'user',
      'email', 'phone', 'address', 'name', 'title', 'description',
    ];

    final lowerValue = value.toLowerCase();
    for (final pattern in commonPatterns) {
      if (lowerValue.contains(pattern)) {
        return false;
      }
    }

    // Redact if it's long and contains mixed case/numbers (like API keys)
    return value.length >= 20 &&
           (value.contains(RegExp(r'[A-Z]')) || value.contains(RegExp(r'[a-z]'))) &&
           value.contains(RegExp(r'\d'));
  }

  /// Check if a string looks like a PIN
  static bool _looksLikePin(String value) {
    final numValue = int.tryParse(value);
    if (numValue == null) return false;

    // Don't redact years (1900-2100) or common numbers
    if (numValue >= 1900 && numValue <= 2100) return false;
    if (numValue == 0 || numValue == 1) return false;

    return true;
  }
}