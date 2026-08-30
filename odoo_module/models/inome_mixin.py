from odoo import models, fields, api


class BusinessLinkedMixin(models.AbstractModel):
    """Mixin for financial models that should be linked to a business.

    Adds a proper Many2one `business_id` to `inome.business` while keeping
    the legacy `entity_id` (Integer) and `user_email` (Char) fields used by
    the Flutter app sync.

    Auto-linking rules:
    - If `business_id` is set → `entity_id` is synced from `business_id.local_id`
    - If `entity_id` is set but `business_id` is not → look up the business
      by `local_id` + `user_email` and set `business_id`
    - If `entity_id` is 0 or False → `business_id` is cleared (personal record)
    """
    _name = 'inome.business.linked.mixin'
    _description = 'Business-Linked Mixin'

    business_id = fields.Many2one(
        'inome.business',
        string='Business',
        index=True,
        ondelete='set null',
        help="Business this record belongs to. Empty = personal (not business-linked).",
    )
    business_name = fields.Char(
        string='Business Name',
        related='business_id.name',
        store=True,
        readonly=True,
    )

    @api.onchange('business_id')
    def _onchange_business_id(self):
        """Sync entity_id from business_id.local_id when business is selected."""
        if self.business_id:
            if self.business_id.local_id and self.business_id.local_id.isdigit():
                self.entity_id = int(self.business_id.local_id)
            if self.business_id.user_email:
                self.user_email = self.business_id.user_email
        else:
            self.entity_id = 0

    def _link_business_from_entity(self, vals):
        """Auto-set business_id from entity_id + user_email if not provided.

        Called from create() and write().
        """
        entity_id = vals.get('entity_id')
        user_email = vals.get('user_email')

        # If business_id is explicitly being set, don't override
        if 'business_id' in vals:
            return vals

        # Need entity_id and user_email to look up
        if entity_id is None and user_email is None:
            return vals

        # Get effective values (from vals or existing record)
        if entity_id is None:
            entity_id = self.entity_id if hasattr(self, 'entity_id') else 0
        if user_email is None:
            user_email = self.user_email if hasattr(self, 'user_email') else ''

        # entity_id = 0 or False means personal (no business)
        if not entity_id or entity_id == 0:
            vals['business_id'] = False
            return vals

        # Look up business by local_id + user_email
        business = self.env['inome.business'].sudo().search([
            ('local_id', '=', str(entity_id)),
            ('user_email', '=', user_email),
        ], limit=1)

        if business:
            vals['business_id'] = business.id
        else:
            vals['business_id'] = False

        return vals

    @api.model_create_multi
    def create(self, vals_list):
        for vals in vals_list:
            vals = self._link_business_from_entity(vals)
        return super().create(vals_list)

    def write(self, vals):
        # Only auto-link if business_id is not in vals and entity_id/user_email is
        if 'business_id' not in vals and ('entity_id' in vals or 'user_email' in vals):
            for record in self:
                record_vals = dict(vals)
                record_vals = record._link_business_from_entity(record_vals)
                super(BusinessLinkedMixin, record).write(record_vals)
            return True
        return super().write(vals)
