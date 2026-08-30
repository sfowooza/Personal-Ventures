import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

/// Sleek page transition builder that applies a slide-from-right + fade +
/// subtle scale transition to all routes on Android.
///
/// Set this in the theme's `pageTransitionsTheme` so every `Navigator.push`
/// call — including plain `MaterialPageRoute` — gets the same sleek effect
/// without needing to change each call site.
///
/// The transition:
/// - **Push (forward)**: new page slides in from the right (Offset(1, 0) → 0)
///   with a fade-in and subtle scale-up (0.92 → 1.0). The outgoing page slides
///   slightly to the left and fades to 70% opacity — a parallax depth effect.
/// - **Pop (back)**: reverse of push. The top page slides right out, the
///   underlying page slides back in from the left.
///
/// The curve is `Curves.easeOutCubic` for a smooth, premium feel.
///
/// Swipe-back gesture: when the user horizontal-drags from the left edge
/// (within 40dp), the top route pops with a drag-following transition.
class SleekPageTransitionsBuilder extends PageTransitionsBuilder {
  const SleekPageTransitionsBuilder();

  static const Duration _duration = Duration(milliseconds: 350);
  static const Curve _curve = Curves.easeOutCubic;
  static const double _edgeDragWidth = 40.0;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // During a swipe-back gesture, route.popGestureInProgress is true.
    // Use a linear curve so the page follows the finger exactly.
    final bool gestureInProgress = route.popGestureInProgress;

    return _SleekTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      gestureInProgress: gestureInProgress,
      child: child,
    );
  }
}

/// The actual transition widget. Separated so it can be used by both the
/// [SleekPageTransitionsBuilder] and the custom [SlideRightPageRoute] etc.
class _SleekTransition extends StatelessWidget {
  const _SleekTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.gestureInProgress,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final bool gestureInProgress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curve = gestureInProgress ? Curves.linear : SleekPageTransitionsBuilder._curve;

    // Primary (incoming) page: slide from right + fade + subtle scale.
    final primaryOffset = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).chain(CurveTween(curve: curve));

    final primaryFade = Tween<double>(begin: 0.0, end: 1.0).chain(
      CurveTween(curve: gestureInProgress ? Curves.linear : Curves.easeOut),
    );

    final primaryScale = Tween<double>(begin: 0.92, end: 1.0).chain(
      CurveTween(curve: curve),
    );

    // Secondary (outgoing) page: slide left + parallax + slight fade.
    final secondaryOffset = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.3, 0.0),
    ).chain(CurveTween(curve: curve));

    final secondaryFade = Tween<double>(begin: 1.0, end: 0.7).chain(
      CurveTween(curve: gestureInProgress ? Curves.linear : Curves.easeOut),
    );

    return SlideTransition(
      position: secondaryAnimation.drive(secondaryOffset),
      child: FadeTransition(
        opacity: secondaryAnimation.drive(secondaryFade),
        child: SlideTransition(
          position: animation.drive(primaryOffset),
          child: FadeTransition(
            opacity: animation.drive(primaryFade),
            child: ScaleTransition(
              scale: animation.drive(primaryScale),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A widget that enables swipe-from-left-edge-to-go-back on any screen.
///
/// Wrap a screen's body with this widget to add iOS-style swipe-back:
/// ```dart
/// SwipeBackGesture(
///   child: YourScreenBody(),
/// )
/// ```
///
/// The gesture detects a horizontal drag starting from the left edge (within
/// 40dp). When the drag passes a threshold (or when the user releases past
/// the midpoint), `Navigator.pop` is called. During the drag, the page
/// follows the finger with a slide + fade.
class SwipeBackGesture extends StatelessWidget {
  const SwipeBackGesture({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  static const double _edgeWidth = 40.0;
  static const double _popThreshold = 0.3;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    final canPop = Navigator.of(context).canPop();
    if (!canPop) return child;

    return _SwipeBackDetector(
      edgeWidth: _edgeWidth,
      popThreshold: _popThreshold,
      child: child,
    );
  }
}

class _SwipeBackDetector extends StatefulWidget {
  const _SwipeBackDetector({
    required this.edgeWidth,
    required this.popThreshold,
    required this.child,
  });

  final double edgeWidth;
  final double popThreshold;
  final Widget child;

  @override
  State<_SwipeBackDetector> createState() => _SwipeBackDetectorState();
}

class _SwipeBackDetectorState extends State<_SwipeBackDetector>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  DragUpdateDetails? _lastDetails;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _dragging = true;
    _controller.value = 0.0;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    final screenWidth = MediaQuery.of(context).size.width;
    final delta = details.delta.dx / screenWidth;
    _controller.value = (_controller.value + delta).clamp(0.0, 1.0);
    _lastDetails = details;
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;

    final velocity = details.primaryVelocity ?? 0;
    final shouldPop = velocity > 200 || _controller.value > widget.popThreshold;

    if (shouldPop) {
      // Animate to 1.0 then pop.
      _controller.animateTo(1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic);
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) Navigator.of(context).maybePop();
      });
    } else {
      // Snap back to 0.
      _controller.animateTo(0.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The page content, shifted right during drag.
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final offset = _controller.value * MediaQuery.of(context).size.width;
            final opacity = 1.0 - (_controller.value * 0.3);
            return Transform.translate(
              offset: Offset(offset, 0),
              child: Opacity(opacity: opacity, child: child),
            );
          },
          child: widget.child,
        ),
        // Edge gesture detector (invisible strip on the left edge).
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: widget.edgeWidth,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: _onHorizontalDragStart,
            onHorizontalDragUpdate: _onHorizontalDragUpdate,
            onHorizontalDragEnd: _onHorizontalDragEnd,
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}
