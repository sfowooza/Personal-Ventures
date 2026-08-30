import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

/// Provider to track whether the app should show lock screen
/// This is the primary mechanism for triggering the lock screen
final appLockProvider = StateProvider<bool>((ref) => false);

/// ValueNotifier-based app lock for immediate updates
/// This survives hot reload and widget recreation
final appLockNotifier = ValueNotifier<bool>(false);

/// CRITICAL FIX: Multicast notification pattern to support multiple lock handlers
/// Previously used single VoidCallback which could be overwritten
final Set<VoidCallback> _lockCallbacks = {};

/// Register a lock callback (returns function to unregister)
VoidCallback registerLockCallback(VoidCallback callback) {
  _lockCallbacks.add(callback);
  debugPrint('registerLockCallback: Registered callback, total: ${_lockCallbacks.length}');
  return () => _lockCallbacks.remove(callback);
}

/// Unregister a lock callback
void unregisterLockCallback(VoidCallback callback) {
  _lockCallbacks.remove(callback);
  debugPrint('unregisterLockCallback: Unregistered callback, remaining: ${_lockCallbacks.length}');
}

/// Global callback for triggering lock from anywhere (deprecated, kept for compatibility)
@Deprecated('Use registerLockCallback instead')
VoidCallback? onLockRequest;

/// Function to request app lock from anywhere in the app
/// This sets the provider state which will be picked up by AppLockWrapper
void requestAppLock() {
  debugPrint('requestAppLock: Called');
  // Set the provider state - this is the primary mechanism
  // The provider is watched by AppLockWrapper so it will rebuild
  // Note: We can't directly set StateProvider state from outside without a ref
  // So we use the ValueNotifier as an intermediary

  // Use ValueNotifier as primary mechanism
  appLockNotifier.value = true;
  debugPrint('requestAppLock: appLockNotifier set to true');

  // CRITICAL FIX: Call all registered callbacks instead of just one
  for (final callback in _lockCallbacks) {
    try {
      callback();
    } catch (e) {
      debugPrint('requestAppLock: Callback error: $e');
    }
  }
  debugPrint('requestAppLock: Executed ${_lockCallbacks.length} callbacks');

  // Also try deprecated callback as backup for compatibility
  onLockRequest?.call();
}
