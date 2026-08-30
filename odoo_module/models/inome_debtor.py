from odoo import models, fields


class InomeDebtor(models.Model):
    _name = 'inome.debtor'
    _description = 'Inome Debtor (person who owes you money)'
    _order = 'due_date'
    _inherit = 'inome.business.linked.mixin'

    name = fields.Char(string='Debtor Name', required=True)
    contact_info = fields.Char(string='Contact Info')
    collateral = fields.Char(string='Collateral')
    description = fields.Char(string='Description')
    amount = fields.Float(string='Amount Owed', required=True)
    amount_repaid = fields.Float(string='Amount Repaid', default=0)
    lent_date = fields.Date(string='Lent Date')
    due_date = fields.Date(string='Due Date')
    interest_rate = fields.Float(string='Interest Rate (%)')
    interest_type = fields.Char(string='Interest Type (simple/compound)')
    payment_frequency = fields.Char(string='Payment Frequency (monthly/weekly/quarterly)')
    installment_amount = fields.Float(string='Installment Amount')
    status = fields.Char(string='Status (active/paid/defaulted)')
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
