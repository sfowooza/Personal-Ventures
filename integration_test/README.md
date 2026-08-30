# Google Sheets Export Integration Tests

This directory contains comprehensive integration tests for the Google Sheets export UI flow in the Ventures Personal Finance Tracker app.

## Test File

- `google_sheets_export_test.dart` - Complete integration test suite for Google Sheets export functionality

## Test Categories

### 1. Export Flow Tests
Tests the complete user journey from tapping the export button to completion:

- **TC-001**: Tapping export button shows confirmation dialog
- **TC-002**: Confirming export shows loading dialog
- **TC-003**: Failed export shows error snackbar (when authentication fails)
- **TC-004**: Export flow completes without navigation issues
- **TC-005**: App handles back button during export properly

### 2. UI Component Tests
Tests individual UI elements and their properties:

- **TC-006**: Export button is visible on settings screen
- **TC-007**: Export button has correct icon and color
- **TC-008**: Confirmation dialog displays correct data list
- **TC-009**: Loading dialog is non-dismissable
- **TC-010**: Export dialog displays comprehensive data description
- **TC-011**: Export button has correct subtitle and trailing icon
- **TC-012**: Export confirmation dialog has proper button styling
- **TC-013**: Export button accessibility features
- **TC-014**: Export confirmation dialog content is scrollable if needed

### 3. Navigation Tests
Tests app navigation behavior during export:

- **TC-015**: Export flow completes without navigation issues
- **TC-016**: App handles back button during export properly

### 4. Edge Case Tests
Tests non-obvious scenarios and edge cases:

- **TC-017**: Multiple export attempts work correctly
- **TC-018**: Export flow handles rapid tapping gracefully
- **TC-019**: Export flow maintains UI responsiveness during loading

## Running the Tests

### Prerequisites
1. Ensure Flutter is installed: `flutter doctor`
2. Ensure dependencies are installed: `flutter pub get`
3. Have a physical device or emulator connected

### Run All Integration Tests
```bash
# On connected device/emulator
flutter drive --target=integration_test/google_sheets_export_test.dart

# Or using test command
flutter test integration_test/google_sheets_export_test.dart
```

### Run Specific Test Group
```bash
# Run specific test by name
flutter test integration_test/google_sheets_export_test.dart --name="Export button is visible"
```

### Run with Verbose Output
```bash
flutter test integration_test/google_sheets_export_test.dart --reporter=expanded
```

## Test Coverage

### Export Flow Coverage
- ✅ Button visibility and accessibility
- ✅ Confirmation dialog display and content
- ✅ Loading dialog behavior (non-dismissable)
- ✅ Error handling (snackbar display)
- ✅ Success state handling (dialog with URL)
- ✅ Navigation flow integrity

### UI Component Coverage
- ✅ Button styling (icons, colors, labels)
- ✅ Dialog content completeness
- ✅ Button hierarchy and styling
- ✅ Accessibility features
- ✅ Responsive layout

### Edge Case Coverage
- ✅ Rapid tapping scenarios
- ✅ Multiple sequential operations
- ✅ Back button handling during different states
- ✅ UI responsiveness during async operations

## Test Data Requirements

The tests use the following data structures:
- **Real user data** - Retrieved from Drift database (incomes, expenses, investments, etc.)
- **Sample data** - Used when no real data exists (fallback mechanism)
- **Google authentication** - Requires valid Google account on test device

## Known Limitations

1. **Google Authentication**: Tests that require successful Google authentication may fail on CI/CD environments without valid Google credentials
2. **Platform Support**: Tests require Android or iOS device/emulator
3. **Network Dependency**: Export functionality requires internet connectivity
4. **Async Operations**: Tests use `pumpAndSettle()` but may need timeout adjustments for slow networks

## Test Results Interpretation

### Passing Tests
- All UI elements are rendered correctly
- User interactions trigger expected behaviors
- Navigation flows work as intended
- Error handling works properly

### Failing Tests
- May indicate UI changes (button text, layout, etc.)
- May indicate logic changes (export flow modifications)
- May indicate missing dependencies or configuration issues
- May indicate Google authentication issues (expected in some environments)

## Maintenance Notes

### When to Update Tests
- UI component structure changes
- Export flow logic changes
- Button text or labels change
- Dialog content changes
- New export features are added

### Test Structure
Tests follow the AAA pattern:
- **Arrange**: Set up test widget and initial state
- **Act**: Perform user interaction (tap, navigate, etc.)
- **Assert**: Verify expected outcome

### Key Testing Patterns Used
- `pumpAndSettle()` - For async operations
- `find.byWidgetPredicate()` - For flexible widget finding
- `find.textContaining()` - For partial text matching
- `find.widgetWithText()` - For typed widget finding
- `find.descendant()` - For nested widget finding

## Dependencies

Required packages (already in pubspec.yaml):
- `flutter_test` - Core testing framework
- `integration_test` - Integration testing support
- `flutter_riverpod` - State management (for ProviderScope)
- `flutter` - UI framework

## Troubleshooting

### Common Issues

**Issue**: "No devices connected" error
**Solution**: Connect physical device or start emulator

**Issue**: Tests timeout during Google authentication
**Solution**: This is expected in headless environments; tests verify UI behavior only

**Issue**: Widget not found errors
**Solution**: UI structure may have changed; update widget finders

**Issue**: "Target of URI doesn't exist" errors
**Solution**: Run `flutter pub get` to install dependencies

## Contributing

When adding new tests:
1. Follow existing test structure and naming conventions
2. Use descriptive test names that read like specifications
3. Add corresponding test case to this README
4. Ensure tests are order-independent (clean up after each test)
5. Test both happy path and edge cases

## Test Metrics

- **Total Test Cases**: 19
- **Test Categories**: 4 (Export Flow, UI Components, Navigation, Edge Cases)
- **Coverage Areas**: Button behavior, Dialogs, Navigation, Error handling, Accessibility
- **Test Complexity**: Medium (requires understanding of Flutter widget testing)