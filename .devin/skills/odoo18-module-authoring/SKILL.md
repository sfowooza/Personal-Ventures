---
name: odoo18-module-authoring
description: Authoring Odoo 18 custom modules the way the inome module was built — manifest, models (income/expense/investment/savings/creditor/debtor/business), views with web_ribbon status badges, notebook tabs, search filters + group by, sum totals in list, conditional visibility, menu structure, and the docker-exec upgrade workflow. Use when creating or modifying the inome Odoo module or a similar Odoo 18 custom module. Triggers on Odoo module, __manifest__.py, inome model, Odoo views, web_ribbon, ir.model.access.csv, or module upgrade.
---

# Odoo 18 Custom Module Authoring (inome pattern)

Patterns from building the `inome` module (`odoo_module/`) that mirrors this Flutter app's finance models in Odoo 18.

## Module layout

```
inome/
├── __init__.py
├── __manifest__.py          # v18.0.3.0.0
├── models/
│   ├── __init__.py          # imports all models
│   ├── inome_income.py      # inome.income
│   ├── inome_expense.py     # inome.expense
│   ├── inome_investment.py  # inome.investment
│   ├── inome_savings.py     # inome.savings
│   ├── inome_creditor.py    # inome.creditor
│   ├── inome_debtor.py      # inome.debtor
│   └── inome_business.py    # inome.business
├── security/
│   └── ir.model.access.csv  # access rights per model
├── views/
│   ├── inome_income_views.xml
│   ├── inome_expense_views.xml
│   ├── ... (one per model)
│   └── inome_menu.xml       # root + submenus, act_window actions
└── static/description/icon.png
```

## Key Rules

### Manifest (CRITICAL)
- Version format `18.0.X.Y.Z` — bump the third segment when you change models/views.
- `__manifest__.py` must list every view XML and security CSV in `data`.
- `depends` should include `base` (and `web` if you use `web_ribbon`).
- `application: True`, `installable: True`.

### Every synced model needs `local_id` (CRITICAL)
- Add `local_id = fields.Char(string='Local ID', index=True)` to every model the Flutter app syncs.
- This is the join key for push/pull (see `odoo18-jsonrpc-sync` skill).
- Also add `user_email`, `created_at`, `updated_at`, `active` for multi-user + audit.

### Model field conventions (HIGH)
- Money: `fields.Float` (not Monetary — avoids currency complications for UGX).
- Status: `fields.Selection` with string states (`received`/`pending`, `active`/`paid`/`defaulted`, etc.).
- Dates: `fields.Date` (not Datetime) for user-entered dates.
- Tags: `fields.Char` (comma-separated) — simpler than `fields.Many2many` for sync.
- Receipts/documents: `fields.Char` (comma-separated paths) for sync simplicity.
- `entity_id = fields.Many2one('inome.business')` to link income/expense to a business.

### Views — Odoo 18 Accounting-inspired UI (HIGH)
Apply these patterns in form and list/tree views:

| Pattern | XML | Purpose |
|---------|-----|---------|
| Status ribbon | `<widget name="web_ribbon" title="..."/>` | Big status banner on form |
| Status badge in list | `widget="badge"` + `decoration-success/warning/danger="status == 'received'"` | Colored status in tree |
| Notebook tabs | `<notebook><page string="Payment Details">...</page></notebook>` | Group fields into tabs |
| Sum totals in list | `sum="Total Income"` on amount field | Footer total in tree view |
| Search filters | `<filter name="this_month" ... domain="..."/>` | Quick filter buttons |
| Group by | `<filter string="Category" context="{'group_by': 'category'}"/>` | Group dropdown |
| Conditional visibility | `invisible="status != 'received'"` | Show field only when relevant |
| Value highlighting | `decoration-danger="amount > 500000"` | Red row for high values |
| Title section | `<div class="oe_title"><h1><field name="name"/></h1></div>` | Prominent primary field |

### Search view per model (HIGH)
Each model's tree view should ship with:
- Filters: This Month, This Year, status filters (Active/Received/Pending), Recurring, Overdue.
- Group By: Category, Status, Month (`context="{'group_by': 'date:month'}`), Week, Vendor/Institution.

### Menu structure (HIGH)
```xml
<menuitem id="inome_root" name="Inome" sequence="10"/>
<menuitem id="inome_income_menu" name="Income" parent="inome_root" action="action_inome_income"/>
<!-- one per model -->
```
- Root menu must NOT have an `action` attribute (a stale action caused the root menu to not open — fixed via SQL `UPDATE ir_ui_menu SET action = NULL WHERE id = 461`).
- NEVER put Python `import json` server actions in menu XML — Odoo forbids it. Use `act_window` only.

### Security / access (MEDIUM)
`security/ir.model.access.csv`:
```csv
id,name,model_id:id,group_id:id,perm_read,perm_write,perm_create,perm_unlink
access_inome_income_user,inome.income.user,model_inome_income,base.group_user,1,1,1,1
```
- One row per model.
- Grant to `base.group_user` for internal users.

### Upgrade workflow (CRITICAL — do this after every model/view change)
```bash
# 1. Upload changed files to the server
scp -r odoo_module/* root@62.171.181.181:/root/pharmacy/odoo-organized/current/port7013/addons/inome/

# 2. Upgrade the module (no need to restart Odoo for data changes, but restart for code)
ssh root@62.171.181.181 "docker exec pharma-odoo18-7013 odoo \
  --config=/etc/odoo/odoo.conf --database=pharma \
  --db_host=db --db_port=5432 --db_user=odoo --db_password=odoo \
  -u inome --stop-after-init"

# 3. Restart the container (needed for Python code changes)
ssh root@62.171.181.181 "docker restart pharma-odoo18-7013"
```
- `-u inome` = upgrade only this module (fast).
- Always restart after Python model changes; view-only changes take effect on upgrade without restart.

## Model field reference (this module)

### inome.income
`name`, `amount`, `category`, `date`, `expected_date`, `status` (received/pending), `income_stream_name`, `medium`, `account_reference`, `transaction_reference`, `is_recurring`, `recurring_day`, `recurring_period`, `tags`, `receipt_paths`, `notes`, `entity_id`, `local_id`, `user_email`, `created_at`, `updated_at`, `active`

### inome.expense
`name`, `amount`, `category`, `subcategory`, `date`, `method`, `vendor`, `location`, `is_planned`, `budget_id`, `is_recurring`, `recurring_day`, `recurring_period`, `tags`, `receipt_paths`, `notes`, `entity_id`, `local_id`, `user_email`, `created_at`, `updated_at`, `active`

### inome.investment
`name`, `amount`, `category`, `purchase_date`, `maturity_date`, `current_value`, `expected_return`, `risk_level` (low/medium/high), `status` (active/matured/sold), `institution`, `account_number`, `interest_rate`, `interest_frequency`, `documents`, `notes`, `local_id`, `user_email`, `created_at`, `updated_at`, `active`

### inome.savings
`name`, `type`, `account_number`, `institution`, `target_amount`, `current_amount`, `interest_rate`, `interest_frequency`, `opening_date`, `target_date`, `status` (active/closed), `is_active`, `local_id`, `user_email`, `created_at`, `updated_at`, `active`

### inome.creditor
`name`, `contact_info`, `description`, `amount`, `amount_paid`, `borrow_date`, `due_date`, `interest_rate`, `interest_type`, `payment_frequency`, `installment_amount`, `status` (active/paid/defaulted), `local_id`, `user_email`, `created_at`, `updated_at`, `active`

### inome.debtor
`name`, `contact_info`, `collateral`, `description`, `amount`, `amount_repaid`, `lent_date`, `due_date`, `interest_rate`, `interest_type`, `payment_frequency`, `installment_amount`, `status` (active/paid/defaulted), `local_id`, `user_email`, `created_at`, `updated_at`, `active`

### inome.business
`name`, `type` (Selection), `description`, `revenue`, `expenses`, `profit`, `location`, `contact_info`, `registration_number`, `tax_id`, `status` (active/inactive/closed), `tags`, `documents`, `local_id`, `user_email`, `created_at`, `updated_at`, `active`

## Common Bugs Fixed

| Bug | Cause | Fix |
|-----|-------|-----|
| Module not installed on cloud | Files only local | Upload to addons path, then `-u inome` |
| Missing `inome.business` model | Model file not on server | Create `inome_business.py`, add to `models/__init__.py` |
| Missing fields after upgrade | Cloud had older module version | Upload ALL updated model files, upgrade |
| Forbidden `import json` in menu | Server action with Python import | Rewrite menu XML with `act_window` only |
| Root menu won't open | Stale `action` on root menu | `UPDATE ir_ui_menu SET action = NULL WHERE id = <id>` |
