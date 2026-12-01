---
name: odoo18-jsonrpc-sync
description: Bidirectional sync between this Flutter app (Inome) and a cloud Odoo 18 instance via JSON-RPC. Covers OdooService singleton, configure/login with SecureStorage session persistence, push/pull by local_id, and the critical _safeStr/_safeDouble/_safeInt helpers that handle Odoo returning false for empty Char fields. Use when adding sync, fixing pull/push errors, wiring a new model into sync, or debugging 'type bool is not subtype of String' errors. Triggers on Odoo, JSON-RPC, sync, push, pull, OdooService, local_id, or false-as-empty handling in this repo.
---

# Odoo 18 JSON-RPC Sync from Flutter (Inome)

Patterns from wiring this app's Drift local DB to a cloud Odoo 18 instance. The integration lives in `lib/services/odoo/odoo_service.dart`.

## Connection details (this project)

| Item | Value |
|------|-------|
| Odoo URL | `http://62.171.181.181:7013/` |
| JSON-RPC endpoint | `$_baseUrl/jsonrpc` |
| Docker (Odoo) | `pharma-odoo18-7013` |
| Docker (Postgres) | `pharma-odoo18-7013-db` |
| Database | `pharma` |
| Module | `inome` (v18.0.3.0.0) at `/root/pharmacy/odoo-organized/current/port7013/addons/inome/` |
| Auth | `login()` stores uid + credentials in `SecureStorage` |

## Key Rules

### OdooService is a singleton (CRITICAL)
- `OdooService.instance` — never instantiate directly.
- Lifecycle: `configure(url, db)` → `login(user, pass)` → stores session → `initialize()` on app startup reloads stored session.
- All calls go through `$_baseUrl/jsonrpc` with `jsonrpc: "2.0"` envelope.

### Sync by `local_id`, not by Odoo's `id` (CRITICAL)
- Every pushed record carries a `local_id` (UUID from the Flutter side).
- **Push**: local Drift → Odoo. Match existing Odoo record by `local_id`; create if missing, update if present.
- **Pull**: Odoo → local Drift. Match local record by `local_id`; create if missing, update if present.
- Never use Odoo's server `id` as the join key — it changes if the DB is restored.

### `false`-as-empty handling (CRITICAL — most common bug)
Odoo returns `false` (a bool) for empty `Char`/`Text`/`Many2one` fields, NOT `null` or `""`. Dart code that does `value ?? ''` will NOT catch `false` and will crash with `type 'bool' is not a subtype of type 'String'`.

Always use these helpers when reading Odoo responses:
```dart
String _safeStr(dynamic v) {
  if (v == null || v is bool) return '';
  if (v is! String) return v.toString();
  return v;
}
double _safeDouble(dynamic v) {
  if (v == null || v is bool) return 0.0;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0.0;
  return 0.0;
}
int _safeInt(dynamic v) {
  if (v == null || v is bool) return 0;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}
```
Apply to EVERY field read from Odoo, even ones you "know" are non-empty — Odoo's behavior changes by field type and module version.

### Immediate push after every CRUD (HIGH)
After insert/update on any synced entity, push that single record to Odoo immediately (don't wait for full sync). Call sites:
- `add_income_sheet.dart` → `pushSingleIncome()`
- `add_expense_sheet.dart` → `pushSingleExpense()`
- `add_investment_sheet.dart` → `pushSingleInvestment()`
- `add_savings_sheet.dart` → `pushSingleSavings()`
- `add_creditor_sheet.dart` → `pushSingleCreditor()`
- `add_debtor_sheet.dart` → `pushSingleDebtor()`
- `creditors_screen.dart` → after payment update
- `debtors_screen.dart` → after repayment update

Pattern:
```dart
await DriftService.instance.insertIncome(income);
StateRefreshService.instance.refreshAll();
try {
  await OdooService.instance.pushSingleIncome(income);
} catch (_) { /* sync is best-effort; local save already succeeded */ }
```

### Full sync flow (HIGH)
`fullSync()` = `pushAllToLocal()` then `pullAllFromOdoo()` (in that order, so local changes win on conflict during push, then server changes are merged down).

### JSON-RPC call shape (MEDIUM)
```dart
final res = await http.post(
  Uri.parse('$_baseUrl/jsonrpc'),
  headers: {'Content-Type': 'application/json'},
  body: jsonEncode({
    'jsonrpc': '2.0',
    'method': 'call',
    'params': {
      'service': 'object',
      'method': 'execute_kw',
      'args': [db, uid, password, model, method, args, kwargs],
    },
  }),
);
```
- `search_read` for pulls: `args = [[['local_id', '=', lid]]]`, `kwargs = {'limit': 1}`.
- `create` or `write` for pushes: match by `local_id` first.
- Always check `res.body` for an `error` key before parsing `result`.

### Synced models (reference)
`inome.income`, `inome.expense`, `inome.investment`, `inome.savings`, `inome.creditor`, `inome.debtor`, `inome.business`. See the `odoo18-module-authoring` skill for field lists.

## Common Bugs Fixed

| Bug | Cause | Fix |
|-----|-------|-----|
| `type 'bool' is not a subtype of type 'String'` on pull | Odoo returns `false` for empty Char | `_safeStr`/`_safeDouble`/`_safeInt` on every field |
| Module not found on cloud | Module only local | Upload to `/root/pharmacy/odoo-organized/current/port7013/addons/inome/`, upgrade |
| Missing fields after upgrade | Cloud had v1.0.0, app expected v3.0.0 | Upload all updated model files, `-u inome` |
| Duplicate records on repeated push | No `local_id` match before create | Always `search_read` by `local_id` first, then `write` or `create` |
| Forbidden `import json` in menu XML | Server action with Python import | Rewrite menu XML with `act_window` only |

## Module upgrade command (reference)
```bash
ssh root@62.171.181.181 "docker exec pharma-odoo18-7013 odoo \
  --config=/etc/odoo/odoo.conf --database=pharma \
  --db_host=db --db_port=5432 --db_user=odoo --db_password=odoo \
  -u inome --stop-after-init"
ssh root@62.171.181.181 "docker restart pharma-odoo18-7013"
```
