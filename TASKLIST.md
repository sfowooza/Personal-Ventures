# Ventures App - Task List

## Completed Tasks ✅

### 1. App Icon
- [x] Generated app icon from `assets/ventures.png` using flutter_launcher_icons
- [x] Removed duplicate ic_launcher.xml files from mipmap folders
- [x] App icon now displays on home screen

### 2. Onboarding Flow
- [x] Added `isOnboarded` field to track if user has seen onboarding
- [x] Created `_OnboardingFlow` widget in main.dart
- [x] Onboarding now shows only ONCE for first-time users
- [x] Subsequent app opens skip onboarding and go to PIN/Dashboard

### 3. Savings Form
- [x] Added helper text explaining "UGX = Ugandan Shillings" (flag/currency)
- [x] Added helper text for interest rate percentage (100 = %)
- [x] Added Edit mode (pass `savings` parameter)
- [x] Added Delete button with confirmation
- [x] Added visible borders and icons to all fields
- [x] Integrated state refresh after operations

### 4. Investments Form
- [x] Added Edit mode (pass `investment` parameter)
- [x] Added Delete button with confirmation
- [x] Added helper text for currency and expected return percentage
- [x] Added visible borders and icons to all fields
- [x] Integrated state refresh after operations

### 5. Budget Form
- [x] Added visible borders (`OutlineInputBorder`)
- [x] Added icons to all form fields
- [x] Integrated state refresh after save

### 6. Debt/Creditors Form
- [x] Integrated state refresh after save
- [x] Added success/error SnackBar colors

### 7. Debtors (Money Owed To You)
- [x] Added state refresh after save/delete operations
- [x] Added visible borders and icons to form fields
- [x] Added helper text for currency (UGX)
- [x] Delete functionality with confirmation
- [x] Edit functionality works

### 8. State-Wide Updates
- [x] Created `StateRefreshService` for centralized state refresh
- [x] All forms now refresh providers after CRUD operations
- [x] Recent transactions delete now refreshes dashboard immediately

### 9. Recent Transactions
- [x] Delete functionality implemented with state refresh
- [x] Item disappears immediately after delete
- [x] Confirmation dialog before delete
- [x] Success/error feedback

### 10. Database Clear
- [x] Added `DriftService.clearAll()` call on app start
- [x] Disabled seed data for fresh start
- [x] Added secure storage clear on app start

### 11. Splash Screen
- [x] Replaced green gradient with white background
- [x] Shows ventures.png logo prominently
- [x] Removed unnecessary circle container

---

## Notes for Removal in Production

**IMPORTANT:** The following code in `lib/main.dart` should be removed before production:

```dart
// Clear all existing data for fresh start (REMOVE THIS IN PRODUCTION)
try {
  await DriftService.clearAll();
  print('Database cleared for fresh start');
} catch (e) {
  print('Note: Could not clear database: $e');
}

// Reset secure storage for fresh start (REMOVE THIS IN PRODUCTION)
try {
  final storage = SecureStorageService();
  await storage.clearAppDataOnly();
  print('App data cleared for fresh start');
} catch (e) {
  print('Note: Could not clear app data: $e');
}

// Also clear onboarding flag for testing
try {
  final storage = SecureStorageService();
  await storage.delete('onboarded');
  print('Onboarding flag cleared');
} catch (e) {
  print('Note: Could not clear onboarding: $e');
}
```

Replace with:
```dart
// Seed sample data for first-time users (optional)
try {
  await SeedData.seedAll();
} catch (e) {
  print('Note: Sample data not added: $e');
}
```

---

## Key Files Modified

### State Management
- `lib/core/state/state_refresh_service.dart` (NEW)
- `lib/features/auth/presentation/providers/auth_notifier.dart`
- `lib/features/auth/presentation/providers/auth_state.dart`
- `lib/features/dashboard/presentation/providers/dashboard_provider.dart`

### Forms
- `lib/features/dashboard/presentation/widgets/add_savings_sheet.dart`
- `lib/features/dashboard/presentation/widgets/add_investment_sheet.dart`
- `lib/features/budgets/presentation/widgets/add_budget_sheet.dart`
- `lib/features/creditors/presentation/widgets/add_creditor_sheet.dart`
- `lib/features/debtors/presentation/widgets/add_debtor_sheet.dart`

### UI Components
- `lib/features/dashboard/presentation/widgets/recent_transactions.dart`
- `lib/features/debtors/presentation/screens/debtors_screen.dart`

### Auth/Onboarding
- `lib/main.dart`
- `lib/features/auth/domain/entities/auth_user.dart`
- `lib/features/auth/data/models/auth_user_model.dart`
- `lib/features/auth/presentation/screens/lock_screen.dart`

### Database
- `lib/services/database/drift_service.dart` (clearAll method)

---

## Summary

All major tasks from the original request have been completed:
- ✅ App icon changed to ventures.png
- ✅ Database clearing for fresh start
- ✅ Onboarding shows once only
- ✅ Savings form with helper text (UGX, %) and Edit/Delete
- ✅ Investments form with Edit/Delete
- ✅ Form fields have visible borders and descriptive icons
- ✅ Budget form has visible borders
- ✅ Debt add/save works with state refresh
- ✅ Money owed (debtors) works like debt owed
- ✅ State-wide system for immediate UI updates after CRUD
- ✅ Recent transactions delete immediately updates UI
- ✅ Splash screen shows app logo

---

## Recent Fixes (Dec 2024)

### 12. Income Form Save Fix
- [x] Added amount validation with proper parsing (handles thousands separator)
- [x] Added error handling with colored SnackBars
- [x] Integrated state refresh after save
- [x] Fixed `double.parse` to use `double.tryParse` with null checking

### 13. Debt/Creditor Form Save Fix
- [x] Added amount validation with proper parsing
- [x] Added error handling with red SnackBar for invalid amounts
- [x] Fixed amount paid parsing with thousands separator handling

### 14. Expense Form Save Fix
- [x] Added amount validation with proper parsing
- [x] Added error handling with colored SnackBars
- [x] Integrated state refresh after save
- [x] Fixed amount parsing to handle thousands separator correctly

### 15. Recent Transactions - Show Income and Expenses
- [x] Created `UnifiedTransaction` model to combine income and expense records
- [x] Updated dashboard provider to fetch from both `incomes` and `expenses` tables
- [x] Updated `RecentTransactions` widget to display unified transactions
- [x] Added category-based icons for expense transactions
- [x] Fixed delete functionality to work with the correct table

### 16. Investments Page Type Cast Fix
- [x] Fixed `'int' is not a subtype of type 'double'` error

---

## Recent Fixes (Jul 2026) — Agency Team Workflow

### 17. Quick Actions UI Restoration
- [x] Restored sleek 5-button Quick Actions row (Savings, Investments, View All, Add, More)
- [x] Was cluttered with 12 buttons in 3 rows after feature-add session (commit d02ceda)
- [x] Added "More" bottom sheet with 3-column GridView for extra features (Monthly Reports, Financial Years, AI Health, Budgets, Debts Owed, Owed to You, Add Income, Add Expense, Notes, Business)
- [x] All features remain accessible — no functionality lost
- [x] Preserved staggered flutter_animate entrance animations on main buttons
- [x] _MoreFeatureCard widget mirrors _QuickActionButton gradient/press style for visual consistency

### 18. Google Sheets Sync Export Fix (5 issues)
- [x] CRITICAL: Added `GoogleSheetsService.initialize()` to `main.dart` startup (was only called when Settings opened)
- [x] CRITICAL: Removed `.env` from `pubspec.yaml` flutter assets (was bundled in production APK — security risk)
- [x] HIGH: Removed manual `serverClientId` from `GoogleSignIn` (conflicted with `google-services.json` client_type:3 auto-detection)
- [x] HIGH: Replaced generic error messages with specific failure-mode messages (network/auth/quota/config)
- [x] MEDIUM: Added `_executeWithRetry` helper with 3-attempt retry + linear backoff (2s, 4s) for all Google API calls
- [x] LOW: Removed redundant `GoogleSheetsService.initialize()` from Settings screen (now in main.dart)

### 19. Productivity Research (deferred to follow-up)
- [x] Net Worth History tracking (S effort) — implemented in Tier 1a (see below)
- [ ] Transaction Templates / Favorites (S effort)
- [ ] Spending Streaks & gamification (S effort)
- [ ] Weekly Summary notifications (S effort)
- [ ] Quick-Add Home Screen Widget (S effort)

### Lessons Learned (Jul 2026 session)
1. **Adding features ≠ adding buttons** — when adding new features to a dashboard, use a "More" sheet/menu pattern instead of cramming all features into the main UI. Preserves the original sleek feel.
2. **Service initialization belongs at app startup** — not lazily in the screen that first uses it. `GoogleSheetsService.initialize()` was only called when Settings opened, breaking export if triggered elsewhere.
3. **Never bundle .env in production assets** — `.env` files belong in `.gitignore` and dev-only. Production should use `--dart-define` compile-time constants.
4. **Don't manually provide what the plugin auto-detects** — `google-services.json` with `client_type:3` auto-provides the web client ID; manually setting `serverClientId` conflicts.
5. **Generic error messages hide bugs** — "An error occurred" tells users nothing. Map error types to specific user-facing messages (network/auth/quota/config).
6. **Drive UUID changes break Gradle caches** — when a disk is reformatted and the mount UUID changes (7DBE-F4CB13 → 7DBE-F4CB14), `flutter clean` + clearing `~/.gradle/caches/jars-9/<hash>` is required to fix cached absolute paths.
- [x] Added `.toDouble()` to investment statistics to ensure consistent return types

---

## Tier 1 Features (Jul 2026)

### 20. Mobile Money Charge Calculator
- [x] New screen `lib/features/mobile_money/presentation/screens/mobile_money_calculator_screen.dart`
- [x] Segmented control to switch between Send Money and Withdraw
- [x] Amount input with UGX formatting
- [x] Results card comparing MTN vs Airtel charges side-by-side
- [x] Expandable charge-breakdown table (min, max, percentage tiers)
- [x] Integrated into Quick Actions "More" bottom sheet
- [x] Uses real MTN/Airtel tariff tiers (2024 schedule)

### 21. Backup / Restore System
- [x] `lib/services/backup/backup_manifest.dart` — serializable manifest with version, timestamp, file list, checksums
- [x] `lib/services/backup/backup_registry.dart` — tracks all backups (auto + manual), deduplicates, persists index
- [x] `lib/services/backup/backup_service.dart` — creates SQLite file copies + JSON data export, auto-backup on version change
- [x] `lib/services/backup/backup_scheduler.dart` — weekly auto-backup with last-run persistence
- [x] Integrated into `main.dart` startup (registry load + scheduler tick + version-change auto-backup)
- [x] Settings screen exposes manual backup + restore + delete
- [x] Secure storage used for backup metadata
- [x] Logs confirm: "weekly backup not due (next due 2026-07-28)" — scheduler working

### 22. Net Worth History (Tier 1a)
- [x] New Drift table `NetWorthHistory` (schema v5) — daily snapshots of assets, liabilities, net worth
- [x] `lib/services/net_worth/net_worth_history_service.dart` — takeSnapshot, getHistory, getTrend
- [x] `lib/features/net_worth_history/presentation/providers/net_worth_history_provider.dart`
- [x] `lib/features/net_worth_history/presentation/screens/net_worth_history_screen.dart` — trend chart + list
- [x] Integrated into Quick Actions "More" sheet
- [x] Trend analysis: 7-day, 30-day, 90-day deltas

### 23. Transaction Rules (Tier 1d)
- [x] New Drift table `TransactionRules` (schema v5) — match field, match value, category, action
- [x] `lib/services/transaction_rules/transaction_rules_service.dart` — CRUD + applyRule(transaction)
- [x] `lib/features/transaction_rules/presentation/providers/transaction_rules_provider.dart`
- [x] `lib/features/transaction_rules/presentation/screens/transaction_rules_screen.dart` — list + add/edit/delete
- [x] Auto-categorizes new transactions based on user-defined rules (e.g. "MTN" → "Airtime")
- [x] Integrated into Quick Actions "More" sheet

### 24. Period Comparison (Tier 1b)
- [x] `lib/services/analytics/period_comparison_service.dart` — fetchComparison(current, previous) returns deltas
- [x] `lib/features/dashboard/presentation/widgets/period_comparison_card.dart` — MoM/YoY delta cards
- [x] Shows income delta, expense delta, savings-rate delta vs previous period
- [x] Color-coded (green = improvement, red = regression)
- [x] Reacts to period filter changes (Day/Week/Month/Year) via `ref.listen` in build

### 25. Safe-to-Spend (Tier 1c)
- [x] `lib/services/analytics/safe_to_spend_service.dart` — calculates disposable cash after upcoming bills
- [x] `lib/features/dashboard/presentation/widgets/safe_to_spend_card.dart` — dashboard card
- [x] Formula: total cash − upcoming bills (next 7 days) − minimum savings buffer
- [x] Shows days left in period + per-day allowance
- [x] Uses `recurringDay` + `recurringFrequency` from expenses table for upcoming bills

### 26. Quick Actions Refactor
- [x] Removed "Add" button from Quick Actions row (was redundant with FAB)
- [x] Kept 4 main buttons: Savings, Investments, View All, More
- [x] "More" sheet expanded with: MoMo Calculator, Net Worth History, Transaction Rules

### 27. ref.listen Bug Fix (critical)
- [x] `ref.listen()` can ONLY be called inside `build()` of a ConsumerWidget/ConsumerStatefulWidget
- [x] Was incorrectly placed in `didChangeDependencies()` — caused `debugDoingBuild` assertion failure
- [x] The assertion was silently caught by the framework, making Safe-to-Spend and Period Comparison cards invisible
- [x] Fix: moved `ref.listen` calls from `didChangeDependencies` to `build` method
- [x] Both cards now render correctly on the dashboard

### Key Files Added (Tier 1)
```
lib/services/backup/
├── backup_manifest.dart
├── backup_registry.dart
├── backup_service.dart
└── backup_scheduler.dart
lib/services/analytics/
├── period_comparison_service.dart
└── safe_to_spend_service.dart
lib/services/net_worth/
└── net_worth_history_service.dart
lib/services/transaction_rules/
└── transaction_rules_service.dart
lib/features/mobile_money/presentation/screens/
└── mobile_money_calculator_screen.dart
lib/features/net_worth_history/presentation/
├── providers/net_worth_history_provider.dart
└── screens/net_worth_history_screen.dart
lib/features/transaction_rules/presentation/
├── providers/transaction_rules_provider.dart
└── screens/transaction_rules_screen.dart
lib/features/dashboard/presentation/widgets/
├── period_comparison_card.dart
└── safe_to_spend_card.dart
```

### Lessons Learned (Jul 2026 Tier 1 session)
1. **`ref.listen` belongs in `build()`, not `didChangeDependencies()`** — Riverpod's `ref.listen` asserts `debugDoingBuild` and silently crashes the widget if called elsewhere. The framework catches the assertion, so the card just disappears with no visible error. Always place `ref.listen` at the top of `build()`.
2. **Silent widget crashes hide in plain sight** — a `SizedBox.shrink()` fallback in a SliverList means a crashed card looks identical to an empty-state card. Add temporary `debugPrint` in `initState` to confirm widgets are being instantiated.
3. **uiautomator cannot see CustomScrollView sliver content** — the Android uiautomator dump only captures AppBar and the first sliver. Use `adb logcat` + `debugPrint` to verify sliver widgets are rendering, not just UI hierarchy dumps.
4. **`pm clear` is the fastest reset** — when PIN lockout or stale state blocks testing, `adb shell pm clear com.inome.inome` is faster than uninstall/reinstall and clears all app data.
5. **Schema bumps need build_runner** — adding Drift tables requires `dart run build_runner build --delete-conflicting-outputs` or the generated `Database` class won't include the new table.

### Color Theme Harmonization (Jul 2026)
- [x] Created shared `CategoryColors` helper (`lib/core/constants/category_colors.dart`) — eliminates duplicate `_getCategoryColor`/`_getCategoryIcon` maps across budgets, planning notes, transaction items
- [x] Fixed Income screen — `Colors.green` → `AppColors.incomeColor`, status colors → `AppColors.statusSuccess/Warning/Error`
- [x] Fixed Expenses screen — `Colors.red` → `AppColors.expenseColor`, planned badge → `AppColors.primaryBlue`
- [x] Fixed Debtors screen — `Color(0xFF9C27B0)` → `AppColors.primaryPurple`, all status colors → AppColors
- [x] Fixed Savings screen — 17+ hardcoded `Color(0xFF...)` → AppColors constants (type colors, gradients, delete buttons)
- [x] Fixed Investments screen — 20+ hardcoded colors → AppColors constants (type colors, gradients, delete buttons)
- [x] Fixed Quick Actions — 12 hardcoded More feature colors → `core_colors.AppColors.*`
- [x] Fixed Budgets screen — replaced both duplicate `_getCategoryColor`/`_getCategoryIcon` methods with `CategoryColors.colorFor()`/`iconFor()`
- [x] Fixed Planning Notes — replaced `_categoryColors` list + both `_getCategoryColor` methods with `CategoryColors.stableColorFor()`/`planningNoteColorFor()`
- [x] Fixed Dashboard screen — all "Go To" menu icons now use AppColors
- [x] Fixed remaining screens — Onboarding, Transaction Rules, Net Worth History, MoMo Calculator, AI Insights (health score card + insight colors)
- [x] Fixed Transaction Item widget — `Color(0xFF4CAF50)` → `AppColors.secondaryGreen`
- [x] `flutter analyze` — 0 errors in changed files (pre-existing errors in integration_test/ and financial widgets remain unchanged)

### Auto-Restore Prompt on App Update (Jul 2026)
- [x] Added `versionChangedOnLastCheck` flag to `BackupService` — set by `autoBackupOnVersionChange()` when version differs from stored
- [x] Created `RestorePromptProvider` (`lib/services/backup/restore_prompt_provider.dart`) — checks 3 conditions: version changed + DB empty + backups exist
- [x] Created `RestorePromptDialog` (`lib/services/backup/restore_prompt_dialog.dart`) — shows backup details (date, records, size, type, version) with Restore/Skip buttons, loading indicator, success/error dialogs
- [x] Wired into `AuthWrapper` via `ref.listen<RestorePromptState>` — only fires when user is authenticated (on dashboard)
- [x] `_initBackups` in main.dart triggers `RestorePromptNotifier.check()` after backup init completes (with ProviderContainer retry loop)
- [x] Verified on emulator — logs show `RestorePrompt: version changed + empty DB + 3 backup(s) available → showing prompt`
- [x] Build succeeds — `flutter build apk --debug` ✓

#### New files
```
lib/core/constants/category_colors.dart
lib/services/backup/restore_prompt_provider.dart
lib/services/backup/restore_prompt_dialog.dart
```

#### Lessons Learned (Jul 2026 color + restore session)
1. **Duplicate color maps are the #1 source of theme drift** — the same `_getCategoryColor` map was copy-pasted 4+ times across budgets/planning/transactions. A shared `CategoryColors` helper with `static const` maps keeps colors consistent app-wide.
2. **`AppColors` constants are `static const`** — so `const AlwaysStoppedAnimation(AppColors.primaryPurple)` is valid and preferred over `const AlwaysStoppedAnimation(Color(0xFF...))`.
3. **Restore prompt needs 3 conditions** — version change alone isn't enough (user might have data). Empty DB alone isn't enough (fresh install). Both + existing backups = data was lost during update.
4. **`ref.listen` in `AuthWrapper` needs `isAuthenticated` guard** — the freezed `AuthState` uses private `_Authenticated` class, so use `authState.maybeWhen(authenticated: (_) => true, orElse: () => false)` instead of `is` check.
5. **ProviderContainer access from `main()` init functions** — `_initBackups` runs outside the widget tree. Use `ProviderScope.containerOf(context)` in a post-frame callback and store in a top-level variable, with a retry loop in the init function.

### Sleek Page Transitions Restoration (Jul 2026)
- [x] Created `SleekPageTransitionsBuilder` (`lib/core/theme/sleek_page_transitions.dart`) — slide-from-right + fade + subtle scale (0.92→1.0) + parallax on outgoing page (slides to -0.3, fades to 70%). Uses `Curves.easeOutCubic` for premium feel. 350ms duration.
- [x] Created `SwipeBackGesture` widget — iOS-style swipe-from-left-edge-to-pop. Drag follows finger with slide + fade. Pops on >30% drag or velocity >200. Wrap any screen body to enable.
- [x] Wired `SleekPageTransitionsBuilder` into `pageTransitionsTheme` for all 3 themes (light, dark, OLED) — applies to ALL `MaterialPageRoute` and custom routes automatically
- [x] Enhanced existing `slideRightTransition` in `app_theme.dart` — added parallax (outgoing page slides right + fades to 70%) + scale (0.92→1.0) on incoming page. Upgraded curve from `easeOut` to `easeOutCubic`.
- [x] Replaced all `MaterialPageRoute` calls with custom animated routes:
  - `dashboard_screen.dart` — already used `NavigatorExtension.pushSlideRight` / `pushFadeScale`
  - `quick_actions.dart` — MoMo Calculator → `pushSlideRight`
  - `settings_screen.dart` — 6 calls → `pushSlideRight` / `SlideRightPageRoute` (for `pushAndRemoveUntil`)
  - `recent_transactions.dart` — 2 calls → `pushSlideRight`
  - `ai_insights_screen.dart` — AI Chat → `pushSlideUp` (chat slides up from bottom)
  - `ai_chat_screen.dart` — 2 calls to AI Settings → `pushSlideRight`
  - `onboarding_screen.dart` — Dashboard → `FadeScalePageRoute` (smooth transition into app)
  - `main.dart` — AuthWrapper (lockout retry) → `SlideRightPageRoute`
- [x] `flutter analyze` — 0 errors in changed files
- [x] Build succeeds — `flutter build apk --debug` ✓
- [x] App runs on emulator-5554 ✓

#### New files
```
lib/core/theme/sleek_page_transitions.dart   (SleekPageTransitionsBuilder + SwipeBackGesture)
```

#### How to add swipe-back to any screen
```dart
import 'package:personal_ventures/core/theme/sleek_page_transitions.dart';

// In your screen's build method, wrap the body:
SwipeBackGesture(
  child: YourScreenBody(),
)
```

#### Lessons Learned (Jul 2026 transitions session)
1. **Theme-level `PageTransitionsBuilder` is the cleanest fix** — setting `pageTransitionsTheme` in `ThemeData` applies the transition to ALL routes (including plain `MaterialPageRoute`) without changing each call site. The custom `SlideRightPageRoute` etc. still work for explicit control.
2. **`DragStartBehavior.down` not `HorizontalDragStartBehavior`** — Flutter's `GestureDetector` uses `dragStartBehavior: DragStartBehavior.down`, not a separate `horizontalDragStartBehavior` parameter.
3. **`route.popGestureInProgress`** — during a swipe-back gesture, use `Curves.linear` so the page follows the finger exactly. Only apply `easeOutCubic` for programmatic push/pop.
4. **Parallax on the outgoing page adds depth** — sliding the outgoing page to `Offset(-0.3, 0)` + fading to 70% creates a sense of layering, making the transition feel 3D rather than flat.
5. **CRITICAL: Transitions go in `buildTransitions`, NOT `buildPage`** — the original custom routes put the transition widget in `buildPage`, which is called lazily AFTER the route animation has already completed (animation value = 1.0). This made the transition widget mount at its final state — no animation visible, pages appeared static. Moving the transition to `buildTransitions` (which the Navigator calls on every frame during the animation) fixed the "still static" issue. `buildPage` should return the raw page content; `buildTransitions` should wrap it with the animation. Verified with video frame analysis: 9 identical frames (static) → 7 unique frames (transition animating) → savings screen.
