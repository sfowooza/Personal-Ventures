import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:personal_ventures/core/constants/text_styles.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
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
    final reduceMotion = useReducedMotion(context);

    Widget enter(Widget child, {int delay = 0, bool horizontal = false}) {
      if (reduceMotion) return child;
      final animated = child
          .animate(delay: Duration(milliseconds: delay))
          .fadeIn(duration: AppTheme.normalAnimation);
      return horizontal
          ? animated.slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve)
          : animated.slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('AI Models'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        actions: [
          // Storage info
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
              vertical: AppTheme.spaceSm,
            ),
            child: Center(
              child: Text(
                '${state.models.length} Models',
                style: AppTextStyles.label(context)
                    .copyWith(color: theme.colorScheme.onPrimary),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        children: [
          // Info card
          enter(_buildInfoCard(context, theme)),
          const SizedBox(height: AppTheme.sectionGap),

          // Current model info
          enter(_buildCurrentModelCard(context, theme, ref), delay: 50),
          const SizedBox(height: AppTheme.sectionGap),

          // Available models header
          enter(
            Text(
              'Available Models',
              style: AppTextStyles.headline(context),
            ),
            delay: 100,
            horizontal: true,
          ),
          const SizedBox(height: AppTheme.spaceLg),

          // Model list
          ...state.models.entries.toList().asMap().entries.map((entry) {
            final fileName = entry.value.key;
            final model = entry.value.value;
            return enter(
              _ModelCard(
                model: model,
                fileName: fileName,
                isDownloading: state.currentDownload == fileName,
                onDownload: () => ref
                    .read(modelDownloadProvider.notifier)
                    .downloadModel(fileName),
                onDelete: () => _showDeleteDialog(context, ref, fileName),
                reduceMotion: reduceMotion,
              ),
              delay: (3 + entry.key) * 50,
            );
          }),

          const SizedBox(height: AppTheme.spaceXxl),

          // Help section
          enter(_buildHelpSection(context, theme), delay: 400),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, ThemeData theme) {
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
                Icons.info_outline,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Text(
                  'AI models run locally on your phone',
                  style: AppTextStyles.sectionTitle(context).copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'Download a model to get personalized financial advice. Your data never leaves your device.',
            style: AppTextStyles.body(context).copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentModelCard(
      BuildContext context, ThemeData theme, WidgetRef ref) {
    final loadedModel =
        ref.read(modelDownloadProvider.notifier).getLoadedModel();
    final llamaService = LocalLlamaService.instance;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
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
                llamaService.isModelLoaded
                    ? Icons.check_circle
                    : Icons.info_outline,
                color: llamaService.isModelLoaded
                    ? Colors.green
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Text(
                llamaService.isModelLoaded ? 'Model Loaded' : 'No Model Loaded',
                style: AppTextStyles.sectionTitle(context),
              ),
            ],
          ),
          if (loadedModel != null) ...[
            const SizedBox(height: AppTheme.spaceSm),
            Text(
              'Current: ${loadedModel}',
              style: AppTextStyles.body(context).copyWith(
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
          style: AppTextStyles.sectionTitle(context),
        ),
        const SizedBox(height: AppTheme.spaceLg),
        const _FaqItem(
          question: 'How much space do models need?',
          answer:
              'Models range from 1GB to 2.5GB. Make sure you have enough free storage.',
        ),
        const _FaqItem(
          question: 'Does it use internet?',
          answer:
              'Only for downloading. Once downloaded, all AI processing happens offline.',
        ),
        const _FaqItem(
          question: 'Which model should I choose?',
          answer:
              'Stable LM 2 1B is recommended for most phones. It\'s fast and accurate.',
        ),
        const _FaqItem(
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
  final bool reduceMotion;

  const _ModelCard({
    required this.model,
    required this.fileName,
    required this.isDownloading,
    required this.onDownload,
    required this.onDelete,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMd),
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: AppTheme.shadowSubtle,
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
                      style: AppTextStyles.sectionTitle(context),
                    ),
                    const SizedBox(height: AppTheme.spaceXs),
                    Text(
                      model.description,
                      style: AppTextStyles.label(context).copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppTheme.spaceXs,
                      children: [
                        Icon(
                          Icons.sd_storage,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        Text(
                          '${model.sizeInMB} MB',
                          style: AppTextStyles.label(context).copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(context, theme),
            ],
          ),

          // Progress bar or action button
          if (model.status == DownloadStatus.downloading) ...[
            const SizedBox(height: AppTheme.spaceMd),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                () {
                  final progress = LinearProgressIndicator(
                    value: model.progress,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  );
                  if (reduceMotion) return progress;
                  return progress
                      .animate()
                      .fadeIn(duration: AppTheme.fastAnimation);
                }(),
                const SizedBox(height: AppTheme.spaceXs),
                Text(
                  '${(model.progress * 100).toInt()}% - Downloading...',
                  style: AppTextStyles.label(context)
                      .copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ),
          ] else if (model.status == DownloadStatus.completed) ...[
            const SizedBox(height: AppTheme.spaceMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                () {
                  final downloaded = Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 20),
                      const SizedBox(width: AppTheme.spaceSm),
                      Text(
                        'Downloaded',
                        style: AppTextStyles.label(context).copyWith(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  );
                  if (reduceMotion) return downloaded;
                  return downloaded
                      .animate()
                      .fadeIn(duration: AppTheme.normalAnimation)
                      .scale(
                        begin: const Offset(0.8, 0.8),
                        end: const Offset(1.0, 1.0),
                        curve: Curves.elasticOut,
                        duration: AppTheme.slowAnimation,
                      );
                }(),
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
            const SizedBox(height: AppTheme.spaceMd),
            Container(
              padding: const EdgeInsets.all(AppTheme.spaceSm),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline,
                      color: Colors.red.shade700, size: 20),
                  const SizedBox(width: AppTheme.spaceSm),
                  Expanded(
                    child: Text(
                      model.errorMessage ?? 'Download failed',
                      style: AppTextStyles.label(context).copyWith(
                        color: Colors.red.shade700,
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
            const SizedBox(height: AppTheme.spaceMd),
            () {
              final button = ElevatedButton.icon(
                onPressed: onDownload,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Download'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  minimumSize:
                      const Size(double.infinity, AppTheme.buttonHeight),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              );
              if (reduceMotion) return button;
              return button
                  .animate(
                      onPlay: (controller) => controller.repeat(reverse: true))
                  .scale(
                    begin: const Offset(1.0, 1.0),
                    end: const Offset(1.02, 1.02),
                    duration: 1500.ms,
                    curve: Curves.easeInOut,
                  );
            }(),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, ThemeData theme) {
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceXs,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      ),
      child: Text(
        label,
        style: AppTextStyles.label(context).copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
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
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(
        question,
        style:
            AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w600),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(
            bottom: AppTheme.spaceLg,
            left: AppTheme.spaceMd,
            right: AppTheme.spaceMd,
          ),
          child: Text(
            answer,
            style: AppTextStyles.label(context).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
