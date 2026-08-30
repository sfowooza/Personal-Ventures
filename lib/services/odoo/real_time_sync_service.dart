import 'dart:async';
import 'package:flutter/widgets.dart';
import 'odoo_service.dart';
import '../../utils/secure_logger.dart';

/// Real-time sync service that polls Odoo for changes.
///
/// - Polls every 30 seconds when the app is in the foreground
/// - Pulls on app resume (from background to foreground)
/// - Uses lightweight `/inome/sync/check` endpoint to detect changes
/// - Only pulls incremental updates when changes are detected
/// - Falls back to full sync if incremental fails
class RealTimeSyncService with WidgetsBindingObserver {
  static RealTimeSyncService? _instance;
  static RealTimeSyncService get instance =>
      _instance ??= RealTimeSyncService._();

  RealTimeSyncService._();

  Timer? _pollTimer;
  bool _isSyncing = false;
  bool _isPaused = false;
  DateTime? _lastSyncAttempt;

  /// Callback fired after a sync completes with new data.
  /// UI components can listen to this to refresh their state.
  final _syncController = StreamController<bool>.broadcast();
  Stream<bool> get onSyncComplete => _syncController.stream;

  /// Polling interval (30 seconds)
  static const Duration pollInterval = Duration(seconds: 30);

  /// Whether the sync service is currently active
  bool get isActive => _pollTimer?.isActive ?? false;

  /// Whether a sync is currently in progress
  bool get isSyncing => _isSyncing;

  /// Start the real-time sync polling.
  ///
  /// Should be called after the user is authenticated with Odoo.
  void start() {
    if (_pollTimer != null && _pollTimer!.isActive) {
      SecureLogger.debug('Real-time sync already running');
      return;
    }

    WidgetsBinding.instance.addObserver(this);
    _isPaused = false;

    // Do an initial sync check
    _performSync();

    // Start periodic polling
    _pollTimer = Timer.periodic(pollInterval, (_) => _performSync());

    SecureLogger.debug('Real-time sync started (polling every 30s)');
  }

  /// Stop the real-time sync polling.
  void stop() {
    _pollTimer?.cancel();
    _pollTimer = null;
    WidgetsBinding.instance.removeObserver(this);
    SecureLogger.debug('Real-time sync stopped');
  }

  /// Manually trigger a sync check (e.g., from a pull-to-refresh).
  Future<bool> syncNow() async {
    return await _performSync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // App came back to foreground — pull immediately
        SecureLogger.debug('App resumed — triggering sync');
        _isPaused = false;
        _performSync();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        _isPaused = true;
        break;
      case AppLifecycleState.detached:
        stop();
        break;
    }
  }

  /// Perform a sync check and pull if changes are detected.
  ///
  /// Returns true if data was pulled, false if no changes or sync failed.
  Future<bool> _performSync() async {
    if (_isSyncing || _isPaused) return false;

    final odoo = OdooService.instance;
    if (!odoo.isAuthenticated) {
      return false;
    }

    // Check if Odoo is configured
    final isConfigured = await odoo.isConfigured();
    if (!isConfigured) return false;

    _isSyncing = true;
    _lastSyncAttempt = DateTime.now();

    try {
      final hasChanges = await odoo.syncIfChanged();
      if (hasChanges) {
        SecureLogger.debug('Real-time sync: new data pulled from Odoo');
        _syncController.add(true);
      } else {
        _syncController.add(false);
      }
      return hasChanges;
    } catch (e) {
      SecureLogger.error('Real-time sync error', error: e);
      _syncController.add(false);
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  /// Get the last sync attempt time
  DateTime? get lastSyncAttempt => _lastSyncAttempt;

  /// Dispose of resources
  void dispose() {
    stop();
    _syncController.close();
  }
}
