# Requirements Assessment — Ventures / IncomeExpenseTracker

**Assessment date:** 2026-11-28
**Assessed revision:** `main` @ `e56a2d2` (identical to GitHub `sfowooza/Personal-Ventures`)
**Team:** Unified-Agency senior mobile / security / accounting review team (5 parallel review streams)
**Method:** read-only static review of `lib/`, `odoo_module/`, Android config, tests and docs; plus `flutter analyze`, `flutter test` and APK inspection. No production code was changed by this assessment.

---

## 1. Executive verdict

This is a **local-first personal finance tracker with a business/entity tag**, not an income-and-expense platform covering the brief, and not an accounting system.

It is a genuinely useful Android app: it captures income and expense, has real Drift persistence, backups/restore, PIN + biometric cold-start lock, dashboards with comparisons, budgets, savings goals, debtors/creditors, and safe-to-spend. The personal-finance core (section 3) and reporting (section 2, item 6) are the strongest areas.

The gaps are not cosmetic. The money model has **no accounts/wallets, no transfers, no per-transaction currency, no splits, no reconciliation**; the business half has **no invoices, no VAT/EFRIS, no double-entry ledger, no statements, no roles or audit trail**. Several advertised features are dead code (notification reminders, resume lock, currency setting, tags). Security has two critical defects: a plaintext PIN backup on shared storage and cross-tenant data leakage in Odoo sync. The app currently builds and runs on `emulator-5554`, but has no reproducible signed release path.

**Coverage snapshot** — counts taken from the 84 requirement rows in §2.1–2.5 below, not from the longer working papers. `FAIL`, `P0`, `CONCERN` and `NARROW` are grouped with `MISSING` in the "not met / at risk" column; "partial" means a label or data structure exists but runtime behaviour is incomplete.

| Domain | Checks | Fully met | Partial | Not met / at risk | Verdict |
|---|---:|---:|---:|---:|---|
| Core (transactions, accounts, currency, entry, reports) | 27 | 6 | 10 | 11 | dashboards good; money model weak |
| Security, privacy, data integrity | 20 | 2 | 6 | 12 | two critical, multiple high risks |
| Personal finance | 11 | 5 | 3 | 3 | strongest domain |
| Business finance | 11 | 1 | 3 | 7 | structural rewrite required |
| Non-functional / delivery | 15 | 2 | 5 | 8 | Android-only, no release pipeline |
| **Total** | **84** | **16** | **27** | **41** | **~1 in 5 fully met; about half not met or at risk** |

---

## 2. Requirement matrix

Status reflects **working behaviour**, not the presence of a label, column or dormant function.

### 2.1 Core requirements (both modes)

| Requirement | Status | Evidence / finding |
|---|---|---|
| Income, expense, refund capture | PARTIAL | `enums.dart:4-16` (refund as income type); write paths `add_income_sheet.dart:418-436`, `add_expense_sheet.dart:435-455`. No expense-side credit note or refund-to-original linkage. |
| Transfer transaction type | **MISSING** | `TransactionType` is only `{credit, debit}` (`enums.dart:265-269`); `Transactions` table is seed/demo data with no user write path (`seed_data.dart:1179-1284`). |
| Amount, date, notes, receipt photo | IMPLEMENTED | `drift_service.dart:18-20,52-54,31,66,38,72`; gallery picker `add_income_sheet.dart:243-250`. Paths stored as comma-joined text, not JSON (`TagConverter`, `:478-492`). |
| Currency field on transaction | **MISSING** | No currency column; UGX hard-coded in entry forms (`add_income_sheet.dart:350-352`, `add_expense_sheet.dart:368-370`). |
| Category / account / payee-payer | PARTIAL | Expense category `drift_service.dart:56-57`; income "type" instead of category; account is free-text `accountReference` (`:28`); payer only on expenses as `vendor` (`:60`). |
| Recurring transactions | PARTIAL | Flags + generator (`drift_service.dart:34-36,68-70`, `recurring_transaction_service.dart:5-233`, `main.dart:100-106`), but frequency fixed to monthly in forms, no end date/templates, and generated income is `pending` therefore excluded from dashboards (`dashboard_provider.dart:162`). |
| Split transactions | **MISSING** | No allocation table/UI; one expense row = one category. |
| Account/wallet entities (cash, bank, MoMo, Airtel, card, SACCO) | PARTIAL | Only enum labels (`enums.dart:25-33,61-72`, `SavingsType.sacco:119`); no account table, number or identity. |
| Running balances | **MISSING** | `SavingsAccounts.currentBalance` is manually entered (`add_savings_sheet.dart:99,113,150`); nothing derived from transactions. |
| Transfers excluded from income/expense | **MISSING** | Concept does not exist. |
| Statement reconciliation | **MISSING** | Zero matches for `reconcil` in `lib/`. |
| Default category tree | PARTIAL | 18 hard-coded expense categories + subcategory map (`enums.dart:36-59`, `add_expense_sheet.dart:46-62`); no persisted hierarchy. |
| Editable sub-categories | **MISSING** | `const Map` in the entry sheet; no category management screen. |
| Cross-cutting tags | **MISSING** | `tags` columns exist (`drift_service.dart:32,67`) but all user-facing income/expense write paths pass `[]` (`add_income_sheet.dart:125,162`, `add_expense_sheet.dart:138,176`); seed data, recurring generation and import can carry tags, and planning notes have a plain comma-separated tag field, but transactions have no tag UI. |
| UGX base + USD/KES display | PARTIAL | 12 codes in `currency_formatter.dart:5-97`, but no per-record currency. |
| Manual/fetched exchange rates | **MISSING** | `CurrencyFormatter.convert()` is a no-op stub (`:169-184`); no rates table or API. |
| Reports in base currency | **MISSING** | `setCurrency()` has no callers (`:102-106`); Settings choice is inert; formatter only swaps the symbol. |
| Quick-add in 2–3 taps | PARTIAL / effectively absent | Add Income/Expense buried in "More" (`quick_actions.dart:130-141`) behind an ~8-field form; `_showQuickAddMenu()` has no caller. |
| SMS / statement / CSV / Excel / PDF import | PARTIAL | `data_service.dart:778-845` imports only the app's own encrypted CSV/XLSX backups; no telephony, external parser or PDF import. |
| Receipt OCR (optional) | **MISSING** | No OCR dependency or code. |
| Income vs expense over time | IMPLEMENTED | `dashboard_provider.dart:219-270`, `cash_flow_chart.dart`. |
| Category breakdown | IMPLEMENTED | `dashboard_provider.dart:122-130`, `expense_breakdown.dart`. |
| Cash flow | IMPLEMENTED | `dashboard_provider.dart:151` (`income − expenses`). |
| Net worth | IMPLEMENTED (caveat) | `dashboard_provider.dart:132-134`, `net_worth_history.dart`; based on manually entered balances; inconsistent sign convention vs `period_comparison_service.dart:176-185`. |
| Date filters | IMPLEMENTED (presets) | `period_filter_provider.dart:11,84-105`; no arbitrary range picker; export ignores date range. |
| Period comparison | PARTIAL | `period_comparison_service.dart:56-107`; previous net worth hard-coded to 0 (`:82-87`). |
| PDF/Excel/CSV export | PARTIAL | `data_service.dart:72-138,387-775`; CSV/PDF are AES-encrypted (not standard files), Excel unencrypted; fake sample rows injected on empty DB (`:85-111`). |

**Architectural risk:** `AppDatabase` declares 15 tables (`drift_service.dart:417-433`) but `initialize()` raw-creates only 7 (`:590-737`) because Drift `onCreate` reportedly does not fire. Schema is duplicated between Drift classes and raw SQL, with manual `ALTER TABLE` and swallowed errors. Supporting the missing core items requires a schema + migration rewrite and rework of every write path and aggregation, not UI patches.

### 2.2 Personal finance

| Requirement | Status | Evidence / finding |
|---|---|---|
| Monthly budgets per category | IMPLEMENTED | `Budgets` table + CRUD (`drift_service.dart:321-340`, `budgets_screen.dart:60-68`). No `userId`/`entityId` scope. `spent` is incremented, not recomputed → drift after edits/deletes. |
| Alerts at 80% and 100% | PARTIAL | In-app insight at configurable threshold (`budget_tracker_service.dart:42-45,63-75`), AI tiers 80%/≥90% (`financial_insights_service.dart:486-518`). Push code supports `[50,75,90,100]` but its helper has **zero callers** (`notification_helper.dart:9-11,92-93`); settings slider is inert. |
| Savings goals: target + date + progress | IMPLEMENTED (caveats) | `SavingsAccounts.targetAmount/maturityDate` (`drift_service.dart:124,131`), progress UI (`savings_screen.dart:746-788`), contribution/withdraw (`savings_provider.dart:175-203`). Date optional; milestone notifications unwired. |
| Debts lent & borrowed | IMPLEMENTED | `Creditors`/`Debtors` tables with payment recording and overdue flags (`drift_service.dart:142-204`, `debtors_screen.dart:800-845`). |
| Repayment schedules | **MISSING** | `installmentAmount`/`paymentFrequency` columns exist but have no UI or generator; used only in Odoo payloads. |
| Debt reminders | PARTIAL (unwired) | `notification_service.dart:367-436,846-865` exists; helper has no callers. Overdue badges do work. |
| Bills (Yaka, NWSC, subscriptions, school fees) | **MISSING as entity** | Only expense categories and seed descriptions; no bill table, due date, provider account or bill reminder. |
| Household / shared wallets / permissions | **MISSING** | Single local PIN user (`auth_repository.dart:20-43`, id `local_user`); entity switcher is Personal/Business only; no household/member/role constructs. |
| Spending trends | IMPLEMENTED | `financial_insights_service.dart:753-842`, `period_comparison_service.dart`, 6-month chart. Insights ignore entity/user filter (`:14-21`). |
| Biggest leaks | PARTIAL | Single top-category >40% and >5 recurring charges (`financial_insights_service.dart:149-193`); no ranked leak list. |
| Safe-to-spend | IMPLEMENTED (caveat) | Real formula (`safe_to_spend_service.dart:43-83`) and dashboard card; cash = savings only, buffer hardcoded to 0. |

### 2.3 Business finance

| Requirement | Status | Evidence / finding |
|---|---|---|
| Multiple businesses separated from personal | IMPLEMENTED (caveats) | `Businesses` table and nullable `entityId` on all money tables (`drift_service.dart:16,50,84,116,146,178,390`); scoping in `entity_context_provider.dart:4-35` and `dashboard_provider.dart:189-210`. Deleting a business reclassifies its records to **personal** (`businesses_screen.dart:512-556`); revenue/profit are manual denormalised fields. |
| Invoicing: quotes → invoices → payments → receipts | **MISSING** | No invoice/quote/payment table or any such token in `lib/` or `odoo_module/`. `receiptPaths` are JPEG paths. "Partial payment" = incrementing a scalar on a debt row (`debtors_screen.dart:800-825`). |
| AR/AP ledgers & ageing | PARTIAL | Simple loan trackers with one due date and an "Overdue Only" filter; no party master, allocations, payment history or ageing buckets. |
| VAT 18%, input/output, withholding | **MISSING** | Zero functional matches for VAT/18%/withholding in app or Odoo addon; only free-text `taxId` and an unused `tax_rate = 0` (`inome_business.py:98`). |
| EFRIS / URA e-receipting | **MISSING** | No client, device credentials, signing or QR — entirely greenfield. |
| P&L / Balance Sheet / Cash Flow / Trial Balance | PARTIAL | Cash-basis totals (`monthly_reports_provider.dart:11-34`) and net-worth heuristic (`net_worth_history_service.dart:96-98`); no accrual statements, equity, classified cash flow or trial balance. |
| Double-entry ledger underneath | **MISSING — structural blocker** | 15-table schema has no chart of accounts, journal, debit/credit lines, balanced postings or period locks. `Transactions` is a flat tag table. All rows freely mutable. |
| Owner / accountant / cashier + audit trail | **MISSING** | `Users` has no role (`drift_service.dart:205-219`); auth hardcodes `local_user`; no `changedBy`, history table, or permission checks. |
| Inventory-lite / COGS (optional) | **MISSING** | No product/stock/COGS model. |
| Payroll-lite, PAYE, NSSF deductions (optional) | **MISSING** | Salary is just an income category; NSSF is a savings type, not an employer deduction. |
| Accountant export (QuickBooks/Odoo/Excel) | PARTIAL | Excel/CSV row dumps and bespoke `inome.*` Odoo sync (`odoo_service.dart:229-460`), not `account.move`-compatible; no QuickBooks; no VAT return or trial balance. |

**Bottom line:** requirements 4 (tax/EFRIS), 5 (true statements), 6 (double-entry) and 2 (document chain) require a new accounting engine; 3 and 10 depend on 6. The Odoo addon writes to custom tables, not Odoo's `account` module, so an accountant cannot post its output.

### 2.4 Security, privacy and data integrity

| Requirement | Status | Evidence / finding |
|---|---|---|
| PIN lock | PARTIAL | Salted iterated SHA-256, escalating lockout, cold-start gate (`auth_notifier.dart:103-145`, `main.dart:172-207`); only 4 digits, 10k rounds, legacy unsalted hash still accepted. |
| PIN credential storage | **FAIL (CRITICAL)** | `pin_backup_service.dart:63-79` writes `pin_hash` + `pin_salt` as plaintext JSON to `/storage/emulated/0/Documents/Ventures/.pin_backup.json`; auto-restored (`auth_notifier.dart:31-44`). Offline brute-force of a 4-digit PIN is trivial. |
| Biometric unlock | PARTIAL | `biometric_service.dart:43-83`; `biometricOnly: false` → device PIN/password is accepted fallback; enabling needs only device auth, not app PIN. |
| Background/resume lock | **FAIL (HIGH)** | `AppLockWrapper` (`app_lock_wrapper.dart:13-210`) is never instantiated; `app_lifecycle_observer.dart` is a no-op; dashboard checks only `initState`. |
| Encryption at rest | **MISSING (HIGH)** | Plain SQLite `inome.db` (`drift_service.dart:518-559`); no SQLCipher in `pubspec.yaml`. Account numbers, notes, contacts, tax IDs are plaintext. |
| Selective field encryption | PARTIAL | AES-CBC for closed-year archives and some exports (`financial_year_service.dart:35-57`); no MAC; Excel export unencrypted. |
| Backups / restore | IMPLEMENTED | SQLite copy + JSON, SHA-256 checksum, pre-restore rollback copy, weekly scheduler, version-change auto-backup (`backup_service.dart:84-276`, `backup_scheduler.dart:14-46`). |
| Backup encryption / retention | **MISSING** | All backups plaintext (`backup_service.dart:103-111`, `data_service.dart:961-968`); registry never prunes. |
| Android backup exposure | **FAIL (HIGH)** | `allowBackup` not disabled, no backup rules, `MANAGE_EXTERNAL_STORAGE` requested (`AndroidManifest.xml:13,20`). |
| Offline-first local writes | IMPLEMENTED | Local Drift writes with best-effort single-record push. |
| Sync on reconnect / queue | PARTIAL | 30s polling + resume pull only (`real_time_sync_service.dart:6-13,96-127`); no durable outbox, retry/backoff or pending-op table. |
| Conflict handling | **MISSING** | Pull overwrites local rows unconditionally (`odoo_service.dart:516-539,588-612`). |
| Cross-tenant isolation | **FAIL (CRITICAL)** | `_createOrUpdate` matches on `local_id` alone (`odoo_service.dart:178-206`) while Odoo keys on `(local_id, user_email)` (`inome_income.py:34`); pull domains are empty; no Odoo record rules; `sudo()` trusts client-supplied email (`sync_controller.py:134-142`). |
| Transport security | PARTIAL | HTTP accepted in login UI; no scheme enforcement in `configure()` or TLS pinning. |
| Uganda DPA 2019 | **MISSING / false disclosure** | Policy says data never leaves device and no third parties (`settings_screen.dart:1953,2004,2043`) while Odoo, Google Sheets/Drive and Groq cloud AI receive financial data (`cloud_ai_service.dart:240-289`). No consent capture, controller/DPO identity, lawful basis, retention schedule, breach process or complete erasure. |
| Data subject rights | PARTIAL | Export exists; "Clear All Data" misses several tables, backups and PIN backup; `deleteAccount()` is unwired. |
| Soft delete / edit history / actor | **MISSING** | No `isDeleted`/`deletedAt`/history table; hard deletes in `settings_screen.dart:1894-1905`; only `createdAt`/`updatedAt`, overwritten by sync. |
| Multi-tenant SaaS readiness | **MISSING** | `userId`/`entityId` are scaffolding, never enforced; no tenant model. |
| Freemium / entitlement hooks | **MISSING** | No premium/license/paywall/EFRIS gating. |
| Critical-path tests | NARROW | Tests only for encryption helper and Google Sheets; none for PIN, lockout, DB/migrations, backups, Odoo sync, privacy. |

### 2.5 Non-functional / delivery

| Requirement | Status | Evidence / finding |
|---|---|---|
| Android first | IMPLEMENTED | `android/app/build.gradle:32-88`; minSdk not pinned; only debug APK exists. |
| Web (second) | **MISSING** | No `web/`; platform-sensitive plugins need a real porting strategy. |
| iOS (third) | **MISSING** | No `ios/`; `pubspec.yaml:103` `ios: false`. |
| Lists / asset size | IMPLEMENTED | `ListView.builder` in core screens; assets 640 KB, one 12 KB PNG. |
| DB / startup performance | PARTIAL | Zero Drift indexes; ~10 dashboard queries + Dart-side aggregation; pre-`runApp` awaits (`main.dart:33-48`); manual refresh via `StateRefreshService`. |
| Image handling | PARTIAL | Receipt images picked at full resolution and decoded into 100×100 thumbnails without `cacheWidth`. |
| UGX 0-decimal formatting | PARTIAL | Correct in `currency_formatter.dart:6-12` but bypassed with inconsistent `UGX`/`USh` labels in transactions and savings UI. |
| Localization (Luganda/Swahili-ready) | **MISSING** | No ARB, delegates or `flutter_localizations`; ~612 hardcoded `Text` strings. |
| Tests exist | PARTIAL | 83 tests pass in this checkout (`flutter test`); static count ~101 including integration tests. |
| Test quality | **MISSING** | Largest suite mostly asserts on locally built objects/mocks; no tests for money math, DB migrations, PIN, backups, sync or notifications. |
| Release readiness | **MISSING** | No keystore/`key.properties`, no signed AAB, no CI, no git tags; empty `proguard-rules.pro`. |
| Play policy surface | CONCERN | `MANAGE_EXTERNAL_STORAGE`, exact alarms, broad media permissions; data-safety form needed. |
| `.env` in APK | **P0** | `pubspec.yaml:95` bundles `.env`; confirmed inside debug APK; project `AGENTS.md:69` explicitly forbids this; `dotenv` takes priority over `--dart-define` (`google_sheets_service.dart:135-148`). Currently a placeholder value only. |
| Analyzer health | **FAIL** | `flutter analyze`: 7 errors (all stale integration-test APIs), 148 warnings, 893 infos. |
| Docs hygiene | PARTIAL | Thorough but stale (Isar references, `.env` contradiction, commented Groq API key at `cloud_ai_service.dart:62`). |

---

## 3. What the team got right

1. **Local-first architecture is real** — Drift SQLite, weekly auto-backups, restore with checksum and rollback copy, best-effort Odoo push hooks.
2. **Dashboards and reports are the strongest surface** — 6-month income/expense series, category breakdown, cash flow, net worth, period presets and comparisons.
3. **Personal finance depth** — budgets, savings goals with progress, creditors and debtors, safe-to-spend, AI insights are real computations wired to UI.
4. **Personal/business separation via `entityId`** is the single best-implemented business requirement.
5. **Credentials and tests** — salted PIN hashing, escalating lockout, biometric support, and 83 passing unit tests (though coverage is narrow).
6. **Small asset footprint** and virtualized lists suit low-end phones.
7. **Documentation is unusually thorough** (`AGENTS.md`, security guides, task history), even where stale.

---

## 4. Priority risk register

| # | Severity | Risk | Fix |
|---|---|---|---|
| 1 | CRITICAL | Plaintext PIN hash + salt in shared external storage; auto-restored | Remove file; force re-enrollment or derive from hardware-backed key |
| 2 | CRITICAL | Cross-tenant Odoo leakage/overwrite (`local_id` only, empty pull domains, `sudo()` + client email) | Composite `(user_email, local_id)`, record rules, derive identity from session |
| 3 | HIGH | DB unencrypted; backups plaintext; `allowBackup=true` | SQLCipher + Keystore key; encrypt backups; disable/adjust Android backup |
| 4 | HIGH | Background/resume lock dead code | Mount lifecycle observer; lock on `paused`/`detached` |
| 5 | HIGH | Privacy policy materially false; DPA 2019 obligations unmet | Rewrite disclosure; opt-in consent per processor; DSR + retention + breach process |
| 6 | HIGH | No double-entry substrate → no real statements, VAT split, trial balance, accountant export | New ledger schema + migration + rewrite amount consumers |
| 7 | HIGH | No invoices/bills/splits/accounts/transfers despite product claims | New document + account model |
| 8 | MEDIUM | `.env` bundled in APK; commented API key in source | Remove from assets, use `--dart-define`, revoke key |
| 9 | MEDIUM | Notification/reminder layer unwired; currency setting inert; tags unused | Wire existing code; add explicit 100% tier + dedup |
| 10 | MEDIUM | Exports encrypt CSV/PDF, fabricate sample data, ignore filters | Standard files, no fake rows, honour date range |
| 11 | MEDIUM | No indexes, no reactive DB streams, monolithic screens | Add indexes, `.watch()`, split screens |
| 12 | MEDIUM | No signed release path/CI; analyzer errors | CI pipeline with build_runner → analyze → test → signed AAB |

---

## 5. Delivery roadmap (sequenced, not a wish list)

**Phase 0 — Trust & release blockers (1–2 sprints).** Fix both CRITICALs and the HIGH security items; remove `.env` from assets and revoke the commented key; disable `allowBackup`; wire the resume lock; fix the 7 analyzer errors; stand up CI and a signed AAB pipeline. No new features until these land.

**Phase 1 — Core money model (4–8 weeks, structural).** Add account/wallet + transfer entities with balances that are derived, not typed; per-record currency + exchange-rate table and base-currency reporting; split allocations; persisted editable categories/tags; soft delete + edit history + actor; DB indexes and `.watch()`; honest exports. Wire notifications (80%/100%, debts, savings) early — cheap win.

**Phase 2 — Personal completion (2–4 weeks).** First-class bills with per-provider accounts and due dates; repayment schedule generator; household/members/permissions backed by real identity; make safe-to-spend use derived cash and a configurable buffer; entity scope budgets and insights.

**Phase 3 — Business accounting engine (8–16+ weeks; effectively a new product).** Chart of accounts + immutable double-entry postings with period close; quote→invoice→payment→receipt state machine and AR/AP ageing; VAT 18% (inclusive/exclusive), input/output summaries, withholding; EFRIS client (blocked on URA credentials/device — external dependency); P&L, Balance Sheet, Cash Flow, Trial Balance; owner/accountant/cashier roles with append-only audit log; map to Odoo `account.move` or a clean accountant export. COGS and payroll-lite are optional follow-ons.

**Phase 4 — Platform & scale (4–8 weeks).** ARB localization for Luganda/Swahili, bundle fonts, route all money display through `CurrencyFormatter`; decide Android-only vs web/iOS port; multi-tenant backend, entitlements/freemium gating; rebuild tests around money math, migrations, PIN, backups and sync; image compression and startup deferral.

**Rule:** do not start Phase 3 until the product decision below is made. Building a ledger under the current tag tables would mean rewriting every amount consumer twice.

---

## 6. Decisions the product owner must make

1. **Scope:** finish as a strong *personal* finance app (Phases 0–2, achievable) vs become a *business accounting/EFRIS* product (Phase 3, multi-month, new engine). The brief currently asks for both; the codebase supports only the first.
2. **EFRIS:** URA registration, device/fiscal credentials and e-receipt signing are external dependencies. Confirm access before committing to the differentiator.
3. **Multi-user/SaaS:** household mode, roles and multi-tenancy all require an identity backend. Decide before adding household or accountant roles — the local PIN model cannot support them.
4. **Platforms:** Android-only is working; web/iOS are not scaffolded and need a strategy (or an explicit decision to stay Android-first).
5. **Monetization:** no entitlement layer exists. Decide which business features are paid before Phase 3 so gating is designed in.

---

## 7. Verification performed for this assessment

```bash
flutter pub get          # succeeded
flutter analyze          # 7 errors, 148 warnings, 893 infos
flutter test --no-pub    # 83 tests passed
adb -s emulator-5554 shell getprop sys.boot_completed   # 1
git fetch origin --prune # main == origin/main == e56a2d2
```

Detailed evidence reports (Unified-Agency working papers): `/tmp/audit-core.md`, `/tmp/audit-security.md`, `/tmp/audit-personal.md`, `/tmp/audit-business.md`, `/tmp/audit-nonfunctional.md`.

---

## 8. Secondary engineering notes (from the working papers)

- Generated `.g.dart` / `.freezed.dart` files are gitignored: a clean clone cannot build until `dart run build_runner build --delete-conflicting-outputs` is run. CI must do this explicitly.
- `GoogleFonts.inter()` is used throughout `text_styles.dart` with no bundled font file, so first launch fetches from a CDN — at odds with the local-first positioning.
- Stale configuration: `build.yaml` still configures removed `isar_generator`; the manifest still carries a `llama_flutter_android` override; `README.md` still says "Generate Isar models"; `analysis_options.yaml` declares `riverpod_lint` although it is absent from `pubspec.lock`; `proguard-rules.pro` is empty despite minification being enabled.
- Monolithic files hinder maintenance: `investments_screen.dart` (2,243 lines), `settings_screen.dart` (2,140), `savings_screen.dart` (2,064), `search_screen.dart` (1,321), `odoo_service.dart` (69.8 KB), `data_service.dart` (67.3 KB). 26 presentation files query Drift directly.
- `minSdkVersion` is unpinned (`flutter.minSdkVersion`), so the device floor can drift with Flutter upgrades; no ABI splits are configured.
- Global mutable statics (`CurrencyFormatter._currentCurrency`, singleton services) are a direct cause of the untestable auth tests, and would also block multi-user/household correctness.
