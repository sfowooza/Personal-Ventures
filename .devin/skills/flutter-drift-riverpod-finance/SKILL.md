---
name: flutter-drift-riverpod-finance
description: Flutter personal-finance app patterns for this project (Ventures/Inome) — Drift DB, Riverpod state, feature-folder layout, form CRUD with state refresh, UnifiedTransaction, UGX currency helpers, onboarding/PIN/secure-storage auth flow, animation system. Use when adding or fixing income/expense/budget/savings/investment/debt/creditor/debtor features, forms, dashboard widgets, or state management in this Flutter app. Triggers on Flutter, Drift, Riverpod, finance form, dashboard, state refresh, PIN lock, onboarding, or animation work in this repo.
---

# Flutter Drift + Riverpod Finance App Patterns (Ventures/Inome)

Patterns distilled from building this app. Use these whenever touching `lib/` in this repo.

## Architecture

```
lib/
├── core/
│   ├── constants/      # app-wide constants
│   ├── router/         # go_router / navigation config
│   ├── state/          # StateRefreshService (centralized refresh)
│   ├── theme/          # page_routes.dart (custom transitions), colors
│   ├── utils/
│   └── widgets/        # AnimatedCard, AnimatedButton, AnimatedFAB
├── features/
│   └── <feature>/      # auth, budgets, businesses, creditors, dashboard,
│                       # debtors, debts, expenses, financial_years, income,
│                       # insights, investments, planning, savings, search, settings
│       └── presentation/
│           ├── screens/
│           └── widgets/   # add_*_sheet.dart, recent_transactions.dart
└── services/
    ├── ai/             # AI financial assistant
    ├── backup/
    ├── data/
    ├── database/       # drift_service.dart (DriftService singleton)
    ├── export/         # CSV, PDF, Excel, Google Sheets
    ├── notifications/
    ├── odoo/           # odoo_service.dart (see odoo18-jsonrpc-sync skill)
    ├── security/       # SecureStorageService, encryption
    ├── budget_tracker_service.dart
    ├── financial_year_service.dart
    ├── google_sheets_service.dart
    └── recurring_transaction_service.dart
```

## Key Rules

### State refresh after CRUD (CRITICAL)
- Every form's save/delete MUST call `StateRefreshService` to refresh providers, or the UI won't update immediately.
- Pattern in `add_*_sheet.dart`:
  ```dart
  await DriftService.instance.insertIncome(income);
  StateRefreshService.instance.refreshAll(); // or refreshDashboard()
  if (mounted) Navigator.pop(context);
  ```
- Recent transactions delete must refresh the dashboard provider, not just the list.

### Form patterns (HIGH)
- All money fields use `OutlineInputBorder` with a leading icon and helper text.
- Currency helper text: `UGX = Ugandan Shillings` (this app targets UGX).
- Percentage helper text: `100 = %` (user enters whole numbers, not decimals).
- Amount parsing: use `double.tryParse` with null check, NOT `double.parse`. Strip thousands separators before parsing.
- Edit mode: pass the existing entity to the sheet constructor; prefill fields; change button label to "Update".
- Delete: confirmation dialog → delete → state refresh → success/error SnackBar (green success, red error).
- After insert/update, push to Odoo immediately (see odoo18-jsonrpc-sync skill).

### UnifiedTransaction (HIGH)
- `UnifiedTransaction` model combines `incomes` and `expenses` rows into one list for the dashboard.
- Dashboard provider fetches from BOTH tables and merges by date.
- Delete must target the CORRECT table (check `type` field) — a common bug was deleting income when expense was selected.
- Category-based icons for expenses; fixed icon for income.

### Drift database (HIGH)
- `DriftService` is a singleton (`DriftService.instance`).
- `clearAll()` wipes all tables — used in dev for fresh starts. REMOVE the `clearAll()` call in `main.dart` before production (it's gated by a comment `REMOVE THIS IN PRODUCTION`).
- `SeedData.seedAll()` is the production replacement for first-run sample data.
- Migrations: bump `schemaVersion` and handle in `MigrationStrategy.onUpgrade`.

### Auth / onboarding / PIN (HIGH)
- `isOnboarded` flag in secure storage — onboarding shows ONCE, then skips.
- After onboarding: PIN lock screen → dashboard. Subsequent opens: PIN → dashboard (skip onboarding).
- `SecureStorageService` wraps `flutter_secure_storage`; `clearAppDataOnly()` wipes app data without touching OS keystore.
- `local_auth` (biometrics) is optional; PIN is the primary lock.
- Splash screen: white background + `ventures.png` logo (no green gradient).

### Animations (MEDIUM)
- `lib/core/theme/page_routes.dart`: `SlideUpPageRoute`, `SlideRightPageRoute`, `FadeScalePageRoute`, `ScalePageRoute`. Use via `NavigatorExtension.pushSlideRight(context, ...)` instead of `MaterialPageRoute`.
- `AnimatedCard`: tap scale (0.95), elevation change, staggered delay, Hero support. Use for dashboard cards.
- `AnimatedButton` / `AnimatedIconButton` / `AnimatedFAB`: scale-on-press, loading state, elastic FAB entrance.
- `flutter_animate` for staggered list entrance; `Lottie` for onboarding illustrations.

### Recurring transactions (MEDIUM)
- `recurring_transaction_service.dart` handles `is_recurring`, `recurring_day`, `recurring_period`.
- Notifications via `flutter_local_notifications` + `timezone`.

### Export (MEDIUM)
- CSV (`csv`), PDF (`pdf`), Excel (`excel`), Google Sheets (`googleapis` + `google_sign_in`).
- Google Sheets remediation notes in `docs/GOOGLE_SHEETS_REMEDIATION.md`.

## Common Bugs Fixed (reference when debugging)

| Bug | Cause | Fix |
|-----|-------|-----|
| UI doesn't update after save/delete | Missing `StateRefreshService` call | Add refresh after every CRUD op |
| `'int' is not a subtype of type 'double'` on investments | int stats not converted | Add `.toDouble()` on investment statistics |
| `double.parse` crash on empty/thousands-separated input | Strict parse | Use `double.tryParse`, strip separators |
| Delete removes wrong row | UnifiedTransaction delete hit wrong table | Check `type` field, delete from correct table |
| Onboarding shows every launch | `isOnboarded` not persisted | Write flag to secure storage after first run |

## Test layout
- `test/unit/`, `test/widget/`, `test/integration/`, `test/services/`
- `mockito` for service mocks; `integration_test` SDK package for device tests.
