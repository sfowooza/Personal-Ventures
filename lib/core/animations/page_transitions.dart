import 'package:flutter/material.dart';
import 'animation_utils.dart';

/// ─────────────────────────────────────────────────────────────
/// Custom page route transitions for the Ventures app.
///
/// These complement the existing routes in `page_routes.dart`.
/// ─────────────────────────────────────────────────────────────

/// Slide-from-bottom route — ideal for modals, sheets, and detail views.
///
/// The new page slides up from the bottom with a fade, while the
/// outgoing page remains visible behind (barrier).
class SlideFromBottomRoute<T> extends PageRoute<T> {
  final Widget child;

  SlideFromBottomRoute({required this.child});

  @override
  Color get barrierColor => Colors.black38;

  @override
  String? get barrierLabel => 'Close';

  @override
  bool get maintainState => true;

  @override
  bool get opaque => false;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 350);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (useReducedMotion(context)) return child;

    final curve = CurvedAnimation(
      parent: animation,
      curve: kDefaultAnimCurve,
      reverseCurve: Curves.easeInCubic,
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.3),
        end: Offset.zero,
      ).animate(curve),
      child: FadeTransition(
        opacity: curve,
        child: child,
      ),
    );
  }
}

/// Fade-scale route — ideal for main navigation transitions.
///
/// Incoming page fades in + scales from 92% to 100%.
/// Outgoing page fades out + slides slightly left.
class FadeScalePageRoute<T> extends PageRoute<T> {
  final Widget child;

  FadeScalePageRoute({required this.child});

  @override
  Color get barrierColor => Colors.black26;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 350);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (useReducedMotion(context)) return child;

    final primary = CurvedAnimation(
      parent: animation,
      curve: kDefaultAnimCurve,
      reverseCurve: Curves.easeInCubic,
    );

    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: kDefaultAnimCurve,
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.1, 0),
      ).animate(secondary),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1.0, end: 0.7).animate(secondary),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(primary),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(primary),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Shared-axis route — ideal for related content navigation
/// (list → detail, step → step).
///
/// Horizontal slide with parallax effect on outgoing page.
class SharedAxisPageRoute<T> extends PageRoute<T> {
  final Widget child;

  /// true = left-to-right (drilling in), false = right-to-left (going back).
  final bool forward;

  SharedAxisPageRoute({required this.child, this.forward = true});

  @override
  Color get barrierColor => Colors.transparent;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 350);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (useReducedMotion(context)) return child;

    final primary = CurvedAnimation(
      parent: animation,
      curve: kDefaultAnimCurve,
      reverseCurve: Curves.easeInCubic,
    );

    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: kDefaultAnimCurve,
    );

    final dir = forward ? 1.0 : -1.0;

    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset.zero,
        end: Offset(dir * -0.15, 0),
      ).animate(secondary),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1.0, end: 0.6).animate(secondary),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(dir * 0.3, 0),
            end: Offset.zero,
          ).animate(primary),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(primary),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────
/// Convenience navigation helpers
/// ─────────────────────────────────────────────────────────────

extension AnimatedNavigation on NavigatorState {
  /// Push with a slide-from-bottom transition.
  Future<T?> pushSlideFromBottom<T>(Widget page) {
    return push<T>(SlideFromBottomRoute<T>(child: page));
  }

  /// Push with a fade-scale transition.
  Future<T?> pushFadeScale<T>(Widget page) {
    return push<T>(FadeScalePageRoute<T>(child: page));
  }

  /// Push with a shared-axis (left-to-right) transition.
  Future<T?> pushSharedAxis<T>(Widget page, {bool forward = true}) {
    return push<T>(SharedAxisPageRoute<T>(child: page, forward: forward));
  }
}
