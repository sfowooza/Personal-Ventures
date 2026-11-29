import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../animations/animation_utils.dart';
import '../theme/app_theme.dart';

/// An interactive action card with gradient icon background, title, and subtitle.
///
/// This widget provides a beautiful, tappable card with smooth animations
/// and visual feedback. Perfect for menu items, quick actions, or navigation cards.
///
/// Example usage:
/// ```dart
/// ActionCard(
///   icon: Icons.wallet,
///   iconGradientColors: [Colors.blue, Colors.purple],
///   title: 'Wallet',
///   subtitle: 'Manage your finances',
///   onTap: () => print('Card tapped'),
/// )
/// ```
class ActionCard extends StatefulWidget {
  /// Icon to display with gradient background
  final IconData icon;

  /// Colors for the icon gradient background
  final List<Color> iconGradientColors;

  /// Title text
  final String title;

  /// Subtitle text
  final String? subtitle;

  /// Callback when the card is tapped
  final VoidCallback? onTap;

  /// Callback for long press
  final VoidCallback? onLongPress;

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

  /// Subtitle text style
  final TextStyle? subtitleStyle;

  /// Card background color
  final Color? backgroundColor;

  /// Card shadow color
  final Color? shadowColor;

  /// Padding around the card content
  final EdgeInsetsGeometry? padding;

  /// Whether to show ripple effect
  final bool showRipple;

  /// Animation duration for tap effect
  final Duration animationDuration;

  /// Direction of the icon gradient
  final Alignment gradientBegin;

  /// Direction of the icon gradient
  final Alignment gradientEnd;

  const ActionCard({
    super.key,
    required this.icon,
    this.iconGradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    required this.title,
    this.subtitle,
    this.onTap,
    this.onLongPress,
    this.width,
    this.height,
    this.borderRadius = 16,
    this.iconSize = 24,
    this.iconBackgroundSize = 48,
    this.titleStyle,
    this.subtitleStyle,
    this.backgroundColor,
    this.shadowColor,
    this.padding,
    this.showRipple = true,
    this.animationDuration = const Duration(milliseconds: 150),
    this.gradientBegin = Alignment.topLeft,
    this.gradientEnd = Alignment.bottomRight,
  });

  @override
  State<ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<ActionCard> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = true);
    }
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);
    final effectiveBackgroundColor =
        widget.backgroundColor ?? theme.colorScheme.surface;
    final accent = widget.iconGradientColors.first;
    final effectiveShadowColor = widget.shadowColor ?? accent;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedContainer(
        duration: widget.animationDuration,
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: effectiveBackgroundColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: _isPressed || reduceMotion
              ? []
              : [
                  BoxShadow(
                    color: effectiveShadowColor.withOpacity(0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            splashColor: widget.showRipple
                ? widget.iconGradientColors.first.withOpacity(0.1)
                : Colors.transparent,
            highlightColor: widget.showRipple
                ? widget.iconGradientColors.first.withOpacity(0.05)
                : Colors.transparent,
            child: Padding(
              padding:
                  widget.padding ?? const EdgeInsets.all(AppTheme.cardPadding),
              child: Row(
                children: [
                  // Gradient icon background
                  Container(
                    width: widget.iconBackgroundSize,
                    height: widget.iconBackgroundSize,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      widget.icon,
                      color: accent,
                      size: widget.iconSize,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceLg),
                  // Title and subtitle
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          style: widget.titleStyle ??
                              theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: AppTheme.spaceXs),
                          Text(
                            widget.subtitle!,
                            style: widget.subtitleStyle ??
                                theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.6),
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Arrow icon if tappable
                  if (widget.onTap != null)
                    Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurface.withOpacity(0.4),
                    ),
                ],
              ),
            ),
          ),
        ),
      )
          .animate()
          .fadeIn(duration: Duration(milliseconds: reduceMotion ? 0 : 300)),
    );
  }
}

/// A compact action card variant with vertical layout.
///
/// Perfect for grid layouts or when space is limited.
///
/// Example usage:
/// ```dart
/// CompactActionCard(
///   icon: Icons.settings,
///   title: 'Settings',
///   onTap: () => print('Settings tapped'),
/// )
/// ```
class CompactActionCard extends StatefulWidget {
  /// Icon to display
  final IconData icon;

  /// Icon gradient colors
  final List<Color> iconGradientColors;

  /// Title text
  final String title;

  /// Callback when tapped
  final VoidCallback? onTap;

  /// Width of the card
  final double? width;

  /// Height of the card
  final double? height;

  /// Border radius
  final double borderRadius;

  /// Icon size
  final double iconSize;

  /// Title style
  final TextStyle? titleStyle;

  /// Card background color
  final Color? backgroundColor;

  /// Animation duration
  final Duration animationDuration;

  const CompactActionCard({
    super.key,
    required this.icon,
    this.iconGradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    required this.title,
    this.onTap,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.iconSize = 28,
    this.titleStyle,
    this.backgroundColor,
    this.animationDuration = const Duration(milliseconds: 150),
  });

  @override
  State<CompactActionCard> createState() => _CompactActionCardState();
}

class _CompactActionCardState extends State<CompactActionCard> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = true);
    }
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);
    final effectiveBackgroundColor =
        widget.backgroundColor ?? theme.colorScheme.surface;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: widget.animationDuration,
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: effectiveBackgroundColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: _isPressed
              ? []
              : [
                  BoxShadow(
                    color: widget.iconGradientColors.first.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            splashColor: widget.iconGradientColors.first.withOpacity(0.1),
            highlightColor: widget.iconGradientColors.first.withOpacity(0.05),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: widget.iconGradientColors.first.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.iconGradientColors.first,
                      size: widget.iconSize,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.title,
                    style: widget.titleStyle ??
                        theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      )
          .animate()
          .fadeIn(duration: Duration(milliseconds: reduceMotion ? 0 : 300)),
    );
  }
}
