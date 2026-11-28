import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Helper utilities for integration tests
class TestHelper {
  /// Creates a ProviderScope wrapper widget for testing Riverpod widgets
  static Widget createTestWidget({
    required Widget child,
    List<Override> overrides = const [],
  }) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        home: child,
      ),
    );
  }

  /// Finds a widget by checking if it matches all provided predicates
  static Finder findWidgetWithPredicates(
      List<bool Function(Widget)> predicates) {
    return find.byWidgetPredicate(
        (widget) => predicates.every((predicate) => predicate(widget)));
  }

  /// Waits for a specific condition to be true with timeout
  static Future<void> waitForCondition(
    bool Function() condition, {
    Duration timeout = const Duration(seconds: 10),
    Duration checkInterval = const Duration(milliseconds: 100),
  }) async {
    final startTime = DateTime.now();

    while (DateTime.now().difference(startTime) < timeout) {
      if (condition()) {
        return;
      }
      await Future.delayed(checkInterval);
    }

    throw TimeoutException('Condition not met within $timeout');
  }

  /// Taps a widget safely with error handling
  static Future<void> safeTap(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    try {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    } catch (e) {
      if (e is TestFailure) {
        throw TestFailure('Failed to tap widget: ${finder.description}');
      }
      rethrow;
    }
  }

  /// Checks if a snackbar is visible with specific text
  static bool isSnackbarVisibleWithText(WidgetTester tester, String text) {
    final snackbarFinder = find.byType(SnackBar);
    if (snackbarFinder.evaluate().isEmpty) {
      return false;
    }

    final textFinder = find.descendant(
      of: snackbarFinder,
      matching: find.text(text),
    );
    return textFinder.evaluate().isNotEmpty;
  }

  /// Gets text content from a widget
  static String? getTextFromWidget(Widget widget) {
    if (widget is Text) {
      return widget.data;
    }
    return null;
  }

  /// Checks if a widget has specific icon
  static bool hasIcon(Widget widget, IconData expectedIcon) {
    if (widget is Icon) {
      return widget.icon == expectedIcon;
    }
    return false;
  }

  /// Checks if a widget has specific color
  static bool hasColor(Widget widget, Color expectedColor) {
    if (widget is Icon) {
      return widget.color == expectedColor;
    }
    if (widget is Material) {
      return widget.color == expectedColor;
    }
    return false;
  }
}

/// Custom exception for test timeouts
class TimeoutException implements Exception {
  final String message;
  TimeoutException(this.message);

  @override
  String toString() => 'TimeoutException: $message';
}

/// Custom test failure for better error messages
class TestFailure extends AssertionError {
  final String message;
  TestFailure(this.message);

  @override
  String toString() => 'TestFailure: $message';
}
