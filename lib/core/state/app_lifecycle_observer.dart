import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../utils/app_lock_provider.dart';
import '../../services/security/secure_storage_service.dart';

/// Minimal `WidgetsBindingObserver` that re-locks the app on resume.
///
/// `AppLockWrapper` is deliberately not mounted: it owns a second lock
/// screen plus its own cold-start `lastAuthTime` heuristics, which conflict
/// with `AuthWrapper`'s auth-gated routing and the dashboard's existing lock
/// overlay. Recording the lock in secure storage and raising the dashboard's
/// existing `appLockNotifier` signal is the least invasive wiring.
class AppLifecycleObserver extends WidgetsBindingObserver {
  final SecureStorageService _storage = SecureStorageService();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // Only lock when a PIN exists — never trap the user behind a PIN
        // screen during onboarding/setup. Recording this flag (rather than
        // locking immediately) also keeps cold-start behaviour unchanged:
        // the dashboard re-reads it in `_checkInitialLockState`.
        unawaited(_markBackgroundLock());
        break;
      case AppLifecycleState.resumed:
        // A completed background cycle left a lock flag. Raise the
        // notifier so the mounted dashboard rebuilds and shows its lock
        // overlay through the same path used by the manual Lock button.
        unawaited(_requestResumeLock());
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        // Transient states (notification shade, permission dialogs,
        // accessibility scans): do not lock. Matches AppLockWrapper.
        break;
    }
  }

  Future<void> _markBackgroundLock() async {
    try {
      if (await _storage.isPinSet()) {
        await _storage.setAppLockRequired(true);
      }
    } catch (e) {
      debugPrint('AppLifecycleObserver: failed to record background lock: $e');
    }
  }

  Future<void> _requestResumeLock() async {
    try {
      if (await _storage.isAppLockRequired()) {
        appLockNotifier.value = true;
      }
    } catch (e) {
      debugPrint('AppLifecycleObserver: failed to check lock flag: $e');
    }
  }
}
