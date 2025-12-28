# Inome - Personal Finance Tracker

A comprehensive, local-first personal finance management app for Android built with Flutter.

## 🚀 Getting Started

### Prerequisites

- Flutter SDK 3.0.0 or higher
- Dart SDK compatible with Flutter version
- Android SDK for Android development

### Installation

1. Install dependencies:
```bash
flutter pub get
```

2. Generate Isar models and Riverpod providers:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

3. Run the app:
```bash
flutter run
```

## 📁 Project Structure

```
lib/
├── main.dart                          # App entry point
├── core/                              # Core functionality
│   ├── constants/                     # App constants
│   │   ├── app_constants.dart
│   │   ├── colors.dart
│   │   ├── text_styles.dart
│   │   └── enums.dart
│   ├── theme/                         # App theming
│   │   ├── app_theme.dart
│   │   └── dark_theme.dart
│   ├── utils/                         # Utility functions
│   │   ├── date_utils.dart
│   │   ├── currency_formatter.dart
│   │   ├── validators.dart
│   │   └── extensions.dart
│   ├── widgets/                       # Reusable widgets
│   │   ├── custom_button.dart
│   │   ├── custom_text_field.dart
│   │   ├── loading_indicator.dart
│   │   ├── empty_state.dart
│   │   └── charts/
│   │       ├── pie_chart_widget.dart
│   │       ├── line_chart_widget.dart
│   │       └── bar_chart_widget.dart
│   └── router/                        # App routing
│       └── app_router.dart
├── features/                          # Feature modules
│   ├── auth/                          # Authentication
│   ├── dashboard/                     # Main dashboard
│   ├── income/                        # Income management
│   ├── expenses/                      # Expense tracking
│   ├── investments/                   # Investment portfolio
│   ├── savings/                       # Savings goals
│   ├── debts/                         # Debt tracking (creditors/debtors)
│   ├── planning/                      # Financial planning notes
│   └── insights/                      # AI-powered insights
└── services/                          # Core services
    ├── database/                      # Isar database
    │   ├── isar_service.dart
    │   └── collections/               # Isar models
    │       ├── income.dart
    │       ├── expense.dart
    │       ├── investment.dart
    │       ├── savings_account.dart
    │       ├── creditor.dart
    │       ├── debtor.dart
    │       ├── planning_note.dart
    │       ├── ai_insight.dart
    │       ├── transaction.dart
    │       └── budget.dart
    ├── security/                      # Security services
    │   ├── encryption_service.dart
    │   ├── biometric_service.dart
    │   └── secure_storage_service.dart
    ├── ai/                            # AI/ML services
    ├── export/                        # CSV/PDF export
    └── backup/                        # Backup/restore
```

## 🗄️ Data Models

### Income
- Tracks all sources of income
- Supports recurring income
- Multiple payment methods
- Category-based organization

### Expense
- Comprehensive expense tracking
- Budget category classification
- Payment method tracking
- Receipt attachments

### Investment
- Portfolio management
- ROI calculations
- Risk level assessment
- Performance tracking

### Savings Account
- Goal-based savings
- Interest calculations
- Progress tracking
- Contribution management

### Creditor (Debts Owed)
- Debt tracking
- Payment schedules
- Interest calculations
- Due date reminders

### Debtor (Money Owed)
- Lending tracking
- Repayment schedules
- Collateral management
- Contact information

### Planning Note
- Markdown-supported notes
- Entity linking
- Category organization
- Search functionality

### AI Insight
- Automated financial analysis
- Spending pattern detection
- Budget alerts
- Saving opportunities

### Transaction
- Unified transaction history
- Cross-referenced with entities
- Comprehensive filtering

### Budget
- Category-based budgeting
- Period tracking (weekly, monthly, etc.)
- Alert thresholds
- Progress monitoring

## 🔐 Security Features

- **Encryption**: AES-256 encryption for sensitive data
- **Biometric Authentication**: Fingerprint and Face ID support
- **Secure Storage**: EncryptedSharedPreferences on Android
- **PIN Protection**: Optional 4-digit PIN
- **Local-First**: All data stored locally on device

## 🎨 UI Features

- Material Design 3
- Light and Dark themes
- Custom color schemes
- Responsive layouts
- Smooth animations

## 📊 Analytics & Charts

- Pie charts for category breakdowns
- Line charts for trends
- Bar charts for comparisons
- Interactive tooltips

## 🔧 Development

### Code Generation

After modifying any Isar model or Riverpod provider, run:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Testing

```bash
# Run unit tests
flutter test

# Run widget tests
flutter test test/widget/

# Run integration tests
flutter test integration_test/
```

### Build for Release

```bash
# APK
flutter build apk --release

# App Bundle (for Play Store)
flutter build appbundle --release
```

## 📝 Next Steps for Development

1. **Authentication Flow**
   - Onboarding screens
   - PIN/biometric setup
   - Lock screen

2. **Dashboard**
   - Net worth card
   - Quick actions
   - Recent transactions

3. **Feature Screens**
   - Income management
   - Expense tracking
   - Investment portfolio
   - Savings goals
   - Debt management
   - Planning notebook
   - AI insights

4. **Additional Features**
   - Data export (CSV/PDF)
   - Backup & restore
   - Settings management
   - Currency selection

## 📄 License

This project is proprietary software.

## 🤝 Contributing

This is a private project. Contact the owner for access.
