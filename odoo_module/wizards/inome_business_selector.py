from odoo import models, fields, api


class InomeBusinessSelector(models.TransientModel):
    """Wizard to select a business and view its financials.

    Provides a single screen where the user picks a business from a
    dropdown and immediately sees a full financial dashboard with
    smart buttons to drill into each financial type (incomes,
    expenses, investments, savings, creditors, debtors) filtered
    by the selected business.
    """
    _name = 'inome.business.selector'
    _description = 'Business Financials Selector'

    business_id = fields.Many2one(
        'inome.business',
        string='Select Business',
        required=True,
        domain="[('status', 'in', ['active', 'inactive'])]",
    )
    currency_id = fields.Many2one(
        'res.currency',
        string='Currency',
        default=lambda self: self.env.company.currency_id,
    )

    # === Computed financial snapshot for the selected business ===
    business_name = fields.Char(
        string='Business', compute='_compute_snapshot', store=True,
    )
    business_type = fields.Char(
        string='Type', compute='_compute_snapshot', store=True,
    )
    business_status = fields.Char(
        string='Status', compute='_compute_snapshot', store=True,
    )
    total_income = fields.Float(
        string='Total Income', compute='_compute_snapshot', store=True,
    )
    total_expense = fields.Float(
        string='Total Expenses', compute='_compute_snapshot', store=True,
    )
    net_cash_flow = fields.Float(
        string='Net Cash Flow', compute='_compute_snapshot', store=True,
    )
    total_investments = fields.Float(
        string='Total Investments', compute='_compute_snapshot', store=True,
    )
    total_savings = fields.Float(
        string='Total Savings', compute='_compute_snapshot', store=True,
    )
    total_creditors = fields.Float(
        string='Total Creditors (Outstanding)', compute='_compute_snapshot', store=True,
    )
    total_debtors = fields.Float(
        string='Total Debtors (Outstanding)', compute='_compute_snapshot', store=True,
    )
    net_worth = fields.Float(
        string='Net Worth', compute='_compute_snapshot', store=True,
    )
    income_count = fields.Integer(
        string='Income Count', compute='_compute_snapshot', store=True,
    )
    expense_count = fields.Integer(
        string='Expense Count', compute='_compute_snapshot', store=True,
    )
    investment_count = fields.Integer(
        string='Investment Count', compute='_compute_snapshot', store=True,
    )
    savings_count = fields.Integer(
        string='Savings Count', compute='_compute_snapshot', store=True,
    )
    creditor_count = fields.Integer(
        string='Creditor Count', compute='_compute_snapshot', store=True,
    )
    debtor_count = fields.Integer(
        string='Debtor Count', compute='_compute_snapshot', store=True,
    )

    @api.depends('business_id')
    def _compute_snapshot(self):
        """Compute a financial snapshot for the selected business."""
        for wiz in self:
            biz = wiz.business_id
            if not biz:
                for f in [
                    'business_name', 'business_type', 'business_status',
                    'total_income', 'total_expense', 'net_cash_flow',
                    'total_investments', 'total_savings',
                    'total_creditors', 'total_debtors', 'net_worth',
                    'income_count', 'expense_count', 'investment_count',
                    'savings_count', 'creditor_count', 'debtor_count',
                ]:
                    wiz[f] = 0 if f not in (
                        'business_name', 'business_type', 'business_status'
                    ) else False
                continue

            domain = [('business_id', '=', biz.id)]

            incomes = self.env['inome.income'].search(
                domain + [('status', '=', 'received')],
            )
            expenses = self.env['inome.expense'].search(domain)
            investments = self.env['inome.investment'].search(domain)
            savings = self.env['inome.savings'].search(domain)
            creditors = self.env['inome.creditor'].search(domain)
            debtors = self.env['inome.debtor'].search(domain)

            total_income = sum(incomes.mapped('amount'))
            total_expense = sum(expenses.mapped('amount'))
            total_investments = sum(investments.mapped('current_value'))
            total_savings = sum(savings.mapped('current_amount'))
            total_creditors = sum(c.amount - c.amount_paid for c in creditors)
            total_debtors = sum(d.amount - d.amount_repaid for d in debtors)

            wiz.business_name = biz.name
            wiz.business_type = biz.type
            wiz.business_status = biz.status
            wiz.total_income = total_income
            wiz.total_expense = total_expense
            wiz.net_cash_flow = total_income - total_expense
            wiz.total_investments = total_investments
            wiz.total_savings = total_savings
            wiz.total_creditors = total_creditors
            wiz.total_debtors = total_debtors
            wiz.net_worth = (
                total_savings + total_investments
                + total_debtors - total_creditors
            )
            wiz.income_count = len(incomes)
            wiz.expense_count = len(expenses)
            wiz.investment_count = len(investments)
            wiz.savings_count = len(savings)
            wiz.creditor_count = len(creditors)
            wiz.debtor_count = len(debtors)

    def action_view_incomes(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': f'Incomes — {self.business_id.name}',
            'res_model': 'inome.income',
            'view_mode': 'list,form',
            'domain': [('business_id', '=', self.business_id.id)],
            'context': {
                'default_business_id': self.business_id.id,
                'default_user_email': self.business_id.user_email,
            },
        }

    def action_view_expenses(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': f'Expenses — {self.business_id.name}',
            'res_model': 'inome.expense',
            'view_mode': 'list,form',
            'domain': [('business_id', '=', self.business_id.id)],
            'context': {
                'default_business_id': self.business_id.id,
                'default_user_email': self.business_id.user_email,
            },
        }

    def action_view_investments(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': f'Investments — {self.business_id.name}',
            'res_model': 'inome.investment',
            'view_mode': 'list,form',
            'domain': [('business_id', '=', self.business_id.id)],
            'context': {
                'default_business_id': self.business_id.id,
                'default_user_email': self.business_id.user_email,
            },
        }

    def action_view_savings(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': f'Savings — {self.business_id.name}',
            'res_model': 'inome.savings',
            'view_mode': 'list,form',
            'domain': [('business_id', '=', self.business_id.id)],
            'context': {
                'default_business_id': self.business_id.id,
                'default_user_email': self.business_id.user_email,
            },
        }

    def action_view_creditors(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': f'Creditors — {self.business_id.name}',
            'res_model': 'inome.creditor',
            'view_mode': 'list,form',
            'domain': [('business_id', '=', self.business_id.id)],
            'context': {
                'default_business_id': self.business_id.id,
                'default_user_email': self.business_id.user_email,
            },
        }

    def action_view_debtors(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': f'Debtors — {self.business_id.name}',
            'res_model': 'inome.debtor',
            'view_mode': 'list,form',
            'domain': [('business_id', '=', self.business_id.id)],
            'context': {
                'default_business_id': self.business_id.id,
                'default_user_email': self.business_id.user_email,
            },
        }

    def action_open_business_form(self):
        """Open the full business form view with all details."""
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': self.business_id.name,
            'res_model': 'inome.business',
            'res_id': self.business_id.id,
            'view_mode': 'form',
        }
