import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/financial_year_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/database/financial_years_table.dart';

part 'financial_year_provider.g.dart';

// State class
class FinancialYearsState {
  final List<FinancialYearData> years;
  final FinancialYearData? activeYear;
  final FinancialYearSummary? activeYearSummary;
  final bool isLoading;
  final String? error;

  const FinancialYearsState({
    this.years = const [],
    this.activeYear,
    this.activeYearSummary,
    this.isLoading = false,
    this.error,
  });

  FinancialYearsState copyWith({
    List<FinancialYearData>? years,
    FinancialYearData? Function()? activeYear,
    FinancialYearSummary? Function()? activeYearSummary,
    bool? isLoading,
    String? error,
  }) {
    return FinancialYearsState(
      years: years ?? this.years,
      activeYear: activeYear != null ? activeYear() : this.activeYear,
      activeYearSummary: activeYearSummary != null ? activeYearSummary() : this.activeYearSummary,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

// Provider
@riverpod
class FinancialYearsNotifier extends _$FinancialYearsNotifier {
  @override
  FinancialYearsState build() {
    _loadData();
    return const FinancialYearsState(isLoading: true);
  }

  Future<void> _loadData() async {
    try {
      final years = await FinancialYearService.getAllFinancialYears();
      final activeYear = await FinancialYearService.getActiveFinancialYear();

      FinancialYearSummary? summary;
      if (activeYear != null) {
        final summaries = await FinancialYearService.getFinancialYearSummaries();
        summary = summaries.where((s) => s.id == activeYear.id).firstOrNull;
      }

      state = FinancialYearsState(
        years: years,
        activeYear: activeYear,
        activeYearSummary: summary,
        isLoading: false,
      );
    } catch (e) {
      state = FinancialYearsState(
        years: [],
        activeYear: null,
        activeYearSummary: null,
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _loadData();
  }

  /// Create a new financial year
  Future<bool> createFinancialYear({
    required String name,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      await FinancialYearService.createFinancialYear(
        name: name,
        description: description,
        startDate: startDate,
        endDate: endDate,
      );
      await refresh();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// Close a financial year
  Future<bool> closeFinancialYear({
    required int yearId,
    String? closedBy,
    String? notes,
  }) async {
    try {
      await FinancialYearService.closeFinancialYear(
        yearId: yearId,
        closedBy: closedBy,
        notes: notes,
      );
      await refresh();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// Delete a financial year
  Future<bool> deleteFinancialYear(int yearId) async {
    try {
      await FinancialYearService.deleteFinancialYear(yearId);
      await refresh();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  /// Get monthly breakdown for a year
  Future<List<Map<String, dynamic>>> getMonthlyBreakdown(int yearId) async {
    try {
      return await FinancialYearService.getMonthlyBreakdown(yearId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return [];
    }
  }

  /// Get archived year data
  Future<ArchivedFinancialData?> getArchivedYearData(int yearId) async {
    try {
      return await FinancialYearService.getArchivedYearData(yearId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  /// Export financial year
  Future<String> exportFinancialYear(int yearId) async {
    try {
      return await FinancialYearService.exportFinancialYear(yearId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      rethrow;
    }
  }
}

// Provider for current financial year (watchable)
@riverpod
FinancialYearData? currentFinancialYear(CurrentFinancialYearRef ref) {
  final state = ref.watch(financialYearsNotifierProvider);
  return state.activeYear;
}

// Provider for financial year summaries
@riverpod
Future<List<FinancialYearSummary>> financialYearSummaries(FinancialYearSummariesRef ref) async {
  return await FinancialYearService.getFinancialYearSummaries();
}

// Provider for monthly breakdown of a specific year
@riverpod
Future<List<Map<String, dynamic>>> monthlyBreakdown(
  MonthlyBreakdownRef ref,
  int yearId,
) async {
  return await FinancialYearService.getMonthlyBreakdown(yearId);
}
