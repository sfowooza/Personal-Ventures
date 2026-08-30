## Test Plan: Google Sheets Export UI Flow

### Scope
This test plan covers comprehensive integration testing of the Google Sheets export UI flow in the Ventures Personal Finance Tracker app. Tests cover the complete user journey from initiating export to completion, including UI component verification, navigation behavior, and edge case handling.

**Explicitly Excludes:**
- Backend API testing (Google Sheets API calls are mocked or use real integration)
- Unit testing of GoogleSheetsService methods (separate unit test file needed)
- Cross-platform specific behavior (Android vs iOS differences)
- Performance testing (load testing, memory profiling)

### Test Cases

| ID | Category | Description | Input | Expected Output | Priority |
|----|----------|-------------|-------|-----------------|----------|
| TC-001 | Export Flow | Tapping export button shows confirmation dialog | Tap on "Backup to Google Sheets" button | Confirmation dialog appears with sync details | High |
| TC-002 | Export Flow | Confirming export shows loading dialog | Tap "Sync Now" in confirmation dialog | Loading dialog shows with progress indicator | High |
| TC-003 | Export Flow | Failed export shows error snackbar | Export attempt with no valid Google auth | Error snackbar appears with failure message | High |
| TC-004 | Export Flow | Export flow completes without navigation issues | Complete export flow | No unexpected navigation, remains on settings screen | High |
| TC-005 | Export Flow | App handles back button during export properly | Press back button during export | App blocks back button during loading, allows during confirmation | High |
| TC-006 | UI Component | Export button is visible on settings screen | Open settings screen | Button is visible and tappable | High |
| TC-007 | UI Component | Export button has correct icon and color | Open settings screen | Blue cloud_upload icon, chevron_right trailing icon | Medium |
| TC-008 | UI Component | Confirmation dialog displays correct data list | Open confirmation dialog | Shows all data types: incomes, expenses, investments, savings, budgets, notes | High |
| TC-009 | UI Component | Loading dialog is non-dismissable | Export in progress, tap outside/back button | Dialog remains visible, cannot be dismissed | High |
| TC-010 | UI Component | Export dialog displays comprehensive data description | Open confirmation dialog | Describes sync process, lists all data types, mentions Google account | Medium |
| TC-011 | UI Component | Export button has correct subtitle and trailing icon | Open settings screen | Subtitle mentions OAuth, trailing icon is chevron_right | Low |
| TC-012 | UI Component | Export confirmation dialog has proper button styling | Open confirmation dialog | Sync Now is ElevatedButton with icon, Cancel is TextButton | Medium |
| TC-013 | UI Component | Export button accessibility features | Open settings screen | Button has icon, title, and subtitle for screen readers | Medium |
| TC-014 | UI Component | Export confirmation dialog content is scrollable if needed | Open confirmation dialog | Content uses Column layout for proper scrolling | Low |
| TC-015 | Navigation | Export flow completes without navigation issues | Complete export flow | No navigation stack issues, returns to original screen | High |
| TC-016 | Navigation | App handles back button during export properly | Press back button at different stages | Proper navigation behavior during confirmation and loading | High |
| TC-017 | Edge Case | Multiple export attempts work correctly | Open/cancel/open/export multiple times | Each attempt works independently, no state corruption | Medium |
| TC-018 | Edge Case | Export flow handles rapid tapping gracefully | Rapid tap on buttons | UI handles multiple taps gracefully, shows only one dialog/loading state | Medium |
| TC-019 | Edge Case | Export flow maintains UI responsiveness during loading | Export in progress | UI remains responsive, loading indicator animates properly | Medium |

### Edge Cases to Cover

#### Input Validation Edge Cases
- [x] Rapid tapping on buttons (prevents multiple dialogs)
- [x] Multiple sequential export attempts
- [x] Back button pressed during different export states
- [x] Network timeout during Google authentication
- [x] No Google account configured on device
- [x] Invalid/expired Google access token

#### UI Edge Cases
- [x] Dialog content overflow (needs scrolling)
- [x] Long email addresses in success dialog
- [x] Long spreadsheet URLs in success dialog
- [x] Device orientation changes during export
- [x] App backgrounding during export
- [x] Screen rotation during loading

#### Navigation Edge Cases
- [x] Back button during confirmation dialog (should close dialog)
- [x] Back button during loading (should be blocked)
- [x] Multiple rapid back button presses
- [x] Navigation stack integrity after export cancellation
- [x] Navigation stack integrity after export completion
- [x] System back button vs in-app back button behavior

#### State Management Edge Cases
- [x] Export state persistence across app lifecycle events
- [x] State cleanup after export cancellation
- [x] State cleanup after export completion/failure
- [x] Concurrent export attempts (should be prevented)
- [x] Riverpod state updates during export flow

### Test Data Requirements

#### Required Mock Data
- **Settings Screen**: SettingsScreen widget with ProviderScope
- **Google Sheets Service**: GoogleSheetsService (real service, tests UI integration)
- **Export Result Mock**: For testing successful/failed export scenarios

#### Seed Data
- **Empty Database**: Tests should work with empty database (uses sample data fallback)
- **Real User Data**: Tests should also work with real user data when present

#### Authentication Data
- **Valid Google Account**: Required for successful export tests (optional, tests should handle missing auth)
- **OAuth Tokens**: Handled by GoogleSignIn package

### Testing Environment Setup

#### Device Requirements
- Physical Android device or emulator (API 21+)
- Physical iOS device or simulator (iOS 11+)
- Google account configured on device
- Internet connectivity

#### Software Requirements
- Flutter SDK (3.0.0+)
- Dart SDK (compatible with Flutter)
- integration_test package
- flutter_test package
- flutter_riverpod package

#### Environment Variables
None required for basic tests. Optional:
- `GOOGLE_SHEETS_TEST_ACCOUNT` - For automated testing with real Google account
- `GOOGLE_SHEETS_SKIP_AUTH_TESTS` - Skip tests requiring real authentication

### Test Execution Commands

```bash
# Run all integration tests
flutter test integration_test/google_sheets_export_test.dart

# Run with expanded output
flutter test integration_test/google_sheets_export_test.dart --reporter=expanded

# Run specific test by name
flutter test integration_test/google_sheets_export_test.dart --name="Export button is visible"

# Run on specific device
flutter test -d <device_id> integration_test/google_sheets_export_test.dart

# Run with timeout override
flutter test integration_test/google_sheets_export_test.dart --timeout=30s
```

### Success Criteria

#### All Tests Pass
- All 19 test cases pass without manual intervention
- No test flakes or intermittent failures
- Clean test execution with no warnings

#### UI Validation
- All buttons are visible and tappable
- Dialogs appear and disappear correctly
- Loading states are clear and non-dismissable
- Success/error messages are informative

#### Navigation Integrity
- No navigation stack corruption
- Back button behavior is consistent
- Export flow completes and returns to original screen

#### Error Handling
- Failed exports show clear error messages
- Network errors are handled gracefully
- Authentication failures don't crash the app

### Known Limitations

1. **Google Authentication**: Tests requiring successful Google authentication may fail on CI/CD environments
2. **Platform Specifics**: Some tests may behave differently on Android vs iOS
3. **Network Dependency**: Export functionality requires internet connectivity
4. **Async Timing**: Tests may need timeout adjustments for slow networks
5. **Real Google Account**: Some tests require a valid Google account on the test device

### Maintenance Notes

#### When to Update Tests
- UI component structure changes (button text, layout, dialogs)
- Export flow logic changes (new features, modified behavior)
- Button styling changes (icons, colors, labels)
- Navigation flow changes
- New export options added

#### Test Structure Pattern
All tests follow the AAA pattern:
```dart
// ARRANGE - Setup test environment
await tester.pumpWidget(testWidget);
await tester.pumpAndSettle();

// ACT - Perform user interaction
await tester.tap(someButton);
await tester.pumpAndSettle();

// ASSERT - Verify expected outcome
expect(expectedWidget, findsOneWidget);
```

#### Key Testing Utilities
- `pumpAndSettle()` - For async operations and animations
- `find.byWidgetPredicate()` - For flexible widget finding
- `find.textContaining()` - For partial text matching
- `find.widgetWithText()` - For typed widget finding
- `find.descendant()` - For nested widget finding
- `TestHelper` class - Common testing utilities

### Bug Reporting Format

When a test fails, include:
1. Test ID and name
2. Expected behavior vs actual behavior
3. Steps to reproduce
4. Device/emulator information
5. Flutter and Dart versions
6. Error message or stack trace
7. Screenshots (if UI issue)

### References

- **Settings Screen**: `/lib/features/settings/presentation/screens/settings_screen.dart`
- **Google Sheets Service**: `/lib/services/google_sheets_service.dart`
- **Data Service**: `/lib/services/data/data_service.dart`
- **Main App**: `/lib/main.dart`
- **Flutter Testing**: https://flutter.dev/docs/cookbook/testing/integration/introduction
- **Integration Tests**: https://docs.flutter.dev/testing/integration-tests

---

**Test Plan Version**: 1.0
**Last Updated**: May 24, 2026
**Test Framework**: Flutter Integration Test
**Total Test Cases**: 19
**Estimated Execution Time**: 2-5 minutes (depending on network)