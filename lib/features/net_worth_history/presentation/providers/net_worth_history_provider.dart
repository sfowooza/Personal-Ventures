import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../services/net_worth/net_worth_history_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/state/entity_context_provider.dart';

part 'net_worth_history_provider.g.dart';

/// Immutable view-model for the Net Worth History screen.
class NetWorthHistoryState {
  final List<NetWorthHistoryData> snapshots;
  final double currentNetWorth;
  final double startNetWorth;
  final double delta;
  final double deltaPercent;
  final double minNetWorth;
  final double maxNetWorth;
  final double avgNetWorth;
  final NetWorthPeriodFilter period;
  final bool isLoading;
  final String? error;

  const NetWorthHistoryState({
    this.snapshots = const [],
    this.currentNetWorth = 0,
    this.startNetWorth = 0,
    this.delta = 0,
    this.deltaPercent = 0,
    this.minNetWorth = 0,
    this.maxNetWorth = 0,
    this.avgNetWorth = 0,
    this.period = NetWorthPeriodFilter.sixMonths,
    this.isLoading = false,
    this.error,
  });

  NetWorthHistoryState copyWith({
    List<NetWorthHistoryData>? snapshots,
    double? currentNetWorth,
    double? startNetWorth,
    double? delta,
    double? deltaPercent,
    double? minNetWorth,
    double? maxNetWorth,
    double? avgNetWorth,
    NetWorthPeriodFilter? period,
    bool? isLoading,
    String? error,
  }) {
    return NetWorthHistoryState(
      snapshots: snapshots ?? this.snapshots,
      currentNetWorth: currentNetWorth ?? this.currentNetWorth,
      startNetWorth: startNetWorth ?? this.startNetWorth,
      delta: delta ?? this.delta,
      deltaPercent: deltaPercent ?? this.deltaPercent,
      minNetWorth: minNetWorth ?? this.minNetWorth,
      maxNetWorth: maxNetWorth ?? this.maxNetWorth,
      avgNetWorth: avgNetWorth ?? this.avgNetWorth,
      period: period ?? this.period,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

@riverpod
class NetWorthHistoryNotifier extends _$NetWorthHistoryNotifier {
  @override
  NetWorthHistoryState build() {
    // Reload when the active entity changes.
    ref.watch(entityContextProvider);
    _load();
    return const NetWorthHistoryState(isLoading: true);
  }

  int? get _entityId => ref.read(entityContextProvider);

  /// Load history for the given number of months (0 = all).
  Future<void> loadHistory(int months) async {
    final period = _periodFromMonths(months);
    await _load(period: period);
  }

  /// Switch the period filter and reload.
  Future<void> setPeriod(String periodLabel) async {
    final period = NetWorthPeriodFilter.values.firstWhere(
      (p) => p.label == periodLabel,
      orElse: () => NetWorthPeriodFilter.sixMonths,
    );
    await _load(period: period);
  }

  /// Take today's snapshot, then reload the current view.
  Future<void> takeSnapshot() async {
    try {
      await NetWorthHistoryService.takeSnapshot(entityId: _entityId);
      await _load(period: state.period);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> _load({NetWorthPeriodFilter? period}) async {
    final selected = period ?? state.period;
    state = state.copyWith(isLoading: true, period: selected);
    try {
      final snapshots = await NetWorthHistoryService.getNetWorthTrend(
        period: selected,
        entityId: _entityId,
      );

      if (snapshots.isEmpty) {
        state = NetWorthHistoryState(
          period: selected,
          isLoading: false,
        );
        return;
      }

      final current = snapshots.last.netWorth;
      final start = snapshots.first.netWorth;
      final delta = current - start;
      final deltaPercent = start != 0 ? (delta / start.abs() * 100) : 0.0;

      final values = snapshots.map((s) => s.netWorth).toList();
      final minNetWorth = values.reduce((a, b) => a < b ? a : b);
      final maxNetWorth = values.reduce((a, b) => a > b ? a : b);
      final avgNetWorth = values.reduce((a, b) => a + b) / values.length;

      state = NetWorthHistoryState(
        snapshots: snapshots,
        currentNetWorth: current,
        startNetWorth: start,
        delta: delta,
        deltaPercent: deltaPercent,
        minNetWorth: minNetWorth,
        maxNetWorth: maxNetWorth,
        avgNetWorth: avgNetWorth,
        period: selected,
        isLoading: false,
      );
    } catch (e, st) {
      debugPrint('NetWorthHistoryNotifier load error: $e\n$st');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  NetWorthPeriodFilter _periodFromMonths(int months) {
    switch (months) {
      case 1:
        return NetWorthPeriodFilter.oneMonth;
      case 3:
        return NetWorthPeriodFilter.threeMonths;
      case 12:
        return NetWorthPeriodFilter.oneYear;
      case 0:
        return NetWorthPeriodFilter.all;
      default:
        return NetWorthPeriodFilter.sixMonths;
    }
  }
}
