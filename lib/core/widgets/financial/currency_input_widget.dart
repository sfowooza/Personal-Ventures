import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/currency_formatter.dart';

/// Currency Input Widget with formatting, validation, and currency support
///
/// Features:
/// - Automatic currency symbol prefix
/// - Thousand separator formatting
/// - Decimal handling based on currency settings
/// - Input validation
/// - Customizable styling
class CurrencyInputWidget extends StatefulWidget {
  final String? currencyCode;
  final TextEditingController? controller;
  final String? initialValue;
  final ValueChanged<double>? onChanged;
  final String? label;
  final String? hint;
  final String? errorText;
  final bool enabled;
  final bool autoFocus;
  final bool showClearButton;
  final int? maxDecimals;
  final double? minAmount;
  final double? maxAmount;
  final EdgeInsetsGeometry? contentPadding;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextInputAction? textInputAction;
  final VoidCallback? onSubmitted;
  final FocusNode? focusNode;

  const CurrencyInputWidget({
    super.key,
    this.currencyCode,
    this.controller,
    this.initialValue,
    this.onChanged,
    this.label,
    this.hint,
    this.errorText,
    this.enabled = true,
    this.autoFocus = false,
    this.showClearButton = true,
    this.maxDecimals,
    this.minAmount,
    this.maxAmount,
    this.contentPadding,
    this.keyboardType,
    this.inputFormatters,
    this.prefixIcon,
    this.suffixIcon,
    this.textInputAction,
    this.onSubmitted,
    this.focusNode,
  });

  @override
  State<CurrencyInputWidget> createState() => _CurrencyInputWidgetState();
}

class _CurrencyInputWidgetState extends State<CurrencyInputWidget> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  String? _errorText;
  double? _currentValue;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();

    if (widget.initialValue != null) {
      _currentValue = double.tryParse(widget.initialValue!);
      _controller.text = _formatValue(_currentValue ?? 0);
    }

    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    _focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus && _controller.text.isNotEmpty) {
      final value = _parseValue(_controller.text);
      if (value != null) {
        _controller.text = _formatValue(value);
      }
    }
  }

  String _formatValue(double value) {
    final currencyInfo = widget.currencyCode != null
        ? CurrencyFormatter.supportedCurrencies[widget.currencyCode!]
        : CurrencyFormatter.getCurrencyInfo();

    final decimals = widget.maxDecimals ?? currencyInfo?.decimalDigits ?? 2;

    return value.toStringAsFixed(decimals);
  }

  double? _parseValue(String text) {
    // Remove currency symbol and formatting
    final cleanText = text.replaceAll(RegExp(r'[^\d.-]'), '');
    final value = double.tryParse(cleanText);

    if (value == null) {
      setState(() {
        _errorText = 'Invalid amount';
      });
      return null;
    }

    // Validate range
    if (widget.minAmount != null && value < widget.minAmount!) {
      setState(() {
        _errorText = 'Minimum amount: ${CurrencyFormatter.format(widget.minAmount!)}';
      });
      return null;
    }

    if (widget.maxAmount != null && value > widget.maxAmount!) {
      setState(() {
        _errorText = 'Maximum amount: ${CurrencyFormatter.format(widget.maxAmount!)}';
      });
      return null;
    }

    setState(() {
      _errorText = null;
    });

    return value;
  }

  void _onTextChanged(String text) {
    if (text.isEmpty) {
      setState(() {
        _currentValue = null;
        _errorText = null;
      });
      widget.onChanged?.call(0);
      return;
    }

    final value = _parseValue(text);
    if (value != null) {
      setState(() {
        _currentValue = value;
      });
      widget.onChanged?.call(value);
    }
  }

  void _clearInput() {
    _controller.clear();
    setState(() {
      _currentValue = null;
      _errorText = null;
    });
    widget.onChanged?.call(0);
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final currencyInfo = widget.currencyCode != null
        ? CurrencyFormatter.supportedCurrencies[widget.currencyCode!]
        : CurrencyFormatter.getCurrencyInfo();

    final effectiveErrorText = widget.errorText ?? _errorText;

    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      autofocus: widget.autoFocus,
      keyboardType: widget.keyboardType ??
          const TextInputType.numberWithOptions(decimal: true),
      textInputAction: widget.textInputAction ?? TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
        ...?widget.inputFormatters,
      ],
      onChanged: _onTextChanged,
      onSubmitted: (_) {
        widget.onSubmitted?.call();
        _focusNode.unfocus();
      },
      decoration: InputDecoration(
        labelText: widget.label ?? 'Amount',
        hintText: widget.hint ?? '0.00',
        errorText: effectiveErrorText,
        enabled: widget.enabled,
        filled: true,
        fillColor: widget.enabled
            ? Colors.grey.shade50
            : Colors.grey.shade100,
        contentPadding: widget.contentPadding ??
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        prefixIcon: widget.prefixIcon ??
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Text(
                currencyInfo?.symbol ?? '',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: widget.enabled
                      ? Colors.grey.shade700
                      : Colors.grey.shade400,
                ),
              ),
            ),
        suffixIcon: (widget.showClearButton &&
                     _controller.text.isNotEmpty &&
                     widget.enabled)
            ? IconButton(
                icon: const Icon(Icons.clear, size: 20),
                onPressed: _clearInput,
                tooltip: 'Clear',
              )
            : widget.suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: effectiveErrorText != null
                ? Colors.red
                : const Color(0xFF1B17FF),
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2,
          ),
        ),
      ),
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: widget.enabled ? Colors.grey.shade900 : Colors.grey.shade600,
      ),
    );
  }
}