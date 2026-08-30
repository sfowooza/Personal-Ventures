# Ventures IncomeExpenseTracker — UX/UI Design Audit Report

**Auditor:** UX Researcher, Unified Agency  
**Date:** July 21, 2026  
**App Version:** 1.0.0  
**Theme:** Ventures Brand — Primary `#1B17FF`, Secondary `#6C68FF`, Accent Blue `#4FC3F7`, Accent Purple `#7C4DFF`, Accent Teal `#00E5FF`  
**Stack:** Flutter + Riverpod + Drift (SQLite) + flutter_animate  

---

## Executive Summary

The Ventures IncomeExpenseTracker is a feature-rich personal finance app with strong foundational architecture. The Ventures brand theme (`#1B17FF` primary, gradients, glassmorphism tokens) is well-defined, and the app already leverages `flutter_animate` for entrance animations. This audit identifies **32 specific UX issues** across 15 screens and provides actionable recommendations organized by screen, with a dedicated section for cross-cutting animation and motion improvements.

**Top 5 High-Impact Findings:**
1. **Dark theme uses wrong primary color** — `dark_theme.dart` seeds from `AppColors.primaryGreen` (which aliases to `#1B17FF`), but the dark FAB, buttons, and switches reference `AppColors.primaryGreen`/`secondaryGreen` (`#4CAF50`) — a green that doesn't match the Ventures blue brand
2. **No haptic feedback anywhere** — critical for a financial app where confirming a delete, completing a transfer, or toggling a switch should give tactile confirmation
3. **Loading states are plain `CircularProgressIndicator`** — every screen falls back to a basic spinner with no skeleton/placeholder patterns
4. **Dashboard notification bell has empty `onPressed`** — dead UI element with no handler
5. **Duplicate `_SummaryItem` widgets** — copy-pasted identically across income, expense, creditor, debtor, and business screens (5 copies)

---

## 1. Dashboard Screen

**File:** `lib/features/dashboard/presentation/screens/dashboard_screen.dart`  
**Widgets Audited:** `DashboardScreen`, `_LockScreenOverlay`, `QuickActions`, `RecentTransactions`, `NetWorthCard`, `PeriodComparisonCard`, `SafeToSpendCard`

### Current State
- Uses `CustomScrollView` with `SliverAppBar` (pinned, elevation 0)
- Staggered entrance animations on all dashboard cards (delay increments of 80ms)
- Pull-to-refresh via `RefreshIndicator` with 600ms artificial delay
- FAB uses `AnimatedFAB` with Hero animation support
- Quick-add menu as modal bottom sheet with animated list items

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| D1 | **Notification bell `onPressed` is empty** — `(Notifications)` icon does nothing, giving users a dead interactive element | High | `dashboard_screen.dart:197` |
| D2 | **No skeleton/placeholder loading** — dashboard relies on Riverpod `AsyncValue` but the initial load state isn't visible (the screen goes straight to content or shows a bare spinner in auth wrapper) | Medium | `dashboard_screen.dart` |
| D3 | **`_LockScreenOverlay` hardcoded `Colors.white` background** — doesn't respect dark theme | Medium | `dashboard_screen.dart:218` |
| D4 | **Welcome text "Welcome to Ventures / Your Financial Hub"** — two-line AppBar title is vertically cramped; the subtitle `titleSmall` with `onSurfaceVariant` color on white is low contrast (WCAG below 4.5:1) | Medium | `dashboard_screen.dart:159-171` |
| D5 | **Quick-actions grid is 4 columns** — icons are cramped on small screens (< 360dp); the "More" button hides 13 additional features behind a bottom sheet | Medium | `quick_actions.dart:43-79` |
| D6 | **FAB "Add" label disappears** when scrolling — the `AnimatedFAB` has `isExtended: true` but no scroll listener to collapse it on scroll-down (Material 3 convention) | Low | `dashboard_screen.dart:290-301` |
| D7 | **Bottom sheet drag handle** is manually created (`Container` 40×4) rather than using `DraggableScrollableSheet` or `showModalBottomSheet` with `DragHandle` | Low | `dashboard_screen.dart:318-326` |

### Recommended Improvements

1. **D1 — Wire up notifications or remove the icon.** If notifications aren't implemented yet, replace with a disabled icon with tooltip "Coming soon" rather than a dead `onPressed: () {}`.

2. **D2 — Add skeleton shimmer loading.** Use `shimmer` package or `flutter_animate` to create placeholder cards that pulse during initial load:
   ```dart
   // Replace bare CircularProgressIndicator with:
   Container(
     height: 200,
     decoration: BoxDecoration(
       color: theme.colorScheme.surfaceContainerHighest,
       borderRadius: BorderRadius.circular(16),
     ),
   ).animate(onPlay: (c) => c.repeat())
     .shimmer(duration: 1200.ms, color: theme.colorScheme.surface)
   ```

3. **D3 — Fix lock screen theme.** Replace `Colors.white` with `theme.colorScheme.surface`:
   ```dart
   backgroundColor: theme.colorScheme.surface, // not Colors.white
   ```

4. **D4 — Improve AppBar contrast.** Use `bodyMedium` (14px) instead of `titleSmall` (14px w500) for the welcome line, and ensure the text color passes WCAG AA. Add `fontWeight: FontWeight.w500` to the subtitle.

5. **D5 — Reduce Quick Actions to 3 items + "More".** Show the 3 most-used (Income, Expense, View All) and move everything else to the "More" bottom sheet.

### Animation Suggestions

- **Dashboard card entrance:** Already well-implemented with staggered `fadeIn + slideY`. Consider adding a subtle `scale` from 0.97 → 1.0 for a "materializing" feel.
- **Pull-to-refresh:** Add a Ventures-branded circular indicator using `RefreshProgressIndicator` with `valueColor: AlwaysStoppedAnimation(AppTheme.venturesPrimary)` and a logo overlay.
- **FAB collapse on scroll:** Listen to the `CustomScrollView` scroll position and transition `AnimatedFAB` from extended to compact when scrolling down.
- **Lock screen:** Add a shake animation (`HapticFeedback.heavyImpact()` + animated shake) on failed PIN entry.

---

## 2. Income List Screen

**File:** `lib/features/income/presentation/screens/income_list_screen.dart`

### Current State
- Standard `Scaffold` with `AppBar`, search bar, summary gradient card, and `ListView.builder`
- Summary card uses Ventures blue gradient (`AppColors.incomeColor` → `AppColors.primary`)
- List items use `Slidable` for edit/delete actions
- Search field with clear button
- Sort and filter via `AlertDialog`

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| I1 | **Summary card text "Total Income" label** uses hardcoded `TextStyle(color: Colors.white70, fontSize: 12)` — not from theme, breaks in high-contrast mode | Low | `income_list_screen.dart:398-402` |
| I2 | **`_SummaryItem` duplicated** — identical widget exists in expense, creditor, debtor, and business screens. Extract to `lib/core/widgets/summary_item.dart` | Medium | `income_list_screen.dart:379-415` |
| I3 | **Filter dialog uses `AppColors.incomeColor` for checkmarks** — should use `theme.colorScheme.primary` for consistency | Low | `income_list_screen.dart:320` |
| I4 | **Income card icon always uses `AppColors.incomeColor`** — doesn't differentiate between income types (salary, freelance, investment income, etc.) | Low | `income_list_screen.dart:491-498` |
| I5 | **No swipe-to-refresh** on the income list (the dashboard has it, but individual lists don't) | Low | `income_list_screen.dart:182` |
| I6 | **Empty state icon `Icons.money_off`** — semantically negative for an income screen; consider `Icons.account_balance_wallet` or `Icons.add_card` | Low | `income_list_screen.dart:161` |

### Recommended Improvements

1. **I2 — Extract `_SummaryItem` to shared widget.** Create `lib/core/widgets/summary_item.dart` with `AppTheme` text styles. This eliminates 5 copies of the same widget.

2. **I4 — Color-code income type icons.** Use `CategoryColors` or a type→icon map:
   ```dart
   static const Map<String, IconData> _incomeTypeIcons = {
     'salary': Icons.work,
     'freelance': Icons.computer,
     'investment': Icons.trending_up,
     'business': Icons.business,
     'rental': Icons.home,
     'other': Icons.attach_money,
   };
   ```

3. **I5 — Add `RefreshIndicator`** wrapping the `ListView.builder`.

### Animation Suggestions

- **Summary card number counter:** Animate the total amount counting up from 0 using `AnimatedBuilder` with a `Tween<double>` for a satisfying number roll effect.
- **List item removal:** When a transaction is deleted via `Slidable`, use `AnimatedList` to animate the item removal with a fade+slide-left transition rather than a full rebuild.

---

## 3. Expense List Screen

**File:** `lib/features/expenses/presentation/screens/expense_list_screen.dart`

### Current State
- Nearly identical structure to Income List Screen
- Red gradient summary card (`AppColors.expenseColor` → `AppColors.primaryRedDark`)
- Category-based filtering via `ExpenseCategory` enum

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| E1 | **Expense card always uses `AppColors.expenseColor`** for the icon background — should use per-category colors from `CategoryColors.colorFor()` | Medium | `expense_list_screen.dart:474-478` |
| E2 | **`_getCategoryIcon` in expense card** is a local method — should use `CategoryColors.iconFor()` which already exists | Medium | `expense_list_screen.dart:479` |
| E3 | **Same `_SummaryItem` duplication** as income screen | Medium | `expense_list_screen.dart:363-399` |
| E4 | **Filter dialog checkmark uses `AppColors.incomeColor`** (blue) for expense category filter — semantically confusing; should use expense red or theme primary | Low | `expense_list_screen.dart:320,330` |
| E5 | **Sort dialog `_SortTile` duplicated** — identical widget in both income and expense screens | Low | `expense_list_screen.dart:401-419` |

### Recommended Improvements

1. **E1+E2 — Replace hardcoded colors with `CategoryColors`:**
   ```dart
   // In _ExpenseCard.build():
   final categoryColor = CategoryColors.colorFor(expense.category);
   Container(
     color: categoryColor.withOpacity(0.1),
     child: Icon(CategoryColors.iconFor(expense.category), color: categoryColor),
   )
   ```

2. **E5 — Extract `_SortTile`** to `lib/core/widgets/sort_tile.dart`.

### Animation Suggestions

- **Category color pulse:** When filtering by category, add a subtle background color pulse on the matching items to visually highlight the filtered set.
- **Budget exceeded flash:** If an expense pushes a category over budget, briefly flash the card border red with a `shimmer` animation.

---

## 4. Budgets Screen

**File:** `lib/features/budgets/presentation/screens/budgets_screen.dart`

### Current State
- Period selector via `PopupMenuButton` (Weekly/Monthly/Quarterly/Yearly)
- Budget cards with progress bars, alert thresholds, and category icons
- Detail bottom sheet with budget overview, settings, and recent transactions

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| B1 | **Period selector is a `PopupMenuButton`** — hidden behind an icon; users may not discover it. Consider a visible tab bar or segmented control | Medium | `budgets_screen.dart:33-56` |
| B2 | **Progress bar animation** is good (`scaleX` from 0→1), but the `index * 80 + 200` delay means fast scrolling causes items to animate in sequence even when they're all visible | Low | `budgets_screen.dart:269-277` |
| B3 | **Budget detail bottom sheet** is 60% screen height — could use `DraggableScrollableSheet` for dynamic sizing based on content | Low | `budgets_screen.dart:358` |
| B4 | **`_BudgetCard` is a `ConsumerWidget`** but doesn't actually use `ref.watch()` — unnecessary Riverpod dependency | Low | `budgets_screen.dart:149-153` |

### Recommended Improvements

1. **B1 — Replace popup with a visible segment control** like the Mobile Money Calculator screen uses. A horizontal row of pills (`Weekly | Monthly | Quarterly | Yearly`) with the Ventures primary color for the selected state would be more discoverable.

2. **B3 — Use `DraggableScrollableSheet`** for the budget detail:
   ```dart
   showModalBottomSheet(
     context: context,
     isScrollControlled: true,
     builder: (context) => DraggableScrollableSheet(
       initialChildSize: 0.6,
       minChildSize: 0.3,
       maxChildSize: 0.9,
       builder: (context, scrollController) => _BudgetDetailsSheet(
         budget: budget,
         scrollController: scrollController,
       ),
     ),
   );
   ```

### Animation Suggestions

- **Progress bar color transition:** When a budget crosses the threshold from green→orange→red, animate the `LinearProgressIndicator` value color transition smoothly.
- **Over-budget shake:** When a budget exceeds 100%, add a subtle horizontal shake animation to the card border to draw attention.
- **Budget card enter:** Add a staggered entrance with `scaleX` on the progress bar that fills from left to right as each card appears.

---

## 5. Creditors Screen

**File:** `lib/features/creditors/presentation/screens/creditors_screen.dart`

### Current State
- Summary card with total owed, paid, and overdue count
- List with progress bars, due dates, interest rates, and overdue highlighting
- Filter dialog (All/Overdue/Paid Off) — **non-functional** (just pops dialog)

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| C1 | **Filter dialog is non-functional** — "All Debts", "Overdue Only", "Paid Off" all just call `Navigator.pop(context)` without applying any filter | High | `creditors_screen.dart:201-227` |
| C2 | **Uses raw `Colors.orange` and `Colors.green`** instead of `AppColors` or theme colors — inconsistent with Ventures brand | Medium | `creditors_screen.dart:215-223, 326-358` |
| C3 | **Delete action uses `Colors.red`** instead of `AppColors.primaryRed` | Low | `creditors_screen.dart:313` |
| C4 | **No visual distinction for interest rate display** — small text at bottom of card, easy to miss | Low | `creditors_screen.dart:462-494` |

### Recommended Improvements

1. **C1 — Implement filtering.** Add state management for the filter and apply it:
   ```dart
   enum CreditorFilter { all, overdue, paidOff }
   CreditorFilter _filter = CreditorFilter.all;
   
   // In the ListView, filter:
   final filtered = creditors.where((c) {
     switch (_filter) {
       case CreditorFilter.all: return true;
       case CreditorFilter.overdue: return /* overdue logic */;
       case CreditorFilter.paidOff: return (c.amountOwed - c.amountPaid) <= 0;
     }
   }).toList();
   ```

2. **C2 — Replace hardcoded colors:**
   ```dart
   // Instead of Colors.orange:
   AppColors.primaryOrange
   // Instead of Colors.green:
   AppColors.secondaryGreen
   ```

### Animation Suggestions

- **Overdue pulse:** For overdue creditors, add a subtle pulsing red border animation (repeating `scale` on the border opacity).
- **Payment progress:** When updating the amount paid, animate the progress bar fill from old value to new value.

---

## 6. Debtors Screen

**File:** `lib/features/debtors/presentation/screens/debtors_screen.dart`

### Current State
- Very similar structure to Creditors screen
- Purple gradient summary card (`AppColors.primaryPurple`)
- Same non-functional filter dialog pattern

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| DB1 | **Filter dialog is non-functional** — same issue as Creditors screen | High | `debtors_screen.dart:203-229` |
| DB2 | **Remaining amount always shown in `AppColors.secondaryGreen`** even when debtor is overdue — semantically wrong (green = good, but overdue = bad) | Medium | `debtors_screen.dart:430-434` |
| DB3 | **Progress bar always purple** (`AppColors.primaryPurple`) regardless of state — should be green when paid, red when overdue | Medium | `debtors_screen.dart:486` |

### Recommended Improvements

1. **DB1 — Implement filtering** (same approach as Creditors).
2. **DB2 — Conditional color for remaining amount:**
   ```dart
   color: isPaidOff
     ? AppColors.secondaryGreen
     : isOverdue
       ? AppColors.primaryRed
       : AppColors.primaryPurple, // default for active
   ```
3. **DB3 — Dynamic progress bar color:**
   ```dart
   valueColor: AlwaysStoppedAnimation(
     isPaidOff ? AppColors.secondaryGreen :
     isOverdue ? AppColors.primaryRed :
     AppColors.primaryPurple,
   ),
   ```

### Animation Suggestions

- **Repaid celebration:** When a debtor is fully repaid (amount → 0), trigger a brief confetti/shimmer animation on the card.
- **Overdue countdown:** If a due date is approaching, show an animated countdown badge.

---

## 7. Businesses Screen

**File:** `lib/features/businesses/presentation/screens/businesses_screen.dart`

### Current State
- Summary card with revenue, expenses, and active count
- Business cards with status badges (active/inactive/closed), profit calculations, and location

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| BS1 | **Same non-functional filter dialog** pattern — all 4 options just pop the dialog | High | `businesses_screen.dart:187-218` |
| BS2 | **Status badge uses lowercase `business.status`** — should be capitalized/TitleCase | Low | `businesses_screen.dart:375` |
| BS3 | **`_FinancialPill` uses raw `Colors.green`/`Colors.red`** instead of `AppColors` | Low | `businesses_screen.dart:389-403` |

### Recommended Improvements

1. **BS1 — Implement filter** (same pattern as Creditors/Debtors).
2. **BS2 — Capitalize status:**
   ```dart
   child: Text(
     business.status[0].toUpperCase() + business.status.substring(1),
     // ...
   ),
   ```

### Animation Suggestions

- **Profit/loss indicator:** Animate the profit pill color when it changes from positive to negative (green→red transition).
- **Revenue counter:** On card entry, animate the revenue/expense numbers counting up from 0.

---

## 8. Planning Notes Screen

**File:** `lib/features/planning/presentation/screens/planning_notes_screen.dart`

### Current State
- Grid view (2 columns, aspect ratio 0.8) with category-colored note cards
- Horizontal scrolling category filter chips
- Sort dialog (Recently Updated / Alphabetical / By Category) — **non-functional**
- Long-press for edit/share/delete options

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| P1 | **Sort dialog is non-functional** — all 3 options just pop the dialog without changing sort order | High | `planning_notes_screen.dart:219-246` |
| P2 | **Category chips mutate state in `build()`** — `_categories.clear()` and `.add()` inside `StreamBuilder.builder` is a code smell; should be in a separate provider or `State` | Medium | `planning_notes_screen.dart:83-89` |
| P3 | **Grid `childAspectRatio: 0.8`** — cards are taller than wide, but the content (category tag + title + preview + date) may overflow on shorter screens | Low | `planning_notes_screen.dart:182` |
| P4 | **No list/grid view toggle** — grid is the only option; some users prefer list view for notes | Low | `planning_notes_screen.dart:178` |

### Recommended Improvements

1. **P1 — Implement sorting:**
   ```dart
   // Add state:
   enum NoteSort { updated, alphabetical, category }
   NoteSort _sortOption = NoteSort.updated;
   
   // Apply sort:
   switch (_sortOption) {
     case NoteSort.updated: notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
     case NoteSort.alphabetical: notes.sort((a, b) => a.title.compareTo(b.title));
     case NoteSort.category: notes.sort((a, b) => (a.category ?? '').compareTo(b.category ?? ''));
   }
   ```

2. **P2 — Move category set computation** to a `StateProvider` or compute in `initState`.

### Animation Suggestions

- **Note card hover:** On long-press, add a slight scale-up (1.02) and elevation increase before showing the options sheet.
- **Grid↔List transition:** When toggling view mode, animate the transition using `AnimatedSwitcher` with a cross-fade.

---

## 9. Financial Years Screen

**File:** `lib/features/financial_years/presentation/screens/financial_years_screen.dart`

### Current State
- `SliverAppBar` with expanded height (120) and gradient background
- Active year section with green "ACTIVE" badge
- Closed years section with archive icon and count badge
- Info dialog explaining financial year features

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| FY1 | **Active year badge uses raw `Colors.green`** — should use `AppColors.secondaryGreen` or `AppColors.statusSuccess` | Low | `financial_years_screen.dart:197-222` |
| FY2 | **Info dialog `BulletText` widget** is defined locally — should be extracted to shared widgets | Low | `financial_years_screen.dart:452-472` |
| FY3 | **No transition animation when year is closed** — the UI just rebuilds without visual feedback | Low | `financial_years_screen.dart:337-348` |

### Animation Suggestions

- **Year close transition:** When closing a year, animate the active year card sliding down into the closed years section with a fade.
- **Badge pulse:** Add a subtle pulse animation on the "ACTIVE" badge to draw attention to the current year.

---

## 10. AI Insights Screen

**File:** `lib/features/ai_insights/presentation/screens/ai_insights_screen.dart`

### Current State
- `SliverAppBar` with pulsing analytics icon in background
- Health score card, critical alerts, warnings, suggestions, and good news sections
- FAB to open AI chat screen
- Loading state with "Analyzing your finances..." text

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| AI1 | **Loading state is just `CircularProgressIndicator` + text** — no skeleton or shimmer for a premium feel | Medium | `ai_insights_screen.dart:98-110` |
| AI2 | **Section header count badge uses hardcoded colors** (`Colors.red`, `Colors.orange`, `Colors.blue`, `Colors.green`) — should use `AppColors` | Low | `ai_insights_screen.dart:208-289` |
| AI3 | **No empty state CTA button** — just text "Add income and expenses to get personalized financial advice" with no action button | Low | `ai_insights_screen.dart:152-178` |

### Recommended Improvements

1. **AI1 — Add skeleton loading:**
   ```dart
   // Show placeholder cards that shimmer while loading:
   _buildSkeletonCard(height: 120), // Health score
   _buildSkeletonCard(height: 80),  // Insight card
   _buildSkeletonCard(height: 80),  // Insight card
   ```

2. **AI3 — Add CTA button:**
   ```dart
   const SizedBox(height: 24),
   ElevatedButton.icon(
     onPressed: () => Navigator.push(context, MaterialPageRoute(
       builder: (_) => const IncomeListScreen(),
     )),
     icon: const Icon(Icons.add),
     label: const Text('Add Income'),
   ),
   ```

### Animation Suggestions

- **Health score ring animation:** When the health score loads, animate the circular progress from 0 → actual value using `AnimationController` with `Curves.easeOutCubic`.
- **Section collapse:** Allow sections to be collapsible with animated expand/collapse using `AnimatedCrossFade` or `AnimatedSize`.
- **Insight card dismiss:** Allow swiping away insights with a slide-to-dismiss animation.

---

## 11. AI Chat Screen

**File:** `lib/features/ai_insights/presentation/screens/ai_chat_screen.dart`

### Current State
- Chat interface with user/AI message bubbles
- Typing indicator with spinner
- AI mode indicator (Cloud/Local/Basic) in AppBar
- Input area with send button

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| AIC1 | **Message bubbles don't animate in** — new messages just appear without entrance animation (the `.animate()` is on the `_MessageBubble` widget but re-runs on every build) | Medium | `ai_chat_screen.dart:490-496` |
| AIC2 | **Send button doesn't disable visually well** when `isTyping` — opacity change is subtle (0.5) | Low | `ai_chat_screen.dart:358-360` |
| AIC3 | **No message timestamps** — users can't see when messages were sent | Low | `ai_chat_screen.dart:479-486` |

### Recommended Improvements

1. **AIC1 — Use `AnimatedList`** for the message list to animate new messages sliding in from the bottom.
2. **AIC3 — Add timestamps:**
   ```dart
   // Below the message content:
   if (message.timestamp != null)
     Text(
       DateFormat('HH:mm').format(message.timestamp!),
       style: theme.textTheme.bodySmall?.copyWith(
         color: isUser ? Colors.white70 : theme.colorScheme.onSurfaceVariant,
         fontSize: 10,
       ),
     ),
   ```

### Animation Suggestions

- **Typing indicator:** Replace the `CircularProgressIndicator` with an animated three-dot bouncing indicator (common chat UX pattern).
- **Message entrance:** New messages slide up from bottom with fade (already partially there, but needs `AnimatedList` to work correctly).

---

## 12. Settings Screen

**File:** `lib/features/settings/presentation/screens/settings_screen.dart`

### Current State
- Long `ListView` with sections: Appearance, Currency, Data Management, Notifications, Security, About
- Staggered entrance animations on each section
- Currency selector dialog, export dialogs, backup options

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| S1 | **Settings screen is 2024+ lines** — too large; should be split into separate section widgets | Medium | `settings_screen.dart` (entire file) |
| S2 | **Currency selector dialog is 400px tall `ListView`** — should use `SearchableList` or `DropdownButton` for 13 currencies | Low | `settings_screen.dart:414-446` |
| S3 | **Version number hardcoded as `'1.0.0'`** — should be read from `package_info_plus` | Low | `settings_screen.dart:382` |
| S4 | **"Clear All Data" uses red text and icon** but has no confirmation dialog — extremely dangerous for a financial app | High | `settings_screen.dart:257-262` |
| S5 | **Export dialog has duplicate "Email" options** — "Email Export" and "Email Backup" appear separately | Low | `settings_screen.dart:242-248, 492-500` |

### Recommended Improvements

1. **S4 — Add confirmation dialog with typed confirmation:**
   ```dart
   onTap: () => showDialog(
     context: context,
     builder: (ctx) => AlertDialog(
       title: const Text('Clear All Data?'),
       content: const Text('Type "DELETE" to confirm. This cannot be undone.'),
       actions: [
         TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
         // ... confirmation with text field
       ],
     ),
   ),
   ```

### Animation Suggestions

- **Section expand/collapse:** Allow each settings section to be collapsible with animated chevron rotation.
- **Theme switch:** When toggling dark mode, add a brief flash/shimmer transition rather than an instant swap.

---

## 13. Mobile Money Calculator Screen

**File:** `lib/features/mobile_money/presentation/screens/mobile_money_calculator_screen.dart`

### Current State
- Segmented control (Send Money / Withdraw Cash)
- Amount input with UGX prefix
- Calculate button
- Side-by-side comparison card (MTN MoMo vs Airtel Money)
- Expandable charge table reference
- Disclaimer note

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| MM1 | **MTN and Airtel charge tables are identical** — the comparison always shows "Same Price" for every amount, making the comparison meaningless | High | `mobile_money_calculator_screen.dart:44-69` |
| MM2 | **No `flutter_animate` on result card re-render** — the `.animate(key: ValueKey(_amount))` only triggers on initial show, not on recalculation | Low | `mobile_money_calculator_screen.dart:176-183` |

### Recommended Improvements

1. **MM1 — This is a business logic issue**, not just UX. If MTN and Airtel truly have identical tariffs, consider:
   - Showing a single provider with a note "Both providers have the same charges"
   - Or adding additional providers (e.g., MTN Mobile vs Airtel Money vs Stanbic FlexiPay)
   - Or differentiating by showing additional fees, limits, or processing times

### Animation Suggestions

- **Result card update:** When recalculating, add a brief scale bounce (0.95 → 1.0) to draw attention to the new results.
- **Cheaper indicator:** Animate the "Cheaper" badge popping in with a spring animation.

---

## 14. Net Worth History Screen

**File:** `lib/features/net_worth_history/presentation/screens/net_worth_history_screen.dart`

### Current State
- Period selector (horizontal pills)
- Summary card with current net worth and delta
- Line chart (fl_chart) with touch tooltips
- Stats row (Min/Max/Avg)
- Snapshot list with date, net worth, and delta

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| NW1 | **Manual `leading` back button** — the screen is pushed via `NavigatorExtension.pushSlideRight` which already handles back navigation; the manual `Icons.arrow_back` button is redundant | Low | `net_worth_history_screen.dart:40-43` |
| NW2 | **Chart line dots are hidden** (`FlDotData(show: false)`) — users can't see individual data points | Low | `net_worth_history_screen.dart:320` |
| NW3 | **Snapshot list items have no animation** — they appear all at once without staggered entrance | Low | `net_worth_history_screen.dart:466-481` |

### Recommended Improvements

1. **NW1 — Remove manual back button** and let the AppBar's default back button (from `Navigator`) handle it.
2. **NW2 — Show dots on hover/touch:**
   ```dart
   dotData: FlDotData(
     show: true,
     getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
       radius: 4,
       color: lineColor,
       strokeColor: Colors.white,
       strokeWidth: 2,
     ),
   ),
   ```

### Animation Suggestions

- **Chart line draw:** Animate the line chart drawing from left to right using `LineChart`'s built-in animation support.
- **Net worth counter:** Animate the main net worth number counting up from 0 on screen entry.

---

## 15. Transaction Rules Screen

**File:** `lib/features/transaction_rules/presentation/screens/transaction_rules_screen.dart`

### Current State
- List of auto-categorization rules with toggle switches
- Empty state with icon and description
- Rule editor bottom sheet with conditions and actions
- Long-press to delete

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| TR1 | **FAB uses `AppColors.primaryOrange`** — inconsistent with the Ventures blue primary used everywhere else | Low | `transaction_rules_screen.dart:73-77` |
| TR2 | **No list animations** — rules appear without staggered entrance | Low | `transaction_rules_screen.dart:55-70` |
| TR3 | **Empty state has `Icons.arrow_downward`** pointing down to nothing — misleading | Low | `transaction_rules_screen.dart:158-159` |

### Recommended Improvements

1. **TR1 — Use Ventures primary:**
   ```dart
   backgroundColor: AppTheme.venturesPrimary, // not AppColors.primaryOrange
   ```

2. **TR3 — Remove the orphaned arrow** or point it to the FAB with a helpful message.

### Animation Suggestions

- **Rule toggle animation:** When toggling a rule on/off, add a brief color transition animation on the entire card (green pulse for on, grey fade for off).
- **Match count update:** When a rule's `matchCount` increments, animate the number with a brief scale pulse.

---

## 16. Onboarding Screen

**File:** `lib/features/auth/presentation/screens/onboarding_screen.dart`

### Current State
- 4-page PageView with animated illustrations (logo, features, insights, security)
- Page transitions with typewriter/shimmer effects
- Skip button and Next/Get Started CTA
- Animated progress indicator

### Issues Found

| # | Issue | Severity | File/Line |
|---|-------|----------|-----------|
| OB1 | **`AppColors.grey900` used for title text** — hardcoded, won't work in dark mode | Medium | `onboarding_screen.dart:245` |
| OB2 | **`AppColors.grey600` used for description** — same dark mode issue | Medium | `onboarding_screen.dart:259` |

### Recommended Improvements

1. **OB1+OB2 — Use theme-aware colors:**
   ```dart
   color: theme.textTheme.headlineMedium?.color, // instead of AppColors.grey900
   color: theme.textTheme.bodyLarge?.color, // instead of AppColors.grey600
   ```

---

## Cross-Cutting Issues

### A. Color Inconsistency

The app defines the Ventures brand colors in three places:
- `lib/core/constants/colors.dart` — `AppColors`
- `lib/core/theme/app_theme.dart` — `AppTheme.venturesPrimary`, `venturesSecondary`
- `lib/core/theme/dark_theme.dart` — references `AppColors.primaryGreen` (which is actually `#1B17FF`)

The dark theme uses `AppColors.primaryGreen` as its seed color and button/accent color. While `primaryGreen` is aliased to `#1B17FF`, the name is misleading. The dark theme also uses `AppColors.secondaryGreen` (`#4CAF50`) for selected states — this green is NOT part of the Ventures brand palette.

**Recommendation:** Rename `primaryGreen` → `venturesBlue` and `secondaryGreen` → `venturesGreen` (or remove `secondaryGreen` from theme components and use `venturesSecondary` `#6C68FF` instead).

### B. Missing Haptic Feedback

No screen in the app uses `HapticFeedback`. For a financial app, haptic feedback is essential for:
- **Delete confirmation** — `HapticFeedback.heavyImpact()`
- **Toggle switch** — `HapticFeedback.lightImpact()`
- **Successful save** — `HapticFeedback.mediumImpact()`
- **Pull-to-refresh trigger** — `HapticFeedback.selectionClick()`
- **Over-budget warning** — `HapticFeedback.warning()`

**Recommendation:** Add a utility class:
```dart
// lib/core/utils/haptic_helper.dart
import 'package:flutter/services.dart';

class HapticHelper {
  static void light() => HapticFeedback.lightImpact();
  static void medium() => HapticFeedback.mediumImpact();
  static void heavy() => HapticFeedback.heavyImpact();
  static void selection() => HapticFeedback.selectionClick();
  static void warning() => HapticFeedback.vibrate();
}
```

### C. No Skeleton Loading States

Every screen falls back to `CircularProgressIndicator()` or `SizedBox()` for loading. This creates a jarring flash when data loads. Consider adding `shimmer` package or using `flutter_animate`'s built-in shimmer effect for skeleton screens.

### D. Accessibility

| Issue | Impact |
|-------|--------|
| Summary cards use white text on gradient backgrounds without checking contrast ratio | Low-vision users may struggle to read |
| Empty states have small 12px helper text | Below comfortable reading size |
| Slidable actions have no semantic labels for screen readers | Screen reader users can't discover edit/delete |
| No `Semantics` labels on financial amounts | Screen readers will just read numbers without context |

**Recommendation:** Add `Semantics` labels to key financial widgets:
```dart
Semantics(
  label: 'Total income: ${CurrencyFormatter.format(totalIncome)}',
  child: Text(CurrencyFormatter.format(totalIncome), ...),
),
```

### E. Dark Theme Primary Color Mismatch

The dark theme in `dark_theme.dart` seeds from `AppColors.primaryGreen` and uses `AppColors.primaryGreenLight` (`#5C59FF`) and `AppColors.secondaryGreen` (`#4CAF50`). While the aliases resolve to the Ventures blue, the naming creates confusion and the secondary green doesn't match the Ventures secondary (`#6C68FF`).

**Recommendation:** Update `dark_theme.dart` to explicitly use:
```dart
primary: AppTheme.venturesPrimary, // #1B17FF
secondary: AppTheme.venturesSecondary, // #6C68FF
// Remove all references to primaryGreen/secondaryGreen
```

---

## Animation & Motion Summary

### What's Working Well ✅
1. **Staggered dashboard card entrance** — 80ms delays create a pleasant cascade effect
2. **Sleek page transitions** — `SleekPageTransitionsBuilder` with slide+fade+scale is premium-feeling
3. **Swipe-back gesture** — `SwipeBackGesture` widget is iOS-like and intuitive
4. **Quick action button press effects** — scale animation on tap-down feels tactile
5. **Budget progress bar fill** — `scaleX` animation from 0→1 is satisfying
6. **AI insights pulsing icon** — subtle breathing animation in the SliverAppBar background

### What Needs Improvement 🔧

| Area | Current | Recommendation |
|------|---------|---------------|
| **Page transitions** | Good (SleekPageTransitionsBuilder) | ✅ No changes needed |
| **List item entrance** | Staggered fadeIn+slideY | Add `scale` from 0.97→1.0 for depth |
| **Loading states** | Plain `CircularProgressIndicator` | Skeleton shimmer cards |
| **Haptic feedback** | None | Add on all destructive actions and toggles |
| **Empty states** | Static icon + text | Add gentle floating animation on the icon |
| **FAB** | Elastic scale entrance | ✅ Already good |
| **Bottom sheets** | Manual drag handle | Use `DraggableScrollableSheet` |
| **Delete confirmation** | Plain `AlertDialog` | Add shake animation on icon |
| **Pull-to-refresh** | Plain indicator | Branded indicator with logo |
| **Number counting** | Instant appearance | Animate count-up from 0 |
| **Theme switching** | Instant swap | Brief flash/shimmer transition |
| **Chat messages** | fadeIn only | Use `AnimatedList` for proper slide-in |

---

## Priority Matrix

| Priority | Issue | Impact | Effort |
|----------|-------|--------|--------|
| **P0** | D1: Dead notification bell | High | Low |
| **P0** | C1/DB1/BS1: Non-functional filters (3 screens) | High | Low |
| **P0** | P1: Non-functional sort in Planning Notes | High | Low |
| **P0** | S4: No confirmation on "Clear All Data" | Critical | Low |
| **P1** | Cross-cutting: Add haptic feedback | High | Medium |
| **P1** | E1+E2: Category colors in expense cards | Medium | Low |
| **P1** | DB2+DB3: Conditional colors in debtors | Medium | Low |
| **P2** | Cross-cutting: Skeleton loading states | Medium | Medium |
| **P2** | D3: Lock screen dark mode fix | Medium | Low |
| **P2** | Cross-cutting: Extract shared widgets | Medium | Medium |
| **P3** | Cross-cutting: Accessibility/Semantics | Medium | Medium |
| **P3** | Animation: Number count-up effects | Low | Medium |
| **P3** | Animation: Theme switch transition | Low | Medium |

---

## Files to Modify (Quick Wins)

1. `lib/features/dashboard/presentation/screens/dashboard_screen.dart` — Wire notification bell, fix lock screen theme
2. `lib/features/creditors/presentation/screens/creditors_screen.dart` — Implement filter, fix colors
3. `lib/features/debtors/presentation/screens/debtors_screen.dart` — Implement filter, fix conditional colors
4. `lib/features/businesses/presentation/screens/businesses_screen.dart` — Implement filter
5. `lib/features/planning/presentation/screens/planning_notes_screen.dart` — Implement sort
6. `lib/features/settings/presentation/screens/settings_screen.dart` — Add Clear All Data confirmation
7. `lib/features/expenses/presentation/screens/expense_list_screen.dart` — Use CategoryColors
8. `lib/core/theme/dark_theme.dart` — Fix primary color references

## Files to Create

1. `lib/core/widgets/summary_item.dart` — Extract shared `_SummaryItem`
2. `lib/core/widgets/sort_tile.dart` — Extract shared `_SortTile`
3. `lib/core/utils/haptic_helper.dart` — Haptic feedback utility
4. `lib/core/widgets/skeleton_loader.dart` — Reusable skeleton shimmer widget

---

*End of UX Audit Report*
