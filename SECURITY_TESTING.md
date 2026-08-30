# Security Testing Guide

## Overview
This document provides comprehensive testing instructions for the security fixes implemented in the Google Sheets export functionality.

## Pre-Test Setup

### 1. Environment Configuration Setup

#### Test Case 1: Missing Configuration (Negative Test)
**Objective:** Verify app handles missing OAuth configuration gracefully.

**Steps:**
1. Ensure no `.env` file exists
2. Don't use `--dart-define` when building
3. Try to export to Google Sheets

**Expected Results:**
- App should show clear error message about missing configuration
- Should not crash or show stack traces to user
- Error message should guide user to configuration

**Pass Criteria:** App shows user-friendly error without crashing.

#### Test Case 2: Valid .env Configuration (Positive Test)
**Objective:** Verify app works with proper .env configuration.

**Steps:**
1. Copy `.env.example` to `.env`
2. Add valid Google OAuth Client ID to `.env`
3. Build and run the app
4. Try to export to Google Sheets

**Expected Results:**
- Google Sheets export should work
- Service should initialize successfully
- No configuration errors

**Pass Criteria:** Successful export to Google Sheets.

#### Test Case 3: Compile-Time Constants (Positive Test)
**Objective:** Verify app works with compile-time constants.

**Steps:**
1. Remove `.env` file if it exists
2. Build with:
   ```bash
   flutter run --dart-define=GOOGLE_CLIENT_ID=your-client-id.apps.googleusercontent.com
   ```
3. Try to export to Google Sheets

**Expected Results:**
- App should use compile-time constant
- Google Sheets export should work

**Pass Criteria:** Successful export using compile-time constant.

### 2. OAuth Scope Validation

#### Test Case 4: Minimal Scope Verification (Security Test)
**Objective:** Verify only minimal OAuth scopes are requested.

**Steps:**
1. Attempt Google Sign-In
2. Monitor the OAuth consent screen
3. Check requested permissions

**Expected Results:**
- Only Google Sheets permission should be requested
- NO Google Drive permissions should appear
- NO other unnecessary permissions

**Pass Criteria:** Only `https://www.googleapis.com/auth/spreadsheets` scope is used.

### 3. Input Validation Testing

#### Test Case 5: Empty Sheet Title (Negative Test)
**Objective:** Verify empty titles are rejected.

**Steps:**
1. Try to export with empty title
2. Monitor error message

**Expected Results:**
- Export should fail
- Clear error message about invalid title
- No crash or unexpected behavior

**Pass Criteria:** Proper rejection with user-friendly error.

#### Test Case 6: Overly Long Title (Negative Test)
**Objective:** Verify titles longer than 100 characters are truncated.

**Steps:**
1. Try to export with 200-character title
2. Check if title is properly truncated

**Expected Results:**
- Export should succeed
- Title should be truncated to 100 characters
- No crash or data corruption

**Pass Criteria:** Successful export with truncated title.

#### Test Case 7: Special Characters in Title (Security Test)
**Objective:** Verify special characters are handled safely.

**Steps:**
1. Try to export with title containing:
   - Control characters
   - SQL injection attempts
   - XSS attempts
   - Unicode characters

**Expected Results:**
- Dangerous characters should be removed
- Safe characters should be preserved
- No security vulnerabilities exposed

**Pass Criteria:** Safe sanitization of input.

### 4. Secure Logging Testing

#### Test Case 8: Email Redaction (Security Test)
**Objective:** Verify emails are redacted in logs.

**Steps:**
1. Enable debug logging
2. Perform Google Sheets export
3. Check console logs
4. Search for email addresses

**Expected Results:**
- No email addresses should appear in logs
- Emails should be replaced with `[EMAIL_REDACTED]`

**Pass Criteria:** All emails redacted in logs.

#### Test Case 9: Token Redaction (Security Test)
**Objective:** Verify access tokens are redacted in logs.

**Steps:**
1. Enable debug logging
2. Perform Google Sheets export
3. Check console logs
4. Search for token patterns

**Expected Results:**
- No access tokens should appear in logs
- Tokens should be replaced with `[TOKEN_REDACTED]`

**Pass Criteria:** All tokens redacted in logs.

#### Test Case 10: Client ID Redaction (Security Test)
**Objective:** Verify Google Client IDs are redacted in logs.

**Steps:**
1. Enable debug logging
2. Perform Google Sheets export
3. Check console logs
4. Search for client ID patterns

**Expected Results:**
- No client IDs should appear in logs
- Client IDs should be replaced with `[CLIENT_ID_REDACTED]`

**Pass Criteria:** All client IDs redacted in logs.

### 5. Null Safety Testing

#### Test Case 11: Missing Authorization Header (Edge Case Test)
**Objective:** Verify app handles missing auth headers gracefully.

**Steps:**
1. Mock authentication failure
2. Try to export to Google Sheets
3. Monitor error handling

**Expected Results:**
- App should detect missing header
- Show user-friendly error
- Not crash or show stack traces

**Pass Criteria:** Graceful error handling.

#### Test Case 12: Empty Access Token (Edge Case Test)
**Objective:** Verify app handles empty tokens safely.

**Steps:**
1. Mock scenario with empty token
2. Try to export to Google Sheets
3. Monitor error handling

**Expected Results:**
- App should detect empty token
- Show appropriate error message
- Not crash or proceed with invalid token

**Pass Criteria:** Proper validation and error handling.

#### Test Case 13: Null Spreadsheet ID (Edge Case Test)
**Objective:** Verify app handles null spreadsheet ID safely.

**Steps:**
1. Mock API response with null ID
2. Try to export to Google Sheets
3. Monitor error handling

**Expected Results:**
- App should detect null ID
- Show clear error message
- Not crash or proceed with null ID

**Pass Criteria:** Safe handling of null responses.

### 6. User Experience Testing

#### Test Case 14: Sanitized Email Display (UX Test)
**Objective:** Verify user emails are partially masked in UI.

**Steps:**
1. Export to Google Sheets
2. Check success dialog
3. Observe email display

**Expected Results:**
- Email should be partially masked (e.g., `joh***@gmail.com`)
- Full email should not be visible
- User can still identify the account

**Pass Criteria:** Email is partially masked in UI.

#### Test Case 15: Error Message Clarity (UX Test)
**Objective:** Verify error messages are clear and actionable.

**Steps:**
1. Trigger various error conditions
2. Read error messages carefully
3. Assess clarity and helpfulness

**Expected Results:**
- Error messages should be clear
- Should indicate what went wrong
- Should suggest how to fix
- No technical jargon for users

**Pass Criteria:** Clear, actionable error messages.

### 7. Integration Testing

#### Test Case 16: End-to-End Export (Integration Test)
**Objective:** Verify complete export workflow works correctly.

**Steps:**
1. Add some financial data to the app
2. Configure OAuth properly
3. Export to Google Sheets
4. Verify spreadsheet created
5. Check spreadsheet contents
6. Verify data integrity

**Expected Results:**
- Spreadsheet should be created
- All data should be present
- Data should be accurate
- Formatting should be correct

**Pass Criteria:** Complete successful export with data integrity.

#### Test Case 17: Service Initialization (Integration Test)
**Objective:** Verify service initializes correctly on app startup.

**Steps:**
1. Launch the app
2. Navigate to Settings
3. Check service initialization logs
4. Try to export to Google Sheets

**Expected Results:**
- Service should initialize on app start
- Initialization should not block UI
- Export should work after initialization

**Pass Criteria:** Smooth initialization and functionality.

### 8. Performance Testing

#### Test Case 18: Large Dataset Export (Performance Test)
**Objective:** Verify app handles large datasets efficiently.

**Steps:**
1. Add 100+ transactions of various types
2. Export to Google Sheets
3. Monitor performance
4. Check completion time

**Expected Results:**
- Export should complete in reasonable time
- UI should remain responsive
- No memory leaks or crashes

**Pass Criteria:** Export completes efficiently without issues.

#### Test Case 19: Network Error Handling (Robustness Test)
**Objective:** Verify app handles network errors gracefully.

**Steps:**
1. Disconnect from internet
2. Try to export to Google Sheets
3. Reconnect
4. Try again

**Expected Results:**
- Should show network error
- Should not crash
- Should retry successfully after reconnection

**Pass Criteria:** Proper network error handling.

### 9. Security Verification

#### Test Case 20: Code Review (Static Security Test)
**Objective:** Verify no security issues remain in code.

**Steps:**
1. Review `google_sheets_service.dart`
2. Check for hardcoded credentials
3. Verify proper input validation
4. Check error handling
5. Verify secure logging

**Expected Results:**
- No hardcoded credentials
- All inputs validated
- Proper error handling
- Secure logging implemented

**Pass Criteria:** Code passes security review.

## Test Execution

### Test Environment Setup
```bash
# 1. Clone the repository
git clone <repository-url>
cd IncomeExpenseTracker

# 2. Install dependencies
flutter pub get

# 3. Set up environment (for development tests)
cp .env.example .env
# Edit .env with your Google OAuth Client ID

# 4. Run tests
flutter test
```

### Manual Test Execution
1. Follow each test case step-by-step
2. Document actual results vs expected results
3. Mark each test as Pass/Fail
4. Note any issues or unexpected behavior

### Automated Test Suggestions
Consider adding these automated tests:
- Unit tests for `InputValidator`
- Unit tests for `SecureLogger`
- Integration tests for `GoogleSheetsService`
- Mock tests for OAuth flows
- Security tests for input sanitization

## Test Reporting

### Test Result Template
```
Test Case #: [Name]
Status: [Pass/Fail]
Steps Taken: [Brief description]
Actual Results: [What actually happened]
Expected Results: [What should have happened]
Notes: [Any additional observations]
```

### Pass/Fail Criteria
- **Pass:** All expected results met
- **Fail:** Any expected result not met
- **Partial:** Some expected results met, others not

## Continuous Security Monitoring

### Regular Checks
1. **Weekly:** Review dependency updates for security patches
2. **Monthly:** Run security scanning tools
3. **Quarterly:** Review OAuth permissions and scopes
4. **Annually:** Complete security audit

### Monitoring Tools
- `flutter pub outdated` - Check for dependency updates
- `flutter analyze` - Static code analysis
- `dart fix --dry-run` - Check for code issues
- Custom security scanning tools

## Issue Reporting

### Security Issue Template
```
**Security Issue:** [Title]
**Severity:** [Critical/High/Medium/Low]
**Affected Version:** [Version number]
**Description:** [Detailed description]
**Steps to Reproduce:** [Step-by-step]
**Expected Behavior:** [What should happen]
**Actual Behavior:** [What actually happens]
**Screenshots:** [If applicable]
**Environment:** [Device, OS, Flutter version]
```

## Success Criteria

All security fixes are considered successful when:
1. All 20 test cases pass
2. No hardcoded credentials in source code
3. All inputs are properly validated
4. All sensitive data is redacted in logs
5. OAuth scopes are minimal and necessary
6. Null safety is properly implemented
7. Error handling is comprehensive and user-friendly
8. Code passes static analysis without critical issues

## Next Steps

After testing is complete:
1. Document any issues found
2. Fix any failing test cases
3. Update documentation with findings
4. Consider additional security improvements
5. Plan for regular security audits
6. Set up automated security testing in CI/CD