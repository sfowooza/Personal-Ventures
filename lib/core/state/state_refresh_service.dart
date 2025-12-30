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
    ref.read(dashboardNotifierProvider.notifier).refresh();

    // Refresh savings provider
    ref.read(savingsNotifierProvider.notifier).refresh();

    // Refresh investments provider
    ref.read(investmentsNotifierProvider.notifier).refresh();
  }

  /// Refresh only dashboard (lighter weight than refreshAll)
  Future<void> refreshDashboard(WidgetRef ref) async {
    ref.read(dashboardNotifierProvider.notifier).refresh();
  }

  /// Refresh only savings-related providers
  Future<void> refreshSavings(WidgetRef ref) async {
    ref.read(savingsNotifierProvider.notifier).refresh();
    ref.read(dashboardNotifierProvider.notifier).refresh();
  }

  /// Refresh only investment-related providers
  Future<void> refreshInvestments(WidgetRef ref) async {
    ref.read(investmentsNotifierProvider.notifier).refresh();
    ref.read(dashboardNotifierProvider.notifier).refresh();
  }
}

/// Provider for the StateRefreshService
final stateRefreshServiceProvider = Provider<StateRefreshService>((ref) {
  return const StateRefreshService();
});
