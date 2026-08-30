import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import '../providers/ai_chat_provider.dart';
import 'ai_settings_screen.dart';
import '../../../../services/ai/local_llama_service.dart';
import '../../../../core/theme/page_routes.dart';

/// Financial Health Chat Screen
class AIChatScreen extends ConsumerStatefulWidget {
  const AIChatScreen({super.key});

  @override
  ConsumerState<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends ConsumerState<AIChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(aIChatProvider.notifier).checkOllamaAvailability();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    _messageController.clear();
    ref.read(aIChatProvider.notifier).sendMessage(message);

    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(aIChatProvider);
    final aiMode = LocalLlamaService.instance.mode;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Financial Health'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          // AI Mode Indicator
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getModeColor(aiMode).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _getModeIcon(aiMode),
                    size: 14,
                    color: _getModeColor(aiMode),
                  )
                      .animate(onPlay: (controller) => controller.repeat(reverse: true))
                      .scale(
                        begin: const Offset(1.0, 1.0),
                        end: const Offset(1.15, 1.15),
                        duration: 1500.ms,
                        curve: Curves.easeInOut,
                      ),
                  const SizedBox(width: 4),
                  Text(
                    _getModeLabel(aiMode),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              NavigatorExtension.pushSlideRight(
                context,
                const AISettingsScreen(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showInfoDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.colorScheme.surface,
                    theme.colorScheme.surfaceContainerLowest,
                  ],
                ),
              ),
              child: state.messages.isEmpty
                  ? _buildEmptyState(context, theme, state, aiMode)
                  : _buildMessagesList(context, theme, state),
            ),
          ),
          _buildInputArea(theme, state),
        ],
      ),
    );
  }

  Color _getModeColor(AI_Mode mode) {
    switch (mode) {
      case AI_Mode.cloud:
        return Colors.blue;
      case AI_Mode.local:
        return Colors.green;
      case AI_Mode.ruleBased:
        return Colors.orange;
    }
  }

  IconData _getModeIcon(AI_Mode mode) {
    switch (mode) {
      case AI_Mode.cloud:
        return Icons.cloud;
      case AI_Mode.local:
        return Icons.memory;
      case AI_Mode.ruleBased:
        return Icons.rule;
    }
  }

  String _getModeLabel(AI_Mode mode) {
    switch (mode) {
      case AI_Mode.cloud:
        return 'Cloud AI';
      case AI_Mode.local:
        return 'Local';
      case AI_Mode.ruleBased:
        return 'Basic';
    }
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme, AIChatState state, AI_Mode aiMode) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(40),
              ),
              child: Icon(
                _getModeIcon(aiMode),
                size: 40,
                color: theme.colorScheme.primary,
              ),
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1.0, 1.0),
                  curve: AppTheme.easeOutCurve,
                ),
            const SizedBox(height: 24),
            Text(
              'Financial Health Assistant',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            )
                .animate(delay: 100.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 12),
            Text(
              _getEmptyStateMessage(aiMode),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            )
                .animate(delay: 200.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            if (aiMode == AI_Mode.cloud) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () {
                  NavigatorExtension.pushSlideRight(
                    context,
                    const AISettingsScreen(),
                  );
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Use Custom AI'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blue,
                  side: const BorderSide(color: Colors.blue),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getEmptyStateMessage(AI_Mode mode) {
    switch (mode) {
      case AI_Mode.cloud:
        return 'Cloud AI is ready!\n\nAsk me about:\n• Savings strategies\n• Investment guidance\n• Debt management\n• Budget planning\n\nPowered by Groq - Fast & Free!';
      case AI_Mode.local:
        return 'Using Local AI\n\nAsk me about:\n• Savings strategies\n• Investment guidance\n• Debt management\n• Budget planning';
      case AI_Mode.ruleBased:
        return 'Using Rule-Based Guidance\n\nAsk me about:\n• Savings strategies\n• Investment guidance\n• Debt management\n• Budget planning';
    }
  }

  Widget _buildMessagesList(BuildContext context, ThemeData theme, AIChatState state) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: state.messages.length + (state.isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= state.messages.length) {
          return _buildTypingIndicator(theme);
        }

        final message = state.messages[index];
        return _MessageBubble(message: message, theme: theme);
      },
    );
  }

  Widget _buildTypingIndicator(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Thinking...',
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: AppTheme.fastAnimation)
        .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve);
  }

  Widget _buildInputArea(ThemeData theme, AIChatState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                focusNode: _focusNode,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Ask about your finances...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: state.isTyping ? null : _sendMessage,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: state.isTyping
                        ? theme.colorScheme.primary.withOpacity(0.5)
                        : theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.send,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfoDialog(BuildContext context) {
    final aiMode = LocalLlamaService.instance.mode;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.analytics, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Expanded(child: Text('Financial Health Assistant')),
          ],
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Get personalized advice by asking about:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            const _BulletItem('Savings strategies'),
            const _BulletItem('Investment guidance'),
            const _BulletItem('Debt management'),
            const _BulletItem('Budget planning'),
            const SizedBox(height: 16),
            const Text(
              'Current Mode:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            Row(
              children: [
                Icon(
                  _getModeIcon(aiMode),
                  size: 16,
                  color: _getModeColor(aiMode),
                ),
                const SizedBox(width: 8),
                Text(
                  _getModeLabel(aiMode),
                  style: TextStyle(color: _getModeColor(aiMode)),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final ThemeData theme;

  const _MessageBubble({
    required this.message,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == MessageRole.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.analytics,
                size: 18,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                message.content,
                style: TextStyle(
                  color: isUser
                      ? Colors.white
                      : theme.colorScheme.onSurface,
                  fontSize: 14,
                ),
              ),
            ),
          )
              .animate()
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideX(
                begin: isUser ? 0.1 : -0.1,
                end: 0,
                curve: AppTheme.easeOutCurve,
              ),
          if (isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.person,
                size: 18,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BulletItem extends StatelessWidget {
  final String text;

  const _BulletItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 14)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
