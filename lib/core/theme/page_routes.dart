import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Custom page route with slide up animation
class SlideUpPageRoute<T> extends PageRoute<T> {
  final Widget child;

  SlideUpPageRoute({required this.child});

  @override
  Color get barrierColor => Colors.black54;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => AppTheme.normalAnimation;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    return child;
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return AppTheme.slideUpTransition(context, animation, secondaryAnimation, child);
  }
}

/// Custom page route with slide right animation (new page enters from the left)
class SlideRightPageRoute<T> extends PageRoute<T> {
  final Widget child;

  SlideRightPageRoute({required this.child});

  @override
  Color get barrierColor => Colors.transparent;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => AppTheme.normalAnimation;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    return child;
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return AppTheme.slideRightTransition(context, animation, secondaryAnimation, child);
  }
}

/// Custom page route with fade and scale animation
class FadeScalePageRoute<T> extends PageRoute<T> {
  final Widget child;

  FadeScalePageRoute({required this.child});

  @override
  Color get barrierColor => Colors.black54;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => AppTheme.normalAnimation;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    return child;
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return AppTheme.fadeInTransition(context, animation, secondaryAnimation, child);
  }
}

/// Custom page route with scale animation
class ScalePageRoute<T> extends PageRoute<T> {
  final Widget child;

  ScalePageRoute({required this.child});

  @override
  Color get barrierColor => Colors.black54;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => AppTheme.normalAnimation;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    return child;
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return AppTheme.scaleTransition(context, animation, secondaryAnimation, child);
  }
}

/// Extension method for easy navigation with animations
extension NavigatorExtension on Navigator {
  static Future<T?> pushSlideUp<T>(BuildContext context, Widget page) {
    return Navigator.of(context).push<T>(SlideUpPageRoute(child: page));
  }

  static Future<T?> pushSlideRight<T>(BuildContext context, Widget page) {
    return Navigator.of(context).push<T>(SlideRightPageRoute(child: page));
  }

  static Future<T?> pushFadeScale<T>(BuildContext context, Widget page) {
    return Navigator.of(context).push<T>(FadeScalePageRoute(child: page));
  }

  static Future<T?> pushScale<T>(BuildContext context, Widget page) {
    return Navigator.of(context).push<T>(ScalePageRoute(child: page));
  }
}