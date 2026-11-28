import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/state/entity_context_provider.dart';
import '../../../../services/database/drift_service.dart';
import '../../services/account_balance_service.dart';

/// Accounts belonging strictly to the currently selected entity.
/// Personal when no business is selected, otherwise that business only —
/// this keeps business wallets separate from personal ones.
final visibleAccountsProvider = StreamProvider<List<AccountData>>((ref) {
  final entityId = ref.watch(entityContextProvider);
  final db = DriftService.instance;
  final query = db.select(db.accounts);
  query.where((tbl) =>
      entityId == null ? tbl.entityId.isNull() : tbl.entityId.equals(entityId));
  query.orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);
  return query.watch();
});

final accountIncomesProvider = StreamProvider<List<IncomeData>>((ref) {
  final db = DriftService.instance;
  return db.select(db.incomes).watch();
});

final accountExpensesProvider = StreamProvider<List<ExpenseData>>((ref) {
  final db = DriftService.instance;
  return db.select(db.expenses).watch();
});

final accountTransfersProvider = StreamProvider<List<TransferData>>((ref) {
  final db = DriftService.instance;
  return db.select(db.transfers).watch();
});

/// Rebuilds automatically whenever accounts, incomes, expenses, transfers or
/// the active entity change. Balances stay derived — never stored twice.
final accountBalancesProvider = Provider<Map<int, double>>((ref) {
  final accounts =
      ref.watch(visibleAccountsProvider).value ?? const <AccountData>[];
  final incomes =
      ref.watch(accountIncomesProvider).value ?? const <IncomeData>[];
  final expenses =
      ref.watch(accountExpensesProvider).value ?? const <ExpenseData>[];
  final transfers =
      ref.watch(accountTransfersProvider).value ?? const <TransferData>[];

  return AccountBalanceService.instance.computeBalances(
    accounts: accounts,
    incomes: incomes,
    expenses: expenses,
    transfers: transfers,
  );
});

/// Active accounts of the current entity only, for all dropdowns.
final selectableAccountsProvider = StreamProvider<List<AccountData>>((ref) {
  final entityId = ref.watch(entityContextProvider);
  final db = DriftService.instance;
  final query = db.select(db.accounts);
  query.where((tbl) =>
      tbl.isActive.equals(true) &
      (entityId == null
          ? tbl.entityId.isNull()
          : tbl.entityId.equals(entityId)));
  query.orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);
  return query.watch();
});
