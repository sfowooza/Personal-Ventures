---
name: odoo-icon-maker
description: This skill should be used when creating icons for Odoo modules. It generates modern Material Design style PNG icons (128x128) with white background, colored circle, and composable colored primitives. Updates manifest files and automatically handles web_icon references in menu XML files. Use when user asks to create, generate, or add an icon to an Odoo module.
---

> **Project-specific note (Inome Finance):**
> The local module directory is `odoo_module/` but the deployed module name on the Odoo server is `inome`.
> After running the script, fix the paths:
> ```bash
> sed -i "s|/odoo_module/static|/inome/static|" odoo_module/__manifest__.py
> sed -i 's|web_icon="odoo_module|web_icon="inome|' odoo_module/views/inome_menu.xml
> ```
> Then upload to the server and upgrade:
> ```bash
> scp odoo_module/static/description/icon.png root@62.171.181.181:/root/pharmacy/odoo-organized/current/port7013/addons/inome/static/description/icon.png
> scp odoo_module/__manifest__.py root@62.171.181.181:/root/pharmacy/odoo-organized/current/port7013/addons/inome/__manifest__.py
> scp odoo_module/views/inome_menu.xml root@62.171.181.181:/root/pharmacy/odoo-organized/current/port7013/addons/inome/views/inome_menu.xml
> ssh root@62.171.181.181 "docker exec pharma-odoo18-7013 odoo -c /etc/odoo/odoo.conf -d pharma -u inome --stop-after-init --db_host=db --db_user=odoo --db_password=odoo"
> ssh root@62.171.181.181 "docker restart pharma-odoo18-7013"
> ```

# Odoo Icon Maker

Generate professional Material Design style PNG icons for Odoo modules using composable colored primitives 
on white background with colored circle, and automatically update all related files (manifest, menu views).

## When to use

Use this skill when:
- User asks to "create icon for module X"
- User says "add icon to module Y with description Z"
- User wants to "update module icon"
- Working on a new module that needs an icon
- Module has menu but missing icon

## What you do

### Step 1: Gather Information

**From user request, identify:**
- Module name (e.g., `inventory_tracking`, `task_manager`)
- Icon description with keywords (e.g., "warehouse inventory with boxes", "task checklist and calendar")
- Optional: Custom colors for circle (e.g., "#27ae60,#229954")

**If not provided, ask:**
- "What should the icon represent?" (if description missing)
- Module name is usually obvious from context

**DO NOT ask about:**
- Symbol details (script detects primitives from keywords automatically)
- Exact positioning (handled by composition logic)

### Step 2: Run Icon Generator Script

Execute the Python script. The script path depends on where the skill is installed:

```bash
# Basic usage (recommended) — adjust path to your skill installation
# Global install: ~/.claude/skills/odoo_icon_maker/scripts/make_icon.py
# Project install: .devin/skills/odoo_icon_maker/scripts/make_icon.py
uv run --with Pillow python <skill_path>/scripts/make_icon.py \
  --module inventory_tracking \
  --description "Warehouse inventory with boxes and tracking"

# With custom circle colors (green)
uv run --with Pillow python <skill_path>/scripts/make_icon.py \
  --module task_manager \
  --description "Task checklist and calendar" \
  --colors "#27ae60,#229954"

# Dry run (preview without writing files)
uv run --with Pillow python <skill_path>/scripts/make_icon.py \
  --module reporting_analytics \
  --description "Charts and data visualization" \
  --dry-run
```

> **Note:** `--with Pillow` ensures the Pillow dependency is available without a
> separate install step. If using a venv that already has Pillow, omit it.

**How it works:**
The script detects primitives from keywords in description and automatically composes them into a modern Material Design icon.

**Icon Design:**
- White background with rounded corners
- Colored circle in center (category color or custom)
- Colored primitives on the circle (each with distinct color)

### Step 3: Primitive Detection

**Available primitives (13 total):**

1. **gear** - Gray metallic - Keywords: manufacturing, production, machine, workcenter, gear
2. **calendar** - Red header, white body - Keywords: calendar, schedule, planning, event, date
3. **checkbox** - White box, green checkmark - Keywords: task, checklist, todo, check
4. **document** - Blue - Keywords: document, file, paper, form
5. **folder** - Yellow - Keywords: folder, directory
6. **user** - Dark gray - Keywords: user, people, person, team, employee
7. **chart** - Teal bars - Keywords: chart, analytics, graph, report, statistics
8. **box** - Orange with yellow tape - Keywords: warehouse, inventory, stock, box, package
9. **message** - White bubble, blue dots - Keywords: message, chat, telegram, communication, notification
10. **settings** - Gray sliders - Keywords: settings, config, setup, preferences
11. **arrow** - White - Keywords: arrow, flow, process, workflow
12. **lock** - Golden yellow - Keywords: lock, security, secure, protection
13. **coin** - Gold coin with $ symbol - Keywords: coin, money, cash, finance, accounting, expense, income, payment, dollar, currency, wallet, bank

**Automatic composition:**
- 1 primitive detected → centered (50% size)
- 2 primitives detected → left and right (38% each)
- 3+ primitives detected → main center (42%) + right accent (25%) + small corner accent (20%)

**Example detection:**
```
Description: "Manufacturing workcenter with task planning"
Detected: gear + calendar + checkbox
Result: Gray gear (main), Red calendar (right), Green checkbox (corner)
All on colored circle on white background
```

### Step 4: Circle Colors

**Automatic circle color selection based on keywords:**
- Manufacturing/Production → Industrial blue (#34495e)
- Calendar/Planning → Red/Orange (#e74c3c)
- Tasks → Green (#2ecc71)
- Messages → Telegram blue (#0088cc)
- Documents/Folders → Purple (#9b59b6)
- Warehouse → Orange (#f39c12)
- Finance/Accounting → Deep blue (#1F4880) — checked before analytics so finance modules get blue, not teal
- Analytics → Teal (#1abc9c)
- Default → Blue (#3498db)

**Custom colors:**
Override circle color with `--colors "#color1,#color2"` (uses first color for circle)

### Step 5: Script Actions

The script automatically performs:

1. **Generate icon PNG**
   - Creates 128x128 PNG file
   - White background with rounded corners
   - Colored circle in center (category or custom color)
   - Detects primitives from description keywords
   - Draws colored primitives on circle
   - Saves to `module_name/static/description/icon.png`
   - Creates directories if they don't exist

2. **Update __manifest__.py**
   - Adds or updates `'icon': '/module_name/static/description/icon.png'`
   - Preserves existing manifest structure
   - Backs up original if changes made

3. **Check and update menu XML files**
   - Searches for `views/*menu*.xml` or `views/*views.xml` with menuitem
   - Finds root menuitem entries (without parent)
   - Adds or updates `web_icon="module_name,static/description/icon.png"`
   - Backs up original XML files
   - Reports which files were updated

4. **Validation**
   - Verifies PNG format and size
   - Checks paths are correct
   - Validates XML syntax after changes

### Step 6: Parse Script Output

Script returns JSON:

```json
{
  "status": "success",
  "icon_created": true,
  "icon_path": "addons_ticket/ticket_task_manager/static/description/icon.png",
  "manifest_updated": true,
  "menu_files_updated": [
    "views/menu_views.xml"
  ],
  "backups_created": [
    "__manifest__.py.backup",
    "views/menu_views.xml.backup"
  ],
  "warnings": []
}
```

If errors occur:
```json
{
  "status": "error",
  "error": "Module directory not found: addons_ticket/nonexistent_module",
  "icon_created": false
}
```

### Step 7: Present Results to User

**On success:**
```
✅ Icon created successfully!

Module: task_manager
Icon: static/description/icon.png (128x128 PNG)
Design: White background + green circle + colored primitives
Primitives detected: calendar (red), checkbox (green)

Files updated:
- __manifest__.py (icon path added)
- views/menu_views.xml (web_icon updated)

Backups created in case you need to rollback.

Next steps:
1. Update the module: odoo-bin -u task_manager
2. Refresh browser (Ctrl+F5)
3. Check Apps menu for new icon
```

**On partial success (icon created but no menu):**
```
✅ Icon created!

Module: task_manager
Icon: static/description/icon.png

⚠ Note: No menu XML files found
If this module should have a menu item, create one and include:
  web_icon="task_manager,static/description/icon.png"
```

**On error:**
```
❌ Error creating icon

Error: Module directory not found: task_manager

Please check:
- Module name is correct
- Module exists in addon directories
- You're in the project root directory
```

## Important Notes

**Icon Requirements (Odoo 18):**
- Format: PNG (not SVG)
- Size: 128x128 pixels
- Location: `/module_name/static/description/icon.png`
- Style: Material Design (white background, colored circle, colored primitives)

**Menu Structure:**
Root menu items need:
- NO action attribute
- web_icon attribute: `web_icon="module_name,static/description/icon.png"`
- groups attribute for access control

**Automatic Updates:**
- Script only updates ROOT menuitem entries (those without parent attribute)
- Backups are always created before modifications
- XML validation ensures no syntax errors introduced

**Color Priority (important):**
- Finance/Accounting keywords are checked BEFORE Analytics keywords in `_get_background_colors()`
- This ensures finance modules with "analytics" in the description get blue (not teal/green)
- If you add new color categories, place more specific categories before general ones

**Path mismatch (local dir ≠ deployed module name):**
- The script writes paths using the `--module` value (the local directory name)
- If your deployed module name differs (e.g. local `odoo_module` → deployed `inome`), fix paths after running:
  ```bash
  sed -i "s|/local_name/static|/deployed_name/static|" module/__manifest__.py
  sed -i 's|web_icon="local_name|web_icon="deployed_name|' module/views/*menu*.xml
  ```
- Or pass `--module` with the deployed name if the local directory matches it

**Module Update Required:**
After creating/updating the icon, upgrade the module in Odoo so the new icon appears.
The exact command depends on your Odoo deployment. Common patterns:

```bash
# Direct odoo-bin (local dev)
odoo-bin -c /etc/odoo/odoo.conf -d <database> -u <module_name> --stop-after-init

# Docker exec (container deployment)
docker exec <odoo_container> odoo -c /etc/odoo/odoo.conf -d <database> -u <module_name> --stop-after-init --db_host=<host> --db_user=<user> --db_password=<pass>

# Docker compose
docker compose -f <compose_file> run --rm odoo odoo -c <config> -d <database> -u <module_name> --stop-after-init
```

Then restart the Odoo service/container and refresh the browser (Ctrl+F5).

## Examples

**Example 1: Manufacturing module**
```
User: "Create an icon for am_workcenter_tasks - manufacturing with task planning"

You:
1. Run: make_icon.py --module am_workcenter_tasks --description "Manufacturing workcenter machine with planning calendar and task management"
2. Script detects: gear + calendar + checkbox
3. Result: White background → Dark blue circle → Gray gear + Red calendar + Green checkbox
4. Report: "Icon created with Material Design style!"
```

**Example 2: Custom colors**
```
User: "Create icon for ticket_purchase with green background"

You:
1. Run: make_icon.py --module ticket_purchase --description "Purchase orders with documents and products inventory" --colors "#27ae60,#229954"
2. Script detects: document + box
3. Result: White background → Custom green circle → Blue document + Orange box
4. Report: "Icon created with custom green circle!"
```

**Example 3: Analytics module**
```
User: "Icon for sales_reports - should show charts and analytics"

You:
1. Run: make_icon.py --module sales_reports --description "Sales analytics with charts and reports"
2. Script detects: chart + document
3. Result: White background → Teal circle → Teal bars + Blue document
4. Report: "Icon created with analytics style!"
```

**Example 4: Document management**
```
User: "Icon for doc_manager - documents and folders for teams"

You:
1. Run: make_icon.py --module doc_manager --description "Document management with folders for team collaboration"
2. Script detects: document + folder + user
3. Result: White background → Purple circle → Blue document + Yellow folder + Dark gray user
```

**Example 5: Finance/Accounting module**
```
User: "Icon for inome - finance accounting like Odoo Accounting, blue not green"

You:
1. Run: make_icon.py --module inome --description "Finance accounting income expense money tracking with payment analytics"
2. Script detects: coin + chart
3. Result: White background → Deep blue circle (#1F4880) → Gold coin with $ + Teal chart bars
4. Report: "Icon created with finance style — blue circle like Odoo Accounting!"
```

## Primitive Composition Rules

**Design structure:**
1. White background (128x128) with rounded corners
2. Colored circle in center (84% radius)
3. Colored primitives on circle

**1 primitive:**
- Centered, medium size (50% of icon)

**2 primitives:**
- First: Left side (38% size)
- Second: Right side (38% size)

**3+ primitives:**
- First: Main center (42% size)
- Second: Right accent (25% size)
- Third: Small corner accent (20% size)
- Additional primitives ignored

## Primitive Colors

Each primitive has distinct color for recognition:

- **gear** → Gray metallic (#95a5a6)
- **calendar** → Red header (#e74c3c), white body
- **checkbox** → White box, green checkmark (#2ecc71)
- **document** → Blue (#3498db)
- **folder** → Yellow (#f1c40f)
- **user** → Dark blue-gray (#34495e)
- **chart** → Teal (#1abc9c)
- **box** → Orange (#e67e22) with yellow tape
- **message** → White bubble with blue dots (#3498db)
- **settings** → Gray (#7f8c8d)
- **arrow** → White (#ffffff)
- **lock** → Golden yellow (#f1c40f)
- **coin** → Gold (#ffd700) with dark gold $ symbol (#8b6914)

## Keyword Detection Tips

**Good descriptions (specific):**
- "Manufacturing workcenter with task planning" → gear + calendar + checkbox
- "Warehouse inventory management with boxes" → box + folder
- "Team chat and messages" → message + user
- "Security settings and configuration" → lock + settings
- "Finance accounting income expense money tracking with payment analytics" → coin + chart (blue circle)

**Average descriptions:**
- "Purchase orders for tickets" → document only (need to add: "with products inventory")
- Better: "Purchase orders with documents and products inventory" → document + box

**Poor descriptions (vague):**
- "Module for management" → No primitives detected, falls back to initials
- "Helper tools" → No primitives detected

**Tip:** Use 2-3 specific keywords from the primitives list for best results. More primitives = richer icon.

## Error Handling

**Module not found:**
- Check module name matches directory name
- Verify you're in project root
- Check module exists in configured addon paths

**PIL/Pillow not available:**
- Script requires Pillow library
- Auto-install: use `uv run --with Pillow python ...` (no separate install needed)
- Manual install: `pip install Pillow`

**Permission errors:**
- Check write permissions on module directory
- Verify static/description/ is writable

**XML parsing errors:**
- Script validates XML before writing
- If errors occur, backups remain untouched
- Review menu XML structure manually

## Configuration

**No configuration required for most projects.** The script auto-detects the project root from the current working directory and searches common Odoo addon paths (`addons/`, `custom-addons/`, `extra-addons/`, `mnt/extra-addons/`, `odoo/addons/`, and CWD itself).

**If your module lives in a non-standard path**, either:
1. Run the script from the directory that contains your module, or
2. Set the `ODOO_ICON_PROJECT_ROOT` env var, or
3. Edit `config.py` to add your custom addon directory:

```python
# config.py — add your custom addon path
ADDON_DIRECTORIES = [
    '',               # CWD (module is a direct child)
    'addons',         # standard
    'custom-addons',  # custom
    'extra-addons',
    'mnt/extra-addons',
    'odoo/addons',
    'my_project/addons',  # ← add your custom path here
]
```

**Icon size** defaults to 128x128 (Odoo standard). Change in `config.py` if needed.

## Advanced Usage

**Preview before creating:**
```bash
make_icon.py --module my_module --description "..." --dry-run
```

**Custom circle colors (hex format):**
```bash
# Green circle
make_icon.py --module my_module --description "..." --colors "#27ae60,#229954"

# Blue circle
make_icon.py --module my_module --description "..." --colors "#3498db,#2980b9"

# Orange circle
make_icon.py --module my_module --description "..." --colors "#e67e22,#d35400"
```

**Note:** First color is used for the circle, second color is ignored (kept for compatibility).

## Design Philosophy

**Material Design Style:**
- Clean white background for professionalism
- Colored circle for category/brand distinction
- Each primitive has distinct color for instant recognition
- Rounded corners for modern look
- High contrast for visibility in Odoo interface

**Why colored primitives?**
- Easier to recognize at small sizes
- More visually appealing than monochrome
- Each primitive color is carefully chosen for meaning (gear=gray/metal, calendar=red/urgent, checkbox=green/done, etc.)

## Primitives Library

Full list with colors and visual descriptions:

1. **gear** - Gray metallic (#95a5a6) - Circular gear with 8 teeth and center hole
2. **calendar** - Red header (#e74c3c), white body - Calendar page with bindings and date grid
3. **checkbox** - White box, green check (#2ecc71) - Square checkbox with checkmark
4. **document** - Blue (#3498db) - Paper with folded corner and white text lines
5. **folder** - Yellow (#f1c40f) - Folder with tab
6. **user** - Dark gray (#34495e) - Person silhouette (head + shoulders)
7. **chart** - Teal (#1abc9c) - Bar chart with 4 varying height bars
8. **box** - Orange (#e67e22), yellow tape - Package with cross tape
9. **message** - White bubble, blue dots (#3498db) - Speech bubble with 3 dots
10. **settings** - Gray (#7f8c8d) - Three horizontal sliders at different positions
11. **arrow** - White (#ffffff) - Right-pointing arrow with shaft and head
12. **lock** - Golden yellow (#f1c40f) - Padlock with gray shackle and dark keyhole
13. **coin** - Gold (#ffd700) with $ symbol - Gold coin with 3D rim, inner ring detail, and $ symbol in dark gold

## References

- Script location: `<skill_install_dir>/odoo_icon_maker/scripts/make_icon.py`
- Config: `<skill_install_dir>/odoo_icon_maker/config.py` (auto-detects project root from CWD)
- Design style: Material Design inspired
- Color system: Automatic category detection with `--colors` override support
- Primitive rendering: Composable vector graphics using PIL/Pillow
- Dependencies: Pillow (auto-installed via `uv run --with Pillow`)
- Odoo compatibility: Odoo 16/17/18 (icon format unchanged across versions)