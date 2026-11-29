import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../animations/animation_utils.dart';

/// A circular progress widget with animated stroke, center text, and gradient support.
///
/// Perfect for displaying progress percentages, goal tracking, or circular statistics.
///
/// Example usage:
/// ```dart
/// ProgressCircle(
///   progress: 0.75,
///   centerText: '75%',
///   gradientColors: [Colors.blue, Colors.purple],
/// )
/// ```
class ProgressCircle extends StatefulWidget {
  /// Progress value (0.0 to 1.0)
  final double progress;

  /// Text to display in the center
  final String? centerText;

  /// Optional widget to display in the center (overrides centerText)
  final Widget? centerWidget;

  /// Colors for the progress stroke gradient
  final List<Color> gradientColors;

  /// Color of the background circle
  final Color? backgroundColor;

  /// Width of the progress stroke
  final double strokeWidth;

  /// Size of the circle
  final double size;

  /// Border radius of the container
  final double borderRadius;

  /// Text style for the center text
  final TextStyle? centerTextStyle;

  /// Duration of the progress animation
  final Duration animationDuration;

  /// Curve for the animation
  final Curve animationCurve;

  /// Starting angle for the progress (in degrees, 0 is top)
  final double startAngle;

  /// Whether to show the background circle
  final bool showBackground;

  /// Optional shadow effect
  final bool showShadow;

  /// Shadow color
  final Color? shadowColor;

  /// Shadow blur radius
  final double shadowBlur;

  const ProgressCircle({
    super.key,
    required this.progress,
    this.centerText,
    this.centerWidget,
    this.gradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    this.backgroundColor,
    this.strokeWidth = 8,
    this.size = 120,
    this.borderRadius = 8,
    this.centerTextStyle,
    this.animationDuration = const Duration(milliseconds: 1200),
    this.animationCurve = Curves.easeOutCubic,
    this.startAngle = -90,
    this.showBackground = true,
    this.showShadow = false,
    this.shadowColor,
    this.shadowBlur = 8,
  });

  @override
  State<ProgressCircle> createState() => _ProgressCircleState();
}

class _ProgressCircleState extends State<ProgressCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _progressAnimation =
        Tween<double>(begin: 0.0, end: widget.progress).animate(
      CurvedAnimation(
        parent: _controller,
        curve: widget.animationCurve,
      ),
    );

    // MediaQuery is not available in initState; defer to didChangeDependencies.
  }

  bool _animationStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationStarted) return;
    _animationStarted = true;
    // Reduced motion: jump straight to the measured value.
    if (useReducedMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(ProgressCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _progressAnimation =
          Tween<double>(begin: _progressAnimation.value, end: widget.progress)
              .animate(
        CurvedAnimation(
          parent: _controller,
          curve: widget.animationCurve,
        ),
      );
      if (useReducedMotion(context)) {
        _controller.value = 1;
      } else {
        _controller.reset();
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBackgroundColor =
        widget.backgroundColor ?? theme.colorScheme.surface.withOpacity(0.1);
    final effectiveShadowColor =
        widget.shadowColor ?? widget.gradientColors.first;

    return AnimatedBuilder(
      animation: _progressAnimation,
      builder: (context, child) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            children: [
              // Background circle
              if (widget.showBackground)
                CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _CircleBackgroundPainter(
                    color: effectiveBackgroundColor,
                    strokeWidth: widget.strokeWidth,
                  ),
                ),
              // Progress circle
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _ProgressPainter(
                  progress: _progressAnimation.value,
                  gradientColors: widget.gradientColors,
                  strokeWidth: widget.strokeWidth,
                  startAngle: widget.startAngle,
                  showShadow: widget.showShadow,
                  shadowColor: effectiveShadowColor,
                  shadowBlur: widget.shadowBlur,
                ),
              ),
              // Center content
              if (widget.centerWidget != null)
                Center(child: widget.centerWidget)
              else if (widget.centerText != null)
                Center(
                  child: Text(
                    widget.centerText!,
                    style: widget.centerTextStyle ??
                        theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
            ],
          ),
        );
      },
    ).animate().fadeIn(duration: const Duration(milliseconds: 300));
  }
}

/// Painter for the background circle
class _CircleBackgroundPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  _CircleBackgroundPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_CircleBackgroundPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Painter for the progress circle with gradient and shadow
class _ProgressPainter extends CustomPainter {
  final double progress;
  final List<Color> gradientColors;
  final double strokeWidth;
  final double startAngle;
  final bool showShadow;
  final Color shadowColor;
  final double shadowBlur;

  _ProgressPainter({
    required this.progress,
    required this.gradientColors,
    required this.strokeWidth,
    required this.startAngle,
    required this.showShadow,
    required this.shadowColor,
    required this.shadowBlur,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Create gradient
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = SweepGradient(
      startAngle: (startAngle * math.pi) / 180,
      endAngle: ((startAngle + 360) * math.pi) / 180,
      colors: gradientColors,
      transform: const GradientRotation(math.pi * 1.5),
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (showShadow) {
      paint
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowBlur)
        ..color = shadowColor;
    }

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      (startAngle * math.pi) / 180,
      sweepAngle,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.gradientColors != gradientColors ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.startAngle != startAngle;
  }
}

/// A compact progress circle variant with percentage display.
///
/// Perfect for small spaces or when you need multiple progress indicators.
///
/// Example usage:
/// ```dart
/// CompactProgressCircle(
///   progress: 0.6,
///   size: 60,
///   strokeWidth: 6,
///   gradientColors: [Colors.green, Colors.teal],
/// )
/// ```
class CompactProgressCircle extends StatelessWidget {
  /// Progress value (0.0 to 1.0)
  final double progress;

  /// Size of the circle
  final double size;

  /// Width of the progress stroke
  final double strokeWidth;

  /// Colors for the progress stroke gradient
  final List<Color> gradientColors;

  /// Color of the background circle
  final Color? backgroundColor;

  /// Duration of the progress animation
  final Duration animationDuration;

  const CompactProgressCircle({
    super.key,
    required this.progress,
    this.size = 60,
    this.strokeWidth = 6,
    this.gradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    this.backgroundColor,
    this.animationDuration = const Duration(milliseconds: 1200),
  });

  @override
  Widget build(BuildContext context) {
    return ProgressCircle(
      progress: progress,
      size: size,
      strokeWidth: strokeWidth,
      gradientColors: gradientColors,
      backgroundColor: backgroundColor,
      animationDuration: animationDuration,
      centerText: '${(progress * 100).toInt()}%',
      centerTextStyle: TextStyle(
        fontSize: size / 5,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

/// A circular progress indicator with goal tracking visualization.
///
/// This variant includes a target value and shows progress towards that goal.
///
/// Example usage:
/// ```dart
/// GoalProgressCircle(
///   current: 750,
///   target: 1000,
///   label: 'Savings Goal',
///   prefix: '\$',
///   gradientColors: [Colors.amber, Colors.orange],
/// )
/// ```
class GoalProgressCircle extends StatelessWidget {
  /// Current value
  final double current;

  /// Target goal value
  final double target;

  /// Label to display
  final String? label;

  /// Prefix for values (e.g., currency symbol)
  final String? prefix;

  /// Colors for the progress stroke gradient
  final List<Color> gradientColors;

  /// Size of the circle
  final double size;

  /// Width of the progress stroke
  final double strokeWidth;

  /// Label text style
  final TextStyle? labelStyle;

  /// Value text style
  final TextStyle? valueStyle;

  const GoalProgressCircle({
    super.key,
    required this.current,
    required this.target,
    this.label,
    this.prefix,
    this.gradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    this.size = 120,
    this.strokeWidth = 8,
    this.labelStyle,
    this.valueStyle,
  });

  double get progress => target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProgressCircle(
          progress: progress,
          size: size,
          strokeWidth: strokeWidth,
          gradientColors: gradientColors,
          centerWidget: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${prefix ?? ''}${current.toStringAsFixed(0)}',
                style: valueStyle ??
                    theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (label != null) ...[
                const SizedBox(height: 4),
                Text(
                  label!,
                  style: labelStyle ??
                      theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
