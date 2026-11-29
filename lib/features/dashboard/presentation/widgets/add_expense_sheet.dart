import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' as drift;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter_animate/flutter_animate.dart';
// CategoryData here is the Drift table row; widgets.dart exports a same-named
// chip widget, so hide it to keep the form's category state unambiguous.
import 'package:personal_ventures/core/widgets/widgets.dart' hide CategoryData;
import '../../../../core/constants/enums.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../services/budget_tracker_service.dart';
import '../../../accounts/presentation/providers/accounts_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/currency/exchange_rate_service.dart';
import '../../../../services/splits/split_allocation_service.dart';
import '../../../categories/data/category_tag_service.dart';
import '../../../categories/presentation/providers/categories_provider.dart';
import '../../../categories/presentation/widgets/transaction_fields.dart';

import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

/// One editable split row in the bottom sheet.
class _SplitDraft {
  final TextEditingController amountController = TextEditingController();
  ExpenseCategory category;
  String? subcategory;

  _SplitDraft({required this.category, this.subcategory});

  void dispose() => amountController.dispose();
}

/// A validated split row ready to be persisted.
class _ValidatedSplit {
  final double amount;
  final ExpenseCategory category;
  final String? subcategory;

  const _ValidatedSplit({
    required this.amount,
    required this.category,
    this.subcategory,
  });
}

class AddExpenseSheet extends ConsumerStatefulWidget {
  final ExpenseData? expenseToEdit;

  const AddExpenseSheet({super.key, this.expenseToEdit});

  @override
  ConsumerState<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _vendorController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  // v10 category value persisted in expenses.category. The enum below stays
  // the fallback for splits and budget tracking.
  String _selectedCategoryName = ExpenseCategory.other.name;
  int? _selectedCategoryId;
  Set<String> _selectedTags = <String>{};
  ExpenseCategory _selectedCategory = ExpenseCategory.other;
  PaymentMethod _selectedMethod = PaymentMethod.cash;
  String _selectedCurrency = baseCurrencyCode;
  int? _selectedAccountId;
  String? _selectedSubcategory;
  bool _isPlanned = false;
  bool _isRecurring = false;
  int? _recurringDay;
  List<String> _receiptPaths = [];
  final ImagePicker _picker = ImagePicker();

  // Split support: off means the original single-category behaviour.
  bool _isSplit = false;
  bool _splitToggledByUser = false;
  final List<_SplitDraft> _splitDrafts = <_SplitDraft>[];

  /// Resolved in initState and awaited before saving, so a fast save cannot
  /// race the async split load and silently delete pre-existing split rows.
  Future<void> _splitsLoadFuture = Future.value();

  /// Inline (in-sheet) validation message — a snackbar is hidden by the sheet.
  String? _splitValidationError;

  bool get _isEditMode => widget.expenseToEdit != null;

  final Map<ExpenseCategory, List<String>> _subcategories = {
    ExpenseCategory.family: [
      'Rent',
      'Utilities',
      'Maintenance',
      'Furniture',
      'Other'
    ],
    ExpenseCategory.personal: ['Clothing', 'Grooming', 'Health', 'Other'],
    ExpenseCategory.business: [
      'Office Supplies',
      'Travel',
      'Marketing',
      'Other'
    ],
    ExpenseCategory.education: ['Tuition', 'Books', 'Courses', 'Other'],
    ExpenseCategory.healthcare: ['Doctor', 'Medicine', 'Insurance', 'Other'],
    ExpenseCategory.transport: [
      'Fuel',
      'Public Transport',
      'Maintenance',
      'Other'
    ],
    ExpenseCategory.utilities: [
      'Electricity',
      'Water',
      'Internet',
      'Phone',
      'Other'
    ],
    ExpenseCategory.food: ['Groceries', 'Dining Out', 'Snacks', 'Other'],
    ExpenseCategory.entertainment: ['Movies', 'Games', 'Events', 'Other'],
    ExpenseCategory.shopping: ['Electronics', 'Clothing', 'Home', 'Other'],
    ExpenseCategory.investment: ['Stocks', 'Crypto', 'Real Estate', 'Other'],
    ExpenseCategory.charity: ['Donations', 'Sponsorships', 'Other'],
    ExpenseCategory.taxes: ['Income Tax', 'Property Tax', 'Other'],
    ExpenseCategory.insurance: ['Health', 'Life', 'Vehicle', 'Other'],
    ExpenseCategory.debt: ['Loan Payment', 'Credit Card', 'Other'],
    ExpenseCategory.other: ['Other'],
  };

  @override
  void initState() {
    super.initState();
    _splitsLoadFuture = _loadExistingSplits();
    if (_isEditMode) {
      final expense = widget.expenseToEdit!;
      _amountController.text = expense.amount.toStringAsFixed(0);
      _descriptionController.text = expense.description;
      _vendorController.text = expense.vendor ?? '';
      _locationController.text = expense.location ?? '';
      _notesController.text = expense.notes ?? '';
      _selectedDate = expense.dateSpent;
      _selectedCategoryName = expense.category.isEmpty
          ? ExpenseCategory.other.name
          : expense.category;
      // TagConverter maps the CSV column to a List<String> in the data class.
      _selectedTags = expense.tags.toSet();
      _selectedCategory = ExpenseCategory.values.firstWhere(
        (c) => c.name == expense.category,
        orElse: () => ExpenseCategory.other,
      );
      _selectedMethod = PaymentMethod.values.firstWhere(
        (m) => m.name == expense.method,
        orElse: () => PaymentMethod.other,
      );
      _selectedAccountId = expense.accountId;
      _selectedCurrency = expense.currencyCode ?? baseCurrencyCode;
      _selectedSubcategory = expense.subcategory;
      _isPlanned = expense.isPlanned;
      _isRecurring = expense.isRecurring;
      _recurringDay = expense.recurringDay;
      _receiptPaths = List.from(expense.receiptPaths);
    }
  }

  /// Editing an already-split expense restores its split rows; saving with the
  /// switch off deletes them and falls back to the single-category behaviour.
  Future<void> _loadExistingSplits() async {
    if (!_isEditMode || !DriftService.isInitialized) return;
    final db = DriftService.instance;
    final rows = await (db.select(db.transactionSplits)
          ..where((t) =>
              t.parentKind.equals(SplitAllocationService.expenseParentKind) &
              t.parentId.equals(widget.expenseToEdit!.id)))
        .get();
    // A fast user toggle wins over the async load of pre-existing splits.
    if (!mounted || rows.isEmpty || _splitToggledByUser) return;
    setState(() {
      _isSplit = true;
      for (final row in rows) {
        final draft = _SplitDraft(
          category: ExpenseCategory.values.firstWhere(
            (c) => c.name == row.category,
            orElse: () => ExpenseCategory.other,
          ),
          subcategory: row.subcategory,
        );
        draft.amountController.text = _formatSplitAmountForEdit(row.amount);
        _splitDrafts.add(draft);
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _vendorController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    for (final draft in _splitDrafts) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    final amountText = _amountController.text.replaceAll(',', '');
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid amount'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // A fast save must not race the async split load and silently drop rows
    // that were still being read from the database. Await unconditionally:
    // `_isSplit` itself is set by that load, so checking it here can skip the
    // wait for an existing split expense and delete all of its split rows.
    await _splitsLoadFuture;

    // Validate the split editor before any write so a bad split never leaves
    // a half-saved expense. Off => null, which means "no split rows at all".
    final validatedSplits = _isSplit ? _validatedSplits(total: amount) : null;
    if (_isSplit && validatedSplits == null) return;

    final now = DateTime.now();

    try {
      final db = DriftService.instance;
      // Capture the UGX-equivalent at write time. Aggregates read this value
      // instead of converting on read, so a later rate edit never rewrites
      // historical totals. UGX is the identity rate.
      final baseAmount =
          await ExchangeRateService.instance.toBase(amount, _selectedCurrency);

      if (_isEditMode) {
        // Parent update and split replacement commit together: a failure can
        // never leave a saved expense with zero or partial splits.
        await db.transaction(() async {
          await db.update(db.expenses).replace(
                ExpenseData(
                  id: widget.expenseToEdit!.id,
                  entityId: widget.expenseToEdit!.entityId,
                  dateSpent: _selectedDate,
                  amount: amount,
                  baseAmount: baseAmount,
                  description: _descriptionController.text,
                  category: _selectedCategoryName,
                  subcategory: _selectedSubcategory,
                  method: _selectedMethod.name,
                  vendor: _vendorController.text.isEmpty
                      ? null
                      : _vendorController.text,
                  location: _locationController.text.isEmpty
                      ? null
                      : _locationController.text,
                  notes: _notesController.text.isEmpty
                      ? null
                      : _notesController.text,
                  tags: _selectedTags.toList(),
                  accountId: _selectedAccountId,
                  currencyCode: _selectedCurrency,
                  isPlanned: _isPlanned,
                  budgetId: widget.expenseToEdit!.budgetId,
                  isRecurring: _isRecurring,
                  recurringDay: _isRecurring && _recurringDay != null
                      ? _recurringDay
                      : null,
                  recurringFrequency: _isRecurring ? 'monthly' : null,
                  receiptPaths: _receiptPaths,
                  createdAt: widget.expenseToEdit!.createdAt,
                  updatedAt: now,
                ),
              );

          await _replaceSplits(db, widget.expenseToEdit!.id, validatedSplits);
          await CategoryTagService.replaceTransactionTags(
            parentKind: CategoryTagService.expenseKind,
            parentId: widget.expenseToEdit!.id,
            tagNames: _selectedTags,
          );
        });

        // Best-effort external push stays outside the DB transaction.
        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleExpense(widget.expenseToEdit!.id);
        }
      } else {
        final expense = ExpensesCompanion.insert(
          entityId: ref.read(entityContextProvider) != null
              ? drift.Value(ref.read(entityContextProvider)!)
              : const drift.Value.absent(),
          dateSpent: _selectedDate,
          amount: amount,
          baseAmount: drift.Value(baseAmount),
          description: _descriptionController.text,
          category: _selectedCategoryName,
          subcategory: _selectedSubcategory != null
              ? drift.Value(_selectedSubcategory)
              : const drift.Value.absent(),
          method: _selectedMethod.name,
          vendor: _vendorController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_vendorController.text),
          location: _locationController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_locationController.text),
          notes: _notesController.text.isEmpty
              ? const drift.Value.absent()
              : drift.Value(_notesController.text),
          tags: _selectedTags.toList(),
          accountId: _selectedAccountId != null
              ? drift.Value(_selectedAccountId)
              : const drift.Value.absent(),
          currencyCode: drift.Value(_selectedCurrency),
          isPlanned: _isPlanned,
          isRecurring: _isRecurring,
          recurringDay: _isRecurring && _recurringDay != null
              ? drift.Value(_recurringDay)
              : const drift.Value.absent(),
          recurringFrequency: _isRecurring
              ? const drift.Value('monthly')
              : const drift.Value.absent(),
          receiptPaths: _receiptPaths,
          createdAt: now,
          updatedAt: now,
        );

        // Insert the parent and its splits atomically, then use the returned
        // id for the out-of-transaction side effects.
        final newId = await db.transaction(() async {
          final insertedId = await db.into(db.expenses).insert(expense);
          await _replaceSplits(db, insertedId, validatedSplits);
          await CategoryTagService.replaceTransactionTags(
            parentKind: CategoryTagService.expenseKind,
            parentId: insertedId,
            tagNames: _selectedTags,
          );
          return insertedId;
        });

        await BudgetTrackerService.trackExpense(
            db, _selectedCategory.name, amount);

        // Best-effort external push stays outside the DB transaction.
        final odoo = OdooService.instance;
        if (odoo.isAuthenticated) {
          await odoo.pushSingleExpense(newId);
        }
      }

      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode
                ? 'Expense updated successfully'
                : 'Expense added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Returns null (after showing an inline error) when the split editor is
  /// invalid. A successful validation clears any previous inline error.
  List<_ValidatedSplit>? _validatedSplits({required double total}) {
    if (_splitDrafts.length < 2) {
      _showSplitError('Add at least 2 split categories');
      return null;
    }
    final rows = <_ValidatedSplit>[];
    for (var i = 0; i < _splitDrafts.length; i++) {
      final draft = _splitDrafts[i];
      final raw = draft.amountController.text.replaceAll(',', '');
      final amount = double.tryParse(raw);
      if (amount == null || amount <= 0) {
        _showSplitError('Split ${i + 1} must have an amount above 0');
        return null;
      }
      rows.add(_ValidatedSplit(
        amount: amount,
        category: draft.category,
        subcategory: draft.subcategory,
      ));
    }
    final sum = rows.fold<double>(0, (value, row) => value + row.amount);
    if ((sum - total).abs() > 0.01) {
      _showSplitError(
        'Split amounts (${_formatWithSeparators(sum)}) must add up to the '
        'expense total (${_formatWithSeparators(total)})',
      );
      return null;
    }
    setState(() => _splitValidationError = null);
    return rows;
  }

  void _showSplitError(String message) {
    if (!mounted) return;
    setState(() => _splitValidationError = message);
  }

  /// Deletes every existing split of [parentId] and inserts [rows] fresh, so
  /// editing replaces rather than duplicates and turning the switch off
  /// restores the original unsplit behaviour.
  Future<void> _replaceSplits(
    AppDatabase db,
    int parentId,
    List<_ValidatedSplit>? rows,
  ) async {
    final existing = await (db.select(db.transactionSplits)
          ..where((t) =>
              t.parentKind.equals(SplitAllocationService.expenseParentKind) &
              t.parentId.equals(parentId)))
        .get();
    final newRows = <AllocatableSplit>[
      for (final row in rows ?? const <_ValidatedSplit>[])
        AllocatableSplit(
          parentKind: SplitAllocationService.expenseParentKind,
          parentId: parentId,
          amount: row.amount,
          baseAmount: await ExchangeRateService.instance.toBase(
            row.amount,
            _selectedCurrency,
          ),
          category: row.category.name,
          subcategory: row.subcategory,
        ),
    ];
    final plan = SplitAllocationService.replacementPlan(
      existing.map(SplitAllocationService.fromSplitData),
      newRows,
      parentKind: SplitAllocationService.expenseParentKind,
      parentId: parentId,
    );
    if (plan.deleteIds.isNotEmpty) {
      await (db.delete(db.transactionSplits)
            ..where((t) => t.id.isIn(plan.deleteIds)))
          .go();
    }
    for (final row in plan.toInsert) {
      await db.into(db.transactionSplits).insert(
            TransactionSplitsCompanion.insert(
              parentKind: drift.Value(row.parentKind),
              parentId: row.parentId,
              amount: row.amount,
              baseAmount: drift.Value(row.baseAmount),
              category: row.category,
              subcategory: row.subcategory != null
                  ? drift.Value(row.subcategory)
                  : const drift.Value.absent(),
              createdAt: DateTime.now(),
            ),
          );
    }
  }

  double get _splitTotal => _splitDrafts.fold<double>(
        0,
        (sum, draft) =>
            sum +
            (double.tryParse(draft.amountController.text.replaceAll(',', '')) ??
                0),
      );

  void _setSplit(bool enabled) {
    setState(() {
      _isSplit = enabled;
      _splitToggledByUser = true;
      _splitValidationError = null;
      if (enabled && _splitDrafts.isEmpty) {
        _splitDrafts.add(_SplitDraft(category: _selectedCategory));
        _splitDrafts.add(_SplitDraft(category: ExpenseCategory.other));
      }
    });
  }

  void _addSplitRow() {
    setState(
        () => _splitDrafts.add(_SplitDraft(category: ExpenseCategory.other)));
  }

  void _removeSplitRow(int index) {
    setState(() {
      final draft = _splitDrafts.removeAt(index);
      draft.dispose();
    });
  }

  Widget _buildSplitRow(int index) {
    final draft = _splitDrafts[index];
    final subcategories = _subcategories[draft.category] ?? const <String>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<ExpenseCategory>(
                  value: draft.category,
                  isExpanded: true,
                  isDense: true,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: ExpenseCategory.values.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(
                        _formatEnum(category.name),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        draft.category = value;
                        draft.subcategory = null;
                      });
                    }
                  },
                ),
                if (subcategories.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    value: draft.subcategory,
                    isExpanded: true,
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: 'Subcategory',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None'),
                      ),
                      ...subcategories.map((subcategory) {
                        return DropdownMenuItem<String?>(
                          value: subcategory,
                          child: Text(
                            subcategory,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (value) =>
                        setState(() => draft.subcategory = value),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: draft.amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                const ThousandsSeparatorInputFormatter(),
              ],
              decoration: InputDecoration(
                labelText: 'Amount',
                hintText: '0',
                isDense: true,
                border: const OutlineInputBorder(),
                prefixText: '$_selectedCurrency ',
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            tooltip: 'Remove split',
            onPressed:
                _splitDrafts.length > 1 ? () => _removeSplitRow(index) : null,
          ),
        ],
      ),
    );
  }

  String _formatWithSeparators(double value) {
    return value.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]},',
        );
  }

  /// Non-lossy editor text for a persisted split amount: keeps cents instead
  /// of rounding to whole units, dropping only a trailing ".00".
  String _formatSplitAmountForEdit(double value) {
    final fixed = value.toStringAsFixed(2);
    final exact =
        fixed.endsWith('.00') ? fixed.substring(0, fixed.length - 3) : fixed;
    return exact.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
  }

  Future<void> _deleteExpense() async {
    if (!_isEditMode) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text(
            'Are you sure you want to delete "${widget.expenseToEdit!.description}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final db = DriftService.instance;
      // Splits are children of the expense — remove them with their parent,
      // atomically, so a failed delete cannot orphan split rows.
      await db.transaction(() async {
        await (db.delete(db.transactionSplits)
              ..where((tbl) =>
                  tbl.parentKind
                      .equals(SplitAllocationService.expenseParentKind) &
                  tbl.parentId.equals(widget.expenseToEdit!.id)))
            .go();
        await (db.delete(db.expenses)
              ..where((tbl) => tbl.id.equals(widget.expenseToEdit!.id)))
            .go();
      });

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense deleted successfully')),
        );
      }
    }
  }

  Future<void> _pickReceiptImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      setState(() {
        _receiptPaths.add(image.path);
      });
    }
  }

  void _removeReceipt(int index) {
    setState(() {
      _receiptPaths.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    final accounts =
        ref.watch(selectableAccountsProvider).value ?? const <AccountData>[];
    final categoryRows =
        ref.watch(categoriesProvider).value ?? const <CategoryData>[];
    // DB sub-categories win when present; the original map remains the
    // fallback for enum categories and legacy records.
    final dbSubcategories = _selectedCategoryId == null
        ? const <String>[]
        : CategoryTagService.subcategoryNames(
            categoryRows,
            CategoryTagService.expenseKind,
            _selectedCategoryId!,
          );
    final subcategories = dbSubcategories.isNotEmpty
        ? dbSubcategories
        : (_subcategories[_selectedCategory] ?? const <String>[]);
    final subItems = [
      ...subcategories.map(
        (name) => DropdownMenuItem<String>(value: name, child: Text(name)),
      ),
      if (_selectedSubcategory != null &&
          !subcategories.contains(_selectedSubcategory))
        DropdownMenuItem<String>(
          value: _selectedSubcategory,
          child: Text(_selectedSubcategory!),
        ),
    ];

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg),
          ),
          boxShadow: AppTheme.shadowSubtle,
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            )
                .animate()
                .fadeIn(
                    duration: Duration(milliseconds: reduceMotion ? 0 : 200))
                .slideY(
                    begin: -0.3,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 300)),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.screenPadding),
              child: Row(
                children: [
                  Container(
                    width: AppTheme.touchTargetMin,
                    height: AppTheme.touchTargetMin,
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      _isEditMode ? Icons.edit : Icons.remove_circle,
                      color: Colors.red,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _isEditMode ? 'Edit Expense' : 'Add Expense',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            )
                .animate(delay: Duration(milliseconds: reduceMotion ? 0 : 50))
                .fadeIn(
                    duration: Duration(milliseconds: reduceMotion ? 0 : 250))
                .slideY(
                    begin: -0.2,
                    end: 0,
                    duration: Duration(milliseconds: reduceMotion ? 0 : 300)),

            const Divider()
                .animate(delay: Duration(milliseconds: reduceMotion ? 0 : 100))
                .fadeIn(
                    duration: Duration(milliseconds: reduceMotion ? 0 : 200)),

            // Form
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  children: [
                    // Amount
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        hintText: '0',
                        border: const OutlineInputBorder(),
                        prefixText: '$_selectedCurrency ',
                        prefixIcon: const Icon(Icons.money),
                        helperText: 'Amount entered in $_selectedCurrency',
                        helperStyle: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter an amount';
                        }
                        return null;
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 150))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Currency of the entered amount (reports convert to UGX)
                    DropdownButtonFormField<String>(
                      value: _selectedCurrency,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Currency',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.currency_exchange),
                      ),
                      items: _currencyCodes.map((code) {
                        final info =
                            CurrencyFormatter.supportedCurrencies[code];
                        return DropdownMenuItem<String>(
                          value: code,
                          child: Text(
                            info == null ? code : '$code — ${info.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedCurrency = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'e.g., Grocery Shopping',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a description';
                        }
                        return null;
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 200))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Date Picker
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date Spent',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(_formatDate(_selectedDate)),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 250))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Live category list (enum fallback when empty/inactive).
                    CategoryPicker(
                      kind: CategoryTagService.expenseKind,
                      value: _selectedCategoryName,
                      onChanged: (choice) => setState(() {
                        _selectedCategoryName = choice.name;
                        _selectedCategoryId = choice.id;
                        // Enum fallback keeps split rows and budget tracking
                        // working exactly as before.
                        _selectedCategory = ExpenseCategory.values.firstWhere(
                          (category) => category.name == choice.name,
                          orElse: () => ExpenseCategory.other,
                        );
                        _selectedSubcategory = null;
                      }),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Subcategory Dropdown (DB children, else legacy map)
                    if (subItems.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: _selectedSubcategory,
                        decoration: const InputDecoration(
                          labelText: 'Subcategory',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.subdirectory_arrow_right),
                        ),
                        items: subItems,
                        onChanged: (value) {
                          setState(() => _selectedSubcategory = value);
                        },
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 350))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                    if (subItems.isNotEmpty) const SizedBox(height: 16),

                    // Payment Method Dropdown
                    DropdownButtonFormField<PaymentMethod>(
                      value: _selectedMethod,
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.payment),
                      ),
                      items: PaymentMethod.values.map((method) {
                        return DropdownMenuItem(
                          value: method,
                          child: Text(_formatEnum(method.name)),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedMethod = value);
                        }
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 400))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Vendor
                    TextFormField(
                      controller: _vendorController,
                      decoration: const InputDecoration(
                        labelText: 'Vendor (Optional)',
                        hintText: 'e.g., Shoprite',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.store),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 450))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Location
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location (Optional)',
                        hintText: 'e.g., Acacia Mall',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 500))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Planned Toggle
                    SwitchListTile(
                      title: const Text('Planned Expense'),
                      subtitle:
                          const Text('Enable if this was a budgeted expense'),
                      value: _isPlanned,
                      onChanged: (value) {
                        setState(() => _isPlanned = value);
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 550))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 8),

                    // Recurring Toggle
                    SwitchListTile(
                      title: const Text('Recurring Expense'),
                      subtitle:
                          const Text('Enable if this is a recurring payment'),
                      value: _isRecurring,
                      onChanged: (value) {
                        setState(() => _isRecurring = value);
                      },
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 600))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    if (_isRecurring) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        value: _recurringDay,
                        decoration: const InputDecoration(
                          labelText: 'Recurring Day',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.event_repeat),
                        ),
                        items:
                            List.generate(28, (index) => index + 1).map((day) {
                          return DropdownMenuItem(
                            value: day,
                            child: Text('Day $day'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _recurringDay = value);
                        },
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: reduceMotion ? 0 : 650))
                          .fadeIn(
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300))
                          .slideY(
                              begin: 0.1,
                              end: 0,
                              duration: Duration(
                                  milliseconds: reduceMotion ? 0 : 300)),
                    ],
                    const SizedBox(height: 16),

                    // Split this payment across several categories.
                    SwitchListTile(
                      title: const Text('Split this expense'),
                      subtitle: const Text(
                        'Allocate one payment across multiple categories',
                      ),
                      value: _isSplit,
                      onChanged: _setSplit,
                    ),
                    if (_isSplit) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Split rows',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(
                              _splitDrafts.length,
                              (index) => _buildSplitRow(index),
                            ),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: _addSplitRow,
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Add category'),
                                ),
                                const Spacer(),
                                Text(
                                  'Total: ${_formatWithSeparators(_splitTotal)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Linked account / wallet (optional)
                    DropdownButtonFormField<int?>(
                      value: _selectedAccountId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Account (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_balance_wallet),
                      ),
                      items: _accountItems(accounts),
                      onChanged: (value) =>
                          setState(() => _selectedAccountId = value),
                    ),
                    const SizedBox(height: 16),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.note),
                      ),
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 700))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    const SizedBox(height: 16),

                    // Cross-cutting tags (v10) — also written as link rows.
                    TagMultiSelect(
                      selected: _selectedTags,
                      onChanged: (tags) => setState(() => _selectedTags = tags),
                    ),
                    const SizedBox(height: 16),

                    // Receipt Attachments
                    Row(
                      children: [
                        const Icon(Icons.receipt, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Receipts (${_receiptPaths.length})',
                          style: theme.textTheme.titleSmall,
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _pickReceiptImage,
                          icon: const Icon(Icons.add_a_photo, size: 18),
                          label: const Text('Add'),
                        ),
                      ],
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 750))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.1,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                    if (_receiptPaths.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _receiptPaths.length,
                          itemBuilder: (context, index) {
                            return Stack(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      File(_receiptPaths[index]),
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 12,
                                  child: GestureDetector(
                                    onTap: () => _removeReceipt(index),
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Save Button
            Padding(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Inline and always visible: a snackbar is hidden behind
                  // this modal bottom sheet.
                  if (_isSplit && _splitValidationError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.red, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _splitValidationError!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  GradientButton(
                    text: _isEditMode ? 'Update Expense' : 'Save Expense',
                    onPressed: _saveExpense,
                    icon: _isEditMode ? Icons.update : Icons.check,
                    gradientColors: [
                      theme.colorScheme.error,
                      theme.colorScheme.error.withOpacity(0.8),
                    ],
                  )
                      .animate(
                          delay: Duration(milliseconds: reduceMotion ? 0 : 800))
                      .fadeIn(
                          duration:
                              Duration(milliseconds: reduceMotion ? 0 : 300))
                      .slideY(
                          begin: 0.2,
                          end: 0,
                          duration:
                              Duration(milliseconds: reduceMotion ? 0 : 300)),
                  if (_isEditMode) ...[
                    const SizedBox(height: 12),
                    GradientButton(
                      text: 'Delete Expense',
                      onPressed: _deleteExpense,
                      icon: Icons.delete,
                      gradientColors: [Colors.red, Colors.red.withOpacity(0.8)],
                    )
                        .animate(
                            delay:
                                Duration(milliseconds: reduceMotion ? 0 : 850))
                        .fadeIn(
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300))
                        .slideY(
                            begin: 0.2,
                            end: 0,
                            duration:
                                Duration(milliseconds: reduceMotion ? 0 : 300)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Keep an edited record's currency selectable even if it is no longer in
  /// the standard list, so the dropdown never fails its value assertion.
  List<String> get _currencyCodes {
    final codes = CurrencyFormatter.selectableCurrencyCodes;
    return codes.contains(_selectedCurrency)
        ? codes
        : [...codes, _selectedCurrency];
  }

  /// Keeps the currently linked account selectable even if it was removed
  /// from the accounts list, avoiding a DropdownButton value assertion.
  List<DropdownMenuItem<int?>> _accountItems(List<AccountData> accounts) {
    final items = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('No account')),
      ...accounts.map(
        (account) => DropdownMenuItem<int?>(
          value: account.id,
          child: Text(
            '${account.name} (${account.currencyCode})',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
    if (_selectedAccountId != null &&
        !accounts.any((account) => account.id == _selectedAccountId)) {
      items.add(DropdownMenuItem<int?>(
        value: _selectedAccountId,
        child: Text('Account #$_selectedAccountId'),
      ));
    }
    return items;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatEnum(String enumName) {
    final buffer = StringBuffer();
    for (int i = 0; i < enumName.length; i++) {
      final char = enumName[i];
      if (char.toUpperCase() == char && i > 0) {
        buffer.write(' ${char.toLowerCase()}');
      } else {
        buffer.write(char);
      }
    }
    final result = buffer.toString();
    return result
        .split(' ')
        .map((word) =>
            word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}
