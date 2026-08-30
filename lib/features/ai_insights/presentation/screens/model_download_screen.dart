import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import '../../../../services/ai/local_llama_service.dart';
import '../providers/model_download_provider.dart';

/// AI Model Download Screen
/// Allows users to download and manage AI models for on-device inference
class ModelDownloadScreen extends ConsumerWidget {
  const ModelDownloadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(modelDownloadProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('AI Models'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          // Storage info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Center(
              child: Text(
                '${state.models.length} Models',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info card
          _buildInfoCard(context, theme)
              .animate(delay: (0 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
          const SizedBox(height: 24),

          // Current model info
          _buildCurrentModelCard(context, theme, ref)
              .animate(delay: (1 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
          const SizedBox(height: 24),

          // Available models header
          Text(
            'Available Models',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          )
              .animate(delay: (2 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve),
          const SizedBox(height: 16),

          // Model list
          ...state.models.entries.toList().asMap().entries.map((entry) {
            final fileName = entry.value.key;
            final model = entry.value.value;
            return _ModelCard(
              model: model,
              fileName: fileName,
              isDownloading: state.currentDownload == fileName,
              onDownload: () => ref.read(modelDownloadProvider.notifier).downloadModel(fileName),
              onDelete: () => _showDeleteDialog(context, ref, fileName),
            )
                .animate(delay: ((3 + entry.key) * 50).ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
          }),

          const SizedBox(height: 32),

          // Help section
          _buildHelpSection(context, theme)
              .animate(delay: (8 * 50).ms)
              .fadeIn(duration: AppTheme.normalAnimation)
              .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, ThemeData theme) {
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
              Icon(Icons.info_outline, color: Colors.white.withOpacity(0.9)),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'AI models run locally on your phone',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Download a model to get personalized financial advice. Your data never leaves your device.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentModelCard(BuildContext context, ThemeData theme, WidgetRef ref) {
    final loadedModel = ref.read(modelDownloadProvider.notifier).getLoadedModel();
    final llamaService = LocalLlamaService.instance;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: llamaService.isModelLoaded
              ? Colors.green
              : theme.colorScheme.outline.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                llamaService.isModelLoaded ? Icons.check_circle : Icons.info_outline,
                color: llamaService.isModelLoaded ? Colors.green : theme.colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Text(
                llamaService.isModelLoaded ? 'Model Loaded' : 'No Model Loaded',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (loadedModel != null) ...[
            const SizedBox(height: 8),
            Text(
              'Current: ${loadedModel}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHelpSection(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Frequently Asked Questions',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _FaqItem(
          question: 'How much space do models need?',
          answer: 'Models range from 1GB to 2.5GB. Make sure you have enough free storage.',
        ),
        _FaqItem(
          question: 'Does it use internet?',
          answer: 'Only for downloading. Once downloaded, all AI processing happens offline.',
        ),
        _FaqItem(
          question: 'Which model should I choose?',
          answer: 'Stable LM 2 1B is recommended for most phones. It\'s fast and accurate.',
        ),
        _FaqItem(
          question: 'Can I delete models?',
          answer: 'Yes, swipe left on any downloaded model to delete it.',
        ),
      ],
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, String fileName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Model?'),
        content: Text('Are you sure you want to delete $fileName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(modelDownloadProvider.notifier).deleteModel(fileName);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _ModelCard extends ConsumerWidget {
  final ModelInfo model;
  final String fileName;
  final bool isDownloading;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  const _ModelCard({
    required this.model,
    required this.fileName,
    required this.isDownloading,
    required this.onDownload,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      model.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.sd_storage,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${model.sizeInMB} MB',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(theme),
            ],
          ),

          // Progress bar or action button
          if (model.status == DownloadStatus.downloading) ...[
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                LinearProgressIndicator(
                  value: model.progress,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                )
                    .animate()
                    .fadeIn(duration: AppTheme.fastAnimation),
                const SizedBox(height: 4),
                Text(
                  '${(model.progress * 100).toInt()}% - Downloading...',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ] else if (model.status == DownloadStatus.completed) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Downloaded',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                )
                    .animate()
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1.0, 1.0),
                      curve: Curves.elasticOut,
                      duration: AppTheme.slowAnimation,
                    ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ] else if (model.status == DownloadStatus.error) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      model.errorMessage ?? 'Download failed',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onDownload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onDownload,
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Download'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 40),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.02, 1.02),
                  duration: 1500.ms,
                  curve: Curves.easeInOut,
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(ThemeData theme) {
    Color bgColor;
    Color textColor;
    String label;

    switch (model.status) {
      case DownloadStatus.notDownloaded:
        bgColor = theme.colorScheme.surfaceContainerHighest;
        textColor = theme.colorScheme.onSurfaceVariant;
        label = 'Not Downloaded';
        break;
      case DownloadStatus.downloading:
        bgColor = theme.colorScheme.primaryContainer;
        textColor = theme.colorScheme.primary;
        label = 'Downloading';
        break;
      case DownloadStatus.completed:
        bgColor = Colors.green.shade100;
        textColor = Colors.green.shade700;
        label = 'Ready';
        break;
      case DownloadStatus.error:
        bgColor = Colors.red.shade100;
        textColor = Colors.red.shade700;
        label = 'Error';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqItem({
    required this.question,
    required this.answer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(
        question,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
          child: Text(
            answer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
