import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/text_styles.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/splits/split_allocation_service.dart';
import 'add_expense_sheet.dart';
import 'add_income_sheet.dart';

/// Full detail view for one stored income / expense row.
///
/// The sheet reads the live row itself by [id] so every entry point (dashboard
/// rows, swipe actions, the Transactions screen) shows the same data and the
/// same Edit / Delete behaviour. Values are only formatted for display — no
/// stored amount, currency code or other field is rewritten here.
class TransactionDetailsSheet extends ConsumerStatefulWidget {
  /// Primary key of the row inside [entityTable].
  final int id;

  /// `'incomes'` or `'expenses'`.
  final String entityTable;

  const TransactionDetailsSheet({
    super.key,
    required this.id,
    required this.entityTable,
  });

  @override
  ConsumerState<TransactionDetailsSheet> createState() =>
      _TransactionDetailsSheetState();
}

class _TransactionDetailsSheetState
    extends ConsumerState<TransactionDetailsSheet> {
  bool _isLoading = true;
  String? _error;
  IncomeData? _income;
  ExpenseData? _expense;
  List<TransactionSplitData> _splits = <TransactionSplitData>[];
  String? _entityName;
  String? _accountName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _income = null;
      _expense = null;
      _splits = <TransactionSplitData>[];
      _entityName = null;
      _accountName = null;
    });

    try {
      final db = DriftService.instance;
      final isIncome = widget.entityTable == 'incomes';

      if (isIncome) {
        final row = await (db.select(db.incomes)
              ..where((t) => t.id.equals(widget.id)))
            .getSingleOrNull();
        if (row == null) {
          throw StateError('This income no longer exists.');
        }
        _income = row;
        _entityName = await _resolveEntityName(db, row.entityId);
        _accountName = await _resolveAccountName(db, row.accountId);
      } else {
        final row = await (db.select(db.expenses)
              ..where((t) => t.id.equals(widget.id)))
            .getSingleOrNull();
        if (row == null) {
          throw StateError('This expense no longer exists.');
        }
        _expense = row;
        _entityName = await _resolveEntityName(db, row.entityId);
        _accountName = await _resolveAccountName(db, row.accountId);
        _splits = await (db.select(db.transactionSplits)
              ..where((t) =>
                  t.parentKind.equals(SplitAllocationService.expenseParentKind))
              ..where((t) => t.parentId.equals(widget.id)))
            .get();
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = '$e';
        });
      }
    }
  }

  Future<String> _resolveEntityName(AppDatabase db, int? entityId) async {
    if (entityId == null) return 'Personal';
    final business = await (db.select(db.businesses)
          ..where((t) => t.id.equals(entityId)))
        .getSingleOrNull();
    return business?.name ?? 'Business #$entityId';
  }

  Future<String?> _resolveAccountName(AppDatabase db, int? accountId) async {
    if (accountId == null) return null;
    final account = await (db.select(db.accounts)
          ..where((t) => t.id.equals(accountId)))
        .getSingleOrNull();
    return account?.name ?? 'Account #$accountId';
  }

  /// Close this sheet, then reuse the existing edit form for the loaded row.
  void _openEdit() {
    final income = _income;
    final expense = _expense;
    Navigator.of(context).pop();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => income != null
          ? AddIncomeSheet(incomeToEdit: income)
          : AddExpenseSheet(expenseToEdit: expense),
    );
  }

  /// Safe delete: child expense splits go first, then the parent row, then the
  /// dashboard is refreshed — the same convention as the other delete paths.
  Future<void> _confirmDelete() async {
    final description =
        _income?.description ?? _expense?.description ?? 'this transaction';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction'),
        content: Text(
          'Are you sure you want to delete "$description"? '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final db = DriftService.instance;
      if (widget.entityTable == 'incomes') {
        await (db.delete(db.incomes)..where((t) => t.id.equals(widget.id)))
            .go();
      } else {
        await (db.delete(db.transactionSplits)
              ..where((t) =>
                  t.parentKind.equals(SplitAllocationService.expenseParentKind))
              ..where((t) => t.parentId.equals(widget.id)))
            .go();
        await (db.delete(db.expenses)..where((t) => t.id.equals(widget.id)))
            .go();
      }

      await ref.read(stateRefreshServiceProvider).refreshDashboard(ref);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting transaction: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = widget.entityTable == 'incomes';
    final accent =
        isIncome ? theme.colorScheme.primary : theme.colorScheme.error;
    final description = _income?.description ?? _expense?.description;

    return Container(
      height: MediaQuery.of(context).size.height * 0.86,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusXl),
        ),
        boxShadow: AppTheme.shadowHigh,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceMd),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
            ),
            child: Row(
              children: [
                _iconTile(
                  theme,
                  accent,
                  isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                ),
                const SizedBox(width: AppTheme.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isIncome ? 'Income details' : 'Expense details',
                        style: AppTextStyles.overline(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description ?? (isIncome ? 'Income' : 'Expense'),
                        style: AppTextStyles.sectionTitle(context),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? _buildLoading(theme)
                : _error != null
                    ? _buildError(theme)
                    : _buildBody(theme, accent, isIncome),
          ),
          if (!_isLoading && _error == null) _buildActions(theme, accent),
        ],
      ),
    );
  }

  Widget _iconTile(ThemeData theme, Color accent, IconData icon) {
    return Container(
      width: AppTheme.touchTargetMin,
      height: AppTheme.touchTargetMin,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Icon(icon, color: accent, size: 22),
    );
  }

  Widget _buildLoading(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            strokeWidth: 3,
            valueColor:
                AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'Loading transaction…',
            style: AppTextStyles.body(context).copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: theme.colorScheme.error),
            const SizedBox(height: AppTheme.spaceMd),
            Text(
              'Couldn\'t load transaction',
              style: AppTextStyles.sectionTitle(context),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              _error ?? 'Unknown error',
              style: AppTextStyles.body(context).copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spaceLg),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme, Color accent, bool isIncome) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.screenPadding,
        AppTheme.spaceMd,
        AppTheme.screenPadding,
        AppTheme.spaceXxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _amountHero(theme, accent, isIncome),
          const SizedBox(height: AppTheme.spaceMd),
          if (isIncome) ...[
            _section(theme, Icons.event_available_outlined, 'Income details', [
              _detailRow(theme, Icons.description_outlined, 'Description',
                  _orDash(_income!.description)),
              _detailRow(theme, Icons.calendar_today_outlined, 'Date earned',
                  _formatDate(_income!.dateEarned)),
              _detailRow(theme, Icons.calendar_month_outlined, 'Expected date',
                  _dateOrDash(_income!.expectedDate)),
              _detailRow(theme, Icons.category_outlined, 'Income type',
                  _label(_income!.type)),
              _detailRow(theme, Icons.flag_outlined, 'Status',
                  _label(_income!.status)),
            ]),
            _section(theme, Icons.account_balance_wallet_outlined,
                'Payment & reference', [
              _detailRow(theme, Icons.payments_outlined, 'Payment medium',
                  _label(_income!.medium)),
              _detailRow(theme, Icons.account_circle_outlined, 'Account',
                  _orDash(_accountName)),
              _detailRow(theme, Icons.confirmation_number_outlined,
                  'Account reference', _orDash(_income!.accountReference)),
              _detailRow(
                  theme,
                  Icons.receipt_long_outlined,
                  'Transaction reference',
                  _orDash(_income!.transactionReference)),
              _detailRow(theme, Icons.waves_outlined, 'Income stream',
                  _orDash(_income!.incomeStreamName)),
              _detailRow(theme, Icons.business_outlined, 'Entity',
                  _orDash(_entityName)),
            ]),
          ] else ...[
            _section(theme, Icons.receipt_long_outlined, 'Expense details', [
              _detailRow(theme, Icons.description_outlined, 'Description',
                  _orDash(_expense!.description)),
              _detailRow(theme, Icons.calendar_today_outlined, 'Date spent',
                  _formatDate(_expense!.dateSpent)),
              _detailRow(theme, Icons.category_outlined, 'Category',
                  _label(_expense!.category)),
              _detailRow(theme, Icons.subdirectory_arrow_right, 'Subcategory',
                  _orDash(_expense!.subcategory)),
              _detailRow(theme, Icons.payments_outlined, 'Payment method',
                  _label(_expense!.method)),
            ]),
            _section(theme, Icons.storefront_outlined, 'Vendor & location', [
              _detailRow(theme, Icons.store_outlined, 'Vendor',
                  _orDash(_expense!.vendor)),
              _detailRow(theme, Icons.place_outlined, 'Location',
                  _orDash(_expense!.location)),
              _detailRow(theme, Icons.account_circle_outlined, 'Account',
                  _orDash(_accountName)),
              _detailRow(theme, Icons.business_outlined, 'Entity',
                  _orDash(_entityName)),
            ]),
          ],
          _section(theme, Icons.notes, 'Notes & records', [
            _detailRow(theme, Icons.description_outlined, 'Notes',
                _orDash(isIncome ? _income!.notes : _expense!.notes)),
            _detailRow(theme, Icons.label_outlined, 'Tags',
                _tags(isIncome ? _income!.tags : _expense!.tags)),
            _detailRow(theme, Icons.repeat, 'Recurring', _recurring(isIncome)),
            _detailRow(
              theme,
              Icons.attach_file,
              'Receipts',
              '${(isIncome ? _income!.receiptPaths : _expense!.receiptPaths).length}',
            ),
            if (!isIncome) ...[
              _detailRow(theme, Icons.event_note_outlined, 'Planned',
                  _expense!.isPlanned ? 'Yes' : 'No'),
              _detailRow(theme, Icons.savings_outlined, 'Budget',
                  _orDash(_expense!.budgetId)),
            ],
          ]),
          if (!isIncome && _splits.isNotEmpty)
            _section(
              theme,
              Icons.call_split,
              'Split breakdown (${_splits.length})',
              [for (final split in _splits) _splitRow(theme, split)],
            ),
          _section(theme, Icons.history, 'Record', [
            _detailRow(theme, Icons.numbers, 'Transaction ID', '#${widget.id}'),
            _detailRow(
                theme,
                Icons.schedule,
                'Created',
                _formatDate(
                    isIncome ? _income!.createdAt : _expense!.createdAt)),
            _detailRow(
                theme,
                Icons.update,
                'Updated',
                _formatDate(
                    isIncome ? _income!.updatedAt : _expense!.updatedAt)),
          ]),
        ],
      ),
    );
  }

  Widget _amountHero(ThemeData theme, Color accent, bool isIncome) {
    final amount = isIncome ? _income!.amount : _expense!.amount;
    final currency = isIncome
        ? (_income!.currencyCode ?? 'UGX')
        : (_expense!.currencyCode ?? 'UGX');
    // Legacy rows predate base_amount; their stored amount is already UGX.
    final base = isIncome
        ? (_income!.baseAmount ?? _income!.amount)
        : (_expense!.baseAmount ?? _expense!.amount);

    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconTile(theme, accent,
                  isIncome ? Icons.south_east : Icons.north_east),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Original amount',
                      style: AppTextStyles.overline(context),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.formatWithCode(amount,
                          currencyCode: currency),
                      style: AppTextStyles.amountLarge(context).copyWith(
                        color: accent,
                        fontSize: 28,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceMd,
              vertical: AppTheme.spaceSm,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Base amount (UGX)',
                  style: AppTextStyles.label(context).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  CurrencyFormatter.format(base, currencyCode: 'UGX'),
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    ThemeData theme,
    IconData icon,
    String title,
    List<Widget> rows,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: AppTheme.shadowSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color:
                      theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Icon(icon, size: 18, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Text(title, style: AppTextStyles.sectionTitle(context)),
            ],
          ),
          const SizedBox(height: AppTheme.spaceSm),
          ...rows,
        ],
      ),
    );
  }

  Widget _detailRow(
    ThemeData theme,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(AppTheme.radiusXs),
            ),
            child: Icon(icon, size: 16, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.label(context).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _splitRow(ThemeData theme, TransactionSplitData split) {
    final currency = _expense!.currencyCode ?? 'UGX';
    final category = _label(split.category);
    final subcategory = _orDash(split.subcategory);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(AppTheme.radiusXs),
            ),
            child: Icon(Icons.call_split,
                size: 16, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subcategory == '—' ? category : '$category · $subcategory',
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Base (UGX) ${CurrencyFormatter.format(split.baseAmount ?? split.amount, currencyCode: 'UGX')}',
                  style: AppTextStyles.caption(context),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.spaceSm),
          Text(
            CurrencyFormatter.formatWithCode(split.amount,
                currencyCode: currency),
            style: AppTextStyles.label(context)
                .copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(ThemeData theme, Color accent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.screenPadding,
        AppTheme.spaceMd,
        AppTheme.screenPadding,
        AppTheme.spaceLg,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _openEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: FilledButton.icon(
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
                minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── display-only helpers (never change the stored values) ──────────────

  String _formatDate(DateTime date) =>
      DateFormat('MMM d, yyyy  HH:mm').format(date);

  String _dateOrDash(DateTime? date) => date == null ? '—' : _formatDate(date);

  String _orDash(String? value) =>
      (value == null || value.isEmpty) ? '—' : value;

  String _tags(List<String> tags) => tags.isEmpty ? '—' : tags.join(', ');

  /// Turn a stored enum name (or a custom category name) into a readable label
  /// without touching the value in the database.
  String _label(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final char = raw[i];
      if (i == 0) {
        buffer.write(char.toUpperCase());
      } else if (char.toUpperCase() == char &&
          char != ' ' &&
          raw[i - 1] != ' ') {
        buffer.write(' ');
        buffer.write(char);
      } else {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  String _recurring(bool isIncome) {
    final isRecurring = isIncome ? _income!.isRecurring : _expense!.isRecurring;
    if (!isRecurring) return 'No';
    final frequency =
        isIncome ? _income!.recurringFrequency : _expense!.recurringFrequency;
    final day = isIncome ? _income!.recurringDay : _expense!.recurringDay;
    final parts = <String>['Yes'];
    if (frequency != null && frequency.isNotEmpty) {
      parts.add(_label(frequency));
    }
    if (day != null) parts.add('day $day');
    return parts.join(' · ');
  }
}
