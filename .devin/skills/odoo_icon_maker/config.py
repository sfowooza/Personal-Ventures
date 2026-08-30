"""
Configuration for Odoo Icon Maker — Inome Finance project

Customized for the IncomeExpenseTracker project structure.
The Odoo module lives in ./odoo_module/ locally but is deployed as "inome" on the server.
"""

from pathlib import Path

# Project root (the IncomeExpenseTracker repo root)
PROJECT_ROOT = Path(__file__).parent.parent.parent.parent

# Odoo addon directories (relative to PROJECT_ROOT)
# The local module directory is "odoo_module" but the deployed module name is "inome"
ADDON_DIRECTORIES = [
    'odoo_module',
    'addons',
    'mnt/extra-addons',
    'extra-addons',
]

# The actual module name on the Odoo server (for icon paths in manifest/menu XML).
# When the script writes paths, it uses the --module flag value. If the local
# directory name differs from the deployed module name, fix the paths after
# running the script:
#   sed -i "s|/odoo_module/static|/inome/static|" __manifest__.py
#   sed -i 's|web_icon="odoo_module|web_icon="inome|' views/inome_menu.xml
DEPLOYED_MODULE_NAME = 'inome'

# Icon size in pixels (Odoo standard is 128x128)
ICON_SIZE = 128
