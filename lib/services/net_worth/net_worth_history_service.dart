import 'package:drift/drift.dart';
import '../database/drift_service.dart';
import '../../core/constants/enums.dart';

/// Period filter for net worth trend queries.
enum NetWorthPeriodFilter {
  oneMonth,
  threeMonths,
  sixMonths,
  oneYear,
  all,
}

/// Extension to map [NetWorthPeriodFilter] to a month count and label.
extension NetWorthPeriodFilterX on NetWorthPeriodFilter {
  /// Number of months covered by this filter, or `null` for "All".
  int? get months {
    switch (this) {
      case NetWorthPeriodFilter.oneMonth:
        return 1;
      case NetWorthPeriodFilter.threeMonths:
        return 3;
      case NetWorthPeriodFilter.sixMonths:
        return 6;
      case NetWorthPeriodFilter.oneYear:
        return 12;
      case NetWorthPeriodFilter.all:
        return null;
    }
  }

  String get label {
    switch (this) {
      case NetWorthPeriodFilter.oneMonth:
        return '1M';
      case NetWorthPeriodFilter.threeMonths:
        return '3M';
      case NetWorthPeriodFilter.sixMonths:
        return '6M';
      case NetWorthPeriodFilter.oneYear:
        return '1Y';
      case NetWorthPeriodFilter.all:
        return 'All';
    }
  }
}

/// Service that records and queries daily net-worth snapshots.
///
/// Net worth is computed using the same formula as the dashboard:
/// `totalSavings + totalInvestments + totalDebtOwedToYou - totalDebtOwed`.
/// One snapshot per day is stored (upsert by date) so the trend chart can
/// render a smooth line over time.
class NetWorthHistoryService {
  NetWorthHistoryService._();

  /// Convenience accessor over the Drift singleton.
  static AppDatabase get _db => DriftService.instance;

  /// Take (or refresh) today's net-worth snapshot.
  ///
  /// Calculates the current net worth from live data and upserts the
  /// [NetWorthHistory] row for today's date. Only one snapshot is kept
  /// per day — calling this again on the same day updates the existing row.
  static Future<NetWorthHistoryData> takeSnapshot({
    int? entityId,
    int? userId,
  }) async {
    final db = _db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // --- Compute current net worth (mirrors DashboardNotifier) ---
    final investments = await _queryInvestments(db, entityId);
    final savings = await _querySavings(db, entityId);
    final creditors = await _queryCreditors(db, entityId);
    final debtors = await _queryDebtors(db, entityId);

    final totalInvestments = investments.fold<double>(
      0,
      (sum, item) => sum + item.currentValue,
    );
    final totalSavings = savings.fold<double>(
      0,
      (sum, item) => sum + item.currentBalance,
    );
    final totalDebtOwed = creditors.fold<double>(
      0,
      (sum, item) => sum + (item.amountOwed - item.amountPaid),
    );
    final totalDebtOwedToYou = debtors.fold<double>(
      0,
      (sum, item) => sum + (item.amountOwed - item.amountRepaid),
    );

    final totalAssets = totalSavings + totalInvestments;
    final totalLiabilities = totalDebtOwed;
    final netWorth = totalAssets + totalDebtOwedToYou - totalLiabilities;

    // Period income / expenses (current month) for the savings rate.
    final monthStart = DateTime(now.year, now.month, 1);
    final incomes = await _queryIncomes(db, monthStart, now, entityId);
    final expenses = await _queryExpenses(db, monthStart, now, entityId);
    final totalIncome =
        incomes.fold<double>(0, (sum, i) => sum + (i.baseAmount ?? i.amount));
    final totalExpenses =
        expenses.fold<double>(0, (sum, e) => sum + (e.baseAmount ?? e.amount));
    final savingsRate = totalIncome > 0
        ? ((totalIncome - totalExpenses) / totalIncome * 100)
        : 0.0;

    // --- Upsert by date ---
    final existing = await (db.select(db.netWorthHistory)
          ..where((t) =>
              t.snapshotDate.equals(today) &
              (entityId == null
                  ? t.entityId.isNull()
                  : t.entityId.equals(entityId))))
        .getSingleOrNull();

    final companion = NetWorthHistoryCompanion(
      snapshotDate: Value(today),
      totalAssets: Value(totalAssets),
      totalLiabilities: Value(totalLiabilities),
      netWorth: Value(netWorth),
      totalIncome: Value(totalIncome),
      totalExpenses: Value(totalExpenses),
      savingsRate: Value(savingsRate),
      entityId: Value(entityId),
      userId: Value(userId),
      createdAt: Value(now),
    );

    if (existing != null) {
      await (db.update(db.netWorthHistory)
            ..where((t) => t.id.equals(existing.id)))
          .write(companion);
      return existing.copyWith(
        totalAssets: totalAssets,
        totalLiabilities: totalLiabilities,
        netWorth: netWorth,
        totalIncome: totalIncome,
        totalExpenses: totalExpenses,
        savingsRate: savingsRate,
      );
    } else {
      final id = await db.into(db.netWorthHistory).insert(
            NetWorthHistoryCompanion.insert(
              snapshotDate: today,
              totalAssets: Value(totalAssets),
              totalLiabilities: Value(totalLiabilities),
              netWorth: Value(netWorth),
              totalIncome: Value(totalIncome),
              totalExpenses: Value(totalExpenses),
              savingsRate: Value(savingsRate),
              entityId: Value(entityId),
              userId: Value(userId),
              createdAt: now,
            ),
          );
      return NetWorthHistoryData(
        id: id,
        snapshotDate: today,
        totalAssets: totalAssets,
        totalLiabilities: totalLiabilities,
        netWorth: netWorth,
        totalIncome: totalIncome,
        totalExpenses: totalExpenses,
        savingsRate: savingsRate,
        entityId: entityId,
        userId: userId,
        createdAt: now,
      );
    }
  }

  /// Returns all snapshots from the last [months] months, ordered ascending
  /// by date. Pass `months = 0` (or null) to fetch everything.
  static Future<List<NetWorthHistoryData>> getHistory({
    int months = 12,
    int? entityId,
  }) async {
    final db = _db;
    final cutoff = months > 0
        ? DateTime(DateTime.now().year, DateTime.now().month - months, 1)
        : null;

    final q = db.select(db.netWorthHistory)
      ..orderBy([(t) => OrderingTerm.asc(t.snapshotDate)]);

    if (cutoff != null) {
      q.where((t) => t.snapshotDate.isBiggerOrEqualValue(cutoff));
    }
    if (entityId != null) {
      q.where((t) => t.entityId.equals(entityId));
    } else {
      q.where((t) => t.entityId.isNull());
    }

    return q.get();
  }

  /// Returns the most recent snapshot, or `null` if none exists.
  static Future<NetWorthHistoryData?> getLatestSnapshot({int? entityId}) async {
    final db = _db;
    final q = db.select(db.netWorthHistory)
      ..orderBy([(t) => OrderingTerm.desc(t.snapshotDate)])
      ..limit(1);

    if (entityId != null) {
      q.where((t) => t.entityId.equals(entityId));
    } else {
      q.where((t) => t.entityId.isNull());
    }

    return q.getSingleOrNull();
  }

  /// Returns trend data filtered by [period].
  static Future<List<NetWorthHistoryData>> getNetWorthTrend({
    NetWorthPeriodFilter period = NetWorthPeriodFilter.sixMonths,
    int? entityId,
  }) async {
    final months = period.months;
    if (months == null) {
      return getHistory(months: 0, entityId: entityId);
    }
    return getHistory(months: months, entityId: entityId);
  }

  /// Cleanup old snapshots to keep the table small.
  ///
  /// - Keeps daily snapshots for the last 30 days.
  /// - Keeps weekly snapshots (one per week) for the last 90 days.
  /// - Keeps monthly snapshots (one per month) for anything older, up to
  ///   [keepDays] total. Snapshots older than [keepDays] are deleted.
  static Future<int> deleteOldSnapshots({
    int keepDays = 365,
    int? entityId,
  }) async {
    final db = _db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final hardCutoff = today.subtract(Duration(days: keepDays));

    // 1. Delete anything older than keepDays.
    final deletedOld = await (db.delete(db.netWorthHistory)
          ..where((t) => t.snapshotDate.isSmallerThanValue(hardCutoff)))
        .go();

    // 2. Thin out weekly (30–90 days): keep the latest snapshot per ISO week.
    final ninetyDaysAgo = today.subtract(const Duration(days: 90));
    final thirtyDaysAgo = today.subtract(const Duration(days: 30));
    final weeklyRows = await (db.select(db.netWorthHistory)
          ..where((t) =>
              t.snapshotDate.isBiggerOrEqualValue(ninetyDaysAgo) &
              t.snapshotDate.isSmallerThanValue(thirtyDaysAgo))
          ..orderBy([(t) => OrderingTerm.asc(t.snapshotDate)]))
        .get();

    final keepWeekly = <int>{};
    int? lastWeek;
    for (final row in weeklyRows) {
      final week = _weekNumber(row.snapshotDate);
      if (week != lastWeek) {
        keepWeekly.add(row.id);
        lastWeek = week;
      }
    }
    final weeklyToDelete = weeklyRows
        .where((r) => !keepWeekly.contains(r.id))
        .map((r) => r.id)
        .toList();
    if (weeklyToDelete.isNotEmpty) {
      await (db.delete(db.netWorthHistory)
            ..where((t) => t.id.isIn(weeklyToDelete)))
          .go();
    }

    // 3. Thin out monthly (>90 days, <keepDays): keep the latest per month.
    final monthlyRows = await (db.select(db.netWorthHistory)
          ..where((t) =>
              t.snapshotDate.isBiggerOrEqualValue(hardCutoff) &
              t.snapshotDate.isSmallerThanValue(ninetyDaysAgo))
          ..orderBy([(t) => OrderingTerm.asc(t.snapshotDate)]))
        .get();

    final keepMonthly = <int>{};
    String? lastMonthKey;
    for (final row in monthlyRows) {
      final key = '${row.snapshotDate.year}-${row.snapshotDate.month}';
      if (key != lastMonthKey) {
        keepMonthly.add(row.id);
        lastMonthKey = key;
      }
    }
    final monthlyToDelete = monthlyRows
        .where((r) => !keepMonthly.contains(r.id))
        .map((r) => r.id)
        .toList();
    if (monthlyToDelete.isNotEmpty) {
      await (db.delete(db.netWorthHistory)
            ..where((t) => t.id.isIn(monthlyToDelete)))
          .go();
    }

    return deletedOld + weeklyToDelete.length + monthlyToDelete.length;
  }

  // --- Query helpers (mirror DashboardNotifier scoping) ---

  static Future<List<InvestmentData>> _queryInvestments(
    AppDatabase db,
    int? entityId,
  ) async {
    final q = db.select(db.investments)
      ..where((t) =>
          t.status.equals(InvestmentStatus.active.name) &
          (entityId == null
              ? t.entityId.isNull()
              : t.entityId.equals(entityId)));
    return q.get();
  }

  static Future<List<SavingsAccountData>> _querySavings(
    AppDatabase db,
    int? entityId,
  ) async {
    final q = db.select(db.savingsAccounts)
      ..where((t) =>
          t.isActive.equals(true) &
          (entityId == null
              ? t.entityId.isNull()
              : t.entityId.equals(entityId)));
    return q.get();
  }

  static Future<List<CreditorData>> _queryCreditors(
    AppDatabase db,
    int? entityId,
  ) async {
    final q = db.select(db.creditors)
      ..where((t) =>
          t.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? t.entityId.isNull()
              : t.entityId.equals(entityId)));
    return q.get();
  }

  static Future<List<DebtorData>> _queryDebtors(
    AppDatabase db,
    int? entityId,
  ) async {
    final q = db.select(db.debtors)
      ..where((t) =>
          t.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? t.entityId.isNull()
              : t.entityId.equals(entityId)));
    return q.get();
  }

  static Future<List<IncomeData>> _queryIncomes(
    AppDatabase db,
    DateTime start,
    DateTime end,
    int? entityId,
  ) async {
    final q = db.select(db.incomes)
      ..where((t) =>
          t.dateEarned.isBiggerOrEqualValue(start) &
          t.dateEarned.isSmallerOrEqualValue(end) &
          t.status.equals(IncomeStatus.received.name) &
          (entityId == null
              ? t.entityId.isNull()
              : t.entityId.equals(entityId)));
    return q.get();
  }

  static Future<List<ExpenseData>> _queryExpenses(
    AppDatabase db,
    DateTime start,
    DateTime end,
    int? entityId,
  ) async {
    final q = db.select(db.expenses)
      ..where((t) =>
          t.dateSpent.isBiggerOrEqualValue(start) &
          t.dateSpent.isSmallerOrEqualValue(end) &
          (entityId == null
              ? t.entityId.isNull()
              : t.entityId.equals(entityId)));
    return q.get();
  }

  /// ISO 8601 week number.
  static int _weekNumber(DateTime date) {
    final firstJan = DateTime(date.year, 1, 1);
    final dayOfYear = date.difference(firstJan).inDays + 1;
    final weekday = date.weekday; // Mon = 1
    final weekNumber = ((dayOfYear - weekday + 10) / 7).floor();
    if (weekNumber < 1) return 52;
    if (weekNumber > 52) return 1;
    return weekNumber;
  }
}
