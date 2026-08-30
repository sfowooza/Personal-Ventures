import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../../../../services/ai/financial_insights_service.dart';
import '../../../../services/database/drift_service.dart';

part 'ai_insights_provider.g.dart';

class AIInsightsState {
  final List<FinancialInsight> insights;
  final bool isLoading;
  final bool isError;
  final String? errorMessage;
  final DateTime? lastGenerated;

  const AIInsightsState({
    this.insights = const [],
    this.isLoading = false,
    this.isError = false,
    this.errorMessage,
    this.lastGenerated,
  });

  AIInsightsState copyWith({
    List<FinancialInsight>? insights,
    bool? isLoading,
    bool? isError,
    String? errorMessage,
    DateTime? lastGenerated,
  }) {
    return AIInsightsState(
      insights: insights ?? this.insights,
      isLoading: isLoading ?? this.isLoading,
      isError: isError ?? this.isError,
      errorMessage: errorMessage ?? this.errorMessage,
      lastGenerated: lastGenerated ?? this.lastGenerated,
    );
  }

  List<FinancialInsight> get criticalInsights =>
      insights.where((i) => i.priority == InsightPriority.critical).toList();

  List<FinancialInsight> get warningInsights =>
      insights.where((i) => i.priority == InsightPriority.warning).toList();

  List<FinancialInsight> get suggestions =>
      insights.where((i) => i.priority == InsightPriority.suggestion).toList();

  List<FinancialInsight> get positiveInsights =>
      insights.where((i) => i.priority == InsightPriority.positive).toList();

  List<FinancialInsight> getInsightsByCategory(String category) =>
      insights.where((i) => i.category == category).toList();

  int? get healthScore {
    final healthInsight = insights
        .where((i) => i.type == InsightType.health)
        .firstOrNull;
    return healthInsight?.healthScore;
  }

  Map<String, double> get healthScoreBreakdown {
    final healthInsight = insights
        .where((i) => i.type == InsightType.health)
        .firstOrNull;
    return {
      'incomeStability': healthInsight?.incomeStability ?? 0.0,
      'savingsRate': healthInsight?.savingsRateBreakdown ?? 0.0,
      'debtManagement': healthInsight?.debtManagement ?? 0.0,
      'budgetDiscipline': healthInsight?.budgetDiscipline ?? 0.0,
    };
  }
}

@riverpod
class AIInsightsNotifier extends _$AIInsightsNotifier {
  @override
  AIInsightsState build() {
    _generateInsights();
    return const AIInsightsState(isLoading: true);
  }

  Future<void> _generateInsights() async {
    try {
      final insights = await FinancialInsightsService.generateInsights();
      await _saveInsightsToDatabase(insights);

      state = AIInsightsState(
        insights: insights,
        isLoading: false,
        lastGenerated: DateTime.now(),
      );
    } catch (e) {
      state = AIInsightsState(
        insights: [],
        isLoading: false,
        isError: true,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _generateInsights();
  }

  Future<void> _saveInsightsToDatabase(List<FinancialInsight> insights) async {
    final db = DriftService.instance;

    await db.delete(db.aIInsights).go();

    final now = DateTime.now();
    for (final insight in insights) {
      await db.into(db.aIInsights).insert(
        AIInsightsCompanion.insert(
          generatedAt: now,
          expiresAt: drift.Value(now.add(const Duration(days: 7))),
          type: insight.type.name,
          title: insight.title,
          description: insight.description,
          impactAmount: insight.impactAmount != null
              ? drift.Value(insight.impactAmount!)
              : const drift.Value.absent(),
          priority: drift.Value(insight.priority.index),
          isRead: false,
          isActioned: false,
          actions: insight.actionableSteps,
          createdAt: now,
        ),
      );
    }
  }

  Future<void> markAsRead(String title) async {
    final updatedInsights = state.insights.map((insight) {
      if (insight.title == title) {
        return FinancialInsight(
          type: insight.type,
          priority: insight.priority,
          title: insight.title,
          description: insight.description,
          recommendation: insight.recommendation,
          impactAmount: insight.impactAmount,
          actionableSteps: insight.actionableSteps,
          category: insight.category,
          entityId: insight.entityId,
          healthScore: insight.healthScore,
          incomeStability: insight.incomeStability,
          savingsRateBreakdown: insight.savingsRateBreakdown,
          debtManagement: insight.debtManagement,
          budgetDiscipline: insight.budgetDiscipline,
        );
      }
      return insight;
    }).toList();

    state = state.copyWith(insights: updatedInsights);
  }

  Future<void> dismissInsight(String title) async {
    final updatedInsights = state.insights
        .where((insight) => insight.title != title)
        .toList();

    state = state.copyWith(insights: updatedInsights);
  }

  Map<String, int> getPriorityCounts() {
    return {
      'critical': state.insights.where((i) => i.priority == InsightPriority.critical).length,
      'warning': state.insights.where((i) => i.priority == InsightPriority.warning).length,
      'suggestion': state.insights.where((i) => i.priority == InsightPriority.suggestion).length,
      'positive': state.insights.where((i) => i.priority == InsightPriority.positive).length,
      'info': state.insights.where((i) => i.priority == InsightPriority.info).length,
    };
  }
}

@riverpod
List<FinancialInsight> latestInsights(Ref ref) {
  final state = ref.watch(aIInsightsNotifierProvider);
  return state.insights;
}

@riverpod
int? healthScore(Ref ref) {
  final state = ref.watch(aIInsightsNotifierProvider);
  return state.healthScore;
}

@riverpod
Map<String, int> insightCounts(Ref ref) {
  final state = ref.watch(aIInsightsNotifierProvider);
  return {
    'critical': state.insights.where((i) => i.priority == InsightPriority.critical).length,
    'warning': state.insights.where((i) => i.priority == InsightPriority.warning).length,
    'positive': state.insights.where((i) => i.priority == InsightPriority.positive).length,
  };
}
