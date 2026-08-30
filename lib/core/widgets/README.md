# Core UI Widgets

A collection of beautiful, reusable UI widgets for the Ventures Personal Finance Tracker app.

## Available Widgets

### 1. Glass Card (`glass_card.dart`)

**Widgets:**
- `GlassCard` - Glassmorphism effect with blur backdrop and gradient border
- `GlassCardWithGradientBorder` - Enhanced version with more pronounced gradient border

**Features:**
- Glassmorphism effect with blur backdrop
- Gradient border options
- Animated opacity transitions
- Hover effects
- Customizable blur intensity and opacity

**Example:**
```dart
GlassCard(
  child: Text('Hello, Glass!'),
  gradientColors: [Colors.blue, Colors.purple],
  opacity: 0.7,
  borderRadius: 16,
)
```

### 2. Animated Counter (`animated_counter.dart`)

**Widgets:**
- `AnimatedCounter` - Count up/down animation with currency formatting
- `FinancialCounter` - Specialized counter with trend indicators

**Features:**
- Smooth count animations
- Currency formatting
- Color transitions during counting
- Duration control
- Trend indicators (up/down/arrows)
- Percentage change calculation

**Example:**
```dart
AnimatedCounter(
  value: 1234.56,
  prefix: '\$',
  suffix: ' USD',
  decimalPlaces: 2,
  duration: Duration(milliseconds: 1500),
)

FinancialCounter(
  amount: 1234.56,
  previousAmount: 1000.00,
  currencySymbol: '\$',
  showPercentageChange: true,
)
```

### 3. Gradient Button (`gradient_button.dart`)

**Widgets:**
- `GradientButton` - Button with gradient background and animations
- `GradientGlassButton` - Gradient button with glassmorphism effect

**Features:**
- Beautiful gradient backgrounds
- Ripple effects
- Press animations
- Disabled state styling
- Loading states
- Icon support (left/right positions)
- Customizable border radius

**Example:**
```dart
GradientButton(
  text: 'Get Started',
  gradientColors: [Colors.blue, Colors.purple],
  onPressed: () => print('Button pressed'),
  icon: Icons.arrow_forward,
  iconPosition: IconPosition.right,
)
```

### 4. Shimmer Widget (`shimmer_widget.dart`)

**Widgets:**
- `ShimmerWidget` - Basic shimmer loading skeleton
- `ShimmerCard` - Card-shaped shimmer with multiple content placeholders
- `ShimmerList` - List of shimmer cards
- `ShimmerGrid` - Grid of shimmer widgets

**Features:**
- Loading skeleton placeholders
- Smooth shimmer animation
- Customizable shapes (rectangular, circular)
- Repeat behavior
- Configurable shimmer direction
- Theme-aware colors

**Example:**
```dart
ShimmerWidget.rectangular(width: 200, height: 20)
ShimmerWidget.circular(size: 50)

ShimmerCard(
  showAvatar: true,
  linesOfText: 3,
  showActionButton: true,
)

ShimmerList(itemCount: 5, showAvatar: true)
ShimmerGrid(crossAxisCount: 2, itemCount: 4)
```

### 5. Action Card (`action_card.dart`)

**Widgets:**
- `ActionCard` - Interactive card with gradient icon and tap animations
- `CompactActionCard` - Smaller variant with vertical layout

**Features:**
- Icon with gradient background
- Title and subtitle support
- Tap animations with visual feedback
- Ripple effects
- Hover states
- Customizable styling

**Example:**
```dart
ActionCard(
  icon: Icons.wallet,
  iconGradientColors: [Colors.blue, Colors.purple],
  title: 'Wallet',
  subtitle: 'Manage your finances',
  onTap: () => print('Card tapped'),
)

CompactActionCard(
  icon: Icons.settings,
  title: 'Settings',
  onTap: () => print('Settings tapped'),
)
```

### 6. Category Chip (`category_chip.dart`)

**Widgets:**
- `CategoryChip` - Horizontal chip with icon and selection animation
- `CategoryChipCircle` - Circular variant for grid layouts
- `CategoryChipList` - Scrollable list of category chips
- `CategoryData` - Data class for category information

**Features:**
- Category icon display
- Color coding per category
- Smooth selection animations
- Label styling
- Icon positioning (left/right)
- Circular and rectangular variants
- Horizontal scrolling support

**Example:**
```dart
CategoryChip(
  icon: Icons.food_bank,
  label: 'Food',
  color: Colors.orange,
  isSelected: true,
  onTap: () => print('Category selected'),
)

CategoryChipCircle(
  icon: Icons.shopping_cart,
  label: 'Shopping',
  color: Colors.purple,
  isSelected: true,
  onTap: () => print('Shopping selected'),
)

CategoryChipList(
  categories: [
    CategoryData(icon: Icons.food_bank, label: 'Food', color: Colors.orange),
    CategoryData(icon: Icons.shopping_cart, label: 'Shopping', color: Colors.purple),
  ],
  onCategorySelected: (index) => print('Selected: $index'),
  selectedIndex: 0,
)
```

### 7. Stat Card (`stat_card.dart`)

**Widgets:**
- `StatCard` - Large number display with trend indicator and gradient accent
- `CompactStatCard` - Smaller variant for dashboards

**Features:**
- Large number display with formatting
- Trend indicators (up/down/neutral)
- Icon with gradient background
- Currency prefix/suffix support
- Compact number formatting
- Customizable styling
- Tap interactions

**Example:**
```dart
StatCard(
  title: 'Total Income',
  value: 12500.50,
  prefix: '\$',
  icon: Icons.trending_up,
  iconGradientColors: [Colors.green, Colors.teal],
  trendValue: 12.5,
  trendDirection: TrendDirection.up,
)

CompactStatCard(
  title: 'Savings',
  value: 5250.00,
  prefix: '\$',
  icon: Icons.savings,
  color: Colors.blue,
)
```

### 8. Progress Circle (`progress_circle.dart`)

**Widgets:**
- `ProgressCircle` - Circular progress with animated stroke and center text
- `CompactProgressCircle` - Smaller variant with percentage display
- `GoalProgressCircle` - Goal tracking with current/target values

**Features:**
- Circular progress display
- Animated stroke
- Center text or widget support
- Gradient stroke colors
- Background circle option
- Shadow effects
- Customizable start angle
- Duration control

**Example:**
```dart
ProgressCircle(
  progress: 0.75,
  centerText: '75%',
  gradientColors: [Colors.blue, Colors.purple],
  size: 120,
  strokeWidth: 8,
)

CompactProgressCircle(
  progress: 0.6,
  size: 60,
  strokeWidth: 6,
  gradientColors: [Colors.green, Colors.teal],
)

GoalProgressCircle(
  current: 750,
  target: 1000,
  label: 'Savings Goal',
  prefix: '\$',
  gradientColors: [Colors.amber, Colors.orange],
)
```

## Importing Widgets

You can import all widgets at once:

```dart
import 'package:personal_ventures/core/widgets/widgets.dart';
```

Or import specific widgets:

```dart
import 'package:personal_ventures/core/widgets/glass_card.dart';
import 'package:personal_ventures/core/widgets/stat_card.dart';
// etc.
```

## Common Features

All widgets include:
- **Accessibility**: Proper semantic structure and keyboard navigation support
- **Performance**: Optimized animations and efficient rendering
- **Customization**: Extensive styling options via parameters
- **Documentation**: Comprehensive Dart doc comments
- **Type Safety**: Full TypeScript-like type safety with Dart
- **Animation**: Smooth transitions using flutter_animate
- **Theme Support**: Integration with Flutter's theming system

## Dependencies

These widgets require the following packages (already in pubspec.yaml):
- `flutter_animate: ^4.5.2` - For animations
- `shimmer: ^3.0.0` - For shimmer effects
- `intl: ^0.20.1` - For number/currency formatting

## Best Practices

1. **Use const constructors**: Whenever possible to improve performance
2. **Dispose controllers**: For stateful widgets with controllers
3. **Theme integration**: Use Theme.of(context) for colors and styles
4. **Accessibility**: Provide proper semantic labels and interactions
5. **Performance**: Avoid rebuilding unnecessarily with const widgets

## QA Testing Notes

- All widgets should be tested on different screen sizes
- Verify animations perform smoothly on low-end devices
- Test accessibility with screen readers
- Verify keyboard navigation works correctly
- Test loading and disabled states
- Verify theme color changes apply correctly
- Test touch feedback and ripple effects