from odoo import models, fields


class InomeSavings(models.Model):
    _name = 'inome.savings'
    _description = 'Inome Savings Account'
    _order = 'opening_date desc'
    _inherit = 'inome.business.linked.mixin'

    name = fields.Char(string='Account Name', required=True)
    type = fields.Char(string='Type (emergencyFund/retirement/fixedDeposit/sacco/etc)')
    account_number = fields.Char(string='Account Number')
    institution = fields.Char(string='Institution')
    target_amount = fields.Float(string='Target Amount', required=True)
    current_amount = fields.Float(string='Current Balance', required=True)
    interest_rate = fields.Float(string='Interest Rate (%)')
    interest_frequency = fields.Char(string='Interest Frequency (monthly/quarterly/annually)')
    opening_date = fields.Date(string='Opening Date')
    target_date = fields.Date(string='Target/Maturity Date')
    status = fields.Char(string='Status (active/closed)')
    is_active = fields.Boolean(string='Is Active', default=True)
    notes = fields.Text(string='Notes')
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
