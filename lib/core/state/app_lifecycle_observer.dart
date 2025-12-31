import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/app_lock_provider.dart';

/// Observer that watches app lifecycle and triggers lock when app goes to background
class AppLifecycleObserver extends WidgetsBindingObserver {
  final StateProvider<dynamic> appLockProvider;
  final VoidCallback? onLockRequested;

  AppLifecycleObserver({
    required this.appLockProvider,
    this.onLockRequested,
  });

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        // App went to background - mark as should lock
        // This is handled by the wrapper widget directly
        break;
      case AppLifecycleState.resumed:
        // App came back to foreground - check if we should lock
        // This is handled by the wrapper widget directly
        break;
      case AppLifecycleState.hidden:
        // App is hidden - mark as should lock
        // This is handled by the wrapper widget directly
        break;
    }
  }
}
