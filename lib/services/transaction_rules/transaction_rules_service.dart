import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';
import '../database/drift_service.dart';

/// Transaction Rules Engine
///
/// Evaluates user-defined rules against incoming transaction data and applies
/// matching actions (category, subcategory, tags, description overrides).
///
/// Conditions JSON format:
/// ```json
/// [
///   {"field": "description", "operator": "contains", "value": "MTN"},
///   {"field": "amount", "operator": "greater_than", "value": 1000}
/// ]
/// ```
///
/// Actions JSON format:
/// ```json
/// {
///   "category": "Airtime",
///   "subcategory": "Data",
///   "tags": ["mobile", "recurring"],
///   "description": "MTN Airtime Purchase"
/// }
/// ```
class TransactionRulesService {
  AppDatabase get _db => DriftService.instance;

  /// Create a new rule.
  ///
  /// [conditions] is a `List<Map<String, dynamic>>` serialized to JSON.
  /// [actions] is a `Map<String, dynamic>` serialized to JSON.
  Future<int> createRule({
    required String name,
    required String ruleType, // 'income' | 'expense'
    required List<Map<String, dynamic>> conditions,
    required Map<String, dynamic> actions,
    int priority = 0,
  }) async {
    final now = DateTime.now();
    final id = await _db.into(_db.transactionRules).insert(
          TransactionRulesCompanion.insert(
            name: name,
            ruleType: ruleType,
            conditions: jsonEncode(conditions),
            actions: jsonEncode(actions),
            priority: drift.Value(priority),
            isActive: const drift.Value(true),
            matchCount: const drift.Value(0),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  /// Update an existing rule.
  Future<bool> updateRule(TransactionRuleData rule) async {
    try {
      final updated = rule.copyWith(updatedAt: DateTime.now());
      final count = await (_db.update(_db.transactionRules)
            ..where((t) => t.id.equals(rule.id)))
          .write(updated);
      return count > 0;
    } catch (e) {
      debugPrint('TransactionRulesService.updateRule error: $e');
      return false;
    }
  }

  /// Delete a rule by id.
  Future<int> deleteRule(int id) async {
    return await (_db.delete(_db.transactionRules)
          ..where((t) => t.id.equals(id)))
        .go();
  }

  /// Enable or disable a rule.
  Future<bool> toggleRule(int id, bool isActive) async {
    try {
      final count = await (_db.update(_db.transactionRules)
            ..where((t) => t.id.equals(id)))
          .write(TransactionRulesCompanion(
        isActive: drift.Value(isActive),
        updatedAt: drift.Value(DateTime.now()),
      ));
      return count > 0;
    } catch (e) {
      debugPrint('TransactionRulesService.toggleRule error: $e');
      return false;
    }
  }

  /// Return all rules ordered by priority descending.
  Future<List<TransactionRuleData>> getAllRules() async {
    return await (_db.select(_db.transactionRules)
          ..orderBy([(t) => drift.OrderingTerm.desc(t.priority)]))
        .get();
  }

  /// Return only active rules, ordered by priority descending.
  Future<List<TransactionRuleData>> getActiveRules() async {
    return await (_db.select(_db.transactionRules)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.priority)]))
        .get();
  }

  /// Evaluate all active rules of [ruleType] in priority order against the
  /// supplied transaction fields. Returns the first matching rule's actions
  /// (decoded `Map<String, dynamic>`), or `null` if no rule matches.
  ///
  /// Increments the matched rule's `matchCount` and updates `lastMatchedAt`.
  Future<Map<String, dynamic>?> matchTransaction({
    required String ruleType,
    String? description,
    double? amount,
    String? category,
    String? type,
    String? paymentMethod,
  }) async {
    final rules = await (_db.select(_db.transactionRules)
          ..where((t) => t.isActive.equals(true) & t.ruleType.equals(ruleType))
          ..orderBy([(t) => drift.OrderingTerm.desc(t.priority)]))
        .get();

    for (final rule in rules) {
      if (await _evaluateRule(
        rule: rule,
        description: description,
        amount: amount,
        category: category,
        type: type,
        paymentMethod: paymentMethod,
      )) {
        // Update match stats
        await (_db.update(_db.transactionRules)
              ..where((t) => t.id.equals(rule.id)))
            .write(TransactionRulesCompanion(
          matchCount: drift.Value(rule.matchCount + 1),
          lastMatchedAt: drift.Value(DateTime.now()),
          updatedAt: drift.Value(DateTime.now()),
        ));

        try {
          return jsonDecode(rule.actions) as Map<String, dynamic>;
        } catch (e) {
          debugPrint('TransactionRulesService: failed to decode actions: $e');
          return null;
        }
      }
    }
    return null;
  }

  /// Convenience: match [transactionData] against active rules of its `type`
  /// (or `ruleType` if provided) and return a copy with actions applied.
  ///
  /// Recognized keys in [transactionData]: description, amount, category,
  /// type, paymentMethod, ruleType.
  Future<Map<String, dynamic>> applyRulesToTransaction(
      Map<String, dynamic> transactionData) async {
    final ruleType = transactionData['ruleType'] as String? ??
        transactionData['type'] as String?;
    if (ruleType == null) return transactionData;

    final actions = await matchTransaction(
      ruleType: ruleType,
      description: transactionData['description'] as String?,
      amount: (transactionData['amount'] as num?)?.toDouble(),
      category: transactionData['category'] as String?,
      type: transactionData['type'] as String?,
      paymentMethod: transactionData['paymentMethod'] as String?,
    );

    if (actions == null) return transactionData;

    final result = Map<String, dynamic>.from(transactionData);
    if (actions['category'] != null) {
      result['category'] = actions['category'];
    }
    if (actions['subcategory'] != null) {
      result['subcategory'] = actions['subcategory'];
    }
    if (actions['tags'] != null) {
      result['tags'] = actions['tags'];
    }
    if (actions['description'] != null) {
      result['description'] = actions['description'];
    }
    return result;
  }

  /// Evaluate a single rule's conditions against the transaction fields.
  /// All conditions must match (AND logic).
  Future<bool> _evaluateRule({
    required TransactionRuleData rule,
    String? description,
    double? amount,
    String? category,
    String? type,
    String? paymentMethod,
  }) async {
    List<dynamic> conditions;
    try {
      conditions = jsonDecode(rule.conditions) as List<dynamic>;
    } catch (e) {
      debugPrint('TransactionRulesService: bad conditions JSON for rule '
          '${rule.id}: $e');
      return false;
    }

    if (conditions.isEmpty) return false;

    for (final raw in conditions) {
      if (raw is! Map<String, dynamic>) return false;
      final field = raw['field'] as String?;
      final operator = raw['operator'] as String?;
      final value = raw['value'];
      if (field == null || operator == null || value == null) return false;

      if (!_evaluateCondition(
        field: field,
        operator: operator,
        value: value,
        description: description,
        amount: amount,
        category: category,
        type: type,
        paymentMethod: paymentMethod,
      )) {
        return false;
      }
    }
    return true;
  }

  bool _evaluateCondition({
    required String field,
    required String operator,
    required dynamic value,
    String? description,
    double? amount,
    String? category,
    String? type,
    String? paymentMethod,
  }) {
    switch (field) {
      case 'description':
        return _compareString(description, operator, value);
      case 'category':
        return _compareString(category, operator, value);
      case 'type':
        return _compareString(type, operator, value);
      case 'paymentMethod':
        return _compareString(paymentMethod, operator, value);
      case 'amount':
        return _compareAmount(amount, operator, value);
      default:
        return false;
    }
  }

  bool _compareString(String? actual, String operator, dynamic expected) {
    if (actual == null) return false;
    final expStr = expected.toString();
    final actLower = actual.toLowerCase();
    final expLower = expStr.toLowerCase();
    switch (operator) {
      case 'contains':
        return actLower.contains(expLower);
      case 'equals':
        return actLower == expLower;
      case 'starts_with':
        return actLower.startsWith(expLower);
      case 'ends_with':
        return actLower.endsWith(expLower);
      case 'greater_than':
        return actual.length > expStr.length;
      case 'less_than':
        return actual.length < expStr.length;
      default:
        return false;
    }
  }

  bool _compareAmount(double? actual, String operator, dynamic expected) {
    if (actual == null) return false;
    final exp = expected is num
        ? expected.toDouble()
        : double.tryParse(expected.toString());
    if (exp == null) return false;
    switch (operator) {
      case 'equals':
        return actual == exp;
      case 'greater_than':
        return actual > exp;
      case 'less_than':
        return actual < exp;
      case 'contains':
        return actual.toString().contains(exp.toString());
      case 'starts_with':
        return actual.toString().startsWith(exp.toString());
      case 'ends_with':
        return actual.toString().endsWith(exp.toString());
      default:
        return false;
    }
  }
}
