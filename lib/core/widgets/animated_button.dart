import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

/// Animated button with press effects and feedback
class AnimatedButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? disabledColor;
  final Color? disabledForegroundColor;
  final bool isLoading;
  final bool isOutlined;
  final bool isTextButton;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final bool showRipple;
  final bool enableScaleAnimation;

  const AnimatedButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.onLongPress,
    this.backgroundColor,
    this.foregroundColor,
    this.disabledColor,
    this.disabledForegroundColor,
    this.isLoading = false,
    this.isOutlined = false,
    this.isTextButton = false,
    this.width,
    this.height,
    this.padding,
    this.borderRadius,
    this.showRipple = true,
    this.enableScaleAnimation = true,
  });

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTheme.fastAnimation,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.enableScaleAnimation && widget.onPressed != null && !widget.isLoading) {
      setState(() => _isPressed = true);
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.enableScaleAnimation && widget.onPressed != null && !widget.isLoading) {
      setState(() => _isPressed = false);
      _controller.reverse();
      widget.onPressed?.call();
    }
  }

  void _handleTapCancel() {
    if (widget.enableScaleAnimation && widget.onPressed != null && !widget.isLoading) {
      setState(() => _isPressed = false);
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnabled = widget.onPressed != null && !widget.isLoading;

    // Determine colors based on button type
    Color defaultBackgroundColor;
    Color defaultForegroundColor;

    if (widget.isTextButton) {
      defaultBackgroundColor = Colors.transparent;
      defaultForegroundColor = theme.colorScheme.primary;
    } else if (widget.isOutlined) {
      defaultBackgroundColor = Colors.transparent;
      defaultForegroundColor = theme.colorScheme.primary;
    } else {
      defaultBackgroundColor = theme.colorScheme.primary;
      defaultForegroundColor = theme.colorScheme.onPrimary;
    }

    final effectiveBackgroundColor = isEnabled
        ? (widget.backgroundColor ?? defaultBackgroundColor)
        : (widget.disabledColor ?? theme.colorScheme.surfaceContainerHighest);

    final effectiveForegroundColor = isEnabled
        ? (widget.foregroundColor ?? defaultForegroundColor)
        : (widget.disabledForegroundColor ?? theme.colorScheme.onSurfaceVariant);

    Widget buttonContent = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(effectiveForegroundColor),
            ),
          ),
          const SizedBox(width: 12),
        ] else if (widget.icon != null) ...[
          Icon(
            widget.icon,
            size: 20,
            color: effectiveForegroundColor,
          ),
          const SizedBox(width: 8),
        ],
        Text(
          widget.label,
          style: TextStyle(
            color: effectiveForegroundColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    Widget buttonWidget = Container(
      width: widget.width,
      height: widget.height,
      padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: effectiveBackgroundColor,
        borderRadius: widget.borderRadius ?? BorderRadius.circular(12),
        border: widget.isOutlined
            ? Border.all(
                color: effectiveForegroundColor,
                width: 2,
              )
            : null,
        boxShadow: widget.isTextButton || widget.isOutlined
            ? null
            : [
                BoxShadow(
                  color: effectiveBackgroundColor.withOpacity(0.3),
                  blurRadius: _isPressed ? 4 : 8,
                  offset: Offset(0, _isPressed ? 2 : 4),
                ),
              ],
      ),
      child: Center(child: buttonContent),
    );

    // Wrap with gesture detector for tap effects
    if (isEnabled) {
      buttonWidget = GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onLongPress: widget.onLongPress,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: buttonWidget,
        ),
      );
    }

    return buttonWidget;
  }
}

/// Animated icon button with rotation effects
class AnimatedIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? backgroundColor;
  final double? size;
  final bool showTooltip;
  final String? tooltip;
  final bool enableRotation;
  final bool enablePulse;

  const AnimatedIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.color,
    this.backgroundColor,
    this.size,
    this.showTooltip = false,
    this.tooltip,
    this.enableRotation = true,
    this.enablePulse = false,
  });

  @override
  State<AnimatedIconButton> createState() => _AnimatedIconButtonState();
}

class _AnimatedIconButtonState extends State<AnimatedIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTheme.normalAnimation,
    );
    _rotationAnimation = Tween<double>(begin: 0, end: 0.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.onPressed != null) {
      if (widget.enableRotation) {
        _controller.forward().then((_) => _controller.reverse());
      }
      widget.onPressed!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultColor = widget.color ?? theme.colorScheme.onSurface;
    final defaultSize = widget.size ?? 24.0;

    Widget iconButton = InkWell(
      onTap: _handleTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: widget.backgroundColor ?? Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          widget.icon,
          color: defaultColor,
          size: defaultSize,
        ),
      ),
    );

    if (widget.enableRotation) {
      iconButton = AnimatedBuilder(
        animation: _rotationAnimation,
        builder: (context, child) {
          return Transform.rotate(
            angle: _rotationAnimation.value,
            child: child,
          );
        },
        child: iconButton,
      );
    }

    if (widget.enablePulse && widget.onPressed != null) {
      iconButton = iconButton.animate(
        onPlay: (controller) => controller.repeat(),
      ).scale(
        begin: const Offset(1.0, 1.0),
        end: const Offset(1.1, 1.1),
        duration: 1000.ms,
        curve: Curves.easeInOut,
      );
    }

    if (widget.showTooltip && widget.tooltip != null) {
      iconButton = Tooltip(
        message: widget.tooltip!,
        child: iconButton,
      );
    }

    return iconButton;
  }
}

/// Animated floating action button
class AnimatedFAB extends StatefulWidget {
  final IconData icon;
  final String? label;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool isExtended;
  final bool enableHeroAnimation;
  final String? heroTag;

  const AnimatedFAB({
    super.key,
    required this.icon,
    this.label,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.isExtended = false,
    this.enableHeroAnimation = false,
    this.heroTag,
  });

  @override
  State<AnimatedFAB> createState() => _AnimatedFABState();
}

class _AnimatedFABState extends State<AnimatedFAB>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTheme.normalAnimation,
    );
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultBackgroundColor = widget.backgroundColor ?? theme.colorScheme.primary;
    final defaultForegroundColor = widget.foregroundColor ?? theme.colorScheme.onPrimary;

    Widget fab = FloatingActionButton.extended(
      onPressed: widget.onPressed,
      backgroundColor: defaultBackgroundColor,
      foregroundColor: defaultForegroundColor,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      icon: Icon(widget.icon),
      label: widget.isExtended && widget.label != null
          ? Text(widget.label!)
          : const SizedBox.shrink(),
      heroTag: widget.enableHeroAnimation
          ? (widget.heroTag ?? 'fab_${widget.icon}')
          : null,
    );

    return ScaleTransition(
      scale: _scaleAnimation,
      child: fab,
    );
  }
}