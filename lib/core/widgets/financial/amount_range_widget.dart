import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';

/// Amount Range Widget with dual slider and preset ranges
///
/// Features:
/// - Dual range slider for min/max selection
/// - Manual input fields for precise values
/// - Visual feedback and range display
/// - Preset amount ranges
/// - Validation and error handling
/// - Currency formatting support
class AmountRangeWidget extends StatefulWidget {
  final double? minAmount;
  final double? maxAmount;
  final double absoluteMin;
  final double absoluteMax;
  final Function(double, double)? onRangeChanged;
  final List<AmountRangePreset>? presets;
  final bool showPresets;
  final bool showInputs;
  final bool showSlider;
  final EdgeInsetsGeometry? padding;
  final String? currencyCode;
  final int? step;
  final int? divisions;

  const AmountRangeWidget({
    super.key,
    this.minAmount,
    this.maxAmount,
    this.absoluteMin = 0,
    this.absoluteMax = 1000000,
    this.onRangeChanged,
    this.presets,
    this.showPresets = true,
    this.showInputs = true,
    this.showSlider = true,
    this.padding,
    this.currencyCode,
    this.step = 1000,
    this.divisions,
  });

  @override
  State<AmountRangeWidget> createState() => _AmountRangeWidgetState();
}

class _AmountRangeWidgetState extends State<AmountRangeWidget> {
  late double _minAmount;
  late double _maxAmount;
  late RangeValues _rangeValues;
  final TextEditingController _minController = TextEditingController();
  final TextEditingController _maxController = TextEditingController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _minAmount = widget.minAmount ?? widget.absoluteMin;
    _maxAmount = widget.maxAmount ?? widget.absoluteMax;
    _rangeValues = RangeValues(_minAmount, _maxAmount);
    _updateControllers();
  }

  @override
  void didUpdateWidget(AmountRangeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.minAmount != widget.minAmount ||
        oldWidget.maxAmount != widget.maxAmount) {
      _minAmount = widget.minAmount ?? widget.absoluteMin;
      _maxAmount = widget.maxAmount ?? widget.absoluteMax;
      _rangeValues = RangeValues(_minAmount, _maxAmount);
      _updateControllers();
    }
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _updateControllers() {
    _minController.text = _formatAmount(_minAmount);
    _maxController.text = _formatAmount(_maxAmount);
  }

  String _formatAmount(double amount) {
    return CurrencyFormatter.formatNoSymbol(amount, currencyCode: widget.currencyCode);
  }

  double _parseAmount(String text) {
    final cleanText = text.replaceAll(RegExp(r'[^\d.-]'), '');
    return double.tryParse(cleanText) ?? 0;
  }

  void _onRangeChanged(RangeValues values) {
    setState(() {
      _rangeValues = values;
      _minAmount = values.start;
      _maxAmount = values.end;
      _errorText = null;
    });

    _updateControllers();
    widget.onRangeChanged?.call(_minAmount, _maxAmount);
  }

  void _onMinAmountChanged(String text) {
    final value = _parseAmount(text);

    setState(() {
      _minAmount = value;
      if (_minAmount > _maxAmount) {
        _errorText = 'Minimum cannot exceed maximum';
      } else if (_minAmount < widget.absoluteMin) {
        _errorText = 'Below minimum limit';
      } else {
        _errorText = null;
      }
    });

    if (_errorText == null) {
      _rangeValues = RangeValues(_minAmount, _maxAmount);
      widget.onRangeChanged?.call(_minAmount, _maxAmount);
    }
  }

  void _onMaxAmountChanged(String text) {
    final value = _parseAmount(text);

    setState(() {
      _maxAmount = value;
      if (_maxAmount < _minAmount) {
        _errorText = 'Maximum cannot be less than minimum';
      } else if (_maxAmount > widget.absoluteMax) {
        _errorText = 'Above maximum limit';
      } else {
        _errorText = null;
      }
    });

    if (_errorText == null) {
      _rangeValues = RangeValues(_minAmount, _maxAmount);
      widget.onRangeChanged?.call(_minAmount, _maxAmount);
    }
  }

  void _selectPreset(AmountRangePreset preset) {
    double min, max;

    switch (preset) {
      case AmountRangePreset.under10k:
        min = widget.absoluteMin;
        max = 10000;
        break;
      case AmountRangePreset.tenKTo50k:
        min = 10000;
        max = 50000;
        break;
      case AmountRangePreset.fiftyKTo100k:
        min = 50000;
        max = 100000;
        break;
      case AmountRangePreset.oneHundredKTo500k:
        min = 100000;
        max = 500000;
        break;
      case AmountRangePreset.fiveHundredKTo1m:
        min = 500000;
        max = 1000000;
        break;
      case AmountRangePreset.above1m:
        min = 1000000;
        max = widget.absoluteMax;
        break;
    }

    setState(() {
      _minAmount = min;
      _maxAmount = max;
      _rangeValues = RangeValues(min, max);
      _errorText = null;
    });

    _updateControllers();
    widget.onRangeChanged?.call(min, max);
  }

  void _clearRange() {
    setState(() {
      _minAmount = widget.absoluteMin;
      _maxAmount = widget.absoluteMax;
      _rangeValues = RangeValues(widget.absoluteMin, widget.absoluteMax);
      _errorText = null;
    });

    _updateControllers();
    widget.onRangeChanged?.call(widget.absoluteMin, widget.absoluteMax);
  }

  @override
  Widget build(BuildContext context) {
    final effectivePresets = widget.presets ?? AmountRangePreset.values;
    final currencyInfo = widget.currencyCode != null
        ? CurrencyFormatter.supportedCurrencies[widget.currencyCode!]
        : CurrencyFormatter.getCurrencyInfo();

    return Container(
      padding: widget.padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.shadowLow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Amount Range',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: _clearRange,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Reset'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Range display
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1B17FF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1B17FF).withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.tune, color: Color(0xFF1B17FF)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${currencyInfo?.symbol ?? ''}${_formatAmount(_minAmount)} - ${currencyInfo?.symbol ?? ''}${_formatAmount(_maxAmount)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1B17FF),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.red,
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Manual input fields
          if (widget.showInputs) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Minimum',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _minController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          prefixText: '${currencyInfo?.symbol ?? ''} ',
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        onChanged: _onMinAmountChanged,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Maximum',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _maxController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          prefixText: '${currencyInfo?.symbol ?? ''} ',
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        onChanged: _onMaxAmountChanged,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],

          // Dual range slider
          if (widget.showSlider) ...[
            RangeSlider(
              values: _rangeValues,
              min: widget.absoluteMin,
              max: widget.absoluteMax,
              divisions: widget.divisions,
              labels: RangeLabels(
                _formatAmount(_rangeValues.start),
                _formatAmount(_rangeValues.end),
              ),
              onChanged: _errorText == null ? _onRangeChanged : null,
              activeColor: const Color(0xFF1B17FF),
              inactiveColor: Colors.grey.shade300,
            ),
            const SizedBox(height: 20),
          ],

          // Preset ranges
          if (widget.showPresets) ...[
            Text(
              'Quick Ranges',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: effectivePresets.map((preset) {
                return _buildPresetChip(preset);
              }).toList(),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, duration: 300.ms);
  }

  Widget _buildPresetChip(AmountRangePreset preset) {
    final currencyInfo = widget.currencyCode != null
        ? CurrencyFormatter.supportedCurrencies[widget.currencyCode!]
        : CurrencyFormatter.getCurrencyInfo();

    final isSelected = _isPresetSelected(preset);

    return FilterChip(
      label: Text(_getPresetLabel(preset, currencyInfo?.symbol ?? '')),
      selected: isSelected,
      onSelected: (_) => _selectPreset(preset),
      selectedColor: const Color(0xFF1B17FF).withOpacity(0.15),
      backgroundColor: Colors.grey.shade100,
      checkmarkColor: const Color(0xFF1B17FF),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF1B17FF) : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? const Color(0xFF1B17FF) : Colors.grey.shade300,
      ),
    );
  }

  bool _isPresetSelected(AmountRangePreset preset) {
    switch (preset) {
      case AmountRangePreset.under10k:
        return _minAmount == widget.absoluteMin && _maxAmount == 10000;
      case AmountRangePreset.tenKTo50k:
        return _minAmount == 10000 && _maxAmount == 50000;
      case AmountRangePreset.fiftyKTo100k:
        return _minAmount == 50000 && _maxAmount == 100000;
      case AmountRangePreset.oneHundredKTo500k:
        return _minAmount == 100000 && _maxAmount == 500000;
      case AmountRangePreset.fiveHundredKTo1m:
        return _minAmount == 500000 && _maxAmount == 1000000;
      case AmountRangePreset.above1m:
        return _minAmount == 1000000 && _maxAmount == widget.absoluteMax;
    }
  }

  String _getPresetLabel(AmountRangePreset preset, String currencySymbol) {
    switch (preset) {
      case AmountRangePreset.under10k:
        return '${currencySymbol}0 - 10K';
      case AmountRangePreset.tenKTo50k:
        return '${currencySymbol}10K - 50K';
      case AmountRangePreset.fiftyKTo100k:
        return '${currencySymbol}50K - 100K';
      case AmountRangePreset.oneHundredKTo500k:
        return '${currencySymbol}100K - 500K';
      case AmountRangePreset.fiveHundredKTo1m:
        return '${currencySymbol}500K - 1M';
      case AmountRangePreset.above1m:
        return '${currencySymbol}1M+';
    }
  }
}

enum AmountRangePreset {
  under10k,
  tenKTo50k,
  fiftyKTo100k,
  oneHundredKTo500k,
  fiveHundredKTo1m,
  above1m,
}