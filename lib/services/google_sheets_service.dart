import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'database/drift_service.dart';
import '../utils/secure_logger.dart';
import '../utils/input_validator.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GoogleSheetsService {
  // Public OAuth Web client ID (not a secret). It is a final fallback when
  // neither the bundled .env nor --dart-define supplies GOOGLE_CLIENT_ID.
  static const String _fallbackClientId =
      '599087924991-dks6ui9aolmveet78smpjnj0242d20u6.apps.googleusercontent.com';

  // OAuth client ID loaded from environment or compile-time constants
  static String get _googleClientId {
    // Try environment variable first
    final envClientId = dotenv.env['GOOGLE_CLIENT_ID'];
    if (envClientId != null && envClientId.isNotEmpty) {
      return envClientId;
    }

    // Fallback to compile-time constant (set during build)
    const compileTimeClientId = String.fromEnvironment(
      'GOOGLE_CLIENT_ID',
      defaultValue: '',
    );

    if (compileTimeClientId.isNotEmpty) {
      return compileTimeClientId;
    }

    return _fallbackClientId;
  }

  // Minimal OAuth scopes - only what's needed for Google Sheets
  static const List<String> _oauthScopes = [
    'https://www.googleapis.com/auth/spreadsheets',
    'https://www.googleapis.com/auth/drive.file',
  ];

  /// True when a real OAuth client ID is configured (not the `.env`
  /// placeholder). The scoped sync service uses this to surface an actionable
  /// "OAuth client ID not configured" error instead of a silent sign-in fail.
  static bool get isOAuthConfigured {
    try {
      final id = _googleClientId;
      return id.isNotEmpty &&
          !id.toLowerCase().contains('your-google-client-id');
    } catch (_) {
      return false;
    }
  }

  static GoogleSignIn? _googleSignInInstance;
  static bool _dotenvLoaded = false;

  static GoogleSignIn get _googleSignIn {
    _googleSignInInstance ??= GoogleSignIn(
      scopes: _oauthScopes,
      serverClientId: _googleClientId,
    );
    return _googleSignInInstance!;
  }

  /// Executes an operation with retry logic for transient Google API failures.
  static Future<T> _executeWithRetry<T>({
    required Future<T> Function() operation,
    int maxRetries = 3,
  }) async {
    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        return await operation();
      } catch (e) {
        if (attempt == maxRetries - 1) rethrow;
        await Future.delayed(Duration(seconds: (attempt + 1) * 2));
      }
    }
    // Unreachable: loop always returns or rethrows, but kept for analyzer satisfaction
    throw StateError('Retry exhausted');
  }

  static GoogleSignInAccount? _currentUser;

  /// Initialize the service (call this at app startup)
  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: '.env');
      _dotenvLoaded = true;
      SecureLogger.debug('GoogleSheetsService initialized successfully');
    } catch (e) {
      SecureLogger.warning(
        'Could not load .env file, using compile-time constants',
      );
      // Continue without .env - compile-time constants might be available
    }
  }

  static Future<bool> signIn() async {
    try {
      SecureLogger.debug('Starting Google Sign-In...');

      // Ensure dotenv is loaded before accessing _googleClientId
      if (!_dotenvLoaded) {
        try {
          await dotenv.load(fileName: '.env');
          _dotenvLoaded = true;
        } catch (_) {
          // .env might not be bundled; fall back to compile-time constant
        }
      }

      if (!isOAuthConfigured) {
        SecureLogger.warning(
            'Google OAuth client ID not configured — refusing sign-in');
        return false;
      }

      // Verify client ID is available before attempting sign-in
      try {
        _googleClientId; // throws StateError if not configured
      } catch (e) {
        SecureLogger.error('Google Client ID not configured', error: e);
        return false;
      }

      final user = await _googleSignIn.signIn();

      if (user != null) {
        _currentUser = user;
        SecureLogger.debug('Google Sign-In successful');
        return true;
      }

      SecureLogger.debug('Google Sign-In cancelled by user');
      return false;
    } catch (e) {
      SecureLogger.error(
        'Google Sign-In failed',
        error: e,
      );
      return false;
    }
  }

  static Future<bool> isSignedIn() async {
    // dotenv must be loaded before the _googleSignIn getter reads the client
    // id; otherwise flutter_dotenv throws NotInitializedError here.
    if (!_dotenvLoaded) {
      try {
        await dotenv.load(fileName: '.env');
        _dotenvLoaded = true;
      } catch (_) {
        // .env is optional in release builds; compile-time constants may exist.
      }
    }
    return await _googleSignIn.isSignedIn();
  }

  static Future<String?> getUserEmail() async {
    if (_currentUser == null) {
      final signedIn = await signIn();
      if (!signedIn) return null;
    }
    return _currentUser?.email;
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    SecureLogger.debug('User signed out');
  }

  /// Public retry wrapper shared with the scoped sync service.
  static Future<T> executeWithRetry<T>({
    required Future<T> Function() operation,
    int maxRetries = 3,
  }) =>
      _executeWithRetry(operation: operation, maxRetries: maxRetries);

  /// Email of the cached account, without triggering interactive sign-in.
  static String? get cachedUserEmail => _currentUser?.email;

  /// OAuth headers for the signed-in account. Used by the scoped sync service
  /// so no access token is ever copied into plain/shared preferences.
  static Future<Map<String, String>> authHeaders() async {
    if (_currentUser == null) {
      final signedIn = await signIn();
      if (!signedIn || _currentUser == null) {
        throw StateError(
            'Google Sign-In is required before syncing. Sign in from Settings.');
      }
    }
    return await _currentUser!.authHeaders;
  }

  /// An HTTP client carrying the current OAuth bearer token. Reuses the
  /// existing [_AuthenticatedClient] wrapper rather than duplicating auth.
  static Future<http.BaseClient> authenticatedClient() async {
    final headers = await authHeaders();
    final authorization = headers['Authorization'];
    if (authorization == null) {
      throw StateError('Google authorization header was not returned.');
    }
    final token = authorization.replaceFirst('Bearer ', '').trim();
    if (token.isEmpty) {
      throw StateError('Google access token was empty.');
    }
    return _AuthenticatedClient(token);
  }

  static Future<Map<String, dynamic>> exportToGoogleSheets({
    required String sheetTitle,
  }) async {
    // Validate and sanitize the sheet title
    final sanitizedTitle = InputValidator.validateSheetTitle(sheetTitle);
    if (sanitizedTitle == null) {
      SecureLogger.warning('Invalid sheet title provided');
      return {
        'success': false,
        'error': 'Invalid sheet title. Please provide a valid title.',
      };
    }

    try {
      SecureLogger.debug('Starting Google Sheets export...');

      if (_currentUser == null) {
        SecureLogger.debug('No current user, initiating sign-in...');
        final signedIn = await signIn();
        if (!signedIn) {
          return {
            'success': false,
            'error':
                'Google Sign-In failed. Please ensure you have a Google account on your device and check Google Cloud Console configuration.',
          };
        }
      }

      SecureLogger.debug('User authenticated successfully');

      // Get access token from the signed in user with proper null safety
      final authHeaders = await _currentUser!.authHeaders;
      final authorizationHeader = authHeaders['Authorization'];

      if (authorizationHeader == null) {
        SecureLogger.error('Authorization header not found in auth headers');
        return {
          'success': false,
          'error': 'Failed to get authorization header',
        };
      }

      // Extract token safely with null checks
      final accessToken =
          authorizationHeader.replaceFirst('Bearer ', '').trim();

      if (accessToken.isEmpty) {
        SecureLogger.error('Access token is empty after extraction');
        return {
          'success': false,
          'error': 'Failed to extract access token',
        };
      }

      SecureLogger.debug('Access token obtained successfully');

      final client = _AuthenticatedClient(accessToken);
      final driveApi = drive.DriveApi(client);
      final sheetsApi = sheets.SheetsApi(client);
      final db = DriftService.instance;
      final timestamp = DateTime.now().toIso8601String().split('.')[0];

      SecureLogger.debug('Creating Google Sheet...');

      // Create spreadsheet with sanitized title
      final spreadsheet = sheets.Spreadsheet(
        properties: sheets.SpreadsheetProperties(
          title: '$sanitizedTitle - $timestamp',
        ),
      );

      final createdSpreadsheet = await _executeWithRetry(
        operation: () => sheetsApi.spreadsheets.create(spreadsheet),
      );
      final spreadsheetId = createdSpreadsheet.spreadsheetId;

      if (spreadsheetId == null || spreadsheetId.isEmpty) {
        SecureLogger.error('Failed to create spreadsheet - no ID returned');
        return {
          'success': false,
          'error': 'Failed to create spreadsheet - no ID returned',
        };
      }

      SecureLogger.debug('Spreadsheet created successfully');

      final dataMap = await _getAllDataMap(db);

      // Add sheets and data
      for (final entry in dataMap.entries) {
        if (entry.value.isEmpty) continue;

        // Add sheet with validated name
        final sheetName =
            InputValidator.validateSheetTitle(entry.key) ?? 'Sheet';
        await _executeWithRetry(
          operation: () => sheetsApi.spreadsheets.batchUpdate(
            sheets.BatchUpdateSpreadsheetRequest(
              requests: [
                sheets.Request(
                    addSheet: sheets.AddSheetRequest(
                  properties: sheets.SheetProperties(title: sheetName),
                )),
              ],
            ),
            spreadsheetId,
          ),
        );

        // Write data
        await _executeWithRetry(
          operation: () => sheetsApi.spreadsheets.values.update(
            sheets.ValueRange(values: entry.value),
            spreadsheetId,
            '$sheetName!A1',
            valueInputOption: 'USER_ENTERED',
          ),
        );
      }

      // Give owner access and share with designated email
      try {
        if (_currentUser?.email != null) {
          final permission = drive.Permission()
            ..type = 'user'
            ..role = 'writer'
            ..emailAddress = _currentUser!.email;
          await _executeWithRetry(
            operation: () =>
                driveApi.permissions.create(permission, spreadsheetId),
          );
          SecureLogger.debug('Owner permissions set successfully');
        }

        // Share with the designated backup email
        const backupEmail = 'franksendowooza@gmail.com';
        final backupPermission = drive.Permission()
          ..type = 'user'
          ..role = 'writer'
          ..emailAddress = backupEmail;
        await _executeWithRetry(
          operation: () =>
              driveApi.permissions.create(backupPermission, spreadsheetId),
        );
        SecureLogger.debug('Shared with backup email successfully');
      } catch (e) {
        // Permission errors are not critical - the sheet is still created
        SecureLogger.warning('Permission setting failed (non-critical): $e');
      }

      return {
        'success': true,
        'spreadsheet_id': spreadsheetId,
        'spreadsheet_url':
            'https://docs.google.com/spreadsheets/d/$spreadsheetId',
        'user_email': _currentUser!.email,
        'message': 'Data exported to Google Sheets!',
      };
    } catch (e) {
      SecureLogger.error('Export to Google Sheets failed', error: e);
      String userMessage = 'An error occurred during export. Please try again.';
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('network') ||
          errorStr.contains('socket') ||
          errorStr.contains('host')) {
        userMessage = 'Network error. Please check your internet connection.';
      } else if (errorStr.contains('auth') ||
          errorStr.contains('401') ||
          errorStr.contains('sign')) {
        userMessage = 'Authentication failed. Please sign in again.';
      } else if (errorStr.contains('quota') ||
          errorStr.contains('429') ||
          errorStr.contains('rate')) {
        userMessage = 'Google API quota exceeded. Please try again later.';
      } else if (errorStr.contains('state') ||
          errorStr.contains('client_id') ||
          errorStr.contains('env')) {
        userMessage =
            'Google Sheets integration not configured. Please check settings.';
      }
      return {'success': false, 'error': userMessage};
    }
  }

  static Future<Map<String, List<List<dynamic>>>> _getAllDataMap(
      dynamic db) async {
    final result = <String, List<List<dynamic>>>{};

    final dbIncomes = await db.select(db.incomes).get();
    final dbExpenses = await db.select(db.expenses).get();
    final dbSavings = await db.select(db.savingsAccounts).get();
    final dbInvestments = await db.select(db.investments).get();
    final dbCreditors = await db.select(db.creditors).get();
    final dbDebtors = await db.select(db.debtors).get();
    final dbBudgets = await db.select(db.budgets).get();
    final dbNotes = await db.select(db.planningNotes).get();

    if (dbIncomes.isNotEmpty) {
      final incomeData = <List<dynamic>>[
        [
          'Date',
          'Amount',
          'Description',
          'Type',
          'Status',
          'Medium',
          'Income Stream',
          'Notes'
        ],
        ...dbIncomes.map((i) => [
              _formatDateForExcel(i.dateEarned),
              i.amount,
              i.description,
              i.type,
              i.status,
              i.medium,
              i.incomeStreamName ?? '',
              i.notes ?? '',
            ]),
      ];
      result['Incomes'] = incomeData;
    }

    if (dbExpenses.isNotEmpty) {
      final expenseData = <List<dynamic>>[
        [
          'Date',
          'Amount',
          'Description',
          'Category',
          'Subcategory',
          'Method',
          'Vendor',
          'Notes'
        ],
        ...dbExpenses.map((e) => [
              _formatDateForExcel(e.dateSpent),
              e.amount,
              e.description,
              e.category,
              e.subcategory ?? '',
              e.method,
              e.vendor ?? '',
              e.notes ?? '',
            ]),
      ];
      result['Expenses'] = expenseData;
    }

    if (dbInvestments.isNotEmpty) {
      final investmentData = <List<dynamic>>[
        [
          'Name',
          'Type',
          'Start Date',
          'Initial Investment',
          'Current Value',
          'Risk Level',
          'Status',
          'Institution'
        ],
        ...dbInvestments.map((i) => [
              i.name,
              i.type,
              _formatDateForExcel(i.startDate),
              i.initialInvestment,
              i.currentValue,
              i.riskLevel,
              i.status,
              i.institution ?? '',
            ]),
      ];
      result['Investments'] = investmentData;
    }

    if (dbSavings.isNotEmpty) {
      final savingsData = <List<dynamic>>[
        [
          'Account Name',
          'Type',
          'Current Balance',
          'Target Amount',
          'Interest Rate',
          'Status',
          'Institution'
        ],
        ...dbSavings.map((s) => [
              s.accountName,
              s.type,
              s.currentBalance,
              s.targetAmount,
              s.interestRate ?? '',
              s.status,
              s.institution ?? '',
            ]),
      ];
      result['Savings'] = savingsData;
    }

    if (dbCreditors.isNotEmpty) {
      final creditorData = <List<dynamic>>[
        [
          'Name',
          'Amount Owed',
          'Amount Paid',
          'Due Date',
          'Interest Rate',
          'Status'
        ],
        ...dbCreditors.map((c) => [
              c.name,
              c.amountOwed,
              c.amountPaid,
              c.dueDate != null ? _formatDateForExcel(c.dueDate!) : '',
              c.interestRate ?? '',
              c.status,
            ]),
      ];
      result['Creditors'] = creditorData;
    }

    if (dbDebtors.isNotEmpty) {
      final debtorData = <List<dynamic>>[
        ['Name', 'Amount Owed', 'Amount Repaid', 'Repayment Date', 'Status'],
        ...dbDebtors.map((d) => [
              d.name,
              d.amountOwed,
              d.repaidAmount,
              d.repaymentDate != null
                  ? _formatDateForExcel(d.repaymentDate!)
                  : '',
              d.status,
            ]),
      ];
      result['Debtors'] = debtorData;
    }
    if (dbBudgets.isNotEmpty) {
      final budgetData = <List<dynamic>>[
        [
          'Name',
          'Category',
          'Amount',
          'Spent',
          'Start Date',
          'End Date',
          'Status'
        ],
        ...dbBudgets.map((b) => [
              b.name,
              b.category,
              b.amount,
              b.spent,
              _formatDateForExcel(b.startDate),
              _formatDateForExcel(b.endDate),
              b.isActive ? 'Active' : 'Inactive',
            ]),
      ];
      result['Budgets'] = budgetData;
    }

    if (dbNotes.isNotEmpty) {
      final notesData = <List<dynamic>>[
        ['Title', 'Content', 'Category', 'Created At', 'Completed'],
        ...dbNotes.map((n) => [
              n.title,
              n.content,
              n.category,
              _formatDateForExcel(n.createdAt),
              n.isCompleted ? 'Yes' : 'No',
            ]),
      ];
      result['Notes'] = notesData;
    }

    final incomes = dbIncomes;
    final expenses = dbExpenses;
    final savings = dbSavings;
    final investments = dbInvestments;
    final creditors = dbCreditors;
    final debtors = dbDebtors;

    final totalIncome =
        incomes.fold<double>(0, (sum, i) => sum + _getAmount(i));
    final totalExpense =
        expenses.fold<double>(0, (sum, e) => sum + _getAmount(e));
    final netProfit = totalIncome - totalExpense;
    final totalSavings =
        savings.fold<double>(0, (sum, s) => sum + _getBalance(s));
    final totalInvestments =
        investments.fold<double>(0, (sum, i) => sum + _getValue(i));

    final summaryData = <List<dynamic>>[
      ['FINANCIAL SUMMARY'],
      ['Metric', 'Value'],
      ['Total Income', totalIncome],
      ['Total Expenses', totalExpense],
      ['Net Profit/Loss', netProfit],
      ['Total Savings', totalSavings],
      ['Total Investments', totalInvestments],
      [
        'Total Creditors',
        creditors.fold<double>(0, (sum, c) => sum + _getOwed(c) - _getPaid(c))
      ],
      [
        'Total Debtors',
        debtors.fold<double>(0, (sum, d) => sum + _getOwed(d) - _getRepaid(d))
      ],
      ['Backup Date', _formatDateForExcel(DateTime.now())],
    ];
    result['Summary'] = summaryData;

    return result;
  }

  static double _getAmount(dynamic item) {
    try {
      // Use dynamic access for database types
      return ((item as dynamic).baseAmount?.toDouble() ??
              (item as dynamic).amount?.toDouble()) ??
          0.0;
    } catch (e) {
      debugPrint('Error getting amount: $e');
      return 0.0;
    }
  }

  static double _getBalance(dynamic item) {
    try {
      return (item as dynamic).currentBalance?.toDouble() ?? 0.0;
    } catch (e) {
      debugPrint('Error getting balance: $e');
      return 0.0;
    }
  }

  static double _getValue(dynamic item) {
    try {
      return (item as dynamic).currentValue?.toDouble() ?? 0.0;
    } catch (e) {
      debugPrint('Error getting value: $e');
      return 0.0;
    }
  }

  static double _getOwed(dynamic item) {
    try {
      return (item as dynamic).amountOwed?.toDouble() ?? 0.0;
    } catch (e) {
      debugPrint('Error getting owed: $e');
      return 0.0;
    }
  }

  static double _getPaid(dynamic item) {
    try {
      return (item as dynamic).amountPaid?.toDouble() ?? 0.0;
    } catch (e) {
      debugPrint('Error getting paid: $e');
      return 0.0;
    }
  }

  static double _getRepaid(dynamic item) {
    try {
      return (item as dynamic).amountRepaid?.toDouble() ?? 0.0;
    } catch (e) {
      debugPrint('Error getting repaid: $e');
      return 0.0;
    }
  }

  /// Formats DateTime to Excel-compatible format (MM/dd/yyyy)
  static String _formatDateForExcel(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
  }

  /// Converts a value to the appropriate type for Google Sheets API
  /// Numbers are preserved as numbers, dates are formatted for Excel, everything else as string
  static dynamic _convertToExcelCompatibleValue(dynamic value) {
    if (value == null) {
      return '';
    }
    if (value is num) {
      return value;
    }
    if (value is bool) {
      return value;
    }
    if (value is DateTime) {
      return _formatDateForExcel(value);
    }
    return value.toString();
  }
}

class _AuthClient extends http.BaseClient {
  final Map<String, String> _headers;

  _AuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final r = request as http.Request;
    r.headers.addAll(_headers);
    return r.send();
  }
}

class _AuthenticatedClient extends http.BaseClient {
  final String _accessToken;

  _AuthenticatedClient(this._accessToken);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final r = request;
    r.headers['Authorization'] = 'Bearer $_accessToken';
    return r.send();
  }
}
