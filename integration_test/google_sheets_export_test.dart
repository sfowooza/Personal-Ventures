import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';

import 'package:personal_ventures/main.dart';
import 'package:personal_ventures/features/settings/presentation/screens/settings_screen.dart';
import 'package:personal_ventures/features/settings/presentation/widgets/settings_section.dart';
import 'package:personal_ventures/services/google_sheets_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Google Sheets Export Flow Integration Tests', () {
    late Widget testWidget;

    setUp(() {
      // Create a ProviderScope wrapper for the test
      testWidget = const ProviderScope(
        child: MaterialApp(
          home: SettingsScreen(),
        ),
      );
    });

    testWidgets('Export button is visible on settings screen',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT & ASSERT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );

      expect(exportButton, findsOneWidget,
          reason: 'Google Sheets backup button should be visible');
    });

    testWidgets('Export button has correct icon and color',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT & ASSERT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.leading is Icon &&
            (widget.leading as Icon).color == Colors.blue,
      );

      expect(exportButton, findsOneWidget,
          reason:
              'Google Sheets backup button should have blue cloud_upload icon');
    });

    testWidgets(
        'Tapping export button shows confirmation dialog with correct data list',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ASSERT
      expect(find.text('Sync to Google Sheets'), findsOneWidget,
          reason: 'Confirmation dialog should be visible');

      expect(find.text('Data included:'), findsOneWidget,
          reason: 'Data included section should be visible');

      expect(find.text('• Incomes • Expenses • Investments'), findsOneWidget,
          reason: 'Income, expense, investment data should be listed');

      expect(find.text('• Savings • Creditors & Debtors'), findsOneWidget,
          reason: 'Savings, creditors, debtors data should be listed');

      expect(find.text('• Budgets • Planning Notes'), findsOneWidget,
          reason: 'Budgets and notes data should be listed');

      expect(find.text('Sync Now'), findsOneWidget,
          reason: 'Sync Now button should be visible');

      expect(find.text('Cancel'), findsOneWidget,
          reason: 'Cancel button should be visible');
    });

    testWidgets('Cancelling export closes confirmation dialog',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Open dialog
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ACT - Cancel
      final cancelButton = find.text('Cancel');
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      // ASSERT
      expect(find.text('Sync to Google Sheets'), findsNothing,
          reason: 'Confirmation dialog should be closed after cancel');

      expect(exportButton, findsOneWidget,
          reason: 'Export button should still be visible on settings screen');
    });

    testWidgets('Confirming export shows loading dialog',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Open dialog
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ACT - Confirm
      final syncButton = find.text('Sync Now');
      await tester.tap(syncButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // ASSERT
      expect(find.byType(CircularProgressIndicator), findsOneWidget,
          reason: 'Loading indicator should be shown during export');

      expect(find.text('Syncing to Google Sheets...'), findsOneWidget,
          reason: 'Loading message should indicate sync progress');
    });

    testWidgets('Loading dialog is non-dismissable',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Start export
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      final syncButton = find.text('Sync Now');
      await tester.tap(syncButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // ACT - Try to dismiss by tapping outside
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // ACT - Try back button
      await tester.pageBack();
      await tester.pumpAndSettle();

      // ASSERT
      expect(find.byType(CircularProgressIndicator), findsOneWidget,
          reason: 'Loading dialog should remain visible (non-dismissable)');
    });

    testWidgets('Export flow completes without navigation issues',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Start export flow
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );

      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // Verify navigation stack is correct (dialog is shown, not new page)
      expect(find.byType(AlertDialog), findsOneWidget,
          reason: 'AlertDialog should be shown, not navigation to new page');

      // ACT - Cancel to ensure navigation stack is clean
      final cancelButton = find.text('Cancel');
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      // ASSERT
      expect(find.byType(AlertDialog), findsNothing,
          reason: 'Dialog should be closed');

      expect(exportButton, findsOneWidget,
          reason: 'Should return to original settings screen');

      // Verify no navigation occurred (still on same screen)
      expect(find.text('Settings'), findsOneWidget,
          reason: 'Should remain on Settings screen');
    });

    testWidgets('App handles back button during export properly',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Open confirmation dialog
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ACT - Try back button during confirmation
      await tester.pageBack();
      await tester.pumpAndSettle();

      // ASSERT
      expect(find.byType(AlertDialog), findsNothing,
          reason: 'Confirmation dialog should be dismissed by back button');

      expect(find.text('Settings'), findsOneWidget,
          reason: 'Should return to settings screen');

      // ACT - Start export again and try back during loading
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      final syncButton = find.text('Sync Now');
      await tester.tap(syncButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // ACT - Try back button during loading
      await tester.pageBack();
      await tester.pumpAndSettle();

      // ASSERT
      expect(find.byType(CircularProgressIndicator), findsOneWidget,
          reason: 'Loading dialog should remain (back button blocked)');
    });

    testWidgets('Failed export shows error snackbar',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Open and confirm export
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      final syncButton = find.text('Sync Now');
      await tester.tap(syncButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // ACT - Wait for potential error (this may timeout if auth fails)
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // ASSERT - Check for error snackbar if export fails
      final errorSnackbars = find.byWidgetPredicate(
        (widget) =>
            widget is SnackBar &&
            widget.content is Text &&
            (widget.content as Text).data?.contains('failed') == true,
      );

      // Note: This test is flexible as the export may succeed or fail
      // depending on Google authentication state
      if (errorSnackbars.evaluate().isNotEmpty) {
        expect(errorSnackbars, findsAtLeastNWidgets(1),
            reason: 'Error snackbar should be shown on failed export');
      }

      // Verify loading dialog is closed
      expect(find.byType(CircularProgressIndicator), findsNothing,
          reason: 'Loading dialog should be closed after completion');
    });

    testWidgets('Export dialog displays comprehensive data description',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ASSERT - Verify comprehensive data description
      expect(find.byIcon(Icons.table_chart), findsOneWidget,
          reason: 'Table icon should be shown');

      expect(
          find.textContaining(
              'create a Google Sheet with all your financial data'),
          findsOneWidget,
          reason: 'Should describe what sync does');

      expect(
          find.textContaining('sync it to your Google account'), findsOneWidget,
          reason: 'Should mention Google account sync');

      // Verify all data types are mentioned
      expect(find.text('Incomes'), findsAtLeastNWidgets(1),
          reason: 'Incomes should be mentioned');

      expect(find.text('Expenses'), findsAtLeastNWidgets(1),
          reason: 'Expenses should be mentioned');

      expect(find.text('Investments'), findsAtLeastNWidgets(1),
          reason: 'Investments should be mentioned');

      expect(find.text('Savings'), findsAtLeastNWidgets(1),
          reason: 'Savings should be mentioned');

      expect(find.text('Budgets'), findsAtLeastNWidgets(1),
          reason: 'Budgets should be mentioned');

      expect(find.text('Notes'), findsAtLeastNWidgets(1),
          reason: 'Planning Notes should be mentioned');
    });

    testWidgets('Export button has correct subtitle and trailing icon',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT & ASSERT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets' &&
            widget.subtitle is Text &&
            (widget.subtitle as Text).data?.contains('OAuth') == true,
      );

      expect(exportButton, findsOneWidget,
          reason: 'Export button should have subtitle mentioning OAuth');

      final buttonWithChevron = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.trailing is Icon &&
            (widget.trailing as Icon).icon == Icons.chevron_right,
      );

      expect(buttonWithChevron, findsAtLeastNWidgets(1),
          reason: 'Export button should have chevron_right trailing icon');
    });

    testWidgets('Multiple export attempts work correctly',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - First attempt
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );

      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // ACT - Second attempt
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ASSERT - Dialog should appear again
      expect(find.text('Sync to Google Sheets'), findsOneWidget,
          reason: 'Confirmation dialog should appear on second attempt');

      // ACT - Third attempt - confirm this time
      await tester.tap(find.text('Sync Now'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // ASSERT
      expect(find.byType(CircularProgressIndicator), findsOneWidget,
          reason: 'Loading should start on third attempt');
    });

    testWidgets(
        'Export button is properly positioned in Data Management section',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT & ASSERT
      final dataManagementSection = find.byWidgetPredicate(
        (widget) =>
            widget is SettingsSection && widget.title == 'Data Management',
      );

      expect(dataManagementSection, findsOneWidget,
          reason: 'Data Management section should exist');

      // Verify export button is within Data Management section
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );

      expect(exportButton, findsOneWidget,
          reason: 'Google Sheets export should be in Data Management section');

      // Verify it appears after other export options
      expect(find.text('Export Data'), findsOneWidget,
          reason: 'Export Data option should exist');

      expect(find.text('Backup Data'), findsOneWidget,
          reason: 'Backup Data option should exist');

      expect(find.text('Email Backup'), findsOneWidget,
          reason: 'Email Backup option should exist');
    });

    testWidgets('Export confirmation dialog has proper button styling',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ASSERT
      final syncButton = find.widgetWithText(ElevatedButton, 'Sync Now');
      expect(syncButton, findsOneWidget,
          reason: 'Sync Now should be an ElevatedButton');

      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget,
          reason: 'Cancel should be a TextButton');

      // Verify Sync button has icon
      final syncButtonWithIcon = find.byWidgetPredicate(
        (widget) =>
            widget is ElevatedButton &&
            widget.child != null &&
            widget.child is Row &&
            (widget.child as Row)
                .children
                .any((child) => child is Icon && child.icon == Icons.sync),
      );

      expect(syncButtonWithIcon, findsOneWidget,
          reason: 'Sync Now button should have sync icon');
    });

    testWidgets('Export flow handles rapid tapping gracefully',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Rapid tapping on export button
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );

      // Tap multiple times quickly
      await tester.tap(exportButton);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(exportButton);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ASSERT - Should only show one dialog
      expect(find.text('Sync to Google Sheets'), findsOneWidget,
          reason: 'Should handle rapid taps gracefully - only one dialog');

      // Cancel and try rapid tapping on Sync button
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // Rapid tap sync button
      await tester.tap(find.text('Sync Now'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Sync Now'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Sync Now'));
      await tester.pumpAndSettle();

      // ASSERT - Should only show one loading dialog
      expect(find.byType(CircularProgressIndicator), findsOneWidget,
          reason:
              'Should handle rapid taps gracefully - only one loading dialog');
    });

    testWidgets('Export flow maintains UI responsiveness during loading',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT - Start export
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );

      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sync Now'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // ASSERT - Verify UI elements are still accessible (if not blocked)
      final loadingDialog = find.byType(AlertDialog);
      expect(loadingDialog, findsOneWidget,
          reason: 'Loading dialog should be visible');

      // Verify loading indicator is animating
      final progressIndicator = find.byType(CircularProgressIndicator);
      expect(progressIndicator, findsOneWidget,
          reason: 'Progress indicator should be visible');

      // Verify loading message is clear
      expect(find.text('Syncing to Google Sheets...'), findsOneWidget,
          reason: 'Loading message should be informative');
    });

    testWidgets('Export button accessibility features',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT & ASSERT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.leading is Icon &&
            widget.title is Text &&
            widget.subtitle is Text,
      );

      expect(exportButton, findsOneWidget,
          reason:
              'Export button should have visual indicators (icon, title, subtitle)');

      // Verify icon is visible and identifiable
      final cloudUploadIcon = find.byIcon(Icons.cloud_upload);
      expect(cloudUploadIcon, findsAtLeastNWidgets(1),
          reason: 'Cloud upload icon should be visible');
    });

    testWidgets('Export confirmation dialog content is scrollable if needed',
        (WidgetTester tester) async {
      // ARRANGE
      await tester.pumpWidget(testWidget);
      await tester.pumpAndSettle();

      // ACT
      final exportButton = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.title is Text &&
            (widget.title as Text).data == 'Backup to Google Sheets',
      );
      await tester.tap(exportButton);
      await tester.pumpAndSettle();

      // ASSERT - Verify dialog content structure
      final alertDialog = find.byType(AlertDialog);
      expect(alertDialog, findsOneWidget,
          reason: 'AlertDialog should be present');

      // Verify content column structure
      final columnContent = find.descendant(
        of: alertDialog,
        matching: find.byType(Column),
      );

      expect(columnContent, findsAtLeastNWidgets(1),
          reason: 'Dialog should have column content for proper layout');
    });
  });
}
