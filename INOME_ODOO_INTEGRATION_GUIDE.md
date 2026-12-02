# Inome Odoo Integration — Complete Setup & Customization Guide

## Overview
This document covers the full integration between the **Inome Flutter app** (IncomeExpenseTracker) and a **cloud Odoo 18** instance, including module installation, bidirectional sync, and UI customization.

---

## 1. Cloud Server Details

| Item | Value |
|------|-------|
| Odoo URL | `http://62.171.181.181:7013/` (corrected 2026-11-30 — the old `:7071` was stale; 7013 is the published Odoo port) |
| SSH | `root@62.171.181.181` (key auth; ufw allowlist must include the current client IP) |
| Docker (Odoo) | `pharma-odoo18-7013` (Odoo 18; host ports 7013 web / 7014 longpolling) |
| Docker (PostgreSQL) | `pharma-odoo18-7013-db` |
| Database | `pharma` (rebuilt clean 2026-11-30 with `base` + `inome` installed) |
| Addons path on server | `/root/pharmacy/odoo-organized/current/port7013/addons/` (includes `inome`) |
| Inome module | `/root/pharmacy/odoo-organized/current/port7013/addons/inome/` |
| Odoo admin user | `fssendowooza@gmail.com` |
| Master password | Stored only in the server's `odoo.conf`; never commit it here. Rotate if it was ever exposed in git history. |

### SSH Key Setup (one-time)
```bash
chmod 600 ~/.ssh/id_rsa
ssh-add ~/.ssh/id_rsa
ssh-copy-id -o PreferredAuthentications=password root@62.171.181.181
```

---

## 2. Odoo Module Structure

```
inome/
├── __init__.py
├── __manifest__.py          # v18.0.3.0.0
├── models/
│   ├── __init__.py
│   ├── inome_income.py       # inome.income
│   ├── inome_expense.py      # inome.expense
│   ├── inome_investment.py   # inome.investment
│   ├── inome_savings.py      # inome.savings
│   ├── inome_creditor.py     # inome.creditor
│   ├── inome_debtor.py       # inome.debtor
│   └── inome_business.py     # inome.business
├── security/
│   └── ir.model.access.csv
├── views/
│   ├── inome_income_views.xml
│   ├── inome_expense_views.xml
│   ├── inome_investment_views.xml
│   ├── inome_savings_views.xml
│   ├── inome_creditor_views.xml
│   ├── inome_debtor_views.xml
│   ├── inome_business_views.xml
│   └── inome_menu.xml
└── static/
    └── description/
        └── icon.png
```

### Models & Key Fields

#### inome.income
- `name`, `amount`, `category`, `date`, `expected_date`, `status` (received/pending)
- `income_stream_name`, `medium`, `account_reference`, `transaction_reference`
- `is_recurring`, `recurring_day`, `recurring_period`
- `tags`, `receipt_paths`, `notes`, `entity_id` (business link)
- `local_id`, `user_email`, `created_at`, `updated_at`, `active`

#### inome.expense
- `name`, `amount`, `category`, `subcategory`, `date`, `method`
- `vendor`, `location`, `is_planned`, `budget_id`
- `is_recurring`, `recurring_day`, `recurring_period`
- `tags`, `receipt_paths`, `notes`, `entity_id`

#### inome.investment
- `name`, `amount`, `category`, `purchase_date`, `maturity_date`
- `current_value`, `expected_return`, `risk_level` (low/medium/high)
- `status` (active/matured/sold), `institution`, `account_number`
- `interest_rate`, `interest_frequency`, `documents`, `notes`

#### inome.savings
- `name`, `type`, `account_number`, `institution`
- `target_amount`, `current_amount`, `interest_rate`, `interest_frequency`
- `opening_date`, `target_date`, `status` (active/closed), `is_active`

#### inome.creditor
- `name`, `contact_info`, `description`, `amount`, `amount_paid`
- `borrow_date`, `due_date`, `interest_rate`, `interest_type`
- `payment_frequency`, `installment_amount`, `status` (active/paid/defaulted)

#### inome.debtor
- `name`, `contact_info`, `collateral`, `description`, `amount`, `amount_repaid`
- `lent_date`, `due_date`, `interest_rate`, `interest_type`
- `payment_frequency`, `installment_amount`, `status` (active/paid/defaulted)

#### inome.business
- `name`, `type` (Selection), `description`
- `revenue`, `expenses`, `profit`
- `location`, `contact_info`, `registration_number`, `tax_id`
- `status` (active/inactive/closed), `tags`, `documents`

---

## 3. Module Upgrade Command

```bash
ssh root@62.171.181.181 "docker exec pharma-odoo18-7013 odoo \
  --config=/etc/odoo/odoo.conf \
  --database=pharma \
  --db_host=db --db_port=5432 \
  --db_user=odoo --db_password=odoo \
  -u inome --stop-after-init"
```

After upgrade, restart the container:
```bash
ssh root@62.171.181.181 "docker restart pharma-odoo18-7013"
```

---

## 4. Flutter App — Odoo Integration

### OdooService (`lib/services/odoo/odoo_service.dart`)
- **Singleton**: `OdooService.instance`
- **Authentication**: `configure()` → `login()` → stores credentials in `SecureStorage`
- **Auto-reconnect**: `initialize()` loads stored session on app startup
- **Full sync**: `fullSync()` → `pushAllToLocal()` + `pullAllFromOdoo()`
- **Immediate push**: `pushSingleIncome()`, `pushSingleExpense()`, etc.
- **JSON-RPC**: All communication via `$_baseUrl/jsonrpc`

### Sync Flow
1. **Push**: Local Drift DB → Odoo (create or update by `local_id`)
2. **Pull**: Odoo → Local Drift DB (create or update by `local_id`)
3. **Safety helpers**: `_safeStr()`, `_safeDouble()`, `_safeInt()` handle Odoo's `false` for empty fields

### Where immediate push is called:
- `add_income_sheet.dart` — after insert/update
- `add_expense_sheet.dart` — after insert/update
- `add_investment_sheet.dart` — after insert/update
- `add_savings_sheet.dart` — after insert/update
- `add_creditor_sheet.dart` — after insert/update
- `add_debtor_sheet.dart` — after insert/update
- `creditors_screen.dart` — after payment update
- `debtors_screen.dart` — after repayment update

---

## 5. Odoo UI Customization (Inspired by Odoo 18 Accounting)

### Patterns Applied:
- **Status ribbons**: `web_ribbon` widget for status badges (Received, Pending, Active, Paid, etc.)
- **Status badges in list**: `widget="badge"` with `decoration-success/warning/danger`
- **Notebook tabs**: Organized fields into pages (Payment Details, Documents, Sync Info)
- **Search views**: Filters (This Month, This Year, Active, Overdue) + Group By (Category, Month, Week, Status)
- **Sum totals in list**: `sum="Total Income"` on amount fields
- **Conditional visibility**: `invisible="status != 'received'"` for context-relevant fields
- **Decorations**: `decoration-danger="amount > 500000"` for high-value highlighting
- **Title section**: `oe_title` with h1 for primary field

### View Features by Model:

| Model | List Sum | Status Badge | Ribbon | Search Filters | Group By |
|-------|----------|-------------|--------|---------------|----------|
| Income | Total Income | ✅ | ✅ | Received, Pending, Recurring, This Month/Year | Category, Status, Month, Week, Medium |
| Expense | Total Expenses | ✅ (Planned) | ✅ | Planned, Unplanned, Recurring, This Month/Year | Category, Subcategory, Method, Vendor, Month |
| Investment | Total Invested + Current Value | ✅ | ✅ | Active, Matured, Sold, Low/High Risk | Category, Status, Risk, Institution |
| Savings | Total Target + Current | ✅ | ✅ | Active, Closed | Type, Status, Institution |
| Creditor | Total Owed + Paid | ✅ | ✅ | Active, Paid, Defaulted, Overdue | Status, Month |
| Debtor | Total Owed + Repaid | ✅ | ✅ | Active, Paid, Defaulted, Overdue | Status, Month |
| Business | Revenue + Expenses + Profit | ✅ | ✅ | Active, Inactive, Closed | Type, Status, Location |

---

## 6. Issues Fixed During Integration

### Issue 1: Module not installed on cloud Odoo
- **Cause**: Module files were only local, not on the cloud server
- **Fix**: Uploaded module to `/root/pharmacy/odoo-organized/current/port7013/addons/inome/` and upgraded

### Issue 2: Missing `inome.business` model
- **Cause**: Business model file didn't exist on cloud server
- **Fix**: Created `inome_business.py` and added to `__init__.py`

### Issue 3: Missing fields on all models
- **Cause**: Cloud server had v1.0.0 of module, app expected v3.0.0
- **Fix**: Uploaded all updated model files and upgraded module

### Issue 4: Forbidden `import json` in menu XML
- **Cause**: Old menu XML had a server action with Python `import json`
- **Fix**: Rewrote `inome_menu.xml` with proper menu items and act_window actions

### Issue 5: Root menu not opening
- **Cause**: Root menu had a stale action reference from old module version
- **Fix**: Cleared action on root menu via SQL: `UPDATE ir_ui_menu SET action = NULL WHERE id = 461`

### Issue 6: Pull errors — `type 'bool' is not a subtype of type 'String'`
- **Cause**: Odoo returns `false` for empty `Char` fields, but Flutter code used `?? ''` which only handles `null`
- **Fix**: Added `_safeStr()`, `_safeDouble()`, `_safeInt()` helpers that handle `false`/`null`

---

## 7. Sync Results (Verified)
- **Push**: 1 business record pushed to Odoo
- **Pull**: 24 records pulled from Odoo (7 incomes, 6 expenses, 3 investments, 3 savings, 2 creditors, 2 debtors, 1 business)
- **Errors**: 0 after fixes
