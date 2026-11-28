import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../database/drift_service.dart';
import '../../core/utils/currency_formatter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Cloud AI Service for financial advice
/// Uses OpenAI-compatible APIs (Groq, OpenAI, OpenRouter, etc.)
class CloudAIService {
  static CloudAIService? _instance;
  final _secureStorage = const FlutterSecureStorage();

  // Default API Configuration (Groq - Free tier)
  static const String defaultBaseUrl = 'https://api.groq.com/openai/v1';
  static const String defaultModel = 'llama-3.3-70b-versatile';

  // User's custom configuration
  String? _customApiKey;
  String? _customBaseUrl;
  String? _customModel;

  // Whether to use default Groq or custom API
  bool _useDefaultApi = true;

  static CloudAIService get instance {
    _instance ??= CloudAIService._();
    return _instance!;
  }

  CloudAIService._();

  /// Get the current API key (default or custom)
  /// SECURITY: Default API key removed - users must provide their own key
  String? get _effectiveApiKey {
    if (_useDefaultApi) {
      // No longer provide default API key for security reasons
      // Users must configure their own API key in settings
      return null;
    }
    return _customApiKey;
  }

  /// Get the current base URL (default or custom)
  String get _effectiveBaseUrl {
    if (_useDefaultApi) {
      return defaultBaseUrl;
    }
    return _customBaseUrl ?? defaultBaseUrl;
  }

  /// Get the current model (default or custom)
  String get _effectiveModel {
    if (_useDefaultApi) {
      return defaultModel;
    }
    return _customModel ?? defaultModel;
  }

  /// Default Groq API Key (free tier)
  // SECURITY: Hardcoded API key removed - users must provide their own key
  // static const String _defaultGroqApiKey = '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';

  /// Check if API is configured
  bool get isConfigured =>
      _effectiveApiKey != null && _effectiveApiKey!.isNotEmpty;

  /// Check if using default API
  bool get isUsingDefaultApi => _useDefaultApi;

  /// Configure custom API
  void configureCustomApi({
    required String apiKey,
    String? baseUrl,
    String? model,
  }) {
    _customApiKey = apiKey;
    _customBaseUrl = baseUrl;
    _customModel = model;
    _useDefaultApi = false;
  }

  /// Switch to default Groq API
  void useDefaultApi() {
    _useDefaultApi = true;
  }

  /// Switch to custom API
  void useCustomApi() {
    _useDefaultApi = false;
  }

  /// Save settings to secure storage
  Future<void> saveSettings({
    String? customApiKey,
    String? customBaseUrl,
    String? customModel,
    bool? useDefaultApi,
  }) async {
    if (customApiKey != null) {
      await _secureStorage.write(key: 'custom_api_key', value: customApiKey);
      _customApiKey = customApiKey;
    }
    if (customBaseUrl != null) {
      await _secureStorage.write(key: 'custom_base_url', value: customBaseUrl);
      _customBaseUrl = customBaseUrl;
    }
    if (customModel != null) {
      await _secureStorage.write(key: 'custom_model', value: customModel);
      _customModel = customModel;
    }
    if (useDefaultApi != null) {
      await _secureStorage.write(
          key: 'use_default_api', value: useDefaultApi.toString());
      _useDefaultApi = useDefaultApi;
    }

    // Apply configuration
    if (_useDefaultApi) {
      // Using default Groq
    } else if (_customApiKey != null && _customApiKey!.isNotEmpty) {
      // Using custom API
    }
  }

  /// Load settings from secure storage
  Future<void> loadSettings() async {
    final customApiKey = await _secureStorage.read(key: 'custom_api_key');
    final customBaseUrl = await _secureStorage.read(key: 'custom_base_url');
    final customModel = await _secureStorage.read(key: 'custom_model');
    final useDefaultApiStr = await _secureStorage.read(key: 'use_default_api');

    if (customApiKey != null) _customApiKey = customApiKey;
    if (customBaseUrl != null) _customBaseUrl = customBaseUrl;
    if (customModel != null) _customModel = customModel;
    if (useDefaultApiStr != null) _useDefaultApi = useDefaultApiStr == 'true';
  }

  /// Get current configuration info
  Map<String, String> getConfigInfo() {
    return {
      'provider': _useDefaultApi ? 'Groq (Default)' : 'Custom',
      'baseUrl': _effectiveBaseUrl,
      'model': _effectiveModel,
      'isConfigured': isConfigured.toString(),
    };
  }

  /// Generate financial advice
  Stream<String> generateFinancialAdvice({
    String? userQuestion,
  }) async* {
    if (!isConfigured) {
      yield 'Error: API key not configured. Please add your API key in Settings.\n\n'
          'Get a free API key from: https://console.groq.com/keys';
      return;
    }

    try {
      final context = await _getFinancialContext();
      final prompt = _buildPrompt(userQuestion, context);

      final response = await http
          .post(
        Uri.parse('$_effectiveBaseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_effectiveApiKey',
        },
        body: jsonEncode({
          'model': _effectiveModel,
          'messages': [
            {
              'role': 'system',
              'content': _getSystemPrompt(),
            },
            {
              'role': 'user',
              'content': prompt,
            },
          ],
          'max_tokens': 500,
          'temperature': 0.7,
        }),
      )
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException(
              'Request timed out. Please check your connection.');
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'] as String;
        yield content;
      } else if (response.statusCode == 401) {
        yield 'Error: Invalid API key. Please check your API key in Settings.';
      } else if (response.statusCode == 429) {
        yield 'Error: Rate limit exceeded. Please try again later or use your own API key.';
      } else {
        final errorData = jsonDecode(response.body);
        final errorMsg =
            errorData['error']?['message'] ?? response.reasonPhrase;
        yield 'Error: ${response.statusCode} - $errorMsg';
      }
    } on TimeoutException {
      yield 'Error: Request timed out. Please check your internet connection.';
    } catch (e) {
      yield 'Error generating advice: $e';
    }
  }

  String _buildPrompt(String? userQuestion, String context) {
    if (userQuestion != null && userQuestion.isNotEmpty) {
      return '$userQuestion\n\n$context';
    } else {
      return '$context\n\nBased on the financial data above, please provide:\n1. A brief summary of my financial health\n2. Top 3 specific recommendations I can take';
    }
  }

  String _getSystemPrompt() {
    return '''You are a knowledgeable and ethical financial advisor. Your role is to provide helpful, practical financial advice.

GUIDELINES:
1. Be practical and realistic - recommend actions users can actually take
2. Consider the currency (UGX - Ugandan Shilling) when discussing amounts
3. Prioritize financial stability and security
4. Warn about high-risk investments
5. Encourage building emergency funds (3-6 months of expenses)
6. Advise on debt reduction strategies (avalanche vs snowball method)
7. Suggest diversified income sources
8. Recommend savings goals based on income level
9. Keep responses concise (under 200 words when possible)
10. Use bullet points for multiple recommendations

IMPORTANT: You are providing general financial education, not professional financial advice.

Format your response clearly with:
- Brief opening summary
- Bullet points for recommendations
- Encouraging closing''';
  }

  Future<String> _getFinancialContext() async {
    final buffer = StringBuffer();

    try {
      final db = DriftService.instance;
      final now = DateTime.now();
      final currentMonth = DateTime(now.year, now.month, 1);

      // Income
      final incomes = await db.select(db.incomes).get();
      final currentMonthIncomes = incomes
          .where((i) =>
              i.dateEarned.year == currentMonth.year &&
              i.dateEarned.month == currentMonth.month)
          .toList();
      final totalIncome = currentMonthIncomes.fold<double>(
          0, (sum, i) => sum + (i.baseAmount ?? i.amount));

      // Expenses
      final expenses = await db.select(db.expenses).get();
      final currentMonthExpenses = expenses
          .where((e) =>
              e.dateSpent.year == currentMonth.year &&
              e.dateSpent.month == currentMonth.month)
          .toList();
      final totalExpenses = currentMonthExpenses.fold<double>(
          0, (sum, e) => sum + (e.baseAmount ?? e.amount));

      // Savings
      final savings = await db.select(db.savingsAccounts).get();
      final totalSavings =
          savings.fold<double>(0, (sum, s) => sum + s.currentBalance);

      // Investments
      final investments = await db.select(db.investments).get();
      final totalInvested =
          investments.fold<double>(0, (sum, i) => sum + i.initialInvestment);

      // Debts
      final creditors = await db.select(db.creditors).get();
      final totalDebt = creditors.fold<double>(
          0, (sum, c) => sum + (c.amountOwed - c.amountPaid));

      buffer.writeln('=== USER FINANCIAL SNAPSHOT ===');
      buffer.writeln('');

      if (totalIncome > 0) {
        buffer.writeln(
            'Monthly Income: ${CurrencyFormatter.format(totalIncome)}');
      }
      if (totalExpenses > 0) {
        buffer.writeln(
            'Monthly Expenses: ${CurrencyFormatter.format(totalExpenses)}');
        final savingsRate = totalIncome > 0
            ? ((totalIncome - totalExpenses) / totalIncome * 100)
            : 0.0;
        buffer.writeln('Savings Rate: ${savingsRate.toStringAsFixed(1)}%');
      }
      if (totalSavings > 0) {
        buffer.writeln(
            'Total Savings: ${CurrencyFormatter.format(totalSavings)}');
      }
      if (totalInvested > 0) {
        buffer.writeln(
            'Total Investments: ${CurrencyFormatter.format(totalInvested)}');
      }
      if (totalDebt > 0) {
        buffer.writeln('Total Debt: ${CurrencyFormatter.format(totalDebt)}');
      }
      buffer.writeln('');
    } catch (e) {
      buffer.writeln('Note: Some financial data unavailable.');
    }

    return buffer.toString();
  }

  /// Clear all configuration
  Future<void> clearConfig() async {
    await _secureStorage.delete(key: 'custom_api_key');
    await _secureStorage.delete(key: 'custom_base_url');
    await _secureStorage.delete(key: 'custom_model');
    await _secureStorage.delete(key: 'use_default_api');

    _customApiKey = null;
    _customBaseUrl = null;
    _customModel = null;
    _useDefaultApi = true;
  }
}
