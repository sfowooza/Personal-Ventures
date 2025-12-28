import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/drift.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/constants/enums.dart';

part 'savings_repository.g.dart';

@riverpod
SavingsRepository savingsRepository(SavingsRepositoryRef ref) {
  return SavingsRepository();
}

class SavingsRepository {
  // Get all savings accounts
  Future<List<SavingsAccountData>> getAllSavings() async {
    final db = DriftService.instance;
    return await db.select(db.savingsAccounts).get();
  }

  // Get active savings accounts
  Future<List<SavingsAccountData>> getActiveSavings() async {
    final db = DriftService.instance;
    return await (db.select(db.savingsAccounts)
          ..where((tbl) => tbl.isActive.equals(true))
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .get();
  }

  // Get savings by type
  Future<List<SavingsAccountData>> getSavingsByType(SavingsType type) async {
    final db = DriftService.instance;
    return await (db.select(db.savingsAccounts)
          ..where((tbl) => tbl.type.equals(type.name)))
        .get();
  }

  // Get single savings account by id
  Future<SavingsAccountData?> getSavingsById(int id) async {
    final db = DriftService.instance;
    final results = await (db.select(db.savingsAccounts)
          ..where((tbl) => tbl.id.equals(id)))
        .get();
    return results.isNotEmpty ? results.first : null;
  }

  // Add new savings account
  Future<int> addSavings(SavingsAccountsCompanion savings) async {
    final db = DriftService.instance;
    return await db.into(db.savingsAccounts).insert(savings);
  }

  // Update savings account
  Future<bool> updateSavings(SavingsAccountData savings) async {
    final db = DriftService.instance;
    return await db.update(db.savingsAccounts).replace(savings);
  }

  // Update savings balance
  Future<bool> updateBalance(int id, double newBalance) async {
    final savings = await getSavingsById(id);
    if (savings == null) return false;

    final db = DriftService.instance;
    return await db.update(db.savingsAccounts).replace(
      SavingsAccountData(
        id: id,
        accountName: savings.accountName,
        type: savings.type,
        accountNumber: savings.accountNumber,
        institution: savings.institution,
        currentBalance: newBalance,
        targetAmount: savings.targetAmount,
        interestRate: savings.interestRate,
        interestFrequency: savings.interestFrequency,
        openingDate: savings.openingDate,
        maturityDate: savings.maturityDate,
        status: savings.status,
        isActive: savings.isActive,
        notes: savings.notes,
        createdAt: savings.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  // Delete savings account
  Future<bool> deleteSavings(int id) async {
    final db = DriftService.instance;
    return await (db.delete(db.savingsAccounts)..where((tbl) => tbl.id.equals(id))).go() > 0;
  }

  // Get total savings balance
  Future<double> getTotalSavings() async {
    final savings = await getActiveSavings();
    return savings.fold<double>(0, (sum, item) => sum + item.currentBalance);
  }

  // Get savings by institution
  Future<List<SavingsAccountData>> getSavingsByInstitution(String institution) async {
    final db = DriftService.instance;
    return await (db.select(db.savingsAccounts)
          ..where((tbl) => tbl.institution.equals(institution)))
        .get();
  }

  // Add contribution to savings
  Future<bool> addContribution(int id, double amount) async {
    final savings = await getSavingsById(id);
    if (savings == null) return false;

    return await updateBalance(id, savings.currentBalance + amount);
  }

  // Withdraw from savings
  Future<bool> withdraw(int id, double amount) async {
    final savings = await getSavingsById(id);
    if (savings == null) return false;

    final newBalance = savings.currentBalance - amount;
    if (newBalance < 0) return false;

    return await updateBalance(id, newBalance);
  }

  // Get savings statistics
  Future<Map<String, dynamic>> getSavingsStatistics() async {
    final allSavings = await getAllSavings();
    final activeSavings = await getActiveSavings();

    final totalBalance = activeSavings.fold<double>(0, (sum, item) => sum + item.currentBalance);
    final totalTarget = activeSavings.fold<double>(0, (sum, item) => sum + (item.targetAmount));

    // Group by type
    final byType = <SavingsType, double>{};
    for (final savings in activeSavings) {
      final type = SavingsType.values.firstWhere(
        (e) => e.name == savings.type,
        orElse: () => SavingsType.other,
      );
      byType[type] = (byType[type] ?? 0) + savings.currentBalance;
    }

    return {
      'totalAccounts': allSavings.length,
      'activeAccounts': activeSavings.length,
      'totalBalance': totalBalance,
      'totalTarget': totalTarget,
      'progressPercentage': totalTarget > 0 ? (totalBalance / totalTarget * 100) : 0,
      'byType': byType,
    };
  }

  // Search savings accounts
  Future<List<SavingsAccountData>> searchSavings(String query) async {
    final db = DriftService.instance;
    final lowerQuery = query.toLowerCase();

    final allSavings = await db.select(db.savingsAccounts).get();
    return allSavings.where((s) =>
      s.accountName.toLowerCase().contains(lowerQuery) ||
      (s.institution?.toLowerCase().contains(lowerQuery) ?? false) ||
      (s.accountNumber?.toLowerCase().contains(lowerQuery) ?? false)
    ).toList();
  }
}
