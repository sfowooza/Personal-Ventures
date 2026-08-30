import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/transaction_rules/transaction_rules_service.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';

part 'transaction_rules_provider.g.dart';

/// Provider for the [TransactionRulesService].
@riverpod
TransactionRulesService transactionRulesService(TransactionRulesServiceRef ref) {
  return TransactionRulesService();
}

/// AsyncNotifier that loads and manages all transaction rules.
@riverpod
class TransactionRulesNotifier extends _$TransactionRulesNotifier {
  late final TransactionRulesService _service;

  @override
  Future<List<TransactionRuleData>> build() {
    _service = ref.read(transactionRulesServiceProvider);
    return _service.getAllRules();
  }

  /// Reload all rules from the database.
  Future<void> loadRules() async {
    state = const AsyncValue.loading();
    try {
      final rules = await _service.getAllRules();
      state = AsyncValue.data(rules);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Create a new rule.
  ///
  /// [conditions] is a list of condition maps; [actions] is an actions map.
  Future<int> createRule({
    required String name,
    required String ruleType,
    required List<Map<String, dynamic>> conditions,
    required Map<String, dynamic> actions,
    int priority = 0,
  }) async {
    final id = await _service.createRule(
      name: name,
      ruleType: ruleType,
      conditions: conditions,
      actions: actions,
      priority: priority,
    );
    await _refresh();
    return id;
  }

  /// Update an existing rule.
  Future<bool> updateRule(TransactionRuleData rule) async {
    final ok = await _service.updateRule(rule);
    if (ok) await _refresh();
    return ok;
  }

  /// Delete a rule by id.
  Future<int> deleteRule(int id) async {
    final count = await _service.deleteRule(id);
    await _refresh();
    return count;
  }

  /// Enable or disable a rule.
  Future<bool> toggleRule(int id, bool isActive) async {
    final ok = await _service.toggleRule(id, isActive);
    if (ok) await _refresh();
    return ok;
  }

  Future<void> _refresh() async {
    await loadRules();
    // Notify dashboard in case rule stats affect aggregates.
    ref.read(dashboardNotifierProvider.notifier).refresh();
  }
}
