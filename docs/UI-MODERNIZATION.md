# UI Modernization — Wave 1

Project: `personal-ventures` (Income / Expense Tracker)
Branch: `feature/ui-modernization`
Base: `bf39cd4`

## Intent

Modernize the **design language**, not the brand. Ventures Indigo is kept exactly
as-is: primary `#1B17FF`, secondary `#6C68FF`, cyan accent `#00E5FF`, and the
existing semantic income / expense colours are unchanged. No colour constant was
added, removed or edited.

The target language is clean modern fintech: generous whitespace, consistent
rounding, restrained elevation, a legible type hierarchy, tinted icon tiles,
clear chip states, one primary CTA per screen, and motion that steps aside when
the OS requests reduced motion.

## Tokens

All new tokens are **additive**; existing constants remain for compatibility.

| Concern | Tokens | Values |
| --- | --- | --- |
| Spacing | `AppTheme.spaceXs … spaceXxl` (mirrors `AppSpacing`) | 4 / 8 / 12 / 16 / 24 / 32 |
| Radius | `AppTheme.radiusXs … radiusXl` (mirrors `AppBorderRadius`) | 8 / 12 / 16 / 20 / 24 |
| Touch | `touchTargetMin = 44`, `buttonHeight = 48` | accessible targets |
| Layout | `screenPadding = 16`, `cardPadding = 16`, `sectionGap = 24` | shared gutters |
| Type | `fontSizeDisplay/Headline/Title/Body/Label` in `AppTheme`, plus scale tokens and semantic roles (`display`, `headline`, `sectionTitle`, `body`, `label`) in `AppTextStyles` | 32 / 24 / 16 / 14 / 12 |

`AppTheme.shadowSubtle` is the new resting elevation (1px offset, 4px blur,
~6% black); card themes now use a 1px border instead of a heavy shadow.

## Before / after by area

### Theme (`app_theme.dart`, `dark_theme.dart`)
- **Before:** mixed radii (8/12/16/20 literals), card shadows at 20–40% black,
  8px chip corners, 2px outlined-button borders, large button shadows.
- **After:** radii come from the shared scale; cards use a hairline border and
  no resting shadow; chips are pill-shaped with a subtle outline; buttons have
  a 48dp minimum height and restrained shadows. Light and dark (including OLED)
  themes were aligned. Brand and semantic colours were not touched.

### Typography (`text_styles.dart`)
- **Before:** flat styles with positive body letter spacing and no line-height.
- **After:** headings get tighter tracking and ~1.2 line height, body text gets
  ~1.45 line height for list readability, and five semantic role helpers were
  added. All existing methods/signatures remain.

### Shared widgets (`core/widgets/`)
- `CustomButton` — 12px token radius, 48dp minimum, theme-driven label, no
  press scale under reduced motion.
- `EmptyState` — tinted 72px icon tile (radius 20) replacing a flat circle,
  headline-level title, 48dp action button.
- `ActionCard`, `CompactActionCard`, `StatCard`, `CompactStatCard` — saturated
  gradient icon tiles replaced with tinted tiles using the same accent colour.
  `iconGradientColors` is retained as a public parameter and now seeds the
  tint colour (API stability preserved). Shadows softened; entrance fades
  collapse under reduced motion.
- `CategoryChip` / `CategoryChipCircle` — tinted resting state with a hairline
  border, solid selected state, ~44dp touch target, restrained selected shadow.
- `GradientButton` / `GradientGlassButton` — gradients retained (primary CTAs
  are the intended exception), but softer shadows and reduced-motion aware.
- `ProgressCircle` — jumps directly to the measured value under reduced motion.
- `StyledFormField`, `CustomTextField` — token radii and consistent border
  widths/padding. **Controller, focus node, validators, formatters, onChanged
  and read-only behaviour were not modified.**

### Key screens (visual polish only)
- **Dashboard** — section rhythm now uses tokens; FAB uses the radius/elevation
  tokens and skips its entrance animation under reduced motion; quick-add sheet
  gets the 20px top radius. Lock overlay, PIN logic and all navigation handlers
  are untouched.
- **Transactions** — summary header uses three tinted icon tiles with a hairline
  separator instead of a drop shadow; filter chips are pill-shaped; empty state
  and list spacing follow the token scale. Queries, grouping, sorting and
  `baseAmount` net calculation are untouched.
- **Income / Expenses lists** — gradient summary headers flattened to a single
  semantic brand colour (the gradient's first stop); tinted summary icon tiles;
  pill status badges; 16px list-card radius; tinted empty states; tokenised
  search field and FAB. Search, filter, sort, multi-currency `baseAmount`
  folding, slide-to-edit and delete logic are untouched.

## Safety

Not touched: `lib/services/database/drift_service.dart`, any schema/migration or
service logic, business profiles, account/balance logic, split logic, security
code, `ThousandsSeparatorInputFormatter`, text controllers, focus handling,
`viewInsets.bottom` padding, validation or form-save logic. No structural widget
changes were made where a change could affect behaviour.

## Verification (wave 1)

- `dart format` on the 16 edited Dart files only.
- `flutter analyze` — 0 errors.
- `flutter test --no-pub` — 123 tests passing.
- `git diff --check` — clean.
- Device screenshots are captured by QA after handoff.

## Remaining for wave 2

- Dashboard child widgets: `net_worth_card`, `safe_to_spend_card`,
  `period_comparison_card`, `quick_actions`, `cash_flow_chart`,
  `expense_breakdown`, `recent_transactions`, `transaction_item`,
  `period_selector` (the main balance card keeps its gradient by design).
- Add/edit sheets for income, expense, savings and investment.
- `glass_card.dart` / `shimmer_*` primitives and the chart widgets.
- Remaining feature screens: accounts, budgets, categories & tags, debtors,
  creditors, businesses, savings, investments, AI insights, settings, search,
  financial years, monthly reports, planning notes, onboarding / PIN flows.
- Fine-grained typography audit of screens still using hard-coded `TextStyle`
  literals; migrate them to `AppTextStyles` roles.
