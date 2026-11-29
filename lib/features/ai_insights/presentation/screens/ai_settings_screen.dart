import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/ai/local_llama_service.dart';
import '../../../../services/ai/cloud_ai_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// AI Settings Screen
/// Configure cloud API or local model settings
class AISettingsScreen extends ConsumerStatefulWidget {
  const AISettingsScreen({super.key});

  @override
  ConsumerState<AISettingsScreen> createState() => _AISettingsScreenState();
}

class _AISettingsScreenState extends ConsumerState<AISettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _baseUrlController =
      TextEditingController(text: 'https://api.openai.com/v1');
  final _modelNameController = TextEditingController(text: 'gpt-3.5-turbo');

  bool _isLoading = true;
  bool _isCloudMode = false;
  bool _showCustomApi = false;
  final _secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _baseUrlController.dispose();
    _modelNameController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    await CloudAIService.instance.loadSettings();

    final customApiKey = await _secureStorage.read(key: 'custom_api_key');
    final customBaseUrl = await _secureStorage.read(key: 'custom_base_url');
    final customModel = await _secureStorage.read(key: 'custom_model');

    if (customApiKey != null) {
      _apiKeyController.text = customApiKey;
      _showCustomApi = true;
    }
    if (customBaseUrl != null) _baseUrlController.text = customBaseUrl;
    if (customModel != null) _modelNameController.text = customModel;

    // Cloud AI is default - pre-configured with built-in API key
    _isCloudMode = CloudAIService.instance.isConfigured;

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);

    final apiKey = _apiKeyController.text.trim();
    final baseUrl = _baseUrlController.text.trim();
    final modelName = _modelNameController.text.trim();

    if (apiKey.isNotEmpty) {
      await CloudAIService.instance.saveSettings(
        customApiKey: apiKey,
        customBaseUrl: baseUrl,
        customModel: modelName,
        useDefaultApi: false,
      );
      if (mounted) {
        setState(() => _isCloudMode = true);
      }
      LocalLlamaService.instance.setMode(AI_Mode.cloud);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Custom API configured successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _switchToRuleBased() async {
    setState(() => _isCloudMode = false);

    LocalLlamaService.instance.setMode(AI_Mode.ruleBased);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Using rule-based guidance')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Settings'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppTheme.screenPadding),
              children: [
                // Info card
                _buildInfoCard(theme),
                const SizedBox(height: AppTheme.sectionGap),

                // Mode selector
                _buildModeSelector(theme),
                const SizedBox(height: AppTheme.sectionGap),

                // Custom API section
                if (_showCustomApi) _buildCustomApiSection(theme),
                const SizedBox(height: AppTheme.sectionGap),

                // Quick setup links
                _buildQuickSetupLinks(theme),
              ],
            ),
    );
  }

  Widget _buildInfoCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.cardPadding),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Text(
                  'AI Assistant Ready',
                  style: AppTextStyles.sectionTitle(context).copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'Cloud AI is pre-configured and ready to use! No setup needed.',
            style: AppTextStyles.body(context).copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI Mode',
          style: AppTextStyles.sectionTitle(context),
        ),
        const SizedBox(height: AppTheme.spaceMd),
        Row(
          children: [
            Expanded(
              child: _ModeCard(
                title: 'Cloud AI',
                description: 'Groq - Pre-configured',
                icon: Icons.cloud_done,
                isSelected: _isCloudMode && !_showCustomApi,
                onTap: () {
                  setState(() {
                    _isCloudMode = true;
                    _showCustomApi = false;
                  });
                  CloudAIService.instance.useDefaultApi();
                  LocalLlamaService.instance.setMode(AI_Mode.cloud);
                },
              ),
            ),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: _ModeCard(
                title: 'Basic Mode',
                description: 'Rule-based only',
                icon: Icons.rule,
                isSelected: !_isCloudMode,
                onTap: _switchToRuleBased,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCustomApiSection(ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Custom AI API',
                  style: AppTextStyles.sectionTitle(context),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() => _showCustomApi = false);
                    CloudAIService.instance.useDefaultApi();
                  },
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              'Use your preferred AI provider (OpenAI, Claude, Gemini, etc.)',
              style: AppTextStyles.label(context)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            TextField(
              controller: _apiKeyController,
              decoration: const InputDecoration(
                labelText: 'API Key',
                hintText: 'Enter your API key',
                prefixIcon: Icon(Icons.key),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            TextField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://api.openai.com/v1',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            TextField(
              controller: _modelNameController,
              decoration: const InputDecoration(
                labelText: 'Model Name',
                hintText: 'gpt-4o-mini',
                prefixIcon: Icon(Icons.memory),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('Save Custom Settings'),
            ),
            const SizedBox(height: AppTheme.spaceLg),
            _buildProviderExamples(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSetupLinks(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Custom AI Options',
          style: AppTextStyles.sectionTitle(context),
        ),
        const SizedBox(height: AppTheme.spaceMd),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withOpacity(0.3),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Use your own AI provider',
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppTheme.spaceSm),
                Text(
                  'Add your own API key from providers like OpenAI, Claude, Gemini, or DeepSeek.',
                  style: AppTextStyles.label(context)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _showCustomApi = true);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Custom API'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    minimumSize:
                        const Size(double.infinity, AppTheme.buttonHeight),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProviderExamples(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Popular Providers (tap to copy config)',
          style: AppTextStyles.label(context)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        _ProviderConfigCard(
          name: 'OpenAI (ChatGPT)',
          baseUrl: 'https://api.openai.com/v1',
          model: 'gpt-4o-mini',
          icon: Icons.chat,
          color: Colors.green,
          apiKeyController: _apiKeyController,
          baseUrlController: _baseUrlController,
          modelNameController: _modelNameController,
          onSave: _saveSettings,
        ),
        const SizedBox(height: AppTheme.spaceSm),
        _ProviderConfigCard(
          name: 'Claude (Anthropic)',
          baseUrl: 'https://api.anthropic.com/v1',
          model: 'claude-3-5-sonnet-20241022',
          icon: Icons.psychology,
          color: Colors.purple,
          apiKeyController: _apiKeyController,
          baseUrlController: _baseUrlController,
          modelNameController: _modelNameController,
          onSave: _saveSettings,
        ),
        const SizedBox(height: AppTheme.spaceSm),
        _ProviderConfigCard(
          name: 'Gemini (Google)',
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
          model: 'gemini-2.0-flash-exp',
          icon: Icons.auto_awesome,
          color: Colors.blue,
          apiKeyController: _apiKeyController,
          baseUrlController: _baseUrlController,
          modelNameController: _modelNameController,
          onSave: _saveSettings,
        ),
        const SizedBox(height: AppTheme.spaceSm),
        _ProviderConfigCard(
          name: 'DeepSeek (Affordable)',
          baseUrl: 'https://api.deepseek.com/v1',
          model: 'deepseek-chat',
          icon: Icons.speed,
          color: Colors.cyan,
          apiKeyController: _apiKeyController,
          baseUrlController: _baseUrlController,
          modelNameController: _modelNameController,
          onSave: _saveSettings,
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant.withOpacity(0.5),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          color: isSelected
              ? theme.colorScheme.primary.withOpacity(0.1)
              : Colors.transparent,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              title,
              style: AppTextStyles.body(context).copyWith(
                fontWeight: FontWeight.w700,
                color: isSelected ? theme.colorScheme.primary : null,
              ),
            ),
            const SizedBox(height: AppTheme.spaceXs),
            Text(
              description,
              style: AppTextStyles.label(context)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderConfigCard extends StatelessWidget {
  final String name;
  final String baseUrl;
  final String model;
  final IconData icon;
  final Color color;
  final TextEditingController apiKeyController;
  final TextEditingController baseUrlController;
  final TextEditingController modelNameController;
  final VoidCallback onSave;

  const _ProviderConfigCard({
    required this.name,
    required this.baseUrl,
    required this.model,
    required this.icon,
    required this.color,
    required this.apiKeyController,
    required this.baseUrlController,
    required this.modelNameController,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        baseUrlController.text = baseUrl;
        modelNameController.text = model;
        onSave();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$name config applied. Add your API key above.'),
              duration: const Duration(seconds: 3),
              action: SnackBarAction(
                label: 'OK',
                onPressed: () {},
              ),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spaceSm),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spaceXs),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusXs),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: AppTheme.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.body(context)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Model: $model',
                    style: AppTextStyles.label(context).copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
