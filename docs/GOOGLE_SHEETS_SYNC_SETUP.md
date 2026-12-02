# Google Sheets & Excel Sync — Setup Guide

**Project:** `personal-ventures` (Ventures / Inome)
**Code:** `feature/google-sheets-sync` → `lib/services/sheets/`
**Status:** code complete; live Gmail sign-in requires the owner's real Google OAuth credentials.

---

## What is implemented

- Gmail sign-in from **Settings → Google Sheets sync**.
- One spreadsheet per Gmail user **per scope** (Personal, or a specific business). The spreadsheet id is cached per `user email + scope`, so repeat syncs update the same sheet instead of creating a new one.
- 20 tabs: Incomes, Expenses, TransactionSplits, Accounts, Transfers, Categories, Tags, TransactionTags, Budgets, Creditors, Debtors, Savings, Investments, NetWorthHistory, PlanningNotes, FinancialYears, Transactions, TransactionRules, ExchangeRates, SyncMeta.
- Strict entity filtering: personal rows never appear in a business spreadsheet and vice versa.
- No fabricated/sample rows are exported.
- A debounced Drift watcher pushes changes automatically when signed in and auto-sync is enabled; **Sync now** is also available.
- **Open spreadsheet** opens the user's sheet in the browser.
- Local Excel/CSV export remains available in the app and is unrelated to Google sign-in.

---

## What you must configure in Google Cloud Console

### 1. Create/select a Google Cloud project

1. Go to <https://console.cloud.google.com/> and create or select a project.
2. Enable these APIs:
   - **Google Sheets API**
   - **Google Drive API** (used only with the `drive.file` scope, i.e. files this app creates)

### 2. Configure the OAuth consent screen

1. OAuth consent screen → External (or Internal if this is a Workspace-only deployment).
2. Add app name, support email and developer email.
3. Add scopes:
   - `https://www.googleapis.com/auth/spreadsheets`
   - `https://www.googleapis.com/auth/drive.file`
4. While the app is in Testing, add every Gmail account that will sign in as a **Test user**. Otherwise sign-in fails with `403: access_denied`.

### 3. Create OAuth client IDs

Create **two** credentials in Credentials → Create Credentials → OAuth client ID:

| Client | Purpose | Where it goes |
|---|---|---|
| **Android** | Lets the app call Google Sign-In | `android/app/google-services.json` (download and replace the current file) |
| **Web application** | Used as `serverClientId` so the app can obtain an auth header for Sheets/Drive | `GOOGLE_CLIENT_ID` in `.env` or `--dart-define` |

For the Android client:
- Package name: `com.inome.inome`
- Add the SHA-1 of the signing certificate used for your debug/release build. For local debug builds:

```bash
keytool -list -v -keystore ~/.android/debug.keystore \
  -alias androiddebugkey -storepass android -keypass android | grep SHA1
```

For the Web client, copy the **Client ID** (it ends in `.apps.googleusercontent.com`).

### 4. Put the Web client ID in the app

`.env` is gitignored and is the simplest local option:

```bash
# /path/to/project/.env
GOOGLE_CLIENT_ID=xxxxxx-xxxxxx.apps.googleusercontent.com
```

Then rebuild the app (`.env` is loaded at runtime by `flutter_dotenv`):

```bash
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter run -d emulator-5554 --debug
```

For CI/release builds, the compile-time constant is the intended path:

```bash
flutter build apk --debug \
  --dart-define=GOOGLE_CLIENT_ID=xxxxxx-xxxxx.apps.googleusercontent.com
```

> **Verified 2026-11-30 / 2026-12-02:** on Flutter 3.44.6 neither `--dart-define` nor `--dart-define-from-file` populated `String.fromEnvironment('GOOGLE_CLIENT_ID')` in the installed APK — the app still reported "OAuth client ID not configured". Bundling `.env` as an asset worked but violated rule 12; the supported configuration now is the **public** Web client ID constant in `GoogleSheetsService._fallbackClientId`. `- .env` is absent from `flutter.assets`, `dotenv.load()` failures are tolerated, and `--dart-define` remains an optional override. `.env` stays gitignored/dev-only and must never contain a secret.

> Never commit the `.env` file or a real client ID to git.

### Live configuration used for this app (2026-11-30)

| Item | Value |
|---|---|
| GCP project | `inome-sheets-sync` (number `599087924991`) |
| Web client ID | `599087924991-dks6ui9aolmveet78smpjnj0242d20u6.apps.googleusercontent.com` |
| Android client | `com.inome.inome`, SHA-1 `C8:F0:07:F3:5D:2A:8D:75:CA:98:3F:F2:74:90:98:B6:7E:1E:36:45` |

The standard machine debug keystore SHA-1 was already registered to an inaccessible Android OAuth client (Google rejected it as "already in use"). This app therefore uses the gitignored `android/app/inome-debug.keystore` wired into `signingConfigs.debug` in `android/app/build.gradle`. A fresh clone must provision that keystore for debug builds.

---

## Using the feature

1. Open **Settings → Google Sheets sync**.
2. Tap **Sign in with Gmail** and choose your account.
3. Pick a scope: **Personal** or one of your businesses.
4. (Optional) enable **Real-time sync**.
5. Tap **Sync now** to create the spreadsheet and write all 20 tabs. The sheet is created in your own Drive under the name `Ventures <scope> - <email>`.
6. Tap **Open spreadsheet** to view/edit it in Google Sheets.
7. To move a business's data to a different Google account, sign out and sign in with that account; spreadsheet ids are namespaced by email.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `OAuth client ID not configured` | `.env` still has the placeholder or was not loaded | Put the real Web client ID in `.env`, rebuild |
| `403: access_denied` | Gmail address not added as a test user | Add it under OAuth consent screen → Test users |
| `Permission denied (publickey)`-style Google error | Android client / SHA-1 mismatch | Re-download `google-services.json` with the correct certificate SHA-1 |
| Sign-in succeeds but Sync now fails | Sheets/Drive API disabled, or scope missing | Enable both APIs and include both OAuth scopes |
| Business scope not in dropdown | No businesses saved yet | Add a business first; scopes are built from the local database |
| Data appears in wrong sheet | You switched Gmail accounts or scope | Spreadsheet ids are per email + scope; select the right scope |

---

## Verification performed without credentials

- `flutter analyze` — 0 errors.
- `flutter test --no-pub` — 135 tests, including 12 pure unit tests for scope building, entity filtering, colliding-id safety, secure-storage keys and no-sample-data export.
- Device QA confirmed the Settings UI renders, the scope dropdown lists Personal + all businesses, scope switching works, and an unconfigured client ID fails with a clear message instead of a crash.
- Live Gmail sign-in and real Drive writes remain unverified until the real OAuth credentials above are supplied.
