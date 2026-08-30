import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';

/// Budget Progress Widget with animated progress bar and warning colors
///
/// Features:
/// - Linear progress bar with smooth animation
/// - Percentage display
/// - Warning colors based on budget usage
/// - Animated progress updates
/// - Customizable thresholds
/// - Amount breakdown
class BudgetProgressWidget extends StatefulWidget {
  final double budgetAmount;
  final double spentAmount;
  final String category;
  final String period;
  final double? warningThreshold; // Percentage (0.0 to 1.0)
  final double? dangerThreshold; // Percentage (0.0 to 1.0)
  final bool showDetails;
  final bool showAmounts;
  final bool showPercentage;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  const BudgetProgressWidget({
    super.key,
    required this.budgetAmount,
    required this.spentAmount,
    required this.category,
    required this.period,
    this.warningThreshold = 0.8,
    this.dangerThreshold = 0.95,
    this.showDetails = true,
    this.showAmounts = true,
    this.showPercentage = true,
    this.height,
    this.padding,
    this.onTap,
  });

  @override
  State<BudgetProgressWidget> createState() => _BudgetProgressWidgetState();
}

class _BudgetProgressWidgetState extends State<BudgetProgressWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppTheme.normalAnimation,
      vsync: this,
    );
    _progressAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(BudgetProgressWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spentAmount != widget.spentAmount) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _progress {
    if (widget.budgetAmount <= 0) return 0;
    return (widget.spentAmount / widget.budgetAmount).clamp(0.0, 1.0);
  }

  BudgetStatus get _status {
    final effectiveDangerThreshold = widget.dangerThreshold ?? 0.95;
    final effectiveWarningThreshold = widget.warningThreshold ?? 0.8;

    if (_progress >= effectiveDangerThreshold) {
      return BudgetStatus.danger;
    } else if (_progress >= effectiveWarningThreshold) {
      return BudgetStatus.warning;
    } else if (_progress >= 1.0) {
      return BudgetStatus.exceeded;
    } else {
      return BudgetStatus.good;
    }
  }

  String get _statusMessage {
    switch (_status) {
      case BudgetStatus.good:
        return 'On track';
      case BudgetStatus.warning:
        return 'Approaching limit';
      case BudgetStatus.danger:
        return 'Nearly exceeded';
      case BudgetStatus.exceeded:
        return 'Budget exceeded';
    }
  }

  Color get _progressColor {
    switch (_status) {
      case BudgetStatus.good:
        return AppColors.healthExcellent;
      case BudgetStatus.warning:
        return AppColors.healthFair;
      case BudgetStatus.danger:
        return AppColors.healthPoor;
      case BudgetStatus.exceeded:
        return AppColors.primaryRed;
    }
  }

  Color get _backgroundColor {
    return _progressColor.withOpacity(0.1);
  }

  double get _remainingAmount => widget.budgetAmount - widget.spentAmount;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.category,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.period,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status indicator
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getStatusIcon(),
                        size: 14,
                        color: _progressColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _statusMessage,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _progressColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AnimatedBuilder(
                animation: _progressAnimation,
                builder: (context, child) {
                  return LinearProgressIndicator(
                    value: _progress * _progressAnimation.value,
                    minHeight: widget.height ?? 8,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(_progressColor),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Details
            if (widget.showDetails) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (widget.showAmounts) ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Spent',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.format(widget.spentAmount),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Budget',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.format(widget.budgetAmount),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Remaining',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.format(_remainingAmount),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _remainingAmount >= 0
                                ? AppColors.healthExcellent
                                : AppColors.primaryRed,
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (widget.showPercentage) ...[
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _backgroundColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${(_progress * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _progressColor,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, duration: 300.ms);
  }

  IconData _getStatusIcon() {
    switch (_status) {
      case BudgetStatus.good:
        return Icons.check_circle;
      case BudgetStatus.warning:
        return Icons.warning_amber;
      case BudgetStatus.danger:
        return Icons.error;
      case BudgetStatus.exceeded:
        return Icons.dangerous;
    }
  }
}

enum BudgetStatus {
  good,
  warning,
  danger,
  exceeded,
}