import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../core/utils/date_utils.dart';

part 'period_filter_provider.g.dart';

/// The granularity at which the user views their financial performance.
/// Day   — a single calendar day
/// Week  — Monday→Sunday of the selected week
/// Month — a calendar month
/// Year  — January→December of the selected year
enum PeriodFilter { day, week, month, year }

extension PeriodFilterExtension on PeriodFilter {
  String get displayName {
    switch (this) {
      case PeriodFilter.day:
        return 'Day';
      case PeriodFilter.week:
        return 'Week';
      case PeriodFilter.month:
        return 'Month';
      case PeriodFilter.year:
        return 'Year';
    }
  }
}

/// Holds the selected period granularity and a reference date that anchors
/// the visible window. The date range for the current selection is derived
/// from these two values via [PeriodFilterState.dateRange].
class PeriodFilterState {
  final PeriodFilter period;
  final DateTime referenceDate;

  const PeriodFilterState({
    required this.period,
    required this.referenceDate,
  });

  /// The inclusive [start, end] date range for the current selection.
  AppDateTimeRange get dateRange {
    switch (period) {
      case PeriodFilter.day:
        return AppDateTimeRange(
          start: AppDateUtils.startOfDay(referenceDate),
          end: AppDateUtils.endOfDay(referenceDate),
        );
      case PeriodFilter.week:
        return AppDateTimeRange(
          start: AppDateUtils.startOfDay(AppDateUtils.startOfWeek(referenceDate)),
          end: AppDateUtils.endOfDay(AppDateUtils.endOfWeek(referenceDate)),
        );
      case PeriodFilter.month:
        return AppDateTimeRange(
          start: AppDateUtils.startOfMonth(referenceDate),
          end: AppDateUtils.endOfMonth(referenceDate),
        );
      case PeriodFilter.year:
        return AppDateTimeRange(
          start: AppDateUtils.startOfYear(referenceDate),
          end: AppDateUtils.endOfYear(referenceDate),
        );
    }
  }

  /// Human-readable label for the current window, e.g. "July 2026", "Jul 13–19, 2026".
  String get label {
    switch (period) {
      case PeriodFilter.day:
        return AppDateUtils.formatDisplay(referenceDate);
      case PeriodFilter.week:
        final r = dateRange;
        return '${AppDateUtils.formatShort(r.start)} – ${AppDateUtils.formatShort(r.end)}, ${r.start.year}';
      case PeriodFilter.month:
        return AppDateUtils.formatMonthYear(referenceDate);
      case PeriodFilter.year:
        return referenceDate.year.toString();
    }
  }

  /// Move to the previous window of the same granularity.
  PeriodFilterState previous() {
    switch (period) {
      case PeriodFilter.day:
        return copyWith(referenceDate: referenceDate.subtract(const Duration(days: 1)));
      case PeriodFilter.week:
        return copyWith(referenceDate: referenceDate.subtract(const Duration(days: 7)));
      case PeriodFilter.month:
        return copyWith(referenceDate: AppDateUtils.addMonths(referenceDate, -1));
      case PeriodFilter.year:
        return copyWith(referenceDate: DateTime(referenceDate.year - 1, referenceDate.month, referenceDate.day));
    }
  }

  /// Move to the next window of the same granularity.
  PeriodFilterState next() {
    switch (period) {
      case PeriodFilter.day:
        return copyWith(referenceDate: referenceDate.add(const Duration(days: 1)));
      case PeriodFilter.week:
        return copyWith(referenceDate: referenceDate.add(const Duration(days: 7)));
      case PeriodFilter.month:
        return copyWith(referenceDate: AppDateUtils.addMonths(referenceDate, 1));
      case PeriodFilter.year:
        return copyWith(referenceDate: DateTime(referenceDate.year + 1, referenceDate.month, referenceDate.day));
    }
  }

  /// True when the current window contains "now" — used to show a "Today" reset button.
  bool get isCurrent => dateRange.contains(DateTime.now());

  PeriodFilterState copyWith({PeriodFilter? period, DateTime? referenceDate}) {
    return PeriodFilterState(
      period: period ?? this.period,
      referenceDate: referenceDate ?? this.referenceDate,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PeriodFilterState &&
          period == other.period &&
          referenceDate.year == other.referenceDate.year &&
          referenceDate.month == other.referenceDate.month &&
          referenceDate.day == other.referenceDate.day;

  @override
  int get hashCode => Object.hash(period, referenceDate.year, referenceDate.month, referenceDate.day);
}

/// A simple [start, end] pair — named `App` to avoid collision with
/// Flutter material's `DateTimeRange` widget.
class AppDateTimeRange {
  final DateTime start;
  final DateTime end;
  const AppDateTimeRange({required this.start, required this.end});

  bool contains(DateTime date) =>
      !date.isBefore(start) && !date.isAfter(end);
}

@riverpod
class PeriodFilterNotifier extends _$PeriodFilterNotifier {
  @override
  PeriodFilterState build() {
    final now = DateTime.now();
    return PeriodFilterState(period: PeriodFilter.month, referenceDate: now);
  }

  void setPeriod(PeriodFilter period) {
    state = state.copyWith(period: period);
  }

  void setReferenceDate(DateTime date) {
    state = state.copyWith(referenceDate: date);
  }

  void previous() {
    state = state.previous();
  }

  void next() {
    state = state.next();
  }

  void resetToNow() {
    state = PeriodFilterState(period: state.period, referenceDate: DateTime.now());
  }
}
