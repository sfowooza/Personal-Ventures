{
    "name": "Inome Finance",
    'icon': '/inome/static/description/icon.png',
    "version": "18.0.5.1.0",
    "category": "Finance",
    "summary": "Inome personal finance sync — incomes, expenses, investments, savings, creditors, debtors, businesses",
    "description": """
        Inome Finance Module v2
        ========================
        Custom models for the Inome Flutter app.
        Supports bidirectional sync via JSON-RPC.
        All fields from the Flutter app's local SQLite database are synced.

        Models: inome.income, inome.expense, inome.investment,
        inome.savings, inome.creditor, inome.debtor, inome.business
    """,
    "author": "Inome",
    "website": "",
    "license": "LGPL-3",
    "depends": ["base", "web"],
    "data": [
        "security/ir.model.access.csv",
        "views/inome_income_views.xml",
        "views/inome_expense_views.xml",
        "views/inome_investment_views.xml",
        "views/inome_savings_views.xml",
        "views/inome_creditor_views.xml",
        "views/inome_debtor_views.xml",
        "views/inome_business_views.xml",
        "views/inome_business_selector_views.xml",
        "views/inome_menu.xml",
    ],
    "demo": [],
    "installable": True,
    "application": True,
    "auto_install": False,
}
