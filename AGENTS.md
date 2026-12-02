# AGENTS.md — Ventures / Inome (IncomeExpenseTracker)

Local-first personal finance app for Android, built with Flutter. Syncs to a cloud Odoo 18 instance via a custom `inome` module.

Read this first, then invoke the matching skill before editing.

## Skills (in `.devin/skills/`)

Invoke the relevant skill before touching code in that area — each one encodes the patterns and past bugs from this project.

| Skill | When to invoke |
|-------|----------------|
| `flutter-drift-riverpod-finance` | Any work in `lib/` — features, forms, dashboard, state, DB, auth, animations |
| `odoo18-jsonrpc-sync` | Sync code in `lib/services/odoo/`, push/pull bugs, `false`-as-empty type errors |
| `odoo18-module-authoring` | The `odoo_module/` directory, Odoo views/models, module upgrades |
| `flutter-app-release-signing` | Version bump, launcher icons, keystore, signed aab build, pre-release checklist |

## Stack

- **Flutter** (Android only; iOS disabled in `pubspec.yaml`)
- **Drift** (SQLite ORM) — replaced deprecated Isar. `DriftService.instance` singleton in `lib/services/database/`.
- **Riverpod** (code-gen via `riverpod_generator`) — providers in `lib/features/<feature>/presentation/providers/`.
- **freezed** for immutable models.
- **flutter_secure_storage** + **local_auth** for PIN/biometric lock.
- **flutter_animate** + custom `page_routes.dart` for animations.
- **Exports**: CSV, PDF, Excel, Google Sheets (`googleapis` + `google_sign_in`).
- **Odoo 18** sync via JSON-RPC (`lib/services/odoo/odoo_service.dart`).

## Build & verify

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # regenerate Drift/Riverpod/freezed
flutter analyze                                            # must be clean
flutter test                                               # unit + widget + integration
```

Code-gen targets are configured in `build.yaml`. Generated files (`*.g.dart`, `*.freezed.dart`) are excluded from analysis in `analysis_options.yaml`.

> **Note**: `build.yaml` still lists `isar_generator` from the old Isar setup. It's harmless (no Isar sources match) but can be removed when convenient.

## Layout map

```
lib/
├── core/         router, theme (page_routes), state (StateRefreshService), widgets (Animated*)
├── features/     auth, budgets, businesses, creditors, dashboard, debtors, debts,
│                 expenses, financial_years, income, insights, investments, planning,
│                 savings, search, settings
└── services/     ai, analytics, backup, data, database (Drift), export, notifications,
                  odoo, security
odoo_module/      inome Odoo 18 module (models, views, security, manifest)
test/             unit, widget, integration, services
```

## Critical conventions (don't violate)

1. **State refresh after every CRUD** — call `StateRefreshService` after insert/update/delete or the UI won't update. See the `flutter-drift-riverpod-finance` skill.
2. **Push to Odoo immediately after save** — best-effort, never block the local save on it. See `odoo18-jsonrpc-sync` skill.
3. **Use `_safeStr`/`_safeDouble`/`_safeInt`** when reading ANY field from Odoo — it returns `false` for empty Char fields and will crash Dart with a bool/String type error.
4. **Money parsing** — `double.tryParse` with thousands-separator stripping, never `double.parse`.
5. **`local_id` is the sync key** on both sides — never join Odoo records by Odoo's server `id`.
6. **Remove the dev `clearAll()` block** in `lib/main.dart` before any release (marked `REMOVE THIS IN PRODUCTION`).
7. **`ref.listen` only inside `build()`** — never in `didChangeDependencies()` or `initState()`. Riverpod asserts `debugDoingBuild` and the framework silently swallows the assertion, making the widget disappear with no visible error. Place `ref.listen` at the top of `build()` to react to provider changes.
8. **Schema bumps require build_runner** — after adding/modifying Drift tables, run `dart run build_runner build --delete-conflicting-outputs` or the generated `Database` class won't include the new table and the app will crash at runtime.
9. **Backup system runs at startup** — `main.dart` loads `BackupRegistry`, ticks `BackupScheduler`, and auto-backs-up on app version change. Don't add manual backup calls elsewhere; use the existing `BackupService` API.
10. **Adding features ≠ adding buttons** — when adding new features to the dashboard, use a "More" bottom sheet (`_showMoreSheet` pattern in `quick_actions.dart`) instead of cramming all features into the main UI row. Preserves the sleek feel. The main Quick Actions row stays at 5 buttons: Savings, Investments, View All, Add, More.
11. **Service initialization belongs at app startup** — `GoogleSheetsService.initialize()` is called in `main.dart` before `runApp()`. Never move it back to a screen's `initState`.
12. **`.env` must NOT be bundled as an asset** — `- .env` is absent from `pubspec.yaml` `flutter.assets`. On Flutter 3.44.6 neither `--dart-define` nor `--dart-define-from-file` reliably populated `String.fromEnvironment` in the installed APK, so `GoogleSheetsService` carries the **public** Web OAuth client ID as a Dart constant fallback (`_fallbackClientId`); `dotenv.load()` failures are tolerated. `--dart-define` remains an optional override. `.env` stays gitignored/dev-only and must never contain a secret. See `docs/GOOGLE_SHEETS_SYNC_SETUP.md`.
13. **Don't manually provide `serverClientId` to `GoogleSignIn`** — `google-services.json` with `client_type:3` auto-detects the web client ID. Manual provision conflicts.
14. **Drive UUID changes break Gradle caches** — if the disk mount UUID changes (e.g. `7DBE-F4CB13` → `7DBE-F4CB14`), run `flutter clean` + clear `~/.gradle/caches/jars-9/<hash>` to fix cached absolute paths.
15. **Use `AppColors` constants, never hardcoded `Color(0xFF...)` or `Colors.xxx`** — `lib/core/constants/colors.dart` defines all brand colors as `static const`. For category colors/icons, use the shared `CategoryColors` helper (`lib/core/constants/category_colors.dart`) — `colorFor()`, `iconFor()`, `planningNoteColorFor()`, `stableColorFor()`. Never copy-paste a `_getCategoryColor` map; route through `CategoryColors` so colors stay consistent app-wide.
16. **Restore prompt fires on version change + empty DB** — `BackupService.versionChangedOnLastCheck` is set by `autoBackupOnVersionChange()`. `RestorePromptProvider` checks version-changed + empty-DB + backups-exist. The `AuthWrapper` shows `RestorePromptDialog` via `ref.listen` only when authenticated. Don't add manual restore prompts elsewhere.
17. **Use custom animated routes, never plain `MaterialPageRoute`** — the theme's `SleekPageTransitionsBuilder` (`lib/core/theme/sleek_page_transitions.dart`) applies slide+fade+scale to all routes, but for explicit control use `NavigatorExtension.pushSlideRight` / `pushSlideUp` / `pushFadeScale` from `lib/core/theme/page_routes.dart`. For `pushAndRemoveUntil`, use `SlideRightPageRoute(child: ...)` directly. For swipe-back, wrap a screen's body with `SwipeBackGesture(child: ...)`.

## Key docs (read for context)

| Doc | Topic |
|-----|-------|
| `TASKLIST.md` | Completed feature work + bug-fix log (UGX forms, UnifiedTransaction, state refresh, etc.) |
| `INOME_ODOO_INTEGRATION_GUIDE.md` | Full Odoo integration: server details, module structure, sync flow, issues fixed |
| `ANIMATION_GUIDE.md` | Custom page routes, AnimatedCard/Button/FAB usage |
| `ONBOARDING_IMPLEMENTATION_SUMMARY.md` | Onboarding-once + PIN lock flow |
| `SECURITY_SETUP.md` / `SECURITY_FIXES_SUMMARY.md` / `SECURITY_TESTING.md` | Encryption, secure storage, PIN attempts, session timeout |
| `GOOGLE_SHEETS_FINAL_REPORT.md` | Google Sheets export implementation |
| `docs/GOOGLE_SHEETS_REMEDIATION.md` | Google Sheets export fixes |
| `QUICK_START.md` | Setup + run instructions |

## Environment

- Copy `.env.example` → `.env` and fill `GOOGLE_CLIENT_ID` for Google Sheets export.
- Odoo sync target: `http://62.171.181.181:7013/` (db `pharma`, module `inome`). See `INOME_ODOO_INTEGRATION_GUIDE.md`.
- Android signing: `android/key.properties` (gitignored) points to the release keystore. See `flutter-app-release-signing` skill.

## Release flow (summary)

1. Remove dev blocks in `lib/main.dart` (see skill checklist).
2. Bump `version: X.Y.Z+N` in `pubspec.yaml` (increment `+N`).
3. Regenerate launcher icons if `assets/ventures.png` changed: `dart run flutter_launcher_icons`.
4. `flutter clean && flutter pub get && flutter build appbundle --release`.
5. Output: `build/app/outputs/bundle/release/app-release.aab`.
