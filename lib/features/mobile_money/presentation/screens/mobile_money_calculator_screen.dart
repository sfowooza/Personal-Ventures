import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/utils/currency_formatter.dart';

/// A screen that calculates and compares MTN Mobile Money vs Airtel Money
/// transaction charges for sending money and withdrawing cash in Uganda.
///
/// Charge tables reflect 2024/2025 provider tariffs (UGX).
class MobileMoneyCalculatorScreen extends StatefulWidget {
  const MobileMoneyCalculatorScreen({super.key});

  @override
  State<MobileMoneyCalculatorScreen> createState() =>
      _MobileMoneyCalculatorScreenState();
}

enum _TransactionType { send, withdraw }

class _MobileMoneyCalculatorScreenState
    extends State<MobileMoneyCalculatorScreen> {
  static const Color _mtnAccent = Color(0xFFFFCC00); // MTN yellow
  static const Color _airtelAccent = Color(0xFFE40000); // Airtel red
  static const Color _primaryColor = AppColors.primary;

  _TransactionType _transactionType = _TransactionType.send;
  final TextEditingController _amountController = TextEditingController();

  double? _mtnCharge;
  double? _airtelCharge;
  double? _amount;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  // --- Charge tables (UGX) ---------------------------------------------

  // MTN MoMo & Airtel Money sending charges are identical per the tariff
  // table provided, so a single table is used for "send".
  static const List<_ChargeBand> _sendBands = [
    _ChargeBand(min: 0, max: 5000, charge: 500),
    _ChargeBand(min: 5001, max: 10000, charge: 1000),
    _ChargeBand(min: 10001, max: 25000, charge: 1500),
    _ChargeBand(min: 25001, max: 50000, charge: 2500),
    _ChargeBand(min: 50001, max: 100000, charge: 3000),
    _ChargeBand(min: 100001, max: 250000, charge: 4000),
    _ChargeBand(min: 250001, max: 500000, charge: 6000),
    _ChargeBand(min: 500001, max: 1000000, charge: 12000),
    _ChargeBand(min: 1000001, max: 2000000, charge: 20000),
    _ChargeBand(min: 2000001, max: 4000000, charge: 25000),
  ];

  // MTN & Airtel withdrawal charges are identical per the tariff table.
  static const List<_ChargeBand> _withdrawBands = [
    _ChargeBand(min: 0, max: 5000, charge: 500),
    _ChargeBand(min: 5001, max: 10000, charge: 1000),
    _ChargeBand(min: 10001, max: 25000, charge: 1200),
    _ChargeBand(min: 25001, max: 50000, charge: 1700),
    _ChargeBand(min: 50001, max: 100000, charge: 2500),
    _ChargeBand(min: 100001, max: 250000, charge: 3500),
    _ChargeBand(min: 250001, max: 500000, charge: 5500),
    _ChargeBand(min: 500001, max: 1000000, charge: 8000),
    _ChargeBand(min: 1000001, max: 2000000, charge: 12000),
    _ChargeBand(min: 2000001, max: 4000000, charge: 15000),
  ];

  double? _chargeFor(List<_ChargeBand> bands, double amount) {
    if (amount <= 0) return null;
    for (final band in bands) {
      if (amount >= band.min && amount <= band.max) {
        return band.charge.toDouble();
      }
    }
    // Above the highest band — not supported by the tariff table.
    return null;
  }

  void _calculate() {
    final raw = _amountController.text.trim();
    // Strip thousands separators before parsing (per project convention).
    final cleaned = raw.replaceAll(RegExp(r'[^\d.]'), '');
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount greater than 0.'),
          backgroundColor: AppColors.primaryRed,
        ),
      );
      return;
    }

    final bands =
        _transactionType == _TransactionType.send ? _sendBands : _withdrawBands;

    final mtn = _chargeFor(bands, parsed);
    final airtel = _chargeFor(bands, parsed);

    if (mtn == null || airtel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Amount is above the supported tariff table (max UGX 4,000,000).'),
          backgroundColor: AppColors.primaryRed,
        ),
      );
      return;
    }

    setState(() {
      _amount = parsed;
      _mtnCharge = mtn;
      _airtelCharge = airtel;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mobile Money Calculator'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Transaction type toggle (segmented control)
            _buildSegmentedControl(theme)
                .animate(delay: (0 * 80).ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 20),

            // Amount input
            _buildAmountField(theme)
                .animate(delay: (1 * 80).ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 16),

            // Calculate button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _calculate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
                child: const Text(
                  'Calculate',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            )
                .animate(delay: (2 * 80).ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 24),

            // Results card
            if (_amount != null && _mtnCharge != null && _airtelCharge != null)
              _buildResultsCard(theme)
                  .animate(key: ValueKey(_amount))
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .scale(
                    begin: const Offset(0.92, 0.92),
                    end: const Offset(1.0, 1.0),
                    curve: AppTheme.easeOutCurve,
                  ),
            const SizedBox(height: 20),

            // Charge table reference (expandable)
            _buildChargeTableReference(theme)
                .animate(delay: (3 * 80).ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 16),

            // Disclaimer note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 18, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Charges may vary. Confirm with your provider.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            )
                .animate(delay: (4 * 80).ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // --- Widgets ---------------------------------------------------------

  Widget _buildSegmentedControl(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segmentButton(
              theme,
              label: 'Send Money',
              icon: Icons.send_outlined,
              selected: _transactionType == _TransactionType.send,
              onTap: () => setState(() => _transactionType = _TransactionType.send),
            ),
          ),
          Expanded(
            child: _segmentButton(
              theme,
              label: 'Withdraw Cash',
              icon: Icons.local_atm_outlined,
              selected: _transactionType == _TransactionType.withdraw,
              onTap: () => setState(
                  () => _transactionType = _TransactionType.withdraw),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentButton(
    ThemeData theme, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.white : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.white : theme.colorScheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountField(ThemeData theme) {
    return TextField(
      controller: _amountController,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        prefixText: 'UGX ',
        prefixStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        hintText: '0',
        hintStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w400,
          color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
        ),
        helperText: 'UGX = Ugandan Shillings',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: theme.colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
              color: theme.colorScheme.outline.withOpacity(0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _primaryColor, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      ),
    );
  }

  Widget _buildResultsCard(ThemeData theme) {
    final mtnTotal = _amount! + _mtnCharge!;
    final airtelTotal = _amount! + _airtelCharge!;

    final mtnRate = (_mtnCharge! / _amount!) * 100;
    final airtelRate = (_airtelCharge! / _amount!) * 100;

    final mtnCheaper = _mtnCharge! <= _airtelCharge!;
    final airtelCheaper = _airtelCharge! <= _mtnCharge!;
    final tie = (mtnCheaper && airtelCheaper);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Charges for ${CurrencyFormatter.format(_amount!)}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _providerColumn(
                    theme,
                    name: 'MTN MoMo',
                    accent: _mtnAccent,
                    charge: _mtnCharge!,
                    total: mtnTotal,
                    rate: mtnRate,
                    isCheaper: mtnCheaper && !tie,
                    isTie: tie,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _providerColumn(
                    theme,
                    name: 'Airtel Money',
                    accent: _airtelAccent,
                    charge: _airtelCharge!,
                    total: airtelTotal,
                    rate: airtelRate,
                    isCheaper: airtelCheaper && !tie,
                    isTie: tie,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _providerColumn(
    ThemeData theme, {
    required String name,
    required Color accent,
    required double charge,
    required double total,
    required double rate,
    required bool isCheaper,
    required bool isTie,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCheaper ? accent : accent.withOpacity(0.3),
          width: isCheaper ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (isCheaper || isTie) ...[
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isTie ? AppColors.secondaryGreen : accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                isTie ? 'Same Price' : 'Cheaper',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          _resultRow(theme, 'Charge', CurrencyFormatter.format(charge)),
          const SizedBox(height: 8),
          _resultRow(theme, 'Total', CurrencyFormatter.format(total),
              emphasize: true),
          const SizedBox(height: 8),
          _resultRow(
            theme,
            'Rate',
            CurrencyFormatter.formatPercentage(rate, decimalDigits: 2),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(ThemeData theme, String label, String value,
      {bool emphasize = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: emphasize
              ? theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                )
              : theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }

  Widget _buildChargeTableReference(ThemeData theme) {
    final bands =
        _transactionType == _TransactionType.send ? _sendBands : _withdrawBands;
    final title = _transactionType == _TransactionType.send
        ? 'Sending Charges Table'
        : 'Withdrawal Charges Table';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: const Text('Tap to view full tariff table'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _chargeTable(theme, bands),
          ),
        ],
      ),
    );
  }

  Widget _chargeTable(ThemeData theme, List<_ChargeBand> bands) {
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(1),
      },
      border: TableBorder(
        horizontalInside: BorderSide(
          color: theme.colorScheme.outlineVariant.withOpacity(0.5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      children: [
        TableRow(
          children: [
            _tableHeader(theme, 'Amount Range (UGX)'),
            _tableHeader(theme, 'Charge (UGX)', alignRight: true),
          ],
        ),
        ...bands.map((b) => TableRow(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  child: Text(
                    _formatRange(b),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  child: Text(
                    CurrencyFormatter.formatNoSymbol(b.charge.toDouble()),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            )),
      ],
    );
  }

  Widget _tableHeader(ThemeData theme, String label, {bool alignRight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Text(
        label,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  String _formatRange(_ChargeBand b) {
    final min = CurrencyFormatter.formatNoSymbol(b.min.toDouble());
    if (b.max >= 4000000 && b.min == 2000001) {
      return '$min - ${CurrencyFormatter.formatNoSymbol(b.max.toDouble())}';
    }
    return '$min - ${CurrencyFormatter.formatNoSymbol(b.max.toDouble())}';
  }
}

/// A single charge band in a provider's tariff table.
class _ChargeBand {
  final int min;
  final int max;
  final int charge;

  const _ChargeBand({
    required this.min,
    required this.max,
    required this.charge,
  });
}
