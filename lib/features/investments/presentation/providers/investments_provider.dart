import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/investments_repository.dart';
import '../../../../core/constants/enums.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/state/entity_context_provider.dart';

part 'investments_provider.g.dart';

// State class
class InvestmentsState {
  final List<InvestmentData> investments;
  final double totalValue;
  final double totalProfit;
  final double profitPercentage;
  final Map<InvestmentType, double> valueByType;
  final Map<RiskLevel, double> valueByRisk;
  final bool isLoading;
  final String? error;

  const InvestmentsState({
    this.investments = const [],
    this.totalValue = 0,
    this.totalProfit = 0,
    this.profitPercentage = 0,
    this.valueByType = const {},
    this.valueByRisk = const {},
    this.isLoading = false,
    this.error,
  });

  InvestmentsState copyWith({
    List<InvestmentData>? investments,
    double? totalValue,
    double? totalProfit,
    double? profitPercentage,
    Map<InvestmentType, double>? valueByType,
    Map<RiskLevel, double>? valueByRisk,
    bool? isLoading,
    String? error,
  }) {
    return InvestmentsState(
      investments: investments ?? this.investments,
      totalValue: totalValue ?? this.totalValue,
      totalProfit: totalProfit ?? this.totalProfit,
      profitPercentage: profitPercentage ?? this.profitPercentage,
      valueByType: valueByType ?? this.valueByType,
      valueByRisk: valueByRisk ?? this.valueByRisk,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

// Provider
@riverpod
class InvestmentsNotifier extends _$InvestmentsNotifier {
  @override
  InvestmentsState build() {
    // Watch entity context to reload when entity changes
    ref.watch(entityContextProvider);
    _loadInvestments();
    return const InvestmentsState(isLoading: true);
  }

  int? get _entityId => ref.read(entityContextProvider);

  Future<void> _loadInvestments() async {
    try {
      final entityId = _entityId;
      final repository = ref.read(investmentsRepositoryProvider);
      final allInvestments = await repository.getAllInvestments(entityId: entityId);
      final stats = await repository.getInvestmentStatistics(entityId: entityId);

      // Build value by type map
      final byType = <InvestmentType, double>{};
      // Build value by risk map
      final byRisk = <RiskLevel, double>{};

      final activeInvestments = await repository.getActiveInvestments(entityId: entityId);
      for (final investment in activeInvestments) {
        final type = InvestmentType.values.firstWhere(
          (e) => e.name == investment.type,
          orElse: () => InvestmentType.other,
        );
        byType[type] = (byType[type] ?? 0) + investment.currentValue;

        final risk = RiskLevel.values.firstWhere(
          (e) => e.name == investment.riskLevel,
          orElse: () => RiskLevel.medium,
        );
        byRisk[risk] = (byRisk[risk] ?? 0) + investment.currentValue;
      }

      state = InvestmentsState(
        investments: allInvestments,
        totalValue: stats['totalValue'] as double,
        totalProfit: stats['totalProfit'] as double,
        profitPercentage: stats['profitPercentage'] as double,
        valueByType: byType,
        valueByRisk: byRisk,
        isLoading: false,
      );
    } catch (e) {
      state = InvestmentsState(
        investments: [],
        totalValue: 0,
        totalProfit: 0,
        profitPercentage: 0,
        valueByType: const {},
        valueByRisk: const {},
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _loadInvestments();
  }

  Future<bool> addInvestment({
    required String streamName,
    required InvestmentType type,
    required double initialInvestment,
    String? institution,
    RiskLevel riskLevel = RiskLevel.medium,
    DateTime? maturityDate,
    double? expectedReturn,
    String? accountNumber,
    double? interestRate,
    InterestFrequency? interestFrequency,
    String? notes,
  }) async {
    try {
      final repository = ref.read(investmentsRepositoryProvider);

      await repository.addInvestmentToStream(
        streamName: streamName,
        type: type,
        initialInvestment: initialInvestment,
        institution: institution,
        riskLevel: riskLevel,
        maturityDate: maturityDate,
        expectedReturn: expectedReturn,
        accountNumber: accountNumber,
        interestRate: interestRate,
        interestFrequency: interestFrequency,
        notes: notes,
        entityId: _entityId,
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

  Future<bool> updateInvestment(InvestmentData investment) async {
    try {
      final repository = ref.read(investmentsRepositoryProvider);
      final success = await repository.updateInvestment(investment);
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

  Future<bool> updateCurrentValue(int id, double newValue) async {
    try {
      final repository = ref.read(investmentsRepositoryProvider);
      final success = await repository.updateCurrentValue(id, newValue);
      if (success) {
        await refresh();
        // Also refresh dashboard to update totals
        ref.read(dashboardNotifierProvider.notifier).refresh();
      }
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deleteInvestment(int id) async {
    try {
      final repository = ref.read(investmentsRepositoryProvider);
      final success = await repository.deleteInvestment(id);
      if (success) await refresh();
      return success;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<List<InvestmentData>> searchInvestments(String query) async {
    final repository = ref.read(investmentsRepositoryProvider);
    return await repository.searchInvestments(query);
  }

  Future<List<InvestmentData>> getInvestmentsByStream(String streamName) async {
    final repository = ref.read(investmentsRepositoryProvider);
    return await repository.getInvestmentsByStreamName(streamName);
  }
}

// Individual investment provider
@riverpod
Future<InvestmentData?> investmentById(InvestmentByIdRef ref, int id) async {
  final repository = ref.watch(investmentsRepositoryProvider);
  return await repository.getInvestmentById(id);
}

// Investments by type provider
@riverpod
Future<List<InvestmentData>> investmentsByType(InvestmentsByTypeRef ref, InvestmentType type) async {
  final repository = ref.watch(investmentsRepositoryProvider);
  return await repository.getInvestmentsByType(type);
}

// Investment streams provider
@riverpod
Future<Map<String, List<InvestmentData>>> investmentStreams(InvestmentStreamsRef ref) async {
  final repository = ref.watch(investmentsRepositoryProvider);
  return await repository.getInvestmentStreams();
}

// Maturing investments provider
@riverpod
Future<List<InvestmentData>> maturingInvestments(MaturingInvestmentsRef ref) async {
  final repository = ref.watch(investmentsRepositoryProvider);
  return await repository.getMaturingInvestments();
}
