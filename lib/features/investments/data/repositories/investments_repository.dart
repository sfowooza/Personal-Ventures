import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/drift.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/state/entity_context_provider.dart';

part 'investments_repository.g.dart';

@riverpod
InvestmentsRepository investmentsRepository(InvestmentsRepositoryRef ref) {
  return InvestmentsRepository();
}

class InvestmentsRepository {
  // Get all investments
  Future<List<InvestmentData>> getAllInvestments({int? entityId}) async {
    final db = DriftService.instance;
    final query = db.select(db.investments);
    if (entityId == null) {
      query.where((tbl) => tbl.entityId.isNull());
    } else {
      query.where((tbl) => tbl.entityId.equals(entityId));
    }
    return await query.get();
  }

  // Get active investments
  Future<List<InvestmentData>> getActiveInvestments({int? entityId}) async {
    final db = DriftService.instance;
    final query = db.select(db.investments)
      ..where((tbl) => tbl.status.equals(InvestmentStatus.active.name))
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]);
    if (entityId == null) {
      query.where((tbl) => tbl.entityId.isNull());
    } else {
      query.where((tbl) => tbl.entityId.equals(entityId));
    }
    return await query.get();
  }

  // Get investments by type
  Future<List<InvestmentData>> getInvestmentsByType(InvestmentType type) async {
    final db = DriftService.instance;
    return await (db.select(db.investments)
          ..where((tbl) => tbl.type.equals(type.name)))
        .get();
  }

  // Get investment streams (grouped by custom stream names)
  Future<Map<String, List<InvestmentData>>> getInvestmentStreams() async {
    final allInvestments = await getAllInvestments();
    final streams = <String, List<InvestmentData>>{};

    for (final investment in allInvestments) {
      final streamName = investment.name;
      if (!streams.containsKey(streamName)) {
        streams[streamName] = [];
      }
      streams[streamName]!.add(investment);
    }

    return streams;
  }

  // Get single investment by id
  Future<InvestmentData?> getInvestmentById(int id) async {
    final db = DriftService.instance;
    final results = await (db.select(db.investments)
          ..where((tbl) => tbl.id.equals(id)))
        .get();
    return results.isNotEmpty ? results.first : null;
  }

  // Add new investment
  Future<int> addInvestment(InvestmentsCompanion investment) async {
    final db = DriftService.instance;
    return await db.into(db.investments).insert(investment);
  }

  // Update investment
  Future<bool> updateInvestment(InvestmentData investment) async {
    final db = DriftService.instance;
    return await db.update(db.investments).replace(investment);
  }

  // Update investment value
  Future<bool> updateCurrentValue(int id, double newValue) async {
    final db = DriftService.instance;
    final investment = await getInvestmentById(id);
    if (investment == null) return false;

    return await db.update(db.investments).replace(
      InvestmentData(
        id: id,
        name: investment.name,
        type: investment.type,
        startDate: investment.startDate,
        maturityDate: investment.maturityDate,
        initialInvestment: investment.initialInvestment,
        currentValue: newValue,
        expectedReturn: investment.expectedReturn,
        riskLevel: investment.riskLevel,
        status: investment.status,
        institution: investment.institution,
        accountNumber: investment.accountNumber,
        interestRate: investment.interestRate,
        interestFrequency: investment.interestFrequency,
        notes: investment.notes,
        documents: investment.documents,
        createdAt: investment.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  // Delete investment
  Future<bool> deleteInvestment(int id) async {
    final db = DriftService.instance;
    return await (db.delete(db.investments)..where((tbl) => tbl.id.equals(id))).go() > 0;
  }

  // Get total investments value
  Future<double> getTotalInvestments() async {
    final investments = await getActiveInvestments();
    return investments.fold<double>(0, (sum, item) => sum + item.currentValue);
  }

  // Get total profit/loss
  Future<double> getTotalProfitLoss() async {
    final investments = await getActiveInvestments();
    return investments.fold<double>(0, (sum, item) {
      return sum + (item.currentValue - item.initialInvestment);
    });
  }

  // Get investments by risk level
  Future<List<InvestmentData>> getInvestmentsByRisk(RiskLevel risk) async {
    final db = DriftService.instance;
    return await (db.select(db.investments)
          ..where((tbl) => tbl.riskLevel.equals(risk.name)))
        .get();
  }

  // Get maturing investments (within 30 days)
  Future<List<InvestmentData>> getMaturingInvestments() async {
    final db = DriftService.instance;
    final thirtyDaysFromNow = DateTime.now().add(const Duration(days: 30));

    return await (db.select(db.investments)
          ..where((tbl) => tbl.maturityDate.isSmallerThanValue(thirtyDaysFromNow))
          ..where((tbl) => tbl.status.equals(InvestmentStatus.active.name)))
        .get();
  }

  // Get investment statistics
  Future<Map<String, dynamic>> getInvestmentStatistics({int? entityId}) async {
    final allInvestments = await getAllInvestments(entityId: entityId);
    final activeInvestments = await getActiveInvestments(entityId: entityId);

    final totalValue = activeInvestments.fold<double>(0, (sum, item) => sum + item.currentValue);
    final totalInvested = activeInvestments.fold<double>(0, (sum, item) => sum + item.initialInvestment);
    final totalProfit = totalValue - totalInvested;
    final profitPercentage = totalInvested > 0 ? (totalProfit / totalInvested * 100) : 0;

    // Group by type
    final byType = <InvestmentType, double>{};
    for (final investment in activeInvestments) {
      final type = InvestmentType.values.firstWhere(
        (e) => e.name == investment.type,
        orElse: () => InvestmentType.other,
      );
      byType[type] = (byType[type] ?? 0) + investment.currentValue;
    }

    // Group by risk
    final byRisk = <RiskLevel, double>{};
    for (final investment in activeInvestments) {
      final risk = RiskLevel.values.firstWhere(
        (e) => e.name == investment.riskLevel,
        orElse: () => RiskLevel.medium,
      );
      byRisk[risk] = (byRisk[risk] ?? 0) + investment.currentValue;
    }

    return {
      'totalInvestments': allInvestments.length,
      'activeInvestments': activeInvestments.length,
      'totalValue': totalValue.toDouble(),
      'totalInvested': totalInvested.toDouble(),
      'totalProfit': totalProfit.toDouble(),
      'profitPercentage': profitPercentage.toDouble(),
      'byType': byType,
      'byRisk': byRisk,
    };
  }

  // Search investments
  Future<List<InvestmentData>> searchInvestments(String query) async {
    final db = DriftService.instance;
    final lowerQuery = query.toLowerCase();

    final allInvestments = await db.select(db.investments).get();
    return allInvestments.where((i) =>
      i.name.toLowerCase().contains(lowerQuery) ||
      (i.institution?.toLowerCase().contains(lowerQuery) ?? false) ||
      (i.accountNumber?.toLowerCase().contains(lowerQuery) ?? false)
    ).toList();
  }

  // Get investment streams for specific type (farming, real estate, etc.)
  Future<List<InvestmentData>> getInvestmentsByStreamName(String streamName) async {
    final db = DriftService.instance;
    return await (db.select(db.investments)
          ..where((tbl) => tbl.name.equals(streamName)))
        .get();
  }

  // Add custom investment stream
  Future<bool> addInvestmentToStream({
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
    int? entityId,
  }) async {
    try {
      final now = DateTime.now();
      await addInvestment(
        InvestmentsCompanion.insert(
          entityId: entityId != null ? Value(entityId) : const Value.absent(),
          name: streamName,
          type: type.name,
          startDate: now,
          maturityDate: maturityDate != null ? Value(maturityDate) : const Value.absent(),
          initialInvestment: initialInvestment,
          currentValue: initialInvestment,
          expectedReturn: expectedReturn != null ? Value(expectedReturn) : const Value.absent(),
          riskLevel: riskLevel.name,
          status: InvestmentStatus.active.name,
          institution: institution != null ? Value(institution) : const Value.absent(),
          accountNumber: accountNumber != null ? Value(accountNumber) : const Value.absent(),
          interestRate: interestRate != null ? Value(interestRate) : const Value.absent(),
          interestFrequency: interestFrequency != null ? Value(interestFrequency.name) : const Value.absent(),
          notes: notes != null ? Value(notes) : const Value.absent(),
          documents: [],
          createdAt: now,
          updatedAt: now,
        ),
      );
      return true;
    } catch (e) {
      return false;
    }
  }
}
