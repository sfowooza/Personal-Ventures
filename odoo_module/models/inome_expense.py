from odoo import models, fields


class InomeExpense(models.Model):
    _name = 'inome.expense'
    _description = 'Inome Expense'
    _order = 'date desc'
    _inherit = 'inome.business.linked.mixin'

    name = fields.Char(string='Description', required=True)
    amount = fields.Float(string='Amount', required=True)
    category = fields.Char(string='Category (food/transport/utilities/etc)')
    subcategory = fields.Char(string='Subcategory')
    date = fields.Date(string='Date Spent')
    method = fields.Char(string='Payment Method (cash/debitCard/bankTransfer/mobileMoney)')
    vendor = fields.Char(string='Vendor')
    location = fields.Char(string='Location')
    is_planned = fields.Boolean(string='Planned', default=False)
    budget_id = fields.Char(string='Budget ID')
    tags = fields.Char(string='Tags (comma-separated)')
    receipt_paths = fields.Char(string='Receipt File Paths (comma-separated)')
    notes = fields.Text(string='Notes')
    is_recurring = fields.Boolean(string='Recurring', default=False)
    recurring_day = fields.Integer(string='Recurring Day of Month')
    recurring_period = fields.Char(string='Recurring Period (weekly/monthly/quarterly/yearly)')
    local_id = fields.Char(string='Local ID (Flutter)', required=True)
    user_email = fields.Char(string='User Email', required=True)
    entity_id = fields.Integer(string='Entity ID (null=personal, businessId=business)')
    created_at = fields.Datetime(string='Created At')
    updated_at = fields.Datetime(string='Updated At')
    active = fields.Boolean(string='Active', default=True)

    _sql_constraints = [
        ('uniq_local_id', 'unique(local_id, user_email)',
         'Local ID must be unique per user'),
    ]
