import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:http/http.dart' as http;

import '../../utils/input_validator.dart';
import '../../utils/secure_logger.dart';
import '../database/drift_service.dart';
import '../google_sheets_service.dart';
import '../security/secure_storage_service.dart';
import 'sheets_data_builder.dart';
import 'sheets_scope.dart';

/// Outcome of a scoped spreadsheet sync. Kept as a plain object so the UI can
/// show a URL / status without parsing a loose `Map<String, dynamic>`.
class SheetSyncResult {
  final bool success;
  final String? spreadsheetId;
  final String? url;
  final String? email;
  final String? error;
  final int tabsWritten;
  final int rowsWritten;

  const SheetSyncResult._({
    required this.success,
    this.spreadsheetId,
    this.url,
    this.email,
    this.error,
    this.tabsWritten = 0,
    this.rowsWritten = 0,
  });

  factory SheetSyncResult.ok({
    required String spreadsheetId,
    required String email,
    required int tabsWritten,
    required int rowsWritten,
  }) {
    return SheetSyncResult._(
      success: true,
      spreadsheetId: spreadsheetId,
      url: 'https://docs.google.com/spreadsheets/d/$spreadsheetId',
      email: email,
      tabsWritten: tabsWritten,
      rowsWritten: rowsWritten,
    );
  }

  factory SheetSyncResult.failed(String error) =>
      SheetSyncResult._(success: false, error: error);
}

/// Per-user, per-scope Google Sheets sync.
///
/// Each Gmail account gets its own spreadsheet per scope (`personal` or
/// `business_<id>`). The spreadsheet id is kept in `flutter_secure_storage`
/// under `google_sheet_id:<email>:<scopeKey>`; OAuth tokens are never copied
/// into storage — they come straight from `GoogleSignIn.authHeaders`.
class GoogleSheetsSyncService {
  /// Shared instance used by the auto-sync notifier and the Settings UI.
  static final GoogleSheetsSyncService instance = GoogleSheetsSyncService();

  GoogleSheetsSyncService({SecureStorageService? storage})
      : _storage = storage ?? SecureStorageService();

  final SecureStorageService _storage;

  // In-memory caches only. Sign-out clears these; Drive spreadsheets and the
  // email-keyed secure-storage entries are intentionally left intact so the
  // same account reconnects to the same spreadsheet next session.
  final Map<String, String> _sheetIdCache = <String, String>{};
  final Map<String, bool> _enabledCache = <String, bool>{};
  final Map<String, DateTime> _lastSyncCache = <String, DateTime>{};

  Future<bool> isSignedIn() => GoogleSheetsService.isSignedIn();

  /// Cached email without an interactive sign-in prompt.
  String? get cachedEmail => GoogleSheetsService.cachedUserEmail;

  Future<String?> currentEmail() async =>
      GoogleSheetsService.cachedUserEmail ??
      await GoogleSheetsService.getUserEmail();

  Future<void> signOut() async {
    await GoogleSheetsService.signOut();
    _sheetIdCache.clear();
    _enabledCache.clear();
    _lastSyncCache.clear();
    SecureLogger.debug('Sheets sync signed out; local caches cleared');
  }

  // ---------------------------------------------------------------- storage

  Future<String?> storedSheetId(SheetsScope scope, {String? email}) async {
    final account = email ?? cachedEmail;
    if (account == null || account.isEmpty) return null;
    final key = sheetIdStorageKey(account, scope.scopeKey);
    final cached = _sheetIdCache[key];
    if (cached != null) return cached;
    final stored = await _storage.get(key);
    if (stored != null && stored.isNotEmpty) _sheetIdCache[key] = stored;
    return (stored == null || stored.isEmpty) ? null : stored;
  }

  Future<bool> isAutoSyncEnabled(SheetsScope scope, {String? email}) async {
    final account = email ?? cachedEmail;
    if (account == null || account.isEmpty) return false;
    final key = autoSyncStorageKey(account, scope.scopeKey);
    if (_enabledCache.containsKey(key)) return _enabledCache[key]!;
    final value = await _storage.get(key);
    final enabled = value == 'true';
    _enabledCache[key] = enabled;
    return enabled;
  }

  Future<void> setAutoSyncEnabled(bool enabled, SheetsScope scope,
      {String? email}) async {
    final account = email ?? await currentEmail();
    if (account == null || account.isEmpty) {
      throw StateError('Sign in with Gmail before changing sync settings.');
    }
    final key = autoSyncStorageKey(account, scope.scopeKey);
    _enabledCache[key] = enabled;
    await _storage.set(key, enabled.toString());
  }

  Future<DateTime?> lastSync(SheetsScope scope, {String? email}) async {
    final account = email ?? cachedEmail;
    if (account == null || account.isEmpty) return null;
    final key = lastSyncStorageKey(account, scope.scopeKey);
    final cached = _lastSyncCache[key];
    if (cached != null) return cached;
    final value = await _storage.get(key);
    if (value == null || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed != null) _lastSyncCache[key] = parsed;
    return parsed;
  }

  Future<void> _recordSync(String email, SheetsScope scope) async {
    final now = DateTime.now();
    _lastSyncCache[lastSyncStorageKey(email, scope.scopeKey)] = now;
    await _storage.set(
        lastSyncStorageKey(email, scope.scopeKey), now.toIso8601String());
  }

  Future<SheetsScope?> loadSelectedScope({String? email}) async {
    final account = email ?? cachedEmail;
    if (account == null || account.isEmpty) return null;
    final key = await _storage.get(selectedScopeStorageKey(account));
    if (key == null || key.isEmpty) return null;
    return SheetsScope.fromKey(key);
  }

  Future<void> selectScope(SheetsScope scope, {String? email}) async {
    final account = email ?? await currentEmail();
    if (account == null || account.isEmpty) {
      throw StateError('Sign in with Gmail before selecting a scope.');
    }
    await _storage.set(selectedScopeStorageKey(account), scope.scopeKey);
  }

  /// URL of the spreadsheet currently mapped to [scope] (or the remembered
  /// scope when omitted). Returns null when nothing has been synced yet.
  Future<String?> openSheetUrl({SheetsScope? scope, String? email}) async {
    final target = scope ?? await loadSelectedScope(email: email);
    if (target == null) return null;
    final id = await storedSheetId(target, email: email);
    if (id == null || id.isEmpty) return null;
    return 'https://docs.google.com/spreadsheets/d/$id';
  }

  // ------------------------------------------------------------------ sync

  /// Ensures sign-in, reuses (or creates) this user's spreadsheet for [scope],
  /// then clears and rewrites every tab with freshly scoped DB data.
  Future<SheetSyncResult> syncScope(
    SheetsScope scope, {
    bool forceCreate = false,
  }) async {
    if (!GoogleSheetsService.isOAuthConfigured) {
      return SheetSyncResult.failed(
        'OAuth client ID not configured. Add GOOGLE_CLIENT_ID to .env '
        '(or --dart-define=GOOGLE_CLIENT_ID=...) and rebuild.',
      );
    }

    http.BaseClient? client;
    try {
      if (!await GoogleSheetsService.isSignedIn()) {
        final signedIn = await GoogleSheetsService.signIn();
        if (!signedIn) {
          return SheetSyncResult.failed(
            'Google sign-in was cancelled or failed. Check that a Google '
            'account is available on this device.',
          );
        }
      }

      final email = await currentEmail();
      if (email == null || email.isEmpty) {
        return SheetSyncResult.failed('Could not determine the Gmail account.');
      }

      await selectScope(scope, email: email);
      client = await GoogleSheetsService.authenticatedClient();
      final sheetsApi = sheets.SheetsApi(client);
      final driveApi = drive.DriveApi(client);

      final spreadsheetId = await _resolveSpreadsheetId(
        api: sheetsApi,
        driveApi: driveApi,
        email: email,
        scope: scope,
        forceCreate: forceCreate,
      );
      if (spreadsheetId == null) {
        return SheetSyncResult.failed('Failed to create the spreadsheet.');
      }

      final snapshot = await _readSnapshot(scope, email);
      final dataMap = SheetsDataBuilder.build(scope, snapshot);

      final existingTitles = await _existingTabTitles(sheetsApi, spreadsheetId);
      var rowsWritten = 0;
      for (final entry in dataMap.entries) {
        final tab = InputValidator.validateSheetTitle(entry.key) ?? entry.key;
        if (!existingTitles.contains(tab)) {
          await GoogleSheetsService.executeWithRetry(
            operation: () => sheetsApi.spreadsheets.batchUpdate(
              sheets.BatchUpdateSpreadsheetRequest(requests: [
                sheets.Request(
                  addSheet: sheets.AddSheetRequest(
                    properties: sheets.SheetProperties(title: tab),
                  ),
                ),
              ]),
              spreadsheetId,
            ),
          );
          existingTitles.add(tab);
        }

        // Clear first so a shrinking table does not leave stale rows behind.
        await GoogleSheetsService.executeWithRetry(
          operation: () => sheetsApi.spreadsheets.values.clear(
            sheets.ClearValuesRequest(),
            spreadsheetId,
            tab,
          ),
        );
        await GoogleSheetsService.executeWithRetry(
          operation: () => sheetsApi.spreadsheets.values.update(
            sheets.ValueRange(values: entry.value),
            spreadsheetId,
            '$tab!A1',
            valueInputOption: 'USER_ENTERED',
          ),
        );
        rowsWritten += entry.value.length - 1; // exclude header
      }

      // Older spreadsheets were created with Google's empty default "Sheet1"
      // as the first tab, so opening the sheet looked like nothing synced.
      await _removeEmptyDefaultTab(sheetsApi, spreadsheetId);

      await _recordSync(email, scope);

      return SheetSyncResult.ok(
        spreadsheetId: spreadsheetId,
        email: email,
        tabsWritten: dataMap.length,
        rowsWritten: rowsWritten,
      );
    } catch (e) {
      SecureLogger.error('Scoped Sheets sync failed', error: e);
      return SheetSyncResult.failed(_describeError(e));
    } finally {
      client?.close();
    }
  }

  Future<String?> _resolveSpreadsheetId({
    required sheets.SheetsApi api,
    required drive.DriveApi driveApi,
    required String email,
    required SheetsScope scope,
    required bool forceCreate,
  }) async {
    if (!forceCreate) {
      final stored = await storedSheetId(scope, email: email);
      if (stored != null) {
        try {
          // Drive's `files.get` is typed as Object (metadata or media); with
          // the default metadata download option the result is a File.
          final fetched = await GoogleSheetsService.executeWithRetry<Object>(
            operation: () => driveApi.files.get(stored, $fields: 'id'),
          );
          if (fetched is drive.File && fetched.id == stored) return stored;
        } catch (_) {
          // Sheet was deleted or is no longer accessible — recreate below.
        }
      }
    }

    final title =
        InputValidator.validateSheetTitle(scope.spreadsheetTitle(email)) ??
            'Ventures ${scope.label}';
    final created = await GoogleSheetsService.executeWithRetry(
      operation: () => api.spreadsheets.create(
        sheets.Spreadsheet(
          properties: sheets.SpreadsheetProperties(title: title),
          // Seed the first tab with a real name so Google Sheets does not add
          // its empty default "Sheet1" as the first (visible) tab.
          sheets: [
            sheets.Sheet(
              properties: sheets.SheetProperties(title: 'Incomes'),
            ),
          ],
        ),
      ),
    );
    final id = created.spreadsheetId;
    if (id == null || id.isEmpty) return null;

    final key = sheetIdStorageKey(email, scope.scopeKey);
    _sheetIdCache[key] = id;
    await _storage.set(key, id);

    // The signed-in account owns the file; a writer grant is harmless and
    // keeps parity with the legacy exporter. Non-critical on failure.
    try {
      final permission = drive.Permission()
        ..type = 'user'
        ..role = 'writer'
        ..emailAddress = email;
      await GoogleSheetsService.executeWithRetry(
        operation: () => driveApi.permissions.create(permission, id),
      );
    } catch (e) {
      SecureLogger.warning('Sheets permission grant failed (non-critical): $e');
    }
    return id;
  }

  /// Deletes Google's default "Sheet1" from pre-existing spreadsheets, but
  /// only when it is empty — never touches a tab the user may have filled in.
  static Future<void> _removeEmptyDefaultTab(
    sheets.SheetsApi api,
    String spreadsheetId,
  ) async {
    try {
      final spreadsheet = await GoogleSheetsService.executeWithRetry(
        operation: () => api.spreadsheets.get(
          spreadsheetId,
          $fields: 'sheets.properties.title,sheets.properties.sheetId',
        ),
      );
      final defaultSheet = spreadsheet.sheets?.firstWhere(
        (s) => s.properties?.title == 'Sheet1',
        orElse: () => sheets.Sheet(),
      );
      final sheetId = defaultSheet?.properties?.sheetId;
      if (sheetId == null) return;

      final values = await GoogleSheetsService.executeWithRetry(
        operation: () => api.spreadsheets.values.get(spreadsheetId, 'Sheet1'),
      );
      if (values.values != null && values.values!.isNotEmpty) return;

      await GoogleSheetsService.executeWithRetry(
        operation: () => api.spreadsheets.batchUpdate(
          sheets.BatchUpdateSpreadsheetRequest(
            requests: [
              sheets.Request(
                deleteSheet: sheets.DeleteSheetRequest(sheetId: sheetId),
              ),
            ],
          ),
          spreadsheetId,
        ),
      );
    } catch (e) {
      // Best-effort cleanup; never fail a sync over a leftover empty tab.
      SecureLogger.warning('Could not remove default Sheet1: $e');
    }
  }

  Future<Set<String>> _existingTabTitles(
    sheets.SheetsApi api,
    String spreadsheetId,
  ) async {
    final spreadsheet = await GoogleSheetsService.executeWithRetry(
      operation: () => api.spreadsheets.get(
        spreadsheetId,
        $fields: 'sheets.properties.title',
      ),
    );
    return spreadsheet.sheets
            ?.map((s) => s.properties?.title ?? '')
            .where((t) => t.isNotEmpty)
            .toSet() ??
        <String>{};
  }

  Future<SheetsDataSnapshot> _readSnapshot(
    SheetsScope scope,
    String email,
  ) async {
    final db = DriftService.instance;
    final rows = await Future.wait<dynamic>([
      db.select(db.incomes).get(),
      db.select(db.expenses).get(),
      db.select(db.transactionSplits).get(),
      db.select(db.accounts).get(),
      db.select(db.transfers).get(),
      db.select(db.categories).get(),
      db.select(db.tags).get(),
      db.select(db.transactionTags).get(),
      db.select(db.budgets).get(),
      db.select(db.creditors).get(),
      db.select(db.debtors).get(),
      db.select(db.savingsAccounts).get(),
      db.select(db.investments).get(),
      db.select(db.netWorthHistory).get(),
      db.select(db.planningNotes).get(),
      db.select(db.financialYears).get(),
      db.select(db.transactions).get(),
      db.select(db.transactionRules).get(),
      db.select(db.exchangeRates).get(),
    ]);

    return SheetsDataSnapshot(
      incomes: rows[0] as List<IncomeData>,
      expenses: rows[1] as List<ExpenseData>,
      transactionSplits: rows[2] as List<TransactionSplitData>,
      accounts: rows[3] as List<AccountData>,
      transfers: rows[4] as List<TransferData>,
      categories: rows[5] as List<CategoryData>,
      tags: rows[6] as List<TagData>,
      transactionTags: rows[7] as List<TransactionTagData>,
      budgets: rows[8] as List<BudgetData>,
      creditors: rows[9] as List<CreditorData>,
      debtors: rows[10] as List<DebtorData>,
      savingsAccounts: rows[11] as List<SavingsAccountData>,
      investments: rows[12] as List<InvestmentData>,
      netWorthHistory: rows[13] as List<NetWorthHistoryData>,
      planningNotes: rows[14] as List<PlanningNoteData>,
      financialYears: rows[15] as List<FinancialYearData>,
      transactions: rows[16] as List<TransactionData>,
      transactionRules: rows[17] as List<TransactionRuleData>,
      exchangeRates: rows[18] as List<ExchangeRateData>,
      syncMeta: <SheetKeyValue>[
        SheetKeyValue('scope_key', scope.scopeKey),
        SheetKeyValue('scope_label', scope.label),
        SheetKeyValue('account_email', email),
        SheetKeyValue('schema_version', '10'),
        SheetKeyValue('generated_at', DateTime.now().toIso8601String()),
      ],
    );
  }

  static String _describeError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('client') || text.contains('env')) {
      return 'OAuth client ID not configured. Add GOOGLE_CLIENT_ID to .env '
          'and rebuild the app.';
    }
    if (text.contains('network') ||
        text.contains('socket') ||
        text.contains('host')) {
      return 'Network error. Check your internet connection and try again.';
    }
    if (text.contains('401') ||
        text.contains('403') ||
        text.contains('auth') ||
        text.contains('permission')) {
      return 'Google authorization failed. Sign out and sign in again.';
    }
    if (text.contains('quota') || text.contains('429')) {
      return 'Google API quota exceeded. Try again later.';
    }
    return 'Google Sheets sync failed: $error';
  }
}
