/// A named sync scope: either the Personal finances bucket or one business.
///
/// This is a deliberately small, dependency-free value object so it can be
/// constructed and compared in pure unit tests. `scopeKey` is the stable
/// identity used in secure-storage keys and spreadsheet titles:
///
///   * `'personal'`
///   * `'business_<id>'` (e.g. `'business_12'`)
class SheetsScope {
  final String scopeKey;
  final String label;
  final int? entityId;

  const SheetsScope({
    required this.scopeKey,
    required this.label,
    this.entityId,
  });

  /// The Personal scope: rows whose `entity_id` is NULL.
  static const SheetsScope personal =
      SheetsScope(scopeKey: 'personal', label: 'Personal');

  factory SheetsScope.business(int id, {String? name}) {
    final trimmed = name?.trim() ?? '';
    return SheetsScope(
      scopeKey: 'business_$id',
      label: trimmed.isEmpty ? 'Business $id' : trimmed,
      entityId: id,
    );
  }

  factory SheetsScope.fromEntityId(int? id, {String? name}) {
    if (id == null) return SheetsScope.personal;
    return SheetsScope.business(id, name: name);
  }

  /// Rebuild a scope from its persisted `scopeKey` (unknown keys fall back
  /// to Personal rather than throwing on a corrupt stored value).
  factory SheetsScope.fromKey(String key, {String? name}) {
    if (key == SheetsScope.personal.scopeKey) return SheetsScope.personal;
    final match = RegExp(r'^business_(\d+)$').firstMatch(key);
    if (match != null) {
      return SheetsScope.business(int.parse(match.group(1)!), name: name);
    }
    return SheetsScope.personal;
  }

  bool get isPersonal => entityId == null;

  /// Matches a Drift integer `entity_id` column against this scope.
  bool matchesIntEntityId(int? rowEntityId) =>
      entityId == null ? rowEntityId == null : rowEntityId == entityId;

  /// Matches the legacy TEXT `entity_id` columns (planning_notes /
  /// transactions) against this scope. NULL, empty and the literal 'null'
  /// all count as Personal.
  bool matchesTextEntityId(String? rowEntityId) {
    final normalized =
        (rowEntityId == null || rowEntityId.isEmpty || rowEntityId == 'null')
            ? null
            : int.tryParse(rowEntityId);
    return entityId == null ? normalized == null : normalized == entityId;
  }

  /// Stable title used when a spreadsheet has to be created for this scope.
  String spreadsheetTitle(String email) => 'Ventures $label - $email';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SheetsScope && other.scopeKey == scopeKey;

  @override
  int get hashCode => scopeKey.hashCode;

  @override
  String toString() => 'SheetsScope($scopeKey, $label)';
}

/// Secure-storage key for a per-user, per-scope spreadsheet id.
String sheetIdStorageKey(String email, String scopeKey) =>
    'google_sheet_id:$email:$scopeKey';

/// Secure-storage key for the auto-sync flag of a scope.
String autoSyncStorageKey(String email, String scopeKey) =>
    'google_autosync:$email:$scopeKey';

/// Secure-storage key for the last successful sync timestamp of a scope.
String lastSyncStorageKey(String email, String scopeKey) =>
    'google_last_sync:$email:$scopeKey';

/// Secure-storage key for the currently selected scope of a Gmail account.
String selectedScopeStorageKey(String email) => 'google_scope:$email';

/// The Google Sheets tab names produced by the scoped builder, in order.
const List<String> kSheetsTabNames = <String>[
  'Incomes',
  'Expenses',
  'TransactionSplits',
  'Accounts',
  'Transfers',
  'Categories',
  'Tags',
  'TransactionTags',
  'Budgets',
  'Creditors',
  'Debtors',
  'SavingsAccounts',
  'Investments',
  'NetWorthHistory',
  'PlanningNotes',
  'FinancialYears',
  'Transactions',
  'TransactionRules',
  'ExchangeRates',
  'SyncMeta',
];
