import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

/// Animated card with tap effects and staggered loading
class AnimatedCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? elevation;
  final Color? color;
  final Color? shadowColor;
  final BorderRadius? borderRadius;
  final bool enableHeroAnimation;
  final String? heroTag;
  final Duration? animationDelay;
  final bool enableScaleOnTap;

  const AnimatedCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding,
    this.margin,
    this.elevation,
    this.color,
    this.shadowColor,
    this.borderRadius,
    this.enableHeroAnimation = false,
    this.heroTag,
    this.animationDelay,
    this.enableScaleOnTap = true,
  });

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard> with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTheme.fastAnimation,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.enableScaleOnTap && widget.onTap != null) {
      setState(() => _isPressed = true);
      _controller.forward();
    }
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.enableScaleOnTap && widget.onTap != null) {
      setState(() => _isPressed = false);
      _controller.reverse();
      widget.onTap?.call();
    }
  }

  void _onTapCancel() {
    if (widget.enableScaleOnTap && widget.onTap != null) {
      setState(() => _isPressed = false);
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultBorderRadius = widget.borderRadius ?? BorderRadius.circular(16);
    final defaultPadding = widget.padding ?? const EdgeInsets.all(16);
    final defaultMargin = widget.margin ?? const EdgeInsets.symmetric(vertical: 8);
    final defaultElevation = widget.elevation ?? (_isPressed ? 8.0 : 2.0);
    final defaultColor = widget.color ?? theme.colorScheme.surface;

    Widget cardContent = Card(
      elevation: defaultElevation,
      color: defaultColor,
      shadowColor: widget.shadowColor ?? theme.shadowColor,
      shape: RoundedRectangleBorder(borderRadius: defaultBorderRadius),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: defaultPadding,
        child: widget.child,
      ),
    );

    // Wrap with GestureDetector for tap effects
    if (widget.onTap != null || widget.onLongPress != null) {
      cardContent = GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onLongPress: widget.onLongPress,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: cardContent,
        ),
      );
    }

    // Wrap with Hero animation if enabled
    if (widget.enableHeroAnimation && widget.heroTag != null) {
      cardContent = Hero(
        tag: widget.heroTag!,
        child: Material(
          type: MaterialType.transparency,
          child: cardContent,
        ),
      );
    }

    // Apply entrance animation
    return Container(
      margin: defaultMargin,
      child: cardContent
          .animate(delay: widget.animationDelay)
          .fadeIn(duration: AppTheme.slowAnimation)
          .slideY(begin: 0.3, end: 0, curve: AppTheme.easeOutCurve),
    );
  }
}

/// Staggered animated list of cards
class AnimatedCardList extends StatelessWidget {
  final List<Widget> children;
  final double staggerDelay;

  const AnimatedCardList({
    super.key,
    required this.children,
    this.staggerDelay = 100.0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: children.asMap().entries.map((entry) {
        return AnimatedCard(
          animationDelay: (entry.key * staggerDelay).milliseconds,
          child: entry.value,
        );
      }).toList(),
    );
  }
}