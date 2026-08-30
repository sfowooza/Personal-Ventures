import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/ai/local_llama_service.dart';
import '../../../../services/ai/cloud_ai_service.dart';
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
  final _baseUrlController = TextEditingController(text: 'https://api.openai.com/v1');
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
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Info card
                _buildInfoCard(theme),
                const SizedBox(height: 24),

                // Mode selector
                _buildModeSelector(theme),
                const SizedBox(height: 24),

                // Custom API section
                if (_showCustomApi) _buildCustomApiSection(theme),
                const SizedBox(height: 24),

                // Quick setup links
                _buildQuickSetupLinks(theme),
              ],
            ),
    );
  }

  Widget _buildInfoCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud, color: Colors.white.withOpacity(0.9)),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'AI Assistant Ready',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Cloud AI is pre-configured and ready to use! No setup needed.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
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
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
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
            const SizedBox(width: 12),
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Custom AI API',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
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
            const SizedBox(height: 8),
            Text(
              'Use your preferred AI provider (OpenAI, Claude, Gemini, etc.)',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _apiKeyController,
              decoration: const InputDecoration(
                labelText: 'API Key',
                hintText: 'Enter your API key',
                prefixIcon: Icon(Icons.key),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://api.openai.com/v1',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _modelNameController,
              decoration: const InputDecoration(
                labelText: 'Model Name',
                hintText: 'gpt-4o-mini',
                prefixIcon: Icon(Icons.memory),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('Save Custom Settings'),
            ),
            const SizedBox(height: 16),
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
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Use your own AI provider',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add your own API key from providers like OpenAI, Claude, Gemini, or DeepSeek.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _showCustomApi = true);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Custom API'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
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
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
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
        const SizedBox(height: 8),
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
        const SizedBox(height: 8),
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
        const SizedBox(height: 8),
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
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? theme.colorScheme.primary.withOpacity(0.1)
              : Colors.transparent,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? theme.colorScheme.primary : Colors.grey,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? theme.colorScheme.primary : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(fontSize: 12),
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
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Model: $model',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}
