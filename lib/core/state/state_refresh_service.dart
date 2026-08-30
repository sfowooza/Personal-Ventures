import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/dashboard/presentation/providers/dashboard_provider.dart';
import '../../features/savings/presentation/providers/savings_provider.dart';
import '../../features/investments/presentation/providers/investments_provider.dart';

/// Central service for refreshing app-wide state after CRUD operations
class StateRefreshService {
  const StateRefreshService();

  /// Refresh all providers after a data change
  /// Call this after any create, update, or delete operation
  Future<void> refreshAll(WidgetRef ref) async {
    // Refresh dashboard (aggregates data from all features)
    try {
      ref.read(dashboardNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: dashboard refresh failed: $e');
    }

    // Refresh savings provider
    try {
      ref.read(savingsNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: savings refresh failed: $e');
    }

    // Refresh investments provider
    try {
      ref.read(investmentsNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: investments refresh failed: $e');
    }
  }

  /// Refresh only dashboard (lighter weight than refreshAll)
  Future<void> refreshDashboard(WidgetRef ref) async {
    try {
      ref.read(dashboardNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: dashboard refresh failed: $e');
    }
  }

  /// Refresh only savings-related providers
  Future<void> refreshSavings(WidgetRef ref) async {
    try {
      ref.read(savingsNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: savings refresh failed: $e');
    }
    try {
      ref.read(dashboardNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: dashboard refresh failed: $e');
    }
  }

  /// Refresh only investment-related providers
  Future<void> refreshInvestments(WidgetRef ref) async {
    try {
      ref.read(investmentsNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: investments refresh failed: $e');
    }
    try {
      ref.read(dashboardNotifierProvider.notifier).refresh();
    } catch (e) {
      debugPrint('StateRefreshService: dashboard refresh failed: $e');
    }
  }
}

/// Provider for the StateRefreshService
final stateRefreshServiceProvider = Provider<StateRefreshService>((ref) {
  return const StateRefreshService();
});
