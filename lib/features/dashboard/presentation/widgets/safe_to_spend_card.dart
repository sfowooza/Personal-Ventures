import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widget_and_text_animator/widget_and_text_animator.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../services/analytics/safe_to_spend_service.dart';

/// Card showing the "Safe to Spend" amount — available money after
/// accounting for upcoming bills, savings goals, and a buffer.
///
/// Inspired by PocketGuard's "In My Pocket" feature.
class SafeToSpendCard extends ConsumerStatefulWidget {
  const SafeToSpendCard({super.key});

  @override
  ConsumerState<SafeToSpendCard> createState() => _SafeToSpendCardState();
}

class _SafeToSpendCardState extends ConsumerState<SafeToSpendCard> {
  SafeToSpendResult? _result;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Note: ref.listen must be called in build(), not didChangeDependencies
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final entityId = ref.read(entityContextProvider);
      final buffer = await SafeToSpendService.getMinBalance();
      final result = await SafeToSpendService.calculate(
        entityId: entityId,
        minBalance: buffer,
      );
      if (mounted) {
        setState(() {
          _result = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Let the user keep a minimum balance buffer out of "safe to spend".
  Future<void> _editMinBalance() async {
    final initial = await SafeToSpendService.getMinBalance();
    // Never use context across an async gap — the card may have been disposed.
    if (!mounted) return;

    final value = await showDialog<double>(
      context: context,
      builder: (_) => _MinimumBalanceDialog(initial: initial),
    );
    if (value == null || !mounted) return;

    await SafeToSpendService.setMinBalance(value);
    if (!mounted) return;
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = useReducedMotion(context);
    final theme = Theme.of(context);
    // Listen for entity context changes to reload data
    ref.listen(entityContextProvider, (_, __) => _loadData());

    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.all(AppTheme.cardPadding),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.tertiary,
              theme.colorScheme.tertiary.withOpacity(0.7),
            ],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white.withOpacity(0.9),
                  size: 20,
                ),
                const SizedBox(width: 8),
                TextAnimator(
                  'Safe to Spend',
                  incomingEffect:
                      WidgetTransitionEffects.incomingSlideInFromLeft(
                    duration: const Duration(milliseconds: 500),
                  ),
                  characterDelay: const Duration(milliseconds: 20),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
          ],
        ),
      )
          .animate()
          .fadeIn(duration: Duration(milliseconds: reduceMotion ? 0 : 400));
    }

    if (_result == null) return const SizedBox.shrink();

    final r = _result!;
    final canSpend = r.canSpend;
    final amountColor = canSpend ? Colors.white : Colors.white.withOpacity(0.7);

    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: canSpend
              ? [
                  theme.colorScheme.tertiary,
                  theme.colorScheme.tertiary.withOpacity(0.7),
                ]
              : [
                  AppColors.primaryPurple,
                  AppColors.primaryPurple.withOpacity(0.7),
                ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: (canSpend
                    ? theme.colorScheme.tertiary
                    : AppColors.primaryPurple)
                .withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white.withOpacity(0.9),
                size: 20,
              ),
              const SizedBox(width: 8),
              TextAnimator(
                'Safe to Spend',
                incomingEffect: WidgetTransitionEffects.incomingSlideInFromLeft(
                  duration: const Duration(milliseconds: 500),
                ),
                characterDelay: const Duration(milliseconds: 20),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.tune, color: Colors.white, size: 20),
                tooltip: 'Set minimum balance buffer',
                onPressed: _editMinBalance,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXs),
                ),
                child: Text(
                  '${r.daysRemainingInMonth} days left',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Main amount
          Text(
            CurrencyFormatter.format(r.safeToSpend),
            style: theme.textTheme.headlineMedium?.copyWith(
              color: amountColor,
              fontWeight: FontWeight.bold,
            ),
          )
              .animate()
              .fadeIn(
                  duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                  curve: Curves.easeOutCubic)
              .scale(
                delay: Duration(milliseconds: reduceMotion ? 0 : 200),
                duration: Duration(milliseconds: reduceMotion ? 0 : 500),
                curve: Curves.easeOutCubic,
              ),

          const SizedBox(height: 4),

          // Daily amount
          Text(
            '${CurrencyFormatter.format(r.dailySafeToSpend)} / day',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withOpacity(0.8),
            ),
          ),

          const SizedBox(height: 16),

          // Breakdown
          _buildBreakdownRow(
            'Total Cash',
            CurrencyFormatter.format(r.totalCash),
            theme,
          ),
          if (r.upcomingBills > 0)
            _buildBreakdownRow(
              'Upcoming Bills (7d)',
              '- ${CurrencyFormatter.format(r.upcomingBills)}',
              theme,
            ),
          if (r.savingsGoals > 0)
            _buildBreakdownRow(
              'Savings Goals',
              '- ${CurrencyFormatter.format(r.savingsGoals)}',
              theme,
            ),
          if (r.minBalance > 0)
            _buildBreakdownRow(
              'Min Balance',
              '- ${CurrencyFormatter.format(r.minBalance)}',
              theme,
            ),
        ],
      ),
    )
        .animate()
        .fadeIn(
            duration: Duration(milliseconds: reduceMotion ? 0 : 600),
            curve: Curves.easeOutCubic)
        .slideY(
            begin: 0.2,
            end: 0,
            duration: Duration(milliseconds: reduceMotion ? 0 : 600),
            curve: Curves.easeOutCubic)
        .scale(
            begin: const Offset(0.97, 0.97),
            end: const Offset(1.0, 1.0),
            duration: Duration(milliseconds: reduceMotion ? 0 : 600),
            curve: Curves.easeOutCubic);
  }

  Widget _buildBreakdownRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Owns its controller for the lifetime of the dialog, so it is never disposed
/// while the route is still animating out (which caused a red screen).
class _MinimumBalanceDialog extends StatefulWidget {
  final double initial;

  const _MinimumBalanceDialog({required this.initial});

  @override
  State<_MinimumBalanceDialog> createState() => _MinimumBalanceDialogState();
}

class _MinimumBalanceDialogState extends State<_MinimumBalanceDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initial.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Minimum balance buffer'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Amount to keep aside (UGX)',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, double.tryParse(_controller.text) ?? 0),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
