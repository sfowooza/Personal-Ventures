import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:riverpod/riverpod.dart';
import '../../../../services/ai/local_llama_service.dart';

part 'ai_chat_provider.g.dart';

enum MessageRole {
  system,
  user,
  assistant,
}

class ChatMessage {
  final MessageRole role;
  final String content;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.content,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  ChatMessage copyWith({
    MessageRole? role,
    String? content,
    DateTime? timestamp,
  }) {
    return ChatMessage(
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}

class AIChatState {
  final List<ChatMessage> messages;
  final bool isTyping;
  final bool isOllamaAvailable;
  final String? error;

  const AIChatState({
    this.messages = const [],
    this.isTyping = false,
    this.isOllamaAvailable = false,
    this.error,
  });

  AIChatState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    bool? isOllamaAvailable,
    String? error,
  }) {
    return AIChatState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
      isOllamaAvailable: isOllamaAvailable ?? this.isOllamaAvailable,
      error: error,
    );
  }
}

@riverpod
class AIChat extends _$AIChat {
  LocalLlamaService get _llamaService => LocalLlamaService.instance;

  @override
  AIChatState build() {
    _initializeLlama();
    return const AIChatState();
  }

  Future<void> _initializeLlama() async {
    final isAvailable = await _llamaService.initialize();
    state = state.copyWith(isOllamaAvailable: isAvailable);
  }

  Future<void> checkOllamaAvailability() async {
    final isAvailable = _llamaService.isModelLoaded;
    state = state.copyWith(isOllamaAvailable: isAvailable);
  }

  Future<void> sendMessage(String userMessage) async {
    if (userMessage.trim().isEmpty) return;

    final userMsg = ChatMessage(
      role: MessageRole.user,
      content: userMessage,
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
      error: null,
    );

    if (!_llamaService.isModelLoaded) {
      final errorMsg = ChatMessage(
        role: MessageRole.assistant,
        content: 'Model not loaded yet. Please download a model first.\n\n'
            'Go to Settings → Download AI Model to get started.\n\n'
            'The model file is approximately 1GB and will be downloaded to your device.',
      );
      state = state.copyWith(
        messages: [...state.messages, errorMsg],
        isTyping: false,
      );
      return;
    }

    try {
      final responseStream = _llamaService.generateFinancialAdvice(
        userQuestion: userMessage,
      );

      final responseBuffer = StringBuffer();

      state = state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage(
            role: MessageRole.assistant,
            content: '',
          ),
        ],
      );

      await for (final chunk in responseStream) {
        responseBuffer.write(chunk);
        final currentMessages = [...state.messages];
        currentMessages[currentMessages.length - 1] = ChatMessage(
          role: MessageRole.assistant,
          content: responseBuffer.toString(),
        );
        state = state.copyWith(messages: currentMessages);
      }

      state = state.copyWith(isTyping: false);
    } catch (e) {
      final errorMsg = ChatMessage(
        role: MessageRole.assistant,
        content: 'Sorry, I encountered an error: $e',
      );
      state = state.copyWith(
        messages: [...state.messages, errorMsg],
        isTyping: false,
        error: e.toString(),
      );
    }
  }

  void clearChat() {
    state = state.copyWith(messages: []);
  }

  Future<String> getFinancialSummary() async {
    if (!_llamaService.isModelLoaded) {
      return 'Please download the AI model first to get insights.';
    }

    try {
      final responseBuffer = StringBuffer();
      final responseStream = _llamaService.generateFinancialAdvice();

      await for (final chunk in responseStream) {
        responseBuffer.write(chunk);
      }
      return responseBuffer.toString();
    } catch (e) {
      return 'Unable to generate summary: $e';
    }
  }
}

@riverpod
Future<Map<String, String>> quickInsights(Ref ref) async {
  final llamaService = LocalLlamaService.instance;

  if (!llamaService.isModelLoaded) {
    return {'info': 'Download the AI model to get personalized insights.'};
  }

  return {'ai_ready': 'AI Model is ready! Ask me anything about your finances.'};
}
