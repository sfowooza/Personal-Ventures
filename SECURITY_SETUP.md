# Security Configuration Guide

## Overview
This document outlines the security enhancements made to the Ventures app, particularly focusing on the Google Sheets export functionality.

## Security Fixes Implemented

### 1. Environment-Based OAuth Configuration
**Issue:** Hardcoded OAuth client ID was exposing sensitive credentials in source code.

**Solution:** Moved OAuth client ID to environment configuration with multiple fallback options:
- `.env` file for local development
- Compile-time constants via `--dart-define` for production builds
- Graceful error handling when configuration is missing

**Files Modified:**
- `lib/services/google_sheets_service.dart`

### 2. Reduced OAuth Scopes
**Issue:** Using broad `https://www.googleapis.com/auth/drive.file` scope was overly permissive.

**Solution:** Reduced to minimal required scope:
- `https://www.googleapis.com/auth/spreadsheets` only

**Files Modified:**
- `lib/services/google_sheets_service.dart`

### 3. Secure Logging Implementation
**Issue:** Sensitive information (emails, tokens, errors) was being logged in plain text.

**Solution:** Created `SecureLogger` utility that automatically redacts:
- Email addresses
- Access tokens and API keys
- Google Client IDs
- PIN numbers
- Credit card information

**Files Created:**
- `lib/utils/secure_logger.dart`

### 4. Input Validation
**Issue:** No validation on user inputs, particularly sheet titles.

**Solution:** Created `InputValidator` utility that:
- Validates and sanitizes sheet titles (1-100 characters)
- Removes control characters
- Validates email addresses
- Validates currency codes
- Sanitizes text inputs against injection attacks

**Files Created:**
- `lib/utils/input_validator.dart`

### 5. Null Safety Improvements
**Issue:** Unsafe token extraction and missing null checks could cause crashes.

**Solution:** Implemented proper null safety:
- Safe extraction of authorization headers
- Empty string validation for tokens
- Null checks for all user data
- Proper error handling for API responses

**Files Modified:**
- `lib/services/google_sheets_service.dart`
- `lib/features/settings/presentation/screens/settings_screen.dart`

## Configuration Instructions

### Option 1: Using .env File (Recommended for Development)

1. Copy the example environment file:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` and add your Google OAuth Client ID:
   ```env
   GOOGLE_CLIENT_ID=your-client-id.apps.googleusercontent.com
   ```

3. **Important:** Add `.env` to `.gitignore` (already done in this repo)

4. Build and run the app:
   ```bash
   flutter run
   ```

### Option 2: Using Compile-Time Constants (Recommended for Production)

Build your app with the client ID as a compile-time constant:

```bash
flutter build apk \
  --dart-define=GOOGLE_CLIENT_ID=your-client-id.apps.googleusercontent.com
```

Or for iOS:

```bash
flutter build ios \
  --dart-define=GOOGLE_CLIENT_ID=your-client-id.apps.googleusercontent.com
```

### Getting Your Google OAuth Client ID

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing one
3. Enable Google Sheets API
4. Go to Credentials → Create Credentials → OAuth Client ID
5. Choose "Web application" type
6. Add your app's package name and SHA-256 fingerprint
7. Copy the client ID

## Security Best Practices

### Development
- Never commit `.env` files to version control
- Use different client IDs for development and production
- Regularly rotate OAuth credentials
- Monitor Google Cloud Console for unusual activity

### Production
- Use compile-time constants for sensitive values
- Enable app signing with proper certificates
- Implement proper error handling (avoid exposing stack traces)
- Use obfuscation for release builds:
  ```bash
  flutter build apk --obfuscate --split-debug-info=./debug-info
  ```

### Code Review Checklist
- [ ] No hardcoded credentials in source code
- [ ] All user inputs are validated
- [ ] Sensitive data is never logged
- [ ] OAuth scopes are minimal and necessary
- [ ] Error messages don't expose internal details
- [ ] Null safety is properly implemented

## Testing the Security Fixes

### Test Environment Configuration
1. Try running the app without `.env` file
2. Verify appropriate error message is shown
3. Add `.env` file with valid client ID
4. Verify Google Sheets export works

### Test Input Validation
1. Try exporting with invalid sheet titles (empty, too long, special chars)
2. Verify appropriate error messages
3. Try with valid titles
4. Verify successful export

### Test Secure Logging
1. Enable debug mode
2. Trigger various operations
3. Check logs for any sensitive data
4. Verify all sensitive data is redacted

### Test OAuth Scopes
1. Sign in with Google
2. Check Google Account permissions
3. Verify only Sheets API is requested
4. Confirm no Drive permissions are requested

## Troubleshooting

### "Google OAuth Client ID not configured"
- Ensure `.env` file exists and is properly formatted
- Verify `GOOGLE_CLIENT_ID` is set
- Try using `--dart-define` instead

### "Invalid sheet title"
- Sheet title must be 1-100 characters
- Cannot contain only whitespace
- Cannot contain control characters

### Export fails with generic error
- Check logs (sensitive data will be redacted)
- Verify Google Sheets API is enabled in Google Cloud Console
- Ensure OAuth client ID is configured correctly
- Check network connectivity

## Additional Security Resources

- [Google OAuth 2.0 Security Best Practices](https://developers.google.com/identity/protocols/oauth2#security)
- [Flutter Security Best Practices](https://docs.flutter.dev/security)
- [OWASP Mobile Security](https://owasp.org/www-project-mobile-security/)
- [Google API Security](https://developers.google.com/api-client-library/javascript/google-api-js-client references)

## Maintenance

Regular security maintenance tasks:
1. Review and update dependencies monthly
2. Check for security advisories in used packages
3. Audit OAuth permissions quarterly
4. Review error logs for security incidents
5. Update security documentation as needed

## Contact

For security concerns or questions, please open an issue in the repository with the "security" label.