import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../animations/animation_utils.dart';
import '../theme/app_theme.dart';

/// A statistics card widget with large number display, trend indicator, and gradient accent.
///
/// Perfect for displaying financial statistics, metrics, or key performance indicators.
///
/// Example usage:
/// ```dart
/// StatCard(
///   title: 'Total Income',
///   value: 12500.50,
///   prefix: '\$',
///   icon: Icons.trending_up,
///   iconGradientColors: [Colors.green, Colors.teal],
///   trendValue: 12.5,
///   trendDirection: TrendDirection.up,
/// )
/// ```
class StatCard extends StatelessWidget {
  /// Title of the stat
  final String title;

  /// Numeric value to display
  final double value;

  /// Prefix text (e.g., currency symbol)
  final String? prefix;

  /// Suffix text
  final String? suffix;

  /// Icon representing the stat
  final IconData? icon;

  /// Colors for the icon gradient background
  final List<Color>? iconGradientColors;

  /// Trend percentage value
  final double? trendValue;

  /// Direction of the trend
  final TrendDirection? trendDirection;

  /// Callback when the card is tapped
  final VoidCallback? onTap;

  /// Width of the card
  final double? width;

  /// Height of the card
  final double? height;

  /// Border radius of the card
  final double borderRadius;

  /// Icon size
  final double iconSize;

  /// Icon background size
  final double iconBackgroundSize;

  /// Title text style
  final TextStyle? titleStyle;

  /// Value text style
  final TextStyle? valueStyle;

  /// Trend text style
  final TextStyle? trendStyle;

  /// Card background color
  final Color? backgroundColor;

  /// Card shadow color
  final Color? shadowColor;

  /// Padding around the card content
  final EdgeInsetsGeometry? padding;

  /// Number of decimal places
  final int decimalPlaces;

  /// Whether to use compact number formatting
  final bool useCompactFormat;

  /// Animation duration
  final Duration animationDuration;

  /// Position of the icon
  final IconPosition iconPosition;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    this.prefix,
    this.suffix,
    this.icon,
    this.iconGradientColors,
    this.trendValue,
    this.trendDirection,
    this.onTap,
    this.width,
    this.height,
    this.borderRadius = AppTheme.radiusMd,
    this.iconSize = 24,
    this.iconBackgroundSize = 48,
    this.titleStyle,
    this.valueStyle,
    this.trendStyle,
    this.backgroundColor,
    this.shadowColor,
    this.padding,
    this.decimalPlaces = 2,
    this.useCompactFormat = false,
    this.animationDuration = const Duration(milliseconds: 300),
    this.iconPosition = IconPosition.topRight,
  });

  String _formatValue(double value) {
    if (useCompactFormat) {
      return value.abs() >= 1000
          ? '${(value / 1000).toStringAsFixed(decimalPlaces)}K'
          : value.toStringAsFixed(decimalPlaces);
    }
    return value.toStringAsFixed(decimalPlaces);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);
    final effectiveDuration = reduceMotion ? Duration.zero : animationDuration;
    final effectiveBackgroundColor =
        backgroundColor ?? theme.colorScheme.surface;
    final effectiveIconGradientColors = iconGradientColors ??
        [
          theme.colorScheme.primary,
          theme.colorScheme.primary.withOpacity(0.7),
        ];
    // Tinted icon tile instead of a saturated gradient on every stat.
    final accent = effectiveIconGradientColors.first;
    final effectiveShadowColor = shadowColor ?? accent;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: effectiveDuration,
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: effectiveBackgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: onTap != null
              ? [
                  BoxShadow(
                    color: effectiveShadowColor.withOpacity(0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(borderRadius),
            splashColor: effectiveIconGradientColors.first.withOpacity(0.1),
            highlightColor: effectiveIconGradientColors.first.withOpacity(0.05),
            child: Padding(
              padding: padding ?? const EdgeInsets.all(AppTheme.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title and icon row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: titleStyle ??
                            theme.textTheme.bodyMedium?.copyWith(
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.6),
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      if (icon != null)
                        Container(
                          width: iconBackgroundSize,
                          height: iconBackgroundSize,
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.12),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusSm),
                          ),
                          child: Icon(
                            icon,
                            color: accent,
                            size: iconSize,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceMd),
                  // Value display
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (prefix != null) ...[
                        Text(
                          prefix!,
                          style: valueStyle ??
                              theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                        ),
                        const SizedBox(width: 2),
                      ],
                      Text(
                        _formatValue(value),
                        style: valueStyle ??
                            theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                      ),
                      if (suffix != null) ...[
                        const SizedBox(width: 4),
                        Text(
                          suffix!,
                          style: valueStyle ??
                              theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                        ),
                      ],
                    ],
                  ),
                  // Trend indicator
                  if (trendValue != null && trendDirection != null) ...[
                    const SizedBox(height: AppTheme.spaceSm),
                    _TrendIndicator(
                      value: trendValue!,
                      direction: trendDirection!,
                      style: trendStyle,
                    ).animate().fadeIn(
                          duration: effectiveDuration,
                          delay: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 100),
                        ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ).animate().fadeIn(duration: effectiveDuration),
    );
  }
}

/// Position enum for icon placement in stat card
enum IconPosition {
  /// Icon appears in the top right corner
  topRight,

  /// Icon appears in the top left corner
  topLeft,

  /// Icon appears at the bottom
  bottom,
}

/// Trend direction enum
enum TrendDirection {
  /// Trending upward (positive)
  up,

  /// Trending downward (negative)
  down,

  /// Trend is neutral (no change)
  neutral,
}

/// Internal widget for displaying trend indicators
class _TrendIndicator extends StatelessWidget {
  final double value;
  final TrendDirection direction;
  final TextStyle? style;

  const _TrendIndicator({
    required this.value,
    required this.direction,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Color trendColor;

    switch (direction) {
      case TrendDirection.up:
        trendColor = Colors.green;
        break;
      case TrendDirection.down:
        trendColor = Colors.red;
        break;
      case TrendDirection.neutral:
        trendColor = Colors.grey;
        break;
    }

    return Row(
      children: [
        Icon(
          direction == TrendDirection.up
              ? Icons.trending_up
              : direction == TrendDirection.down
                  ? Icons.trending_down
                  : Icons.trending_flat,
          size: 16,
          color: trendColor,
        ),
        const SizedBox(width: 4),
        Text(
          '${value.abs().toStringAsFixed(1)}%',
          style: style ??
              theme.textTheme.bodySmall?.copyWith(
                color: trendColor,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

/// A compact stat card variant for smaller spaces.
///
/// Perfect for dashboards or grid layouts with limited space.
///
/// Example usage:
/// ```dart
/// CompactStatCard(
///   title: 'Savings',
///   value: 5250.00,
///   prefix: '\$',
///   icon: Icons.savings,
///   color: Colors.blue,
/// )
/// ```
class CompactStatCard extends StatelessWidget {
  /// Title of the stat
  final String title;

  /// Numeric value to display
  final double value;

  /// Prefix text
  final String? prefix;

  /// Icon representing the stat
  final IconData? icon;

  /// Primary color for the card
  final Color color;

  /// Callback when the card is tapped
  final VoidCallback? onTap;

  /// Width of the card
  final double? width;

  /// Height of the card
  final double? height;

  /// Border radius of the card
  final double borderRadius;

  /// Icon size
  final double iconSize;

  /// Title style
  final TextStyle? titleStyle;

  /// Value style
  final TextStyle? valueStyle;

  /// Card background color
  final Color? backgroundColor;

  /// Padding around the card content
  final EdgeInsetsGeometry? padding;

  /// Number of decimal places
  final int decimalPlaces;

  const CompactStatCard({
    super.key,
    required this.title,
    required this.value,
    this.prefix,
    this.icon,
    required this.color,
    this.onTap,
    this.width,
    this.height,
    this.borderRadius = AppTheme.radiusSm,
    this.iconSize = 20,
    this.titleStyle,
    this.valueStyle,
    this.backgroundColor,
    this.padding,
    this.decimalPlaces = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);
    final effectiveDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 300);
    final effectiveBackgroundColor =
        backgroundColor ?? theme.colorScheme.surface;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: effectiveDuration,
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: effectiveBackgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: onTap != null
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(borderRadius),
            splashColor: color.withOpacity(0.1),
            highlightColor: color.withOpacity(0.05),
            child: Padding(
              padding: padding ?? const EdgeInsets.all(AppTheme.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title and icon row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: titleStyle ??
                              theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.6),
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                        ),
                      ),
                      if (icon != null)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusXs),
                          ),
                          child: Icon(
                            icon,
                            color: color,
                            size: iconSize,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceSm),
                  // Value display
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (prefix != null) ...[
                        Text(
                          prefix!,
                          style: valueStyle ??
                              theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                        ),
                        const SizedBox(width: 2),
                      ],
                      Text(
                        value.toStringAsFixed(decimalPlaces),
                        style: valueStyle ??
                            theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ).animate().fadeIn(duration: effectiveDuration),
    );
  }
}
