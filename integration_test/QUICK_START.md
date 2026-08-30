# Quick Start Guide - Google Sheets Export Integration Tests

## Prerequisites Checklist

Before running the integration tests, ensure you have:

- [ ] Flutter SDK installed (run `flutter doctor` to verify)
- [ ] Physical Android device or emulator connected (run `flutter devices` to check)
- [ ] Dependencies installed (run `flutter pub get`)
- [ ] Google account configured on your test device (optional, for full test coverage)

## Setup Steps

1. **Navigate to project directory**
   ```bash
   cd /media/avodahdevops/7DBE-F4CB10/flutter_apps/IncomeExpenseTracker
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Verify connected devices**
   ```bash
   flutter devices
   ```
   You should see at least one connected device.

4. **Compile and run tests**
   ```bash
   flutter test integration_test/google_sheets_export_test.dart
   ```

## Running Tests

### Quick Test (Recommended First Run)
```bash
flutter test integration_test/google_sheets_export_test.dart
```

### Verbose Output (For Debugging)
```bash
flutter test integration_test/google_sheets_export_test.dart --reporter=expanded
```

### Run Specific Test
```bash
flutter test integration_test/google_sheets_export_test.dart --name="Export button is visible"
```

### Run on Specific Device
```bash
# First get your device ID
flutter devices

# Then run tests on that device
flutter test -d <device_id> integration_test/google_sheets_export_test.dart
```

## Understanding Test Results

### Successful Run
```
✓ Export button is visible on settings screen
✓ Export button has correct icon and color
✓ Tapping export button shows confirmation dialog with correct data list
✓ Canceling export closes confirmation dialog
✓ Confirming export shows loading dialog
✓ Loading dialog is non-dismissable
✓ Export flow completes without navigation issues
✓ App handles back button during export properly
✓ Failed export shows error snackbar
✓ Export dialog displays comprehensive data description
✓ Export button has correct subtitle and trailing icon
✓ Multiple export attempts work correctly
✓ Export button is properly positioned in Data Management section
✓ Export confirmation dialog has proper button styling
✓ Export flow handles rapid tapping gracefully
✓ Export flow maintains UI responsiveness during loading
✓ Export button accessibility features
✓ Export confirmation dialog content is scrollable if needed

All tests passed!
```

### Common Issues and Solutions

#### Issue: "No devices connected"
**Solution**: Connect a physical device or start an emulator
```bash
# Start Android emulator
emulator -avd <emulator_name>

# Or connect physical device
flutter devices
```

#### Issue: "Target of URI doesn't exist"
**Solution**: Install dependencies
```bash
flutter pub get
```

#### Issue: Tests timeout during Google authentication
**Solution**: This is expected in some environments. The tests verify UI behavior and handle authentication failures gracefully.

#### Issue: "Widget not found" errors
**Solution**: The UI structure may have changed. Update the widget finders in the test file.

## Test Categories

The integration tests cover 4 main categories:

1. **Export Flow Tests** (5 tests) - Complete user journey testing
2. **UI Component Tests** (9 tests) - Individual element verification
3. **Navigation Tests** (2 tests) - Navigation behavior testing
4. **Edge Case Tests** (3 tests) - Non-obvious scenario testing

## File Structure

```
integration_test/
├── google_sheets_export_test.dart  # Main test file (644 lines, 19 tests)
├── test_helper.dart                 # Test utilities and helpers
├── README.md                        # Detailed test documentation
├── TEST_PLAN.md                     # Complete test plan with 19 test cases
└── QUICK_START.md                   # This file
```

## Test Coverage Summary

- **Total Test Cases**: 19
- **Test Categories**: 4
- **Lines of Code**: 762 (all Dart files)
- **Estimated Runtime**: 2-5 minutes

## Key Test Scenarios

### Happy Path
- User taps export button
- Confirmation dialog appears
- User confirms export
- Loading dialog shows
- Export completes (success or error handled)

### Edge Cases
- Rapid button tapping
- Multiple sequential exports
- Back button during different states
- Network/authentication failures
- UI responsiveness during async operations

## Next Steps

1. **Run all tests**: `flutter test integration_test/google_sheets_export_test.dart`
2. **Review results**: Check for any failing tests
3. **Debug failures**: Use `--reporter=expanded` for detailed output
4. **Fix issues**: Update test finders or UI if structure changed
5. **Document changes**: Update TEST_PLAN.md if test cases change

## Additional Resources

- **Full Documentation**: See `README.md`
- **Test Plan**: See `TEST_PLAN.md` for detailed test cases
- **Test Utilities**: See `test_helper.dart` for reusable functions
- **Flutter Testing**: https://flutter.dev/docs/cookbook/testing/integration/introduction

## Support

If you encounter issues:
1. Check the Flutter doctor output: `flutter doctor`
2. Verify device connection: `flutter devices`
3. Review error messages carefully
4. Consult the README.md for troubleshooting

---

**Test Framework**: Flutter Integration Test
**Last Updated**: May 24, 2026
**Version**: 1.0