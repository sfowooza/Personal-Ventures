from odoo import models, fields, api


class InomeBusiness(models.Model):
    _name = 'inome.business'
    _description = 'Business Entity for Income/Expense Tracking'
    _order = 'name asc'

    name = fields.Char(string='Business Name', required=True)
    local_id = fields.Char(string='Local ID (Flutter)', required=True)
    user_email = fields.Char(string='User Email', required=True)

    type = fields.Selection([
        ('retail', 'Retail'),
        ('service', 'Service'),
        ('manufacturing', 'Manufacturing'),
        ('agriculture', 'Agriculture'),
        ('food', 'Food'),
        ('technology', 'Technology'),
        ('consulting', 'Consulting'),
        ('transport', 'Transport'),
        ('realEstate', 'Real Estate'),
        ('construction', 'Construction'),
        ('other', 'Other'),
    ], string='Business Type', default='other')

    description = fields.Text(string='Description')

    # === Financial tracking (manual/legacy fields — kept for backward compat) ===
    revenue = fields.Float(string='Revenue (Manual)', default=0)
    expenses = fields.Float(string='Expenses (Manual)', default=0)
    profit = fields.Float(string='Profit (Manual)', default=0)

    # === Computed financial fields (aggregated from linked records) ===
    total_income = fields.Float(
        string='Total Income',
        compute='_compute_financials',
        store=True,
    )
    total_expense = fields.Float(
        string='Total Expenses',
        compute='_compute_financials',
        store=True,
    )
    total_investments = fields.Float(
        string='Total Investments',
        compute='_compute_financials',
        store=True,
    )
    total_savings = fields.Float(
        string='Total Savings',
        compute='_compute_financials',
        store=True,
    )
    total_creditors = fields.Float(
        string='Total Creditors (You Owe)',
        compute='_compute_financials',
        store=True,
    )
    total_debtors = fields.Float(
        string='Total Debtors (Owed To You)',
        compute='_compute_financials',
        store=True,
    )
    net_cash_flow = fields.Float(
        string='Net Cash Flow',
        compute='_compute_financials',
        store=True,
    )
    net_worth = fields.Float(
        string='Net Worth',
        compute='_compute_financials',
        store=True,
    )
    transaction_count = fields.Integer(
        string='Transaction Count',
        compute='_compute_financials',
        store=True,
    )

    # === Business details ===
    location = fields.Char(string='Location')
    contact_info = fields.Char(string='Contact Info')
    registration_number = fields.Char(string='Registration Number')
    tax_id = fields.Char(string='Tax ID')

    # === Additional business tracking fields ===
    currency = fields.Char(string='Currency', default='UGX')
    website = fields.Char(string='Website')
    email = fields.Char(string='Business Email')
    phone = fields.Char(string='Phone')
    logo = fields.Char(string='Logo Path')
    industry = fields.Char(string='Industry')
    founded_date = fields.Date(string='Founded Date')
    employee_count = fields.Integer(string='Employee Count', default=0)
    annual_revenue_target = fields.Float(string='Annual Revenue Target', default=0)
    monthly_budget = fields.Float(string='Monthly Budget', default=0)
    tax_rate = fields.Float(string='Tax Rate (%)', default=0)

    # Banking
    bank_name = fields.Char(string='Bank Name')
    bank_account = fields.Char(string='Bank Account Number')
    mobile_money_number = fields.Char(string='Mobile Money Number')

    # Address
    address_street = fields.Char(string='Street')
    address_city = fields.Char(string='City')
    address_state = fields.Char(string='State/Province')
    address_country = fields.Char(string='Country', default='Uganda')
    address_zip = fields.Char(string='Zip/Postal Code')

    # Status
    status = fields.Selection([
        ('active', 'Active'),
        ('inactive', 'Inactive'),
        ('closed', 'Closed'),
    ], string='Status', default='active')

    notes = fields.Text(string='Notes')
    tags = fields.Char(string='Tags (comma-separated)')
    documents = fields.Char(string='Documents (comma-separated)')

    created_at = fields.Datetime(string='Created At')
    updated_at = fields.Datetime(string='Updated At')
    active = fields.Boolean(string='Active', default=True)

    _sql_constraints = [
        ('uniq_local_id', 'unique(local_id, user_email)',
         'Local ID must be unique per user'),
    ]

    @api.depends('revenue', 'expenses', 'profit')
    def _compute_financials(self):
        """Compute aggregated financials from all linked records.

        Uses the proper business_id Many2one relationship to find linked
        incomes, expenses, investments, savings, creditors, debtors.

        Net Worth = Total Savings + Total Investments + Total Debtors - Total Creditors
        Net Cash Flow = Total Income - Total Expenses
        """
        for business in self:
            domain_base = [('business_id', '=', business.id)]

            # Total income (received only)
            incomes = self.env['inome.income'].search(
                domain_base + [('status', '=', 'received')],
            )
            total_income = sum(incomes.mapped('amount'))

            # Total expenses
            expenses = self.env['inome.expense'].search(domain_base)
            total_expense = sum(expenses.mapped('amount'))

            # Total investments (current value)
            investments = self.env['inome.investment'].search(domain_base)
            total_investments = sum(investments.mapped('current_value'))

            # Total savings (current amount)
            savings = self.env['inome.savings'].search(domain_base)
            total_savings = sum(savings.mapped('current_amount'))

            # Total creditors (remaining = amount - amount_paid)
            creditors = self.env['inome.creditor'].search(domain_base)
            total_creditors = sum(
                c.amount - c.amount_paid for c in creditors
            )

            # Total debtors (remaining = amount - amount_repaid)
            debtors = self.env['inome.debtor'].search(domain_base)
            total_debtors = sum(
                d.amount - d.amount_repaid for d in debtors
            )

            # Net worth = assets + debtors - creditors
            # (savings + investments are assets; debtors are owed to you; creditors are liabilities)
            business.total_income = total_income
            business.total_expense = total_expense
            business.total_investments = total_investments
            business.total_savings = total_savings
            business.total_creditors = total_creditors
            business.total_debtors = total_debtors
            business.net_cash_flow = total_income - total_expense
            business.net_worth = (
                total_savings
                + total_investments
                + total_debtors
                - total_creditors
            )
            business.transaction_count = (
                len(incomes) + len(expenses) + len(investments)
                + len(savings) + len(creditors) + len(debtors)
            )

    @api.model_create_multi
    def create(self, vals_list):
        for vals in vals_list:
            vals['updated_at'] = fields.Datetime.now()
        return super().create(vals_list)

    def write(self, vals):
        vals['updated_at'] = fields.Datetime.now()
        return super().write(vals)

    def _get_entity_domain(self):
        """Return domain filter for records linked to this business."""
        self.ensure_one()
        return [('business_id', '=', self.id)]

    def action_view_incomes(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': 'Business Incomes',
            'res_model': 'inome.income',
            'view_mode': 'list,form',
            'domain': self._get_entity_domain(),
            'context': {
                'default_business_id': self.id,
                'default_entity_id': int(self.local_id) if self.local_id and self.local_id.isdigit() else 0,
                'default_user_email': self.user_email,
            },
        }

    def action_view_expenses(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': 'Business Expenses',
            'res_model': 'inome.expense',
            'view_mode': 'list,form',
            'domain': self._get_entity_domain(),
            'context': {
                'default_business_id': self.id,
                'default_entity_id': int(self.local_id) if self.local_id and self.local_id.isdigit() else 0,
                'default_user_email': self.user_email,
            },
        }

    def action_view_investments(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': 'Business Investments',
            'res_model': 'inome.investment',
            'view_mode': 'list,form',
            'domain': self._get_entity_domain(),
            'context': {
                'default_business_id': self.id,
                'default_entity_id': int(self.local_id) if self.local_id and self.local_id.isdigit() else 0,
                'default_user_email': self.user_email,
            },
        }

    def action_view_savings(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': 'Business Savings',
            'res_model': 'inome.savings',
            'view_mode': 'list,form',
            'domain': self._get_entity_domain(),
            'context': {
                'default_business_id': self.id,
                'default_entity_id': int(self.local_id) if self.local_id and self.local_id.isdigit() else 0,
                'default_user_email': self.user_email,
            },
        }

    def action_view_creditors(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': 'Business Creditors',
            'res_model': 'inome.creditor',
            'view_mode': 'list,form',
            'domain': self._get_entity_domain(),
            'context': {
                'default_business_id': self.id,
                'default_entity_id': int(self.local_id) if self.local_id and self.local_id.isdigit() else 0,
                'default_user_email': self.user_email,
            },
        }

    def action_view_debtors(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': 'Business Debtors',
            'res_model': 'inome.debtor',
            'view_mode': 'list,form',
            'domain': self._get_entity_domain(),
            'context': {
                'default_business_id': self.id,
                'default_entity_id': int(self.local_id) if self.local_id and self.local_id.isdigit() else 0,
                'default_user_email': self.user_email,
            },
        }

    def action_recompute_financials(self):
        """Manually trigger recompute of all financial fields."""
        self._compute_financials()
        return True
