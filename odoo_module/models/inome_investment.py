from odoo import models, fields


class InomeInvestment(models.Model):
    _name = 'inome.investment'
    _description = 'Inome Investment'
    _order = 'purchase_date desc'
    _inherit = 'inome.business.linked.mixin'

    name = fields.Char(string='Description', required=True)
    amount = fields.Float(string='Purchase Amount', required=True)
    category = fields.Char(string='Category (stocks/bonds/realEstate/agriculture/etc)')
    purchase_date = fields.Date(string='Purchase Date')
    maturity_date = fields.Date(string='Maturity Date')
    current_value = fields.Float(string='Current Value')
    expected_return = fields.Float(string='Expected Return')
    risk_level = fields.Char(string='Risk Level (low/medium/high)')
    status = fields.Char(string='Status (active/matured/sold)')
    institution = fields.Char(string='Institution')
    account_number = fields.Char(string='Account Number')
    interest_rate = fields.Float(string='Interest Rate (%)')
    interest_frequency = fields.Char(string='Interest Frequency (monthly/quarterly/annually)')
    documents = fields.Char(string='Documents (comma-separated)')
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
