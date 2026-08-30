import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import '../../data/repositories/savings_repository.dart';
import '../../../../core/constants/enums.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/state/entity_context_provider.dart';

part 'savings_provider.g.dart';

// State class
class SavingsState {
  final List<SavingsAccountData> savings;
  final double totalBalance;
  final Map<SavingsType, double> balanceByType;
  final bool isLoading;
  final String? error;

  const SavingsState({
    this.savings = const [],
    this.totalBalance = 0,
    this.balanceByType = const {},
    this.isLoading = false,
    this.error,
  });

  SavingsState copyWith({
    List<SavingsAccountData>? savings,
    double? totalBalance,
    Map<SavingsType, double>? balanceByType,
    bool? isLoading,
    String? error,
  }) {
    return SavingsState(
      savings: savings ?? this.savings,
      totalBalance: totalBalance ?? this.totalBalance,
      balanceByType: balanceByType ?? this.balanceByType,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

// Provider
@riverpod
class SavingsNotifier extends _$SavingsNotifier {
  @override
  SavingsState build() {
    // Watch entity context to reload when entity changes
    ref.watch(entityContextProvider);
    _loadSavings();
    return const SavingsState(isLoading: true);
  }

  int? get _entityId => ref.read(entityContextProvider);

  Future<void> _loadSavings() async {
    try {
      final entityId = _entityId;
      final repository = ref.read(savingsRepositoryProvider);
      final allSavings = await repository.getAllSavings(entityId: entityId);
      final activeSavings = await repository.getActiveSavings(entityId: entityId);
      final stats = await repository.getSavingsStatistics(entityId: entityId);

      // Build balance by type map
      final byType = <SavingsType, double>{};
      for (final savings in activeSavings) {
        final type = SavingsType.values.firstWhere(
          (e) => e.name == savings.type,
          orElse: () => SavingsType.other,
        );
        byType[type] = (byType[type] ?? 0) + savings.currentBalance;
      }

      state = SavingsState(
        savings: allSavings,
        totalBalance: stats['totalBalance'] as double,
        balanceByType: byType,
        isLoading: false,
      );
    } catch (e) {
      state = SavingsState(
        savings: [],
        totalBalance: 0,
        balanceByType: const {},
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _loadSavings();
  }

  Future<bool> addSavings({
    required String accountName,
    required SavingsType type,
    String? accountNumber,
    String? institution,
    required double currentBalance,
    required double targetAmount,
    double? interestRate,
    InterestFrequency? interestFrequency,
    DateTime? maturityDate,
    String? notes,
  }) async {
    try {
      final repository = ref.read(savingsRepositoryProvider);
      final now = DateTime.now();

      final id = await repository.addSavings(
        SavingsAccountsCompanion.insert(
          entityId: _entityId != null ? Value(_entityId!) : const Value.absent(),
          accountName: accountName,
          type: type.name,
          accountNumber: accountNumber != null ? Value(accountNumber) : const Value.absent(),
          institution: institution != null ? Value(institution) : const Value.absent(),
          currentBalance: currentBalance,
          targetAmount: targetAmount,
          interestRate: interestRate != null ? Value(interestRate) : const Value.absent(),
          interestFrequency: interestFrequency != null ? Value(interestFrequency.name) : const Value.absent(),
          openingDate: now,
          maturityDate: maturityDate != null ? Value(maturityDate) : const Value.absent(),
          status: Value(SavingsStatus.active.name),
          isActive: true,
          notes: notes != null ? Value(notes) : const Value.absent(),
          createdAt: now,
          updatedAt: now,
        ),
      );

      await refresh();
      // Also refresh dashboard to update totals
      ref.read(dashboardNotifierProvider.notifier).refresh();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> updateSavings(SavingsAccountData savings) async {
    try {
      final repository = ref.read(savingsRepositoryProvider);
      final success = await repository.updateSavings(savings);
      if (success) {
        await refresh();
        ref.read(dashboardNotifierProvider.notifier).refresh();
      }
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deleteSavings(int id) async {
    try {
      final repository = ref.read(savingsRepositoryProvider);
      final success = await repository.deleteSavings(id);
      if (success) {
        await refresh();
        ref.read(dashboardNotifierProvider.notifier).refresh();
      }
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> addContribution(int id, double amount) async {
    try {
      final repository = ref.read(savingsRepositoryProvider);
      final success = await repository.addContribution(id, amount);
      if (success) {
        await refresh();
        ref.read(dashboardNotifierProvider.notifier).refresh();
      }
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> withdraw(int id, double amount) async {
    try {
      final repository = ref.read(savingsRepositoryProvider);
      final success = await repository.withdraw(id, amount);
      if (success) {
        await refresh();
        ref.read(dashboardNotifierProvider.notifier).refresh();
      }
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<List<SavingsAccountData>> searchSavings(String query) async {
    final repository = ref.read(savingsRepositoryProvider);
    return await repository.searchSavings(query);
  }
}

// Individual savings provider
@riverpod
Future<SavingsAccountData?> savingsById(SavingsByIdRef ref, int id) async {
  final repository = ref.watch(savingsRepositoryProvider);
  return await repository.getSavingsById(id);
}

// Savings by type provider
@riverpod
Future<List<SavingsAccountData>> savingsByType(SavingsByTypeRef ref, SavingsType type) async {
  final repository = ref.watch(savingsRepositoryProvider);
  return await repository.getSavingsByType(type);
}
