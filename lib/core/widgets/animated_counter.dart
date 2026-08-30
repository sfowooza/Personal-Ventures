import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

/// An animated counter widget that counts up or down with smooth transitions.
///
/// This widget is perfect for displaying financial amounts, statistics, or any
/// numerical data that benefits from counting animations.
///
/// Example usage:
/// ```dart
/// AnimatedCounter(
///   value: 1234.56,
///   prefix: '\$',
///   suffix: ' USD',
///   decimalPlaces: 2,
/// )
/// ```
class AnimatedCounter extends StatefulWidget {
  /// The target value to animate to
  final double value;

  /// Text to display before the counter value
  final String? prefix;

  /// Text to display after the counter value
  final String? suffix;

  /// Number of decimal places to show
  final int decimalPlaces;

  /// Duration for the counting animation
  final Duration duration;

  /// Curve for the animation
  final Curve curve;

  /// Text style for the counter
  final TextStyle? style;

  /// Text align for the counter
  final TextAlign? textAlign;

  /// Maximum value for the counter (for circular counting)
  final double? maxValue;

  /// Whether to format as currency
  final bool formatAsCurrency;

  /// Currency symbol (defaults to $ if formatAsCurrency is true)
  final String? currencySymbol;

  /// Locale for number formatting
  final String? locale;

  /// Whether to animate colors during counting
  final bool animateColors;

  /// Start color for color animation
  final Color? startColor;

  /// End color for color animation
  final Color? endColor;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.prefix,
    this.suffix,
    this.decimalPlaces = 0,
    this.duration = const Duration(milliseconds: 1500),
    this.curve = Curves.easeOutCubic,
    this.style,
    this.textAlign,
    this.maxValue,
    this.formatAsCurrency = false,
    this.currencySymbol,
    this.locale,
    this.animateColors = false,
    this.startColor,
    this.endColor,
  });

  @override
  State<AnimatedCounter> createState() => _AnimatedCounterState();
}

class _AnimatedCounterState extends State<AnimatedCounter> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _currentValue = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );

    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatValue(double value) {
    if (widget.formatAsCurrency) {
      final symbol = widget.currencySymbol ?? '\$';
      return NumberFormat.currency(
        symbol: symbol,
        decimalDigits: widget.decimalPlaces,
        locale: widget.locale ?? 'en_US',
      ).format(value);
    }

    if (widget.decimalPlaces > 0) {
      return NumberFormat.currency(
        symbol: '',
        decimalDigits: widget.decimalPlaces,
        locale: widget.locale ?? 'en_US',
      ).format(value);
    }

    return NumberFormat.compact().format(value.toInt());
  }

  Color? _getAnimatedColor() {
    if (!widget.animateColors) return null;
    if (widget.startColor == null || widget.endColor == null) return null;

    final progress = _animation.value;
    return Color.lerp(widget.startColor!, widget.endColor!, progress);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final targetValue = widget.maxValue != null
            ? widget.value % widget.maxValue!
            : widget.value;

        _currentValue = targetValue * _animation.value;

        final displayValue = widget.prefix == null && widget.formatAsCurrency
            ? _formatValue(_currentValue)
            : '${widget.prefix ?? ''}${_formatValue(_currentValue)}${widget.suffix ?? ''}';

        final effectiveStyle = widget.style?.copyWith(
              color: widget.animateColors ? _getAnimatedColor() : widget.style?.color,
            ) ??
            Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: widget.animateColors ? _getAnimatedColor() : null,
                );

        return Text(
          displayValue,
          style: effectiveStyle,
          textAlign: widget.textAlign,
        );
      },
    );
  }
}

/// A specialized counter widget for financial amounts with colored trends.
///
/// This widget includes trend indicators (up/down arrows) and color coding
/// based on positive/negative values.
///
/// Example usage:
/// ```dart
/// FinancialCounter(
///   amount: 1234.56,
///   previousAmount: 1000.00,
///   currencySymbol: '\$',
/// )
/// ```
class FinancialCounter extends StatelessWidget {
  /// The current amount to display
  final double amount;

  /// The previous amount (for calculating percentage change)
  final double previousAmount;

  /// Currency symbol
  final String currencySymbol;

  /// Number of decimal places
  final int decimalPlaces;

  /// Duration for counting animation
  final Duration duration;

  /// Text style for the amount
  final TextStyle? amountStyle;

  /// Text style for the trend indicator
  final TextStyle? trendStyle;

  /// Whether to show the percentage change
  final bool showPercentageChange;

  /// Locale for formatting
  final String? locale;

  const FinancialCounter({
    super.key,
    required this.amount,
    required this.previousAmount,
    this.currencySymbol = '\$',
    this.decimalPlaces = 2,
    this.duration = const Duration(milliseconds: 1500),
    this.amountStyle,
    this.trendStyle,
    this.showPercentageChange = true,
    this.locale,
  });

  double get percentageChange {
    if (previousAmount == 0) return 0.0;
    return ((amount - previousAmount) / previousAmount) * 100;
  }

  bool get isPositive => percentageChange >= 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trendColor = isPositive ? Colors.green : Colors.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedCounter(
          value: amount,
          formatAsCurrency: false,
          prefix: currencySymbol,
          decimalPlaces: decimalPlaces,
          duration: duration,
          locale: locale,
          style: amountStyle ??
              theme.textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        if (showPercentageChange) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                size: 16,
                color: trendColor,
              ),
              const SizedBox(width: 4),
              Text(
                '${percentageChange.abs().toStringAsFixed(1)}%',
                style: trendStyle ??
                    theme.textTheme.bodyMedium?.copyWith(
                      color: trendColor,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ).animate().fadeIn(duration: const Duration(milliseconds: 800)),
        ],
      ],
    );
  }
}