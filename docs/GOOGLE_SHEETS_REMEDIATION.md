# Google Sheets Export Security Remediation

**Document Version:** 1.0
**Last Updated:** 2026-05-24
**Component:** Google Sheets Export Service
**Severity:** CRITICAL

---

## Executive Summary

A comprehensive security audit of the Google Sheets export feature (`lib/services/google_sheets_service.dart`) has identified multiple **BLOCKER** vulnerabilities that must be addressed before production deployment. The most critical issues involve hardcoded OAuth credentials, inadequate error handling, and potential data exposure risks.

**Key Findings:**
- 3 Critical (BLOCKER) vulnerabilities requiring immediate attention
- 4 High priority security concerns
- Missing test coverage for security scenarios
- Inadequate logging and monitoring

**Impact:**
- **Security Risk:** OAuth client ID exposed in source code
- **Data Risk:** Sensitive financial data transmitted without proper validation
- **Availability Risk:** Poor error handling could cause data loss
- **Compliance Risk:** Insufficient audit trails for financial data exports

---

## Critical Vulnerabilities

### 1. Hardcoded OAuth Client ID (BLOCKER)

**File:** `lib/services/google_sheets_service.dart` (Line 130)

**Issue:**
```dart
static final GoogleSignIn _googleSignIn = GoogleSignIn(
  serverClientId: '288198439440-p7tqjvoqlpr9d11plbj0ikmvn9t3n26r.apps.googleusercontent.com',
  scopes: [
    'https://www.googleapis.com/auth/spreadsheets',
    'https://www.googleapis.com/auth/drive.file',
  ],
);
```

**Problem:**
- OAuth client ID is hardcoded in source code
- Credential exposed in version control history
- Cannot rotate credentials without code changes
- Violates security best practices and compliance requirements
- While `serverClientId` alone is not as critical as `clientSecret`, exposure still poses security risks

**Impact:**
- Credential harvesting from public repositories
- Difficulty in credential rotation
- Potential for unauthorized access if other credentials are compromised
- Violates OWASP A07:2021 - Identification and Authentication Failures

**Remediation Required:** IMMEDIATE

---

### 2. Inadequate Error Handling and Data Loss Risk (BLOCKER)

**File:** `lib/services/google_sheets_service.dart` (Lines 173-281)

**Issue:**
```dart
static Future<Map<String, dynamic>> exportToGoogleSheets({
  required String sheetTitle,
}) async {
  try {
    // ... export logic ...
  } catch (e) {
    debugPrint('Export to Google Sheets error: $e');
    return {
      'success': false,
      'error': e.toString(),  // Exposes internal error details
    };
  }
}
```

**Problems:**
1. **No retry logic:** Network failures result in immediate failure
2. **Partial export handling:** If one sheet fails, entire export may fail
3. **Error exposure:** Internal error messages exposed to UI
4. **No transaction rollback:** Sheets created before error remain orphaned
5. **No rate limiting:** Could hit Google API quotas
6. **Silent failures:** Some errors caught but not properly reported

**Impact:**
- Data loss during export failures
- Orphaned Google Sheets in user's Drive
- Poor user experience with unclear error messages
- Potential quota exhaustion

**Remediation Required:** IMMEDIATE

---

### 3. Insufficient Security Scoping (BLOCKER)

**File:** `lib/services/google_sheets_service.dart` (Lines 131-135)

**Issue:**
```dart
scopes: [
  'https://www.googleapis.com/auth/spreadsheets',
  'https://www.googleapis.com/auth/drive.file',
],
```

**Problem:**
- Using broad OAuth scopes
- `spreadsheets` scope allows full access to ALL user spreadsheets
- No scope limitation to application-specific files
- Potential for accidental data access if credentials compromised

**Impact:**
- Over-privileged access to user data
- Increased attack surface
- Violates principle of least privilege
- Regulatory compliance concerns

**Remediation Required:** IMMEDIATE

---

### 4. Data Validation Vulnerabilities (HIGH)

**File:** `lib/services/google_sheets_service.dart` (Lines 248-253)

**Issue:**
```dart
await sheetsApi.spreadsheets.values.update(
  sheets.ValueRange(values: entry.value.map((row) =>
    row.map((c) => c.toString()).toList()).toList()),
  spreadsheetId,
  '${entry.key}!A1',
  valueInputOption: 'RAW',
);
```

**Problems:**
1. **No data sanitization:** Financial data exported without validation
2. **Formula injection risk:** User input could contain malicious formulas
3. **No size limits:** Could exceed Google Sheets row/column limits
4. **No data type preservation:** All values converted to strings
5. **Currency formatting lost:** Numbers lose formatting context

**Impact:**
- Potential security vulnerabilities in exported data
- Data integrity issues
- Export failures with large datasets
- Poor user experience with exported data

**Remediation Required:** HIGH

---

### 5. Token Management Issues (HIGH)

**File:** `lib/services/google_sheets_service.dart` (Lines 192-201)

**Issue:**
```dart
final authHeaders = await _currentUser!.authHeaders;
final accessToken = authHeaders['Authorization']?.replaceFirst('Bearer ', '');

if (accessToken == null) {
  return {
    'success': false,
    'error': 'Failed to get access token',
  };
}

final client = _AuthenticatedClient(accessToken);
```

**Problems:**
1. **No token validation:** Access token not validated before use
2. **No token refresh:** If token expires during export, no retry
3. **Token storage:** Token passed directly to HTTP client
4. **No token cleanup:** Tokens not revoked after use
5. **Memory leak risk:** Token stored in static variable

**Impact:**
- Unexpected failures during long-running exports
- Security risk with token exposure
- Resource exhaustion

**Remediation Required:** HIGH

---

## Remediation Plan

### Phase 1: Critical Security Fixes (Week 1)

#### 1.1 Remove Hardcoded Credentials

**Priority:** CRITICAL
**Effort:** 2 hours
**Dependencies:** None

**Action Items:**

1. Create environment configuration system:
```dart
// lib/core/config/google_config.dart
class GoogleConfig {
  static String get serverClientId {
    return const String.fromEnvironment(
      'GOOGLE_CLIENT_ID',
      defaultValue: '', // Empty in production, must be provided
    );
  }

  static bool get isConfigured {
    return serverClientId.isNotEmpty;
  }
}
```

2. Update Google Sheets service:
```dart
static final GoogleSignIn _googleSignIn = GoogleSignIn(
  serverClientId: GoogleConfig.serverClientId,
  scopes: [
    'https://www.googleapis.com/auth/spreadsheets', // TODO: Narrow scope
    'https://www.googleapis.com/auth/drive.file',
  ],
);
```

3. Add validation:
```dart
static Future<bool> isConfigured() {
  return Future.value(GoogleConfig.isConfigured);
}

static Future<Map<String, dynamic>> exportToGoogleSheets({
  required String sheetTitle,
}) async {
  if (!GoogleConfig.isConfigured) {
    return {
      'success': false,
      'error': 'Google Sheets integration not configured. Please contact support.',
    };
  }
  // ... rest of implementation
}
```

4. Build with credentials:
```bash
# Development
flutter run --dart-define=GOOGLE_CLIENT_ID=288198439440-p7tqjvoqlpr9d11plbj0ikmvn9t3n26r.apps.googleusercontent.com

# Production
flutter build apk --release --dart-define=GOOGLE_CLIENT_ID=${GOOGLE_CLIENT_ID}
```

5. Update CI/CD to inject credentials from secure vault.

**Verification:**
- Client ID not present in source code
- Build fails without environment variable
- Works correctly with injected credentials

---

#### 1.2 Implement Proper Error Handling

**Priority:** CRITICAL
**Effort:** 6 hours
**Dependencies:** None

**Action Items:**

1. Create custom exception types:
```dart
// lib/services/google_sheets/exceptions.dart
class GoogleSheetsException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  GoogleSheetsException({
    required this.message,
    this.code,
    this.originalError,
  });

  @override
  String toString() => 'GoogleSheetsException: $message';
}

class GoogleSheetsExportException extends GoogleSheetsException {
  GoogleSheetsExportException({
    required String message,
    String? code,
    dynamic originalError,
  }) : super(message: message, code: code, originalError: originalError);
}

class GoogleSheetsAuthException extends GoogleSheetsException {
  GoogleSheetsAuthException({
    required String message,
    String? code,
    dynamic originalError,
  }) : super(message: message, code: code, originalError: originalError);
}

class GoogleSheetsQuotaException extends GoogleSheetsException {
  GoogleSheetsQuotaException({
    required String message,
    String? code,
    dynamic originalError,
  }) : super(message: message, code: code, originalError: originalError);
}
```

2. Implement retry logic:
```dart
// lib/services/google_sheets/retry_manager.dart
class RetryManager {
  static const maxRetries = 3;
  static const baseDelay = Duration(seconds: 1);
  static const maxDelay = Duration(seconds: 10);

  static Future<T> executeWithRetry<T>({
    required Future<T> Function() operation,
    Duration? customDelay,
    bool Function(dynamic error)? shouldRetry,
  }) async {
    Duration delay = customDelay ?? baseDelay;
    Exception? lastError;

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        return await operation();
      } catch (e) {
        lastError = e as Exception;

        // Don't retry if error indicates no retry needed
        if (shouldRetry?.call(e) == false) {
          rethrow;
        }

        if (attempt < maxRetries - 1) {
          await Future.delayed(delay);
          delay = Duration(
            seconds: min(
              delay.inSeconds * 2,
              maxDelay.inSeconds,
            ),
          );
        }
      }
    }

    throw lastError!;
  }
}
```

3. Implement transaction rollback:
```dart
class GoogleSheetsTransaction {
  final String spreadsheetId;
  final SheetsApi sheetsApi;
  final DriveApi driveApi;
  final List<String> createdSheetIds = [];
  bool _completed = false;

  GoogleSheetsTransaction({
    required this.spreadsheetId,
    required this.sheetsApi,
    required this.driveApi,
  });

  Future<void> rollback() async {
    if (_completed) return;

    try {
      // Delete the entire spreadsheet
      await driveApi.files.delete(spreadsheetId);
    } catch (e) {
      debugPrint('Failed to rollback spreadsheet: $e');
    }
  }

  Future<void> complete() {
    _completed = true;
    return Future.value();
  }

  void addCreatedSheet(String sheetId) {
    createdSheetIds.add(sheetId);
  }
}
```

4. Update export method:
```dart
static Future<Map<String, dynamic>> exportToGoogleSheets({
  required String sheetTitle,
}) async {
  GoogleSheetsTransaction? transaction;

  try {
    // Validation
    if (!GoogleConfig.isConfigured) {
      throw GoogleSheetsAuthException(
        message: 'Google Sheets integration not configured',
        code: 'NOT_CONFIGURED',
      );
    }

    // Authentication
    if (_currentUser == null) {
      final signedIn = await signIn();
      if (!signedIn) {
        throw GoogleSheetsAuthException(
          message: 'Authentication failed',
          code: 'AUTH_FAILED',
        );
      }
    }

    // Get access token with validation
    final authHeaders = await _currentUser!.authHeaders;
    final accessToken = authHeaders['Authorization']?.replaceFirst('Bearer ', '');

    if (accessToken == null) {
      throw GoogleSheetsAuthException(
        message: 'Failed to obtain access token',
        code: 'NO_TOKEN',
      );
    }

    // Create API clients
    final client = _AuthenticatedClient(accessToken);
    final driveApi = drive.DriveApi(client);
    final sheetsApi = sheets.SheetsApi(client);
    final db = DriftService.instance;

    // Create spreadsheet with retry
    final spreadsheet = sheets.Spreadsheet(
      properties: sheets.SpreadsheetProperties(
        title: 'Ventures - ${DateTime.now().toIso8601String().split('.')[0]}',
      ),
    );

    final createdSpreadsheet = await RetryManager.executeWithRetry(
      operation: () => sheetsApi.spreadsheets.create(spreadsheet),
    );

    final spreadsheetId = createdSpreadsheet.spreadsheetId;
    if (spreadsheetId == null) {
      throw GoogleSheetsExportException(
        message: 'Failed to create spreadsheet',
        code: 'CREATE_FAILED',
      );
    }

    // Initialize transaction
    transaction = GoogleSheetsTransaction(
      spreadsheetId: spreadsheetId,
      sheetsApi: sheetsApi,
      driveApi: driveApi,
    );

    // Export data with error handling
    final dataMap = await _getAllDataMap(db);

    for (final entry in dataMap.entries) {
      if (entry.value.isEmpty) continue;

      try {
        // Add sheet
        final batchResult = await sheetsApi.spreadsheets.batchUpdate(
          sheets.BatchUpdateSpreadsheetRequest(
            requests: [
              sheets.Request(addSheet: sheets.AddSheetRequest(
                properties: sheets.SheetProperties(title: entry.key),
              )),
            ],
          ),
          spreadsheetId,
        );

        transaction.addCreatedSheet(entry.key);

        // Write data
        await sheetsApi.spreadsheets.values.update(
          sheets.ValueRange(
            values: entry.value
                .map((row) => row.map((c) => _sanitizeCellValue(c)).toList())
                .toList(),
          ),
          spreadsheetId,
          '${entry.key}!A1',
          valueInputOption: 'USER_ENTERED', // Use USER_ENTERED for better formatting
        );

      } catch (e) {
        debugPrint('Failed to export sheet ${entry.key}: $e');
        throw GoogleSheetsExportException(
          message: 'Failed to export sheet: ${entry.key}',
          code: 'SHEET_EXPORT_FAILED',
          originalError: e,
        );
      }
    }

    // Set permissions
    try {
      final permission = drive.Permission()
        ..type = 'user'
        ..role = 'owner'
        ..emailAddress = _currentUser!.email;
      await driveApi.permissions.create(permission, spreadsheetId);
    } catch (e) {
      debugPrint('Failed to set permissions: $e');
      // Don't fail the entire export for permission errors
    }

    // Mark transaction as complete
    await transaction.complete();

    return {
      'success': true,
      'spreadsheet_id': spreadsheetId,
      'spreadsheet_url': 'https://docs.google.com/spreadsheets/d/$spreadsheetId',
      'user_email': _currentUser!.email,
      'message': 'Data exported to Google Sheets!',
    };

  } catch (e) {
    // Rollback on error
    if (transaction != null) {
      await transaction.rollback();
    }

    // Map exception to user-friendly message
    final userMessage = _getUserFriendlyErrorMessage(e);

    return {
      'success': false,
      'error': userMessage,
      'code': e is GoogleSheetsException ? e.code : 'UNKNOWN_ERROR',
    };
  }
}

static String _sanitizeCellValue(dynamic value) {
  // Prevent formula injection
  if (value is String && value.startsWith('=')) {
    return "'${value.replaceAll("'", "''")}";
  }
  return value.toString();
}

static String _getUserFriendlyErrorMessage(dynamic error) {
  if (error is GoogleSheetsException) {
    switch (error.code) {
      case 'NOT_CONFIGURED':
        return 'Google Sheets integration is not configured. Please contact support.';
      case 'AUTH_FAILED':
        return 'Authentication failed. Please sign in to your Google account.';
      case 'NO_TOKEN':
        return 'Failed to authenticate. Please try again.';
      case 'CREATE_FAILED':
        return 'Failed to create spreadsheet. Please check your internet connection.';
      case 'SHEET_EXPORT_FAILED':
        return 'Failed to export data. Please try again.';
      case 'QUOTA_EXCEEDED':
        return 'You have exceeded your Google Sheets quota. Please try again later.';
      default:
        return 'An error occurred during export. Please try again.';
    }
  }
  return 'An unexpected error occurred. Please try again.';
}
```

**Verification:**
- Network failures trigger retries
- Export failures roll back created sheets
- User receives clear error messages
- No orphaned sheets in Drive
- Error details not exposed to users

---

#### 1.3 Implement Least Privilege Scoping

**Priority:** CRITICAL
**Effort:** 3 hours
**Dependencies:** Google Cloud Console configuration

**Action Items:**

1. Update OAuth scopes:
```dart
// Use more restrictive scope
static final GoogleSignIn _googleSignIn = GoogleSignIn(
  serverClientId: GoogleConfig.serverClientId,
  scopes: [
    // More restrictive: only access files created by this app
    'https://www.googleapis.com/auth/drive.file',
    // Keep spreadsheets scope for now, will narrow in Phase 2
    'https://www.googleapis.com/auth/spreadsheets',
  ],
);
```

2. Configure Google Cloud Console:
   - Go to Google Cloud Console
   - Navigate to APIs & Services > Credentials
   - Configure OAuth consent screen
   - Add API usage restrictions:
     - Restrict to `ventures-finance` project
     - Restrict to specific OAuth 2.0 scopes
   - Enable API restrictions:
     - Only allow Google Sheets API
     - Only allow Google Drive API

3. Document required scopes for security review:
```dart
/// OAuth scopes required for Google Sheets export
///
/// Security Considerations:
/// - drive.file: Limited access to files created by this app
/// - spreadsheets: Full access to user's spreadsheets (TODO: narrow this scope)
///
/// Future Improvements:
/// - Migrate to spreadsheet-specific scope when available
/// - Implement application-specific folder structure
class GoogleSheetsScopes {
  static const String driveFile = 'https://www.googleapis.com/auth/drive.file';
  static const String spreadsheets = 'https://www.googleapis.com/auth/spreadsheets';
  static const String sheetsReadonly = 'https://www.googleapis.com/auth/spreadsheets.readonly';

  /// Get minimum required scopes
  static List<String> get minimumScopes => [
    driveFile,
    spreadsheets,
  ];

  /// Get scopes for read-only access
  static List<String> get readonlyScopes => [
    driveFile,
    sheetsReadonly,
  ];
}
```

**Verification:**
- App only accesses files it created
- Credential scope documented in security review
- Google Cloud Console configured with restrictions

---

### Phase 2: High Priority Fixes (Week 2)

#### 2.1 Implement Data Sanitization

**Priority:** HIGH
**Effort:** 4 hours
**Dependencies:** Phase 1 complete

**Action Items:**

1. Create data sanitizer:
```dart
// lib/services/google_sheets/data_sanitizer.dart
class DataSanitizer {
  static const int maxCellValueLength = 32767; // Google Sheets max
  static const int maxSheetsPerWorkbook = 200;
  static const int maxRowsPerSheet = 100000;

  /// Sanitize a single cell value
  static String sanitizeCellValue(dynamic value) {
    String stringValue;

    // Convert to string
    if (value == null) {
      stringValue = '';
    } else if (value is DateTime) {
      stringValue = value.toIso8601String();
    } else if (value is double) {
      // Preserve decimal precision
      stringValue = value.toStringAsFixed(2);
    } else if (value is int) {
      stringValue = value.toString();
    } else if (value is bool) {
      stringValue = value ? 'TRUE' : 'FALSE';
    } else {
      stringValue = value.toString();
    }

    // Prevent formula injection
    if (stringValue.startsWith('=')) {
      stringValue = "'${stringValue.replaceAll("'", "''")}";
    }

    // Trim to max length
    if (stringValue.length > maxCellValueLength) {
      stringValue = stringValue.substring(0, maxCellValueLength);
    }

    return stringValue;
  }

  /// Sanitize a row of data
  static List<String> sanitizeRow(List<dynamic> row) {
    return row.map((cell) => sanitizeCellValue(cell)).toList();
  }

  /// Sanitize entire data set
  static List<List<String>> sanitizeData(List<List<dynamic>> data) {
    // Validate sheet limits
    if (data.length > maxRowsPerSheet) {
      throw GoogleSheetsExportException(
        message: 'Data exceeds maximum rows per sheet',
        code: 'DATA_TOO_LARGE',
      );
    }

    return data.map((row) => sanitizeRow(row)).toList();
  }

  /// Validate numeric values
  static String sanitizeNumericValue(dynamic value) {
    if (value == null) return '0';

    double numericValue;
    if (value is double) {
      numericValue = value;
    } else if (value is int) {
      numericValue = value.toDouble();
    } else if (value is String) {
      numericValue = double.tryParse(value) ?? 0.0;
    } else {
      numericValue = 0.0;
    }

    // Handle NaN and Infinity
    if (numericValue.isNaN || numericValue.isInfinite) {
      return '0';
    }

    // Format with appropriate precision
    if (numericValue.abs() >= 1000000) {
      // Large numbers: use comma separators
      return numericValue.toStringAsFixed(2).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
    } else if (numericValue.abs() >= 100) {
      // Medium numbers: 2 decimal places
      return numericValue.toStringAsFixed(2);
    } else {
      // Small numbers: 4 decimal places for precision
      return numericValue.toStringAsFixed(4).replaceAll(RegExp(r'\.?0+$'), '');
    }
  }

  /// Sanitize currency values
  static String sanitizeCurrencyValue(dynamic value, String currencyCode) {
    final numericValue = sanitizeNumericValue(value);
    return '$currencyCode $numericValue';
  }
}
```

2. Update export method to use sanitizer:
```dart
// In exportToGoogleSheets method
await sheetsApi.spreadsheets.values.update(
  sheets.ValueRange(
    values: DataSanitizer.sanitizeData(entry.value),
  ),
  spreadsheetId,
  '${entry.key}!A1',
  valueInputOption: 'USER_ENTERED',
);
```

3. Update data formatting:
```dart
// In _getAllDataMap method
if (dbIncomes.isNotEmpty) {
  final incomeData = <List<String>>[
    ['Date', 'Amount', 'Description', 'Type', 'Status', 'Medium', 'Income Stream', 'Notes'],
    ...dbIncomes.map((i) => [
      i.dateEarned.toIso8601String(),
      DataSanitizer.sanitizeNumericValue(i.amount),
      DataSanitizer.sanitizeCellValue(i.description),
      i.type,
      i.status,
      i.medium,
      DataSanitizer.sanitizeCellValue(i.incomeStreamName ?? ''),
      DataSanitizer.sanitizeCellValue(i.notes ?? ''),
    ]),
  ];
  result['Incomes'] = incomeData;
}
```

**Verification:**
- Formula injection prevented
- Numeric values properly formatted
- Large datasets handled correctly
- Currency formatting preserved

---

#### 2.2 Implement Token Management

**Priority:** HIGH
**Effort:** 5 hours
**Dependencies:** None

**Action Items:**

1. Create token manager:
```dart
// lib/services/google_sheets/token_manager.dart
class TokenManager {
  static const _tokenStorageKey = 'google_access_token';
  static const _tokenExpiryKey = 'google_token_expiry';
  static const _bufferTime = Duration(minutes: 5); // Refresh before expiry

  /// Get valid access token
  static Future<String?> getValidAccessToken() async {
    // Check current user
    if (_currentUser == null) {
      final signedIn = await signIn();
      if (!signedIn) return null;
    }

    // Try to get from storage first
    final storedToken = await SecureStorageService.read(_tokenStorageKey);
    final storedExpiry = await SecureStorageService.read(_tokenExpiryKey);

    if (storedToken != null && storedExpiry != null) {
      final expiry = DateTime.parse(storedExpiry);
      if (DateTime.now().isBefore(expiry.subtract(_bufferTime))) {
        return storedToken;
      }
    }

    // Get fresh token
    return await _refreshToken();
  }

  /// Refresh access token
  static Future<String?> _refreshToken() async {
    try {
      final authHeaders = await _currentUser!.authHeaders;
      final accessToken = authHeaders['Authorization']?.replaceFirst('Bearer ', '');

      if (accessToken == null) return null;

      // Store token with expiry (Google tokens typically last 1 hour)
      await SecureStorageService.write(_tokenStorageKey, accessToken);
      await SecureStorageService.write(
        _tokenExpiryKey,
        DateTime.now().add(Duration(hours: 1)).toIso8601String(),
      );

      return accessToken;
    } catch (e) {
      debugPrint('Failed to refresh token: $e');
      return null;
    }
  }

  /// Clear stored tokens
  static Future<void> clearTokens() async {
    await SecureStorageService.delete(_tokenStorageKey);
    await SecureStorageService.delete(_tokenExpiryKey);
  }

  /// Validate token
  static Future<bool> isTokenValid() async {
    final token = await getValidAccessToken();
    return token != null && token.isNotEmpty;
  }
}
```

2. Update export method to use token manager:
```dart
static Future<Map<String, dynamic>> exportToGoogleSheets({
  required String sheetTitle,
}) async {
  try {
    // Validate configuration
    if (!GoogleConfig.isConfigured) {
      throw GoogleSheetsAuthException(
        message: 'Google Sheets integration not configured',
        code: 'NOT_CONFIGURED',
      );
    }

    // Get valid token
    final accessToken = await TokenManager.getValidAccessToken();

    if (accessToken == null) {
      throw GoogleSheetsAuthException(
        message: 'Failed to obtain valid access token',
        code: 'NO_TOKEN',
      );
    }

    // Create authenticated client
    final client = _AuthenticatedClient(accessToken);

    // ... rest of export logic

  } catch (e) {
    // ... error handling
  }
}
```

3. Update sign-out to clear tokens:
```dart
static Future<void> signOut() async {
  await TokenManager.clearTokens();
  await _googleSignIn.signOut();
  _currentUser = null;
}
```

**Verification:**
- Tokens refreshed before expiry
- Token failures handled gracefully
- Tokens cleared on sign-out
- No token exposure in logs

---

### Phase 3: Testing & Validation (Week 3)

#### 3.1 Unit Tests

**Priority:** MEDIUM
**Effort:** 8 hours
**Dependencies:** Phase 1 & 2 complete

**Test Coverage Required:**

```dart
// test/services/google_sheets_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:personal_ventures/services/google_sheets_service.dart';

@GenerateMocks([GoogleSignIn, GoogleSignInAccount])
void main() {
  group('GoogleSheetsService', () {
    test('should throw exception when not configured', () async {
      // Arrange
      // Mock environment without Google client ID

      // Act & Assert
      expect(
        () => GoogleSheetsService.exportToGoogleSheets(sheetTitle: 'Test'),
        throwsA(isA<GoogleSheetsException>()),
      );
    });

    test('should sanitize formula-injected values', () {
      // Arrange
      const maliciousValue = '=SUM(A1:A10)';

      // Act
      final sanitized = DataSanitizer.sanitizeCellValue(maliciousValue);

      // Assert
      expect(sanitized, "'=SUM(A1:A10)");
      expect(sanitized, isNot(startsWith('=')));
    });

    test('should format currency values correctly', () {
      // Arrange
      const amount = 500000.0;
      const currency = 'UGX';

      // Act
      final formatted = DataSanitizer.sanitizeCurrencyValue(amount, currency);

      // Assert
      expect(formatted, contains(currency));
      expect(formatted, contains(amount.toStringAsFixed(2)));
    });

    test('should handle large datasets', () {
      // Arrange
      final largeData = List.generate(
        100001,
        (i) => ['Row $i', i.toString()],
      );

      // Act & Assert
      expect(
        () => DataSanitizer.sanitizeData(largeData),
        throwsA(isA<GoogleSheetsException>()),
      );
    });

    test('should retry on network failure', () async {
      // Arrange
      // Mock API that fails twice then succeeds

      // Act
      await RetryManager.executeWithRetry(
        operation: () async => 'success',
      );

      // Assert
      // Verify 3 attempts were made
    });

    test('should rollback on export failure', () async {
      // Arrange
      // Mock spreadsheet creation and partial export

      // Act
      await GoogleSheetsService.exportToGoogleSheets(sheetTitle: 'Test');

      // Assert
      // Verify spreadsheet was deleted
    });
  });
}
```

---

#### 3.2 Integration Tests

**Priority:** MEDIUM
**Effort:** 12 hours
**Dependencies:** Unit tests complete

**Test Scenarios:**

```dart
// integration_test/google_sheets_integration_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_ventures/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('end-to-end Google Sheets export', (tester) async {
    // Arrange
    await tester.pumpWidget(ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    // Act
    // Navigate to settings
    // Tap "Backup to Google Sheets"
    // Confirm export dialog
    // Wait for export completion

    // Assert
    // Verify success dialog appears
    // Verify spreadsheet URL is displayed
    // Verify no errors in logs
  });

  testWidgets('handles authentication failure', (tester) async {
    // Arrange
    await tester.pumpWidget(ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    // Act
    // Trigger export without authentication

    // Assert
    // Verify authentication prompt appears
    // Verify no export occurs
  });

  testWidgets('handles network error during export', (tester) async {
    // Arrange
    await tester.pumpWidget(ProviderScope(child: MyApp()));
    await tester.pumpAndSettle();

    // Act
    // Trigger export
    // Simulate network failure

    // Assert
    // Verify error message displayed
    // Verify rollback occurred
  });
}
```

---

#### 3.3 Security Tests

**Priority:** MEDIUM
**Effort:** 8 hours
**Dependencies:** Integration tests complete

**Security Test Scenarios:**

1. **Credential Exposure Test:**
```dart
test('should not expose credentials in logs', () async {
  // Enable logging
  // Trigger export
  // Check logs for client ID
  // Assert: No credentials in logs
});
```

2. **Token Security Test:**
```dart
test('should not expose tokens in error messages', () async {
  // Force token error
  // Capture error message
  // Assert: No token in error message
});
```

3. **Data Injection Test:**
```dart
test('should prevent SQL/formula injection', () async {
  // Create data with malicious content
  // Export to Google Sheets
  // Verify: No formulas executed
});
```

4. **Access Control Test:**
```dart
test('should only access files created by app', () async {
  // Create test spreadsheet manually
  // Attempt to access via app
  // Assert: Access denied
});
```

---

### Phase 4: Deployment & Monitoring (Week 4)

#### 4.1 Pre-Deployment Checklist

**Priority:** HIGH
**Effort:** 4 hours
**Dependencies:** All tests passing

**Checklist:**

```markdown
## Security Checklist

### Configuration
- [ ] Google client ID removed from source code
- [ ] Environment variables configured
- [ ] Google Cloud Console restricted
- [ ] OAuth consent screen configured
- [ ] API usage restrictions enabled

### Code Quality
- [ ] All security vulnerabilities fixed
- [ ] Code review completed
- [ ] SAST scan passed
- [ ] DAST scan passed
- [ ] Dependency scan passed

### Testing
- [ ] Unit tests passing (100% coverage of security code)
- [ ] Integration tests passing
- [ ] Security tests passing
- [ ] Manual testing completed
- [ ] Penetration testing passed

### Logging & Monitoring
- [ ] Error logging implemented
- [ ] Sensitive data not logged
- [ ] Export metrics tracked
- [ ] Failure alerts configured
- [ ] Audit logging enabled

### Documentation
- [ ] Security documentation updated
- [ ] API documentation updated
- [ ] Runbook created
- [ ] Incident response plan updated
- [ ] User documentation updated

### Compliance
- [ ] GDPR compliance verified
- [ ] Data retention policy documented
- [ ] User consent obtained
- [ ] Privacy policy updated
- [ ] Terms of service updated
```

---

#### 4.2 Monitoring & Alerting

**Priority:** HIGH
**Effort:** 4 hours
**Dependencies:** Deployment ready

**Metrics to Monitor:**

```dart
// lib/services/google_sheets/metrics.dart
class GoogleSheetsMetrics {
  static final _exportAttempts = <String, int>{};
  static final _exportSuccesses = <String, int>{};
  static final _exportFailures = <String, int>{};
  static final _exportDurations = <Duration>[];

  static void recordExportAttempt(String userId) {
    _exportAttempts[userId] = (_exportAttempts[userId] ?? 0) + 1;
  }

  static void recordExportSuccess(String userId) {
    _exportSuccesses[userId] = (_exportSuccesses[userId] ?? 0) + 1;
  }

  static void recordExportFailure(String userId, String error) {
    _exportFailures[error] = (_exportFailures[error] ?? 0) + 1;
  }

  static void recordExportDuration(Duration duration) {
    _exportDurations.add(duration);
  }

  static Map<String, dynamic> getMetrics() {
    return {
      'total_attempts': _exportAttempts.values.fold(0, (a, b) => a + b),
      'total_successes': _exportSuccesses.values.fold(0, (a, b) => a + b),
      'total_failures': _exportFailures.values.fold(0, (a, b) => a + b),
      'average_duration': _exportDurations.isEmpty
          ? 0.0
          : _exportDurations.fold(0, (a, b) => a + b.inMilliseconds) /
              _exportDurations.length,
      'common_failures': _exportFailures,
    };
  }
}
```

**Alerting Rules:**

1. **High Failure Rate:**
   - Condition: > 20% of exports fail in last hour
   - Action: Alert security team

2. **Credential Issues:**
   - Condition: Authentication failures > 10% in last hour
   - Action: Check Google Cloud Console configuration

3. **Data Export Volume:**
   - Condition: Exports per user > 10 in last hour
   - Action: Throttle user, investigate suspicious activity

4. **Performance Degradation:**
   - Condition: Export duration > 30 seconds
   - Action: Investigate API issues

---

## Security Best Practices

### OAuth Security

**1. Credential Management:**
```dart
// DO NOT:
static final clientId = 'hardcoded-client-id.apps.googleusercontent.com';

// DO:
class GoogleConfig {
  static String get clientId => const String.fromEnvironment('GOOGLE_CLIENT_ID');
}
```

**2. Scope Principle:**
- Use minimum required scopes
- Document all scopes in security review
- Regularly audit scope usage
- Use `drive.file` instead of `drive` when possible

**3. Token Security:**
```dart
// DO NOT:
print(accessToken); // Logs sensitive token

// DO:
// Never log or expose tokens
// Store tokens securely
// Clear tokens on sign-out
// Validate tokens before use
```

---

### Data Handling

**1. Input Sanitization:**
```dart
// DO NOT:
await sheetsApi.spreadsheets.values.update(
  sheets.ValueRange(values: userData), // Unsanitized
  spreadsheetId,
  'Sheet1!A1',
);

// DO:
await sheetsApi.spreadsheets.values.update(
  sheets.ValueRange(
    values: DataSanitizer.sanitizeData(userData),
  ),
  spreadsheetId,
  'Sheet1!A1',
  valueInputOption: 'USER_ENTERED',
);
```

**2. Error Messages:**
```dart
// DO NOT:
return {'error': e.toString()}; // Exposes internal details

// DO:
return {'error': _getUserFriendlyErrorMessage(e)};
```

**3. Data Validation:**
```dart
// Always validate:
- Data types
- Data ranges
- Data formats
- Special characters
- Data size
```

---

### Logging Practices

**1. What to Log:**
```dart
// GOOD:
debugPrint('Export started for user: ${_currentUser?.email}');
debugPrint('Export completed: $spreadsheetId');
debugPrint('Export failed: ${e.code}');

// BAD:
debugPrint('Using token: $accessToken');
debugPrint('Exporting data: $allSensitiveData');
```

**2. Log Levels:**
```dart
// Use appropriate log levels:
debugPrint('Debug information'); // Development only
// Log to file for errors
// Alert for security events
```

**3. Sensitive Data:**
```dart
// Never log:
- Access tokens
- Client secrets
- Passwords
- Personal identifiers
- Financial data
```

---

## Testing Requirements

### Unit Test Coverage

**Required Coverage: 100% for security-critical code**

```dart
// Test coverage requirements:
- [ ] GoogleConfig validation
- [ ] Token management
- [ ] Data sanitization
- [ ] Retry logic
- [ ] Error handling
- [ ] Exception mapping
- [ ] Transaction rollback
```

### Integration Test Scenarios

```dart
// Required integration tests:
- [ ] End-to-end export flow
- [ ] Authentication flow
- [ ] Error handling
- [ ] Network failures
- [ ] Large datasets
- [ ] Concurrent exports
- [ ] Token refresh
```

### Security Test Scenarios

```dart
// Required security tests:
- [ ] Credential exposure prevention
- [ ] Token security
- [ ] Data injection prevention
- [ ] Access control
- [ ] Formula injection prevention
- [ ] SQL injection prevention
- [ ] XSS prevention
```

---

## Deployment Checklist

### Pre-Production

```markdown
## Security Review
- [ ] All vulnerabilities fixed
- [ ] Security review completed
- [ ] Penetration testing passed
- [ ] Compliance verified

## Configuration
- [ ] Google client ID configured
- [ ] Google Cloud Console restricted
- [ ] OAuth consent screen configured
- [ ] Environment variables set
- [ ] Secrets not in source code

## Testing
- [ ] Unit tests passing
- [ ] Integration tests passing
- [ ] Security tests passing
- [ ] Performance tests passing
- [ ] User acceptance testing passed

## Monitoring
- [ ] Error logging enabled
- [ ] Metrics collection enabled
- [ ] Alerting configured
- [ ] Audit logging enabled
- [ ] Dashboard configured

## Documentation
- [ ] Security documentation updated
- [ ] API documentation updated
- [ ] Runbook created
- [ ] Incident response plan updated
```

### Post-Deployment

```markdown
## Verification
- [ ] Feature works in production
- [ ] No errors in logs
- [ ] Metrics within thresholds
- [ ] No security alerts
- [ ] User feedback positive

## Monitoring
- [ ] Monitor error rates
- [ ] Monitor performance
- [ ] Monitor security events
- [ ] Monitor user feedback
- [ ] Monitor API usage

## Incident Response
- [ ] Contact list updated
- [ ] Escalation path defined
- [ ] Rollback plan tested
- [ ] Communication plan ready
```

---

## Timeline Summary

| Phase | Duration | Priority | Status |
|-------|----------|----------|--------|
| Phase 1: Critical Security Fixes | Week 1 | CRITICAL | Not Started |
| Phase 2: High Priority Fixes | Week 2 | HIGH | Not Started |
| Phase 3: Testing & Validation | Week 3 | MEDIUM | Not Started |
| Phase 4: Deployment & Monitoring | Week 4 | HIGH | Not Started |

**Total Timeline:** 4 weeks

---

## References

### Security Standards

- OWASP Top 10 2021
- OAuth 2.0 Security Best Current Practice
- Google Cloud Security Best Practices
- GDPR Data Protection Guidelines

### Related Documentation

- [Google Cloud Console](https://console.cloud.google.com)
- [Google Sheets API Documentation](https://developers.google.com/sheets/api)
- [Google Sign-In Documentation](https://developers.google.com/identity/sign-in/android)
- [Google OAuth 2.0 Documentation](https://developers.google.com/identity/protocols/oauth2)

### Internal Documentation

- Security Policy (Internal)
- Incident Response Plan (Internal)
- API Documentation (Internal)
- User Documentation (Internal)

---

## Appendices

### Appendix A: Error Codes

| Code | Message | Severity | Action |
|------|---------|----------|--------|
| NOT_CONFIGURED | Google Sheets integration not configured | CRITICAL | Contact support |
| AUTH_FAILED | Authentication failed | HIGH | Retry authentication |
| NO_TOKEN | Failed to obtain access token | HIGH | Retry authentication |
| CREATE_FAILED | Failed to create spreadsheet | MEDIUM | Check internet connection |
| SHEET_EXPORT_FAILED | Failed to export sheet | MEDIUM | Retry export |
| QUOTA_EXCEEDED | Quota exceeded | MEDIUM | Wait and retry |
| DATA_TOO_LARGE | Data exceeds limits | LOW | Export smaller dataset |

### Appendix B: Configuration Examples

**Development Configuration:**
```bash
flutter run \
  --dart-define=GOOGLE_CLIENT_ID=288198439440-p7tqjvoqlpr9d11plbj0ikmvn9t3n26r.apps.googleusercontent.com
```

**Production Configuration:**
```bash
export GOOGLE_CLIENT_ID="your-production-client-id"
flutter build apk --release \
  --dart-define=GOOGLE_CLIENT_ID=${GOOGLE_CLIENT_ID}
```

### Appendix C: Google Cloud Console Settings

**API Restrictions:**
- Google Sheets API: Enabled
- Google Drive API: Enabled
- All other APIs: Disabled

**OAuth Scopes:**
- `https://www.googleapis.com/auth/drive.file`
- `https://www.googleapis.com/auth/spreadsheets`

**Usage Restrictions:**
- Package name: `com.inome.inome`
- SHA-1 fingerprint: [Your app's SHA-1]

---

**Document End**

For questions or clarifications, contact:
- Security Team: security@inome.com
- Development Team: dev@inome.com