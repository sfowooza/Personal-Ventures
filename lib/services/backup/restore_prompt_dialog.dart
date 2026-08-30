import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants/colors.dart';
import '../../core/state/state_refresh_service.dart';
import 'backup_service.dart';
import 'models/backup_manifest.dart';
import 'restore_prompt_provider.dart';

/// Shows the "Restore from Backup" dialog when [RestorePromptState.pending]
/// is true. Intended to be watched from the dashboard or AuthWrapper.
///
/// Usage in a ConsumerWidget's build method:
/// ```dart
/// final restoreState = ref.watch(restorePromptProvider);
/// ref.listen(restorePromptProvider, (_, s) {
///   if (s.pending) RestorePromptDialog.show(context, ref);
/// });
/// ```
class RestorePromptDialog {
  RestorePromptDialog._();

  /// Show the restore-prompt dialog. Does nothing if [state.pending] is false.
  static Future<void> maybeShow(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final state = ref.read(restorePromptProvider);
    if (!state.pending || state.mostRecentBackup == null) return;
    await _showDialog(context, ref, state.mostRecentBackup!);
  }

  static Future<void> _showDialog(
    BuildContext context,
    WidgetRef ref,
    BackupManifest backup,
  ) async {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('EEE, MMM d, y • h:mm a');
    final sizeFormat = (int bytes) {
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    };

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(Icons.cloud_download,
                  color: theme.colorScheme.primary, size: 28),
              const SizedBox(width: 12),
              const Expanded(child: Text('Restore Your Data?')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A previous backup was found from before this update. '
                'Your financial data appears to be empty. Would you like to '
                'restore from your most recent backup?',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              _DetailRow(
                label: 'Backup date',
                value: dateFormat.format(backup.createdAt.toLocal()),
              ),
              _DetailRow(
                label: 'Records',
                value: '${backup.recordCounts.values.fold(0, (a, b) => a + b)} '
                    'transactions',
              ),
              _DetailRow(
                label: 'Size',
                value: sizeFormat(backup.fileSize),
              ),
              _DetailRow(
                label: 'Type',
                value: backup.backupType.toUpperCase(),
              ),
              _DetailRow(
                label: 'Version',
                value: backup.appVersion,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.statusWarning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.statusWarning.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppColors.statusWarning, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Restoring will replace any data added since the update.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.statusWarning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Skip'),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.restore),
              label: const Text('Restore Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _performRestore(context, ref, backup);
    } else {
      ref.read(restorePromptProvider.notifier).dismiss();
    }
  }

  static Future<void> _performRestore(
    BuildContext context,
    WidgetRef ref,
    BackupManifest backup,
  ) async {
    // Show a loading indicator while restoring.
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text('Restoring...'),
          ],
        ),
      ),
    );

    try {
      final success = await BackupService.restoreFromBackup(backup);
      Navigator.pop(context); // dismiss loading dialog

      if (success) {
        // Refresh all app state so the restored data shows immediately.
        StateRefreshService().refreshAll(ref);
        ref.read(restorePromptProvider.notifier).resolved();

        await showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(Icons.check_circle,
                    color: AppColors.statusSuccess, size: 28),
                const SizedBox(width: 12),
                const Expanded(child: Text('Restore Successful')),
              ],
            ),
            content: Text(
              'Your financial data has been restored from the backup '
              'created on ${DateFormat('EEE, MMM d, y').format(backup.createdAt.toLocal())}.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Done'),
              ),
            ],
          ),
        );
      } else {
        ref.read(restorePromptProvider.notifier).dismiss();
        if (context.mounted) {
          await showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Restore Failed'),
              content: const Text(
                'Could not restore from this backup. The file may be '
                'corrupted or incompatible with this version.',
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      Navigator.pop(context); // dismiss loading dialog
      ref.read(restorePromptProvider.notifier).dismiss();
      if (context.mounted) {
        await showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Restore Error'),
            content: Text('An error occurred during restore: $e'),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
