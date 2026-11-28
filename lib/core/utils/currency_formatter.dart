import 'package:intl/intl.dart';

class CurrencyFormatter {
  // Supported currencies
  static const Map<String, CurrencyInfo> supportedCurrencies = {
    'UGX': CurrencyInfo(
      code: 'UGX',
      symbol: 'USh',
      name: 'Ugandan Shilling',
      locale: 'en_UG',
      decimalDigits: 0,
    ),
    'USD': CurrencyInfo(
      code: 'USD',
      symbol: '\$',
      name: 'US Dollar',
      locale: 'en_US',
      decimalDigits: 2,
    ),
    'EUR': CurrencyInfo(
      code: 'EUR',
      symbol: '€',
      name: 'Euro',
      locale: 'de_DE',
      decimalDigits: 2,
    ),
    'GBP': CurrencyInfo(
      code: 'GBP',
      symbol: '£',
      name: 'British Pound',
      locale: 'en_GB',
      decimalDigits: 2,
    ),
    'KES': CurrencyInfo(
      code: 'KES',
      symbol: 'KSh',
      name: 'Kenyan Shilling',
      locale: 'en_KE',
      decimalDigits: 2,
    ),
    'TZS': CurrencyInfo(
      code: 'TZS',
      symbol: 'TSh',
      name: 'Tanzanian Shilling',
      locale: 'en_TZ',
      decimalDigits: 0,
    ),
    'RWF': CurrencyInfo(
      code: 'RWF',
      symbol: 'RWF',
      name: 'Rwandan Franc',
      locale: 'rw_RW',
      decimalDigits: 0,
    ),
    'ZAR': CurrencyInfo(
      code: 'ZAR',
      symbol: 'R',
      name: 'South African Rand',
      locale: 'en_ZA',
      decimalDigits: 2,
    ),
    'NGN': CurrencyInfo(
      code: 'NGN',
      symbol: '₦',
      name: 'Nigerian Naira',
      locale: 'en_NG',
      decimalDigits: 2,
    ),
    'GHS': CurrencyInfo(
      code: 'GHS',
      symbol: 'GH₵',
      name: 'Ghanaian Cedi',
      locale: 'en_GH',
      decimalDigits: 2,
    ),
    'INR': CurrencyInfo(
      code: 'INR',
      symbol: '₹',
      name: 'Indian Rupee',
      locale: 'en_IN',
      decimalDigits: 2,
    ),
    'JPY': CurrencyInfo(
      code: 'JPY',
      symbol: '¥',
      name: 'Japanese Yen',
      locale: 'ja_JP',
      decimalDigits: 0,
    ),
    'CNY': CurrencyInfo(
      code: 'CNY',
      symbol: '¥',
      name: 'Chinese Yuan',
      locale: 'zh_CN',
      decimalDigits: 2,
    ),
  };

  /// Codes offered by record-entry dropdowns. UGX/USD/KES are always present
  /// even if the formatter's supported map changes later.
  static List<String> get selectableCurrencyCodes {
    final codes = <String>{'UGX', 'USD', 'KES', ...supportedCurrencies.keys};
    return codes.toList()..sort();
  }

  static String _currentCurrency = 'UGX';

  // Set current currency
  static void setCurrency(String currencyCode) {
    if (supportedCurrencies.containsKey(currencyCode)) {
      _currentCurrency = currencyCode;
    }
  }

  // Get current currency
  static String getCurrency() {
    return _currentCurrency;
  }

  // Get current currency info
  static CurrencyInfo getCurrencyInfo() {
    return supportedCurrencies[_currentCurrency] ?? supportedCurrencies['UGX']!;
  }

  // Format amount with currency symbol
  static String format(double amount, {String? currencyCode}) {
    final code = currencyCode ?? _currentCurrency;
    final currencyInfo =
        supportedCurrencies[code] ?? supportedCurrencies['UGX']!;

    final formatter = NumberFormat.currency(
      symbol: currencyInfo.symbol,
      decimalDigits: currencyInfo.decimalDigits,
      locale: currencyInfo.locale,
    );

    return formatter.format(amount);
  }

  /// Label a stored row with the currency it was entered in, e.g. `USD 100.00`.
  /// Totals stay in the base currency (UGX); only row labels use this form.
  static String formatWithCode(double amount, {String? currencyCode}) {
    final code = currencyCode ?? _currentCurrency;
    return '$code ${formatNoSymbol(amount, currencyCode: code)}';
  }

  // Format amount without symbol
  static String formatNoSymbol(double amount, {String? currencyCode}) {
    final code = currencyCode ?? _currentCurrency;
    final currencyInfo =
        supportedCurrencies[code] ?? supportedCurrencies['UGX']!;

    final formatter = NumberFormat.currency(
      symbol: '',
      decimalDigits: currencyInfo.decimalDigits,
      locale: currencyInfo.locale,
    );

    return formatter.format(amount);
  }

  // Format compact (e.g., 1.2K, 1.5M)
  static String formatCompact(double amount, {String? currencyCode}) {
    final code = currencyCode ?? _currentCurrency;
    final currencyInfo =
        supportedCurrencies[code] ?? supportedCurrencies['UGX']!;

    if (amount.abs() >= 1000000) {
      return '${currencyInfo.symbol}${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount.abs() >= 1000) {
      return '${currencyInfo.symbol}${(amount / 1000).toStringAsFixed(1)}K';
    } else {
      return format(amount, currencyCode: code);
    }
  }

  // Parse amount from string
  static double? parse(String amountString) {
    // Remove currency symbol and commas
    final cleanString =
        amountString.replaceAll(RegExp(r'[^\d.-]'), '').replaceAll(',', '');
    return double.tryParse(cleanString);
  }

  // Convert between currencies (simplified - for real apps use API)
  static double convert(
    double amount,
    String fromCurrency,
    String toCurrency,
  ) {
    if (fromCurrency == toCurrency) return amount;

    // This is a placeholder. In a real app, you would:
    // 1. Fetch exchange rates from an API
    // 2. Cache the rates locally
    // 3. Apply conversion based on current rates

    // For now, just return the same amount
    return amount;
  }

  // Format percentage
  static String formatPercentage(double value, {int decimalDigits = 1}) {
    return '${value.toStringAsFixed(decimalDigits)}%';
  }

  // Check if amount is positive
  static bool isPositive(double amount) => amount > 0;

  // Check if amount is negative
  static bool isNegative(double amount) => amount < 0;

  // Get absolute value formatted
  static String formatAbsolute(double amount, {String? currencyCode}) {
    return format(amount.abs(), currencyCode: currencyCode);
  }

  // Format with sign (e.g., +USh 10,000 or -USh 10,000)
  static String formatWithSign(double amount, {String? currencyCode}) {
    final formatted = format(amount.abs(), currencyCode: currencyCode);
    return amount >= 0 ? '+$formatted' : '-$formatted';
  }

  // Format for accounting (negative in parentheses)
  static String formatAccounting(double amount, {String? currencyCode}) {
    if (amount >= 0) {
      return format(amount, currencyCode: currencyCode);
    } else {
      return '(${format(amount.abs(), currencyCode: currencyCode)})';
    }
  }
}

class CurrencyInfo {
  final String code;
  final String symbol;
  final String name;
  final String locale;
  final int decimalDigits;

  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.name,
    required this.locale,
    required this.decimalDigits,
  });

  @override
  String toString() => '$symbol ($code)';
}
