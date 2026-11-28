import 'package:flutter/foundation.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/constants/enums.dart';

enum SearchScope { all, income, expenses, investments, savings, debts }

enum SearchSortOption {
  relevance,
  dateNewest,
  dateOldest,
  amountHighest,
  amountLowest,
}

class SearchResult {
  final String id;
  final EntityType type;
  final String title;
  final String? subtitle;
  final double amount;
  final DateTime date;
  final String? category;
  final String? notes;
  final Map<String, dynamic> metadata;

  SearchResult({
    required this.id,
    required this.type,
    required this.title,
    this.subtitle,
    required this.amount,
    required this.date,
    this.category,
    this.notes,
    this.metadata = const {},
  });

  int get relevanceScore {
    int score = 0;
    if (metadata['queryMatch'] != null) {
      final query = metadata['queryMatch'] as String;
      final titleMatch = title.toLowerCase().contains(query.toLowerCase());
      final subtitleMatch =
          subtitle?.toLowerCase().contains(query.toLowerCase()) ?? false;
      final notesMatch =
          notes?.toLowerCase().contains(query.toLowerCase()) ?? false;
      final categoryMatch =
          category?.toLowerCase().contains(query.toLowerCase()) ?? false;

      if (titleMatch) score += 10;
      if (subtitleMatch) score += 5;
      if (categoryMatch) score += 3;
      if (notesMatch) score += 2;
    }
    return score;
  }
}

class SearchFilter {
  final SearchScope scope;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? minAmount;
  final double? maxAmount;
  final List<String> categories;
  final List<String> types;

  const SearchFilter({
    this.scope = SearchScope.all,
    this.startDate,
    this.endDate,
    this.minAmount,
    this.maxAmount,
    this.categories = const [],
    this.types = const [],
  });

  SearchFilter copyWith({
    SearchScope? scope,
    DateTime? startDate,
    DateTime? endDate,
    double? minAmount,
    double? maxAmount,
    List<String>? categories,
    List<String>? types,
  }) {
    return SearchFilter(
      scope: scope ?? this.scope,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      categories: categories ?? this.categories,
      types: types ?? this.types,
    );
  }

  bool get hasFilters =>
      startDate != null ||
      endDate != null ||
      minAmount != null ||
      maxAmount != null ||
      categories.isNotEmpty ||
      types.isNotEmpty;
}

class SearchHistory {
  final String query;
  final DateTime timestamp;
  final int resultCount;

  SearchHistory({
    required this.query,
    required this.timestamp,
    required this.resultCount,
  });

  Map<String, dynamic> toJson() {
    return {
      'query': query,
      'timestamp': timestamp.toIso8601String(),
      'resultCount': resultCount,
    };
  }

  factory SearchHistory.fromJson(Map<String, dynamic> json) {
    return SearchHistory(
      query: json['query'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      resultCount: json['resultCount'] as int,
    );
  }
}

class SearchProvider extends ChangeNotifier {
  final AppDatabase _db = DriftService.instance;

  String _searchQuery = '';
  List<SearchResult> _results = [];
  List<SearchHistory> _history = [];
  SearchFilter _filter = const SearchFilter();
  SearchSortOption _sortOption = SearchSortOption.relevance;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  String get searchQuery => _searchQuery;
  List<SearchResult> get results => _results;
  List<SearchHistory> get history => _history;
  SearchFilter get filter => _filter;
  SearchSortOption get sortOption => _sortOption;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get hasQuery => _searchQuery.isNotEmpty;
  bool get hasResults => _results.isNotEmpty;
  bool get hasHistory => _history.isNotEmpty;

  SearchProvider() {
    _loadHistory();
  }

  // Search Methods
  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      _searchQuery = '';
      _results = [];
      notifyListeners();
      return;
    }

    _searchQuery = query.trim();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final allResults = <SearchResult>[];

      // Search based on scope
      if (_filter.scope == SearchScope.all ||
          _filter.scope == SearchScope.income) {
        allResults.addAll(await _searchIncome());
      }
      if (_filter.scope == SearchScope.all ||
          _filter.scope == SearchScope.expenses) {
        allResults.addAll(await _searchExpenses());
      }
      if (_filter.scope == SearchScope.all ||
          _filter.scope == SearchScope.investments) {
        allResults.addAll(await _searchInvestments());
      }
      if (_filter.scope == SearchScope.all ||
          _filter.scope == SearchScope.savings) {
        allResults.addAll(await _searchSavings());
      }
      if (_filter.scope == SearchScope.all ||
          _filter.scope == SearchScope.debts) {
        allResults.addAll(await _searchDebts());
      }

      // Apply filters
      final filteredResults = _applyFilters(allResults);

      // Sort results
      _results = _sortResults(filteredResults);

      // Add to history if we have results
      if (_results.isNotEmpty) {
        _addToHistory(_searchQuery, _results.length);
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Search failed: ${e.toString()}';
      _isLoading = false;
      _results = [];
      notifyListeners();
    }
  }

  Future<void> clearSearch() async {
    _searchQuery = '';
    _results = [];
    _filter = const SearchFilter();
    _sortOption = SearchSortOption.relevance;
    _errorMessage = null;
    notifyListeners();
  }

  void updateFilter(SearchFilter newFilter) {
    _filter = newFilter;
    if (_searchQuery.isNotEmpty) {
      search(_searchQuery);
    }
  }

  void updateSortOption(SearchSortOption option) {
    _sortOption = option;
    if (_searchQuery.isNotEmpty) {
      _results = _sortResults(_results);
      notifyListeners();
    }
  }

  // Private Search Methods
  Future<List<SearchResult>> _searchIncome() async {
    final results = <SearchResult>[];
    final query = _searchQuery.toLowerCase();

    final allIncomes = await (_db.select(_db.incomes)).get();

    for (final income in allIncomes) {
      final matches = income.description.toLowerCase().contains(query) ||
          income.type.toLowerCase().contains(query) ||
          (income.notes?.toLowerCase().contains(query) ?? false) ||
          (income.incomeStreamName?.toLowerCase().contains(query) ?? false);

      if (!matches) continue;

      // Apply amount filter
      if (_filter.minAmount != null &&
          (income.baseAmount ?? income.amount) < _filter.minAmount!) continue;
      if (_filter.maxAmount != null &&
          (income.baseAmount ?? income.amount) > _filter.maxAmount!) continue;

      // Apply date filter
      if (_filter.startDate != null &&
          income.dateEarned.isBefore(_filter.startDate!)) continue;
      if (_filter.endDate != null &&
          income.dateEarned.isAfter(_filter.endDate!)) continue;

      // Apply category/type filter
      if (_filter.categories.isNotEmpty &&
          !_filter.categories.contains(income.type)) continue;

      results.add(SearchResult(
        id: income.id.toString(),
        type: EntityType.income,
        title: income.description,
        subtitle: income.incomeStreamName,
        amount: income.baseAmount ?? income.amount,
        date: income.dateEarned,
        category: income.type,
        notes: income.notes,
        metadata: {'queryMatch': _searchQuery},
      ));
    }

    return results;
  }

  Future<List<SearchResult>> _searchExpenses() async {
    final results = <SearchResult>[];
    final query = _searchQuery.toLowerCase();

    final allExpenses = await (_db.select(_db.expenses)).get();

    for (final expense in allExpenses) {
      final matches = expense.description.toLowerCase().contains(query) ||
          expense.category.toLowerCase().contains(query) ||
          (expense.vendor?.toLowerCase().contains(query) ?? false) ||
          (expense.notes?.toLowerCase().contains(query) ?? false) ||
          (expense.location?.toLowerCase().contains(query) ?? false);

      if (!matches) continue;

      // Apply amount filter
      if (_filter.minAmount != null &&
          (expense.baseAmount ?? expense.amount) < _filter.minAmount!) continue;
      if (_filter.maxAmount != null &&
          (expense.baseAmount ?? expense.amount) > _filter.maxAmount!) continue;

      // Apply date filter
      if (_filter.startDate != null &&
          expense.dateSpent.isBefore(_filter.startDate!)) continue;
      if (_filter.endDate != null &&
          expense.dateSpent.isAfter(_filter.endDate!)) continue;

      // Apply category filter
      if (_filter.categories.isNotEmpty &&
          !_filter.categories.contains(expense.category)) continue;

      results.add(SearchResult(
        id: expense.id.toString(),
        type: EntityType.expense,
        title: expense.description,
        subtitle: expense.vendor,
        amount: expense.baseAmount ?? expense.amount,
        date: expense.dateSpent,
        category: expense.category,
        notes: expense.notes,
        metadata: {'queryMatch': _searchQuery},
      ));
    }

    return results;
  }

  Future<List<SearchResult>> _searchInvestments() async {
    final results = <SearchResult>[];
    final query = _searchQuery.toLowerCase();

    final allInvestments = await (_db.select(_db.investments)).get();

    for (final investment in allInvestments) {
      final matches = investment.name.toLowerCase().contains(query) ||
          investment.type.toLowerCase().contains(query) ||
          (investment.institution?.toLowerCase().contains(query) ?? false) ||
          (investment.notes?.toLowerCase().contains(query) ?? false);

      if (!matches) continue;

      // Apply amount filter
      if (_filter.minAmount != null &&
          investment.initialInvestment < _filter.minAmount!) continue;
      if (_filter.maxAmount != null &&
          investment.initialInvestment > _filter.maxAmount!) continue;

      // Apply date filter
      if (_filter.startDate != null &&
          investment.startDate.isBefore(_filter.startDate!)) continue;
      if (_filter.endDate != null &&
          investment.startDate.isAfter(_filter.endDate!)) continue;

      // Apply category/type filter
      if (_filter.categories.isNotEmpty &&
          !_filter.categories.contains(investment.type)) continue;

      results.add(SearchResult(
        id: investment.id.toString(),
        type: EntityType.investment,
        title: investment.name,
        subtitle: investment.institution,
        amount: investment.currentValue,
        date: investment.startDate,
        category: investment.type,
        notes: investment.notes,
        metadata: {
          'queryMatch': _searchQuery,
          'initialInvestment': investment.initialInvestment,
        },
      ));
    }

    return results;
  }

  Future<List<SearchResult>> _searchSavings() async {
    final results = <SearchResult>[];
    final query = _searchQuery.toLowerCase();

    final allSavings = await (_db.select(_db.savingsAccounts)).get();

    for (final saving in allSavings) {
      final matches = saving.accountName.toLowerCase().contains(query) ||
          saving.type.toLowerCase().contains(query) ||
          (saving.institution?.toLowerCase().contains(query) ?? false) ||
          (saving.notes?.toLowerCase().contains(query) ?? false);

      if (!matches) continue;

      // Apply amount filter
      if (_filter.minAmount != null &&
          saving.currentBalance < _filter.minAmount!) continue;
      if (_filter.maxAmount != null &&
          saving.currentBalance > _filter.maxAmount!) continue;

      // Apply date filter
      if (_filter.startDate != null &&
          saving.openingDate.isBefore(_filter.startDate!)) continue;
      if (_filter.endDate != null &&
          saving.openingDate.isAfter(_filter.endDate!)) continue;

      // Apply category/type filter
      if (_filter.categories.isNotEmpty &&
          !_filter.categories.contains(saving.type)) continue;

      results.add(SearchResult(
        id: saving.id.toString(),
        type: EntityType.savings,
        title: saving.accountName,
        subtitle: saving.institution,
        amount: saving.currentBalance,
        date: saving.openingDate,
        category: saving.type,
        notes: saving.notes,
        metadata: {'queryMatch': _searchQuery},
      ));
    }

    return results;
  }

  Future<List<SearchResult>> _searchDebts() async {
    final results = <SearchResult>[];
    final query = _searchQuery.toLowerCase();

    // Search creditors
    final allCreditors = await (_db.select(_db.creditors)).get();

    for (final creditor in allCreditors) {
      final matches = creditor.name.toLowerCase().contains(query) ||
          (creditor.description?.toLowerCase().contains(query) ?? false) ||
          (creditor.contactInfo?.toLowerCase().contains(query) ?? false) ||
          (creditor.notes?.toLowerCase().contains(query) ?? false);

      if (!matches) continue;

      // Apply amount filter
      if (_filter.minAmount != null && creditor.amountOwed < _filter.minAmount!)
        continue;
      if (_filter.maxAmount != null && creditor.amountOwed > _filter.maxAmount!)
        continue;

      // Apply date filter
      if (_filter.startDate != null &&
          creditor.borrowDate.isBefore(_filter.startDate!)) continue;
      if (_filter.endDate != null &&
          creditor.borrowDate.isAfter(_filter.endDate!)) continue;

      results.add(SearchResult(
        id: 'creditor_${creditor.id}',
        type: EntityType.creditor,
        title: creditor.name,
        subtitle: creditor.description,
        amount: creditor.amountOwed - creditor.amountPaid,
        date: creditor.borrowDate,
        notes: creditor.notes,
        metadata: {
          'queryMatch': _searchQuery,
          'amountPaid': creditor.amountPaid,
        },
      ));
    }

    // Search debtors
    final allDebtors = await (_db.select(_db.debtors)).get();

    for (final debtor in allDebtors) {
      final matches = debtor.name.toLowerCase().contains(query) ||
          (debtor.description?.toLowerCase().contains(query) ?? false) ||
          (debtor.contactInfo?.toLowerCase().contains(query) ?? false) ||
          (debtor.notes?.toLowerCase().contains(query) ?? false);

      if (!matches) continue;

      // Apply amount filter
      if (_filter.minAmount != null && debtor.amountOwed < _filter.minAmount!)
        continue;
      if (_filter.maxAmount != null && debtor.amountOwed > _filter.maxAmount!)
        continue;

      // Apply date filter
      if (_filter.startDate != null &&
          debtor.lentDate.isBefore(_filter.startDate!)) continue;
      if (_filter.endDate != null && debtor.lentDate.isAfter(_filter.endDate!))
        continue;

      results.add(SearchResult(
        id: 'debtor_${debtor.id}',
        type: EntityType.debtor,
        title: debtor.name,
        subtitle: debtor.description,
        amount: debtor.amountOwed - debtor.amountRepaid,
        date: debtor.lentDate,
        notes: debtor.notes,
        metadata: {
          'queryMatch': _searchQuery,
          'amountRepaid': debtor.amountRepaid,
        },
      ));
    }

    return results;
  }

  List<SearchResult> _applyFilters(List<SearchResult> results) {
    // Additional filters that couldn't be applied at database level
    return results.where((result) {
      return true; // All filters are now applied at database level for better performance
    }).toList();
  }

  List<SearchResult> _sortResults(List<SearchResult> results) {
    switch (_sortOption) {
      case SearchSortOption.relevance:
        results.sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));
        break;
      case SearchSortOption.dateNewest:
        results.sort((a, b) => b.date.compareTo(a.date));
        break;
      case SearchSortOption.dateOldest:
        results.sort((a, b) => a.date.compareTo(b.date));
        break;
      case SearchSortOption.amountHighest:
        results.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case SearchSortOption.amountLowest:
        results.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }
    return results;
  }

  // History Management
  Future<void> _addToHistory(String query, int resultCount) async {
    // Remove duplicate queries
    _history.removeWhere((item) => item.query == query);

    // Add new search to beginning
    _history.insert(
        0,
        SearchHistory(
          query: query,
          timestamp: DateTime.now(),
          resultCount: resultCount,
        ));

    // Keep only last 20 searches
    if (_history.length > 20) {
      _history = _history.take(20).toList();
    }

    await _saveHistory();
    notifyListeners();
  }

  Future<void> removeFromHistory(String query) async {
    _history.removeWhere((item) => item.query == query);
    await _saveHistory();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _history.clear();
    await _saveHistory();
    notifyListeners();
  }

  Future<void> _loadHistory() async {
    // In a real app, this would load from SharedPreferences or a database
    // For now, we'll use in-memory storage
    _history = [];
    notifyListeners();
  }

  Future<void> _saveHistory() async {
    // In a real app, this would save to SharedPreferences or a database
    // For now, we'll just update the in-memory state
  }

  // Quick Search Methods
  Future<void> searchRecent(String query) async {
    _searchQuery = query;
    await search(query);
  }

  Future<void> searchByType(EntityType type, String query) async {
    SearchScope scope;
    switch (type) {
      case EntityType.income:
        scope = SearchScope.income;
        break;
      case EntityType.expense:
        scope = SearchScope.expenses;
        break;
      case EntityType.investment:
        scope = SearchScope.investments;
        break;
      case EntityType.savings:
        scope = SearchScope.savings;
        break;
      case EntityType.creditor:
      case EntityType.debtor:
        scope = SearchScope.debts;
        break;
      case EntityType.business:
        return;
        break;
    }

    updateFilter(_filter.copyWith(scope: scope));
    await search(query);
  }

  // Statistics
  Map<String, int> getResultCounts() {
    final counts = <String, int>{};
    for (final result in _results) {
      final type = result.type.name;
      counts[type] = (counts[type] ?? 0) + 1;
    }
    return counts;
  }

  double getTotalAmount() {
    return _results.fold<double>(0, (sum, result) => sum + result.amount);
  }

  // Quick filters
  void setQuickDateFilter(String filterType) {
    final now = DateTime.now();
    DateTime? startDate;
    DateTime? endDate;

    switch (filterType) {
      case 'today':
        startDate = DateTime(now.year, now.month, now.day);
        endDate = startDate
            .add(const Duration(days: 1))
            .subtract(const Duration(milliseconds: 1));
        break;
      case 'week':
        startDate = now.subtract(const Duration(days: 7));
        endDate = now;
        break;
      case 'month':
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month + 1, 1)
            .subtract(const Duration(milliseconds: 1));
        break;
      case 'year':
        startDate = DateTime(now.year, 1, 1);
        endDate = DateTime(now.year + 1, 1, 1)
            .subtract(const Duration(milliseconds: 1));
        break;
    }

    updateFilter(_filter.copyWith(startDate: startDate, endDate: endDate));
  }

  void setQuickAmountFilter(String filterType) {
    double? minAmount;
    double? maxAmount;

    switch (filterType) {
      case 'under_100':
        maxAmount = 100;
        break;
      case '100_500':
        minAmount = 100;
        maxAmount = 500;
        break;
      case '500_1000':
        minAmount = 500;
        maxAmount = 1000;
        break;
      case 'over_1000':
        minAmount = 1000;
        break;
    }

    updateFilter(_filter.copyWith(minAmount: minAmount, maxAmount: maxAmount));
  }
}
