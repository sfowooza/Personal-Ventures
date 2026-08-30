# Onboarding Animations Visual Reference

## Screen 1: Welcome Screen
**Visual Elements:**
- 🔵 Large animated Ventures logo (180x180px)
- ⭕ Rotating outer rings (2 rings, opposite directions)
- 💠 Pulsing central circle with gradient
- 💼 Wallet icon in center (80x80px container)
- ✨ 4 floating decorative dots around logo
- 📝 Title: "Welcome to Ventures"
- 📝 Subtitle: "Simplify Your Financial Journey"
- 📝 Description: "Your personal finance companion..."

**Animation Sequence:**
1. Logo scales up with elastic effect (800ms)
2. Outer rings start rotating continuously
3. Central circle pulses (1.5s cycle)
4. Floating dots move in gentle wave patterns
5. Text fades in with slide-up effect (staggered)

**Color Scheme:**
- Primary: #1B17FF (Ventures Blue)
- Background: White
- Text: Dark grey (#212121)

---

## Screen 2: Features Overview Screen
**Visual Elements:**
- 📊 8 feature cards in 4x2 grid
- 📱 Each card: 60x60px with icon and label
- 🎨 Different colors for each feature type
- ✨ Shimmer effects on cards
- 📝 Title: "Track Everything"
- 📝 Subtitle: "Complete Financial Visibility"
- 📝 Description: "Monitor your income, expenses..."

**Feature Cards:**
1. 💰 Income (Blue)
2. 🛒 Expenses (Blue)
3. 📈 Investments (Green)
4. 💵 Savings (Orange)
5. 💳 Debts (Red)
6. 📋 Budget (Purple)
7. 🔒 Secure PIN (Indigo)
8. 📊 Export (Teal)

**Animation Sequence:**
1. Cards appear one by one (100ms delay between each)
2. Each card scales up with elastic effect
3. Shimmer effect sweeps across cards
4. Text fades in with slide-up effect

**Layout:**
- Grid: 4 columns, 2 rows
- Card size: 60x60px
- Spacing: 12px between cards

---

## Screen 3: AI Insights Screen
**Visual Elements:**
- 💡 Central lightbulb icon (120x120px container)
- ⭕ Background glow circle (180x180px)
- 📈 4 floating insight icons around center
- ✨ Pulsing effect on central element
- 📝 Title: "AI-Powered Insights"
- 📝 Subtitle: "Smart Financial Intelligence"
- 📝 Description: "Get smart recommendations..."

**Floating Icons:**
1. 📈 Trending Up (top-left)
2. 🥧 Pie Chart (top-right)
3. 📊 Bar Chart (bottom-left)
4. 💡 Insights (bottom-right)

**Animation Sequence:**
1. Background glow fades in (1200ms)
2. Central bulb scales up with elastic effect
3. Shimmer effect on central icon
4. Floating icons appear with staggered delays
5. Icons move in gentle floating patterns
6. Text fades in with slide-up effect

**Color Scheme:**
- Primary: #9C27B0 (Purple)
- Background glow: Purple with 10% opacity

---

## Screen 4: Security Demo Screen
**Visual Elements:**
- 🛡️ Security shield icon (120x120px)
- 🔒 4 PIN dots with animation
- ✅ PIN entry demonstration
- 🔐 Security feature list
- 📝 Title: "Secure & Private"
- 📝 Subtitle: "Your Data, Your Control"
- 📝 Description: "Your data stays on your device..."

**PIN Demo Animation:**
1. Empty PIN dots appear
2. Dots fill one by one (1-2-3-4)
3. Each filled dot has glow effect
4. Pause with complete PIN (1s)
5. Reset and repeat cycle

**Security Features:**
- 👆 Biometric authentication
- 🔐 PIN Protection
- 📱 Local Storage

**Animation Sequence:**
1. Shield icon scales up with elastic effect
2. Shield pulses with glow effect
3. PIN dots appear
4. Auto-play PIN entry demo
5. Security features slide in from left
6. Text fades in with slide-up effect

**Color Scheme:**
- Primary: #FF9800 (Orange)
- Shield gradient: Orange to lighter orange

---

## Screen 5: Get Started Screen
**Visual Elements:**
- ✅ Large checkmark (80x80px)
- 🚀 Rocket icon on button
- ⚡ Quick feature highlights
- 🎉 Success celebration animation
- 📝 "You're all set!" message
- 📝 "Start managing your finances today"
- 🔘 "Get Started" button

**Quick Features:**
1. ⚡ Fast
2. 🔒 Secure
3. 🧠 Smart

**Animation Sequence:**
1. Checkmark scales up with elastic effect
2. Checkmark pulses with shimmer
3. Success text fades in
4. Button appears with bounce effect
5. Quick feature icons slide up
6. Feature icons pulse gently

**Color Scheme:**
- Checkmark: Gradient from #1B17FF to #6C68FF
- Button: Ventures Blue with white text
- Features: Blue with light blue background

---

## Progress Indicator
**Visual Elements:**
- 🔵 4 horizontal indicators
- 📏 Active indicator: 32px wide
- 📏 Inactive indicator: 12px wide
- ✨ Gradient on active indicator
- 💫 Shadow effect on active indicator
- 🔄 Smooth width transitions

**Animation Details:**
- Duration: 400ms transitions
- Curve: EaseInOut
- Gradient: Ventures Blue to lighter blue
- Shadow: Blue with 40% opacity, 8px blur

---

## Navigation Elements
**Top Bar:**
- ➡️ Skip button (visible on screens 1-3)
- 📍 Right-aligned
- 🎨 Ventures Blue text color

**Bottom Bar:**
- 🔘 Next/Get Started button
- 📏 Full width (minus margins)
- 🎨 Ventures Blue background
- ⬆️ Slide-up animation on appearance
- ✨ Shimmer effect on button

**Button States:**
- Screens 1-3: "Next" with forward arrow
- Screen 4: "Get Started" with rocket icon

---

## Animation Timing Summary

### Entrance Animations
- Logo/Icons: 600-800ms
- Text: 600ms (staggered 200ms apart)
- Cards/Grid: 600ms (100ms stagger per item)
- Buttons: 400ms

### Continuous Animations
- Rotating rings: 20s and 15s cycles
- Pulsing elements: 1.5s cycle
- Floating elements: 2s cycle
- Shimmer effects: 1.5-2s cycle

### Transitions
- Page transitions: 300-400ms
- Progress indicator: 400ms
- Button state changes: 300ms

---

## Responsive Design

### Mobile Screens
- 📱 Portrait: Optimized layout
- 📱 Landscape: Adjusted spacing
- 📱 Small screens: Condensed text

### Tablet Screens
- 📱 Larger icons and text
- 📱 More spacing between elements
- 📱 Enhanced visual effects

### Font Sizes
- Titles: 24px (headlineMedium)
- Subtitles: 16px (titleMedium)
- Descriptions: 16px (bodyLarge)
- Button text: 16px (weight 600)

---

## Performance Characteristics

### Frame Rate
- Target: 60 FPS
- Animation complexity: Medium
- GPU acceleration: Enabled

### Memory Usage
- Base overhead: ~5MB
- Per animation: ~1-2MB
- Total with all animations: ~15MB

### Battery Impact
- Low (optimized animations)
- No continuous heavy animations
- Proper animation disposal

---

## Accessibility Features

### Visual Feedback
- Clear progress indicators
- Obvious active states
- High contrast colors
- Readable text sizes

### Animation Controls
- No auto-play audio (respecting preferences)
- Smooth transitions (not jarring)
- Skip option available
- Fast-forward capability through page navigation

### Screen Reader Support
- Proper semantic labels
- Descriptive text for icons
- Logical reading order
- Focus management

---

## Customization Points

### Colors
- Primary color: Modify in AppTheme
- Feature colors: Update in FeatureCardWidget
- Gradient colors: Adjust in individual widgets

### Timing
- Animation durations: Modify in .animate() calls
- Delays: Adjust in delay parameters
- Curves: Change Curves constants

### Content
- Text: Update in OnboardingPage data
- Icons: Change IconData parameters
- Features: Modify feature lists

---

This visual reference provides a comprehensive overview of all onboarding animations, their visual elements, timing, and customization options for the Ventures Personal Finance Tracker app.