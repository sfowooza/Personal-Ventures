import 'dart:async';

import 'package:flutter/foundation.dart';

import '../database/drift_service.dart';
import '../../utils/secure_logger.dart';
import 'google_sheets_sync_service.dart';
import 'sheets_scope.dart';

/// Long-lived, app-scoped notifier that mirrors scoped DB changes into the
/// user's Google spreadsheet.
///
/// * Watches the Drift streams for every money table, skipping each stream's
///   initial emission (startup is not a change).
/// * Debounces bursts by ~2 seconds and serialises syncs, so a save that
///   touches several tables produces one spreadsheet rewrite.
/// * Only auto-syncs while the user is signed in **and** auto-sync is enabled
///   for the currently selected scope.
/// * Sync state lives in secure storage, never in the watched DB, so writing
///   `lastSync` cannot re-trigger a sync (no feedback loop).
class SheetsAutoSyncNotifier extends ChangeNotifier {
  static final SheetsAutoSyncNotifier instance = SheetsAutoSyncNotifier._();

  SheetsAutoSyncNotifier({GoogleSheetsSyncService? service})
      : _service = service ?? GoogleSheetsSyncService.instance;

  SheetsAutoSyncNotifier._() : _service = GoogleSheetsSyncService.instance;

  final GoogleSheetsSyncService _service;
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  Timer? _debounce;
  bool _started = false;
  bool _syncing = false;
  bool _pending = false;

  SheetsScope _scope = SheetsScope.personal;
  bool _enabled = false;
  DateTime? _lastSync;
  String? _lastError;

  static const Duration debounceDuration = Duration(seconds: 2);

  bool get enabled => _enabled;
  DateTime? get lastSync => _lastSync;
  SheetsScope get scope => _scope;
  String? get lastError => _lastError;
  bool get isSyncing => _syncing;
  bool get isStarted => _started;

  /// Start watching. Safe to call multiple times; only the first call wires
  /// the Drift streams. Intended to run right after `runApp` in `main.dart`.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await refresh();

    final db = DriftService.instance;
    _watch(db.select(db.incomes).watch());
    _watch(db.select(db.expenses).watch());
    _watch(db.select(db.transactionSplits).watch());
    _watch(db.select(db.accounts).watch());
    _watch(db.select(db.transfers).watch());
    _watch(db.select(db.categories).watch());
    _watch(db.select(db.tags).watch());
    _watch(db.select(db.transactionTags).watch());
    _watch(db.select(db.budgets).watch());
    _watch(db.select(db.creditors).watch());
    _watch(db.select(db.debtors).watch());
    _watch(db.select(db.savingsAccounts).watch());
    _watch(db.select(db.investments).watch());
    _watch(db.select(db.netWorthHistory).watch());
    _watch(db.select(db.planningNotes).watch());
    _watch(db.select(db.financialYears).watch());
    _watch(db.select(db.transactions).watch());
    _watch(db.select(db.transactionRules).watch());
    _watch(db.select(db.exchangeRates).watch());

    SecureLogger.debug('Sheets auto-sync watcher started for $_scope');
    notifyListeners();
  }

  void _watch<T>(Stream<T> stream) {
    _subscriptions.add(
      stream.skip(1).listen(
            (_) => _onDataChanged(),
            onError: (Object error) =>
                SecureLogger.warning('Sheets watch stream error: $error'),
          ),
    );
  }

  void stop() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _debounce?.cancel();
    _debounce = null;
    _started = false;
    notifyListeners();
  }

  /// Re-read the stored scope / enabled flag / last-sync timestamp.
  Future<void> refresh({bool adoptStoredScope = true}) async {
    if (adoptStoredScope) {
      final stored = await _service.loadSelectedScope();
      if (stored != null) _scope = stored;
    }
    _enabled = await _service.isAutoSyncEnabled(_scope);
    _lastSync = await _service.lastSync(_scope);
    notifyListeners();
  }

  Future<void> selectScope(SheetsScope scope) async {
    _scope = scope;
    // Persist only when we already know the account — never prompt for
    // sign-in just because the user changed a dropdown.
    if (_service.cachedEmail != null) {
      await _service.selectScope(scope);
    }
    await refresh(adoptStoredScope: false);
  }

  Future<void> setEnabled(bool enabled) async {
    await _service.setAutoSyncEnabled(enabled, _scope);
    _enabled = enabled;
    notifyListeners();
  }

  void _onDataChanged() {
    if (!_started || !_enabled) return;
    _debounce?.cancel();
    _debounce = Timer(debounceDuration, () {
      _unreflectedSync();
    });
  }

  Future<void> _unreflectedSync() async {
    if (!await _service.isSignedIn()) return;
    await syncNow(requireEnabled: true);
  }

  /// Run a scoped sync now. Manual callers pass [requireEnabled] = false so
  /// "Sync now" works even when the auto-sync toggle is off; the watcher passes
  /// true.
  Future<SheetSyncResult> syncNow({bool requireEnabled = false}) async {
    if (requireEnabled && !_enabled) {
      return SheetSyncResult.failed('Auto-sync is disabled for this scope.');
    }
    if (_syncing) {
      _pending = true;
      return SheetSyncResult.failed(
          'A sync is already in progress; it will run again shortly.');
    }

    _syncing = true;
    notifyListeners();
    try {
      final result = await _service.syncScope(_scope);
      if (result.success) {
        _lastSync = await _service.lastSync(_scope);
        _lastError = null;
      } else {
        _lastError = result.error;
      }
      notifyListeners();
      return result;
    } finally {
      _syncing = false;
      notifyListeners();
      if (_pending) {
        _pending = false;
        _onDataChanged();
      }
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
