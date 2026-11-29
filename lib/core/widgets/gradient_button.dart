import 'package:flutter/material.dart';
import '../animations/animation_utils.dart';
import '../theme/app_theme.dart';

/// A beautiful gradient button with ripple effects and press animations.
///
/// This widget provides a modern, visually appealing button with gradient backgrounds,
/// smooth animations, and proper accessibility support.
///
/// Example usage:
/// ```dart
/// GradientButton(
///   text: 'Get Started',
///   gradientColors: [Colors.blue, Colors.purple],
///   onPressed: () => print('Button pressed'),
/// )
/// ```
class GradientButton extends StatefulWidget {
  /// The text to display on the button
  final String text;

  /// Callback when the button is pressed
  final VoidCallback? onPressed;

  /// Colors for the gradient background
  final List<Color> gradientColors;

  /// Optional icon to display with the text
  final IconData? icon;

  /// Icon position (left or right of text)
  final IconPosition iconPosition;

  /// Width of the button
  final double? width;

  /// Height of the button
  final double? height;

  /// Border radius of the button
  final double borderRadius;

  /// Text style for the button text
  final TextStyle? textStyle;

  /// Whether the button is in loading state
  final bool isLoading;

  /// Whether the button is disabled
  final bool isDisabled;

  /// Padding around the button content
  final EdgeInsetsGeometry? padding;

  /// Gradient begin alignment
  final Alignment gradientBegin;

  /// Gradient end alignment
  final Alignment gradientEnd;

  /// Animation duration
  final Duration animationDuration;

  /// Callback for long press
  final VoidCallback? onLongPress;

  const GradientButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.gradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    this.icon,
    this.iconPosition = IconPosition.left,
    this.width,
    this.height,
    this.borderRadius = AppTheme.radiusSm,
    this.textStyle,
    this.isLoading = false,
    this.isDisabled = false,
    this.padding,
    this.gradientBegin = Alignment.centerLeft,
    this.gradientEnd = Alignment.centerRight,
    this.animationDuration = const Duration(milliseconds: 150),
    this.onLongPress,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed != null && !widget.isLoading && !widget.isDisabled) {
      setState(() => _isPressed = true);
      _animationController.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _animationController.reverse();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
    _animationController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isInteractive =
        widget.onPressed != null && !widget.isLoading && !widget.isDisabled;
    final reduceMotion = useReducedMotion(context);
    final motionDuration =
        reduceMotion ? Duration.zero : widget.animationDuration;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onLongPress: widget.onLongPress,
      child: ScaleTransition(
        scale: reduceMotion
            ? const AlwaysStoppedAnimation<double>(1)
            : _scaleAnimation,
        child: AnimatedContainer(
          duration: motionDuration,
          width: widget.width,
          height: widget.height ?? 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isDisabled
                  ? [
                      Colors.grey.shade400,
                      Colors.grey.shade500,
                    ]
                  : widget.gradientColors,
              begin: widget.gradientBegin,
              end: widget.gradientEnd,
            ),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: isInteractive && !_isPressed
                ? [
                    BoxShadow(
                      color: widget.gradientColors.first.withOpacity(0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isInteractive ? widget.onPressed : null,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              splashColor: Colors.white.withOpacity(0.2),
              highlightColor: Colors.white.withOpacity(0.1),
              child: Container(
                padding: widget.padding ??
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Center(
                  child: widget.isLoading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.icon != null &&
                                widget.iconPosition == IconPosition.left) ...[
                              Icon(
                                widget.icon,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              widget.text,
                              style: widget.textStyle ??
                                  const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                            ),
                            if (widget.icon != null &&
                                widget.iconPosition == IconPosition.right) ...[
                              const SizedBox(width: 8),
                              Icon(
                                widget.icon,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Position enum for icon placement in gradient button
enum IconPosition {
  /// Icon appears to the left of the text
  left,

  /// Icon appears to the right of the text
  right,
}

/// A gradient button with a glassmorphism effect.
///
/// This variant combines the gradient button style with glassmorphism
/// for a more sophisticated, modern look.
///
/// Example usage:
/// ```dart
/// GradientGlassButton(
///   text: 'Explore',
///   gradientColors: [Colors.pink, Colors.orange],
///   onPressed: () => print('Explore pressed'),
/// )
/// ```
class GradientGlassButton extends StatefulWidget {
  /// The text to display on the button
  final String text;

  /// Callback when the button is pressed
  final VoidCallback? onPressed;

  /// Colors for the gradient background
  final List<Color> gradientColors;

  /// Optional icon to display
  final IconData? icon;

  /// Width of the button
  final double? width;

  /// Height of the button
  final double? height;

  /// Border radius of the button
  final double borderRadius;

  /// Opacity of the glass effect (0.0 to 1.0)
  final double opacity;

  /// Border width
  final double borderWidth;

  /// Whether the button is in loading state
  final bool isLoading;

  /// Whether the button is disabled
  final bool isDisabled;

  const GradientGlassButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.gradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    this.icon,
    this.width,
    this.height,
    this.borderRadius = AppTheme.radiusSm,
    this.opacity = 0.8,
    this.borderWidth = 1,
    this.isLoading = false,
    this.isDisabled = false,
  });

  @override
  State<GradientGlassButton> createState() => _GradientGlassButtonState();
}

class _GradientGlassButtonState extends State<GradientGlassButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isInteractive =
        widget.onPressed != null && !widget.isLoading && !widget.isDisabled;
    final reduceMotion = useReducedMotion(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
        width: widget.width,
        height: widget.height ?? 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            colors: widget.isDisabled
                ? [
                    Colors.grey.shade300,
                    Colors.grey.shade400,
                  ]
                : widget.gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: isInteractive && !_isPressed && !reduceMotion
              ? [
                  BoxShadow(
                    color: widget.gradientColors.first.withOpacity(0.18),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(widget.borderRadius - widget.borderWidth),
            border: Border.all(
              color: Colors.white.withOpacity(widget.opacity),
              width: widget.borderWidth,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isInteractive ? widget.onPressed : null,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              splashColor: Colors.white.withOpacity(0.3),
              highlightColor: Colors.white.withOpacity(0.2),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Center(
                  child: widget.isLoading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(
                                widget.icon,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              widget.text,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
