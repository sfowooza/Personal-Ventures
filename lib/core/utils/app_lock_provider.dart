import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

/// Provider to track whether the app should show lock screen
/// This is the primary mechanism for triggering the lock screen
final appLockProvider = StateProvider<bool>((ref) => false);

/// ValueNotifier-based app lock for immediate updates
/// This survives hot reload and widget recreation
final appLockNotifier = ValueNotifier<bool>(false);

/// Global callback for triggering lock from anywhere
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

  // Also try callback as backup
  onLockRequest?.call();
  debugPrint('requestAppLock: onLockRequest callback executed');
}
