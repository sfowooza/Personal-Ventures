import 'dart:async';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../database/drift_service.dart';
import '../../core/utils/currency_formatter.dart';
import 'cloud_ai_service.dart';

/// AI Service for Financial Advice
/// Supports both local LLM and cloud-based AI
class LocalLlamaService {
  static LocalLlamaService? _instance;
  bool _isModelLoaded = false;
  String? _modelPath;

  // AI Mode - Cloud AI is default since we have a built-in API key
  AI_Mode _mode = AI_Mode.cloud;

  static const String defaultModelFileName = 'stablelm-2-1b-chat.Q8_0.gguf';
  static const int contextSize = 2048;

  LocalLlamaService._();

  static LocalLlamaService get instance {
    _instance ??= LocalLlamaService._();
    return _instance!;
  }

  /// Get current AI mode
  AI_Mode get mode => _mode;

  /// Set AI mode
  void setMode(AI_Mode mode) {
    _mode = mode;
  }

  /// Initialize the service
  Future<bool> initialize() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final modelDir = Directory('${appDir.path}/models');
      if (!await modelDir.exists()) {
        await modelDir.create(recursive: true);
      }

      final modelFile = File('${modelDir.path}/$defaultModelFileName');
      _modelPath = modelFile.path;

      if (await modelFile.exists()) {
        _isModelLoaded = false; // Can't load without native library
      }

      // Check if cloud AI is configured
      if (CloudAIService.instance.isConfigured) {
        _mode = AI_Mode.cloud;
      }

      return _mode != AI_Mode.local || _isModelLoaded;
    } catch (e) {
      return false;
    }
  }

  /// Load a GGUF model (placeholder)
  Future<void> loadModel(String modelPath) async {
    _modelPath = modelPath;
    _isModelLoaded = false;
  }

  /// Check if model is loaded
  bool get isModelLoaded => _mode == AI_Mode.cloud || _isModelLoaded;

  /// Get model path
  String? get modelPath => _modelPath;

  /// Get download URL for the default model
  String getModelDownloadUrl() {
    return 'https://huggingface.co/stabilityai/stablelm-2-1b-chat/resolve/main/stablelm-2-1b-chat.Q8_0.gguf';
  }

  /// Alternative model options with their URLs
  Map<String, String> get availableModels => {
        'Stable LM 2 1B (Recommended, ~1GB)':
            'https://huggingface.co/stabilityai/stablelm-2-1b-chat/resolve/main/stablelm-2-1b-chat.Q8_0.gguf',
        'Phi-3 Mini 4K (~2GB)':
            'https://huggingface.co/microsoft/Phi-3-mini-4k-instruct-gguf/resolve/main/Phi-3-mini-4k-instruct-q8.gguf',
        'Gemma 2 2B (~1.6GB)':
            'https://huggingface.co/google/gemma-2-2b-it-GGUF/resolve/main/gemma-2-2b-it-Q8_0.gguf',
      };

  /// Generate financial advice
  Stream<String> generateFinancialAdvice({
    String? userQuestion,
  }) async* {
    // Use cloud AI if configured and in cloud mode
    if (_mode == AI_Mode.cloud && CloudAIService.instance.isConfigured) {
      yield* CloudAIService.instance.generateFinancialAdvice(
        userQuestion: userQuestion,
      );
      return;
    }

    // Otherwise use rule-based responses
    yield _getRuleBasedResponse(userQuestion);
  }

  /// Get a rule-based response as fallback
  String _getRuleBasedResponse(String? userQuestion) {
    final lowerQuestion = userQuestion?.toLowerCase() ?? '';

    if (lowerQuestion.contains('save') || lowerQuestion.contains('saving')) {
      return '''**Savings Advice**

Based on general financial principles:

• Start with an emergency fund of 3-6 months of expenses
• Aim to save at least 20% of your income
• Use automated transfers to make saving consistent
• Consider high-yield savings accounts for better returns

Would you like more specific guidance on building your emergency fund?''';
    }

    if (lowerQuestion.contains('invest') ||
        lowerQuestion.contains('investment')) {
      return '''**Investment Guidance**

Here are some key principles to consider:

• Only invest money you won't need for 5+ years
• Diversify across different asset classes
• Start with index funds for broad market exposure
• Understand your risk tolerance before investing
• Avoid investments you don't understand

Note: This is general educational content, not personalized financial advice.''';
    }

    if (lowerQuestion.contains('debt') ||
        lowerQuestion.contains('loan') ||
        lowerQuestion.contains('credit')) {
      return '''**Debt Management Strategy**

Two popular approaches:

1. **Avalanche Method**: Pay off highest-interest debt first
   - Saves money in the long run
   - Best for high-interest credit cards

2. **Snowball Method**: Pay off smallest balances first
   - Builds psychological momentum
   - Helps maintain motivation

Choose the method that fits your personality and financial situation.''';
    }

    if (lowerQuestion.contains('budget') || lowerQuestion.contains('expense')) {
      return '''**Budgeting Tips**

• Use the 50/30/20 rule: 50% needs, 30% wants, 20% savings
• Track every expense for at least one month
• Identify and cut unnecessary subscriptions
• Plan meals in advance to reduce food costs
• Set specific, measurable financial goals

Would you like help creating a specific budget category?''';
    }

    // Default response with mode indicator
    final modeText = _mode == AI_Mode.cloud
        ? 'Connected to Cloud AI'
        : 'Using Rule-Based Guidance';

    return '''**Financial Health Assistant** ($modeText)

I can help you with:

• Savings strategies and goals
• Investment guidance for beginners
• Debt management and repayment
• Budget planning and tracking

Try asking me about any of these topics!

💡 Tip: For more advanced AI responses, add an API key in Settings.''';
  }

  /// Build system prompt (saved for future use)
  String buildSystemPrompt() {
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

IMPORTANT: You are providing general financial education, not professional financial advice.''';
  }

  /// Gather user's financial context (for future AI integration)
  Future<String> getFinancialContext() async {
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

  /// Release resources
  void dispose() {
    _isModelLoaded = false;
  }
}

/// AI Mode enum
enum AI_Mode {
  ruleBased,
  cloud,
  local,
}
