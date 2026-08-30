import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/drift_service.dart';
import 'backup_registry.dart';
import 'backup_service.dart';
import 'models/backup_manifest.dart';

/// Holds the result of the restore-prompt check that runs after the backup
/// system finishes its startup init.
class RestorePromptState {
  const RestorePromptState({
    this.pending = false,
    this.mostRecentBackup,
    this.totalRecords = 0,
    this.backupRecordCount = 0,
  });

  /// `true` when the app should show the "restore from backup" dialog.
  final bool pending;

  /// The most recent backup manifest available for restore, or `null` when
  /// no backups exist or the prompt should not be shown.
  final BackupManifest? mostRecentBackup;

  /// Total records currently in the live database (sum of all tables).
  final int totalRecords;

  /// Total records in the most recent backup (sum of [BackupManifest.recordCounts]).
  final int backupRecordCount;

  RestorePromptState copyWith({
    bool? pending,
    BackupManifest? mostRecentBackup,
    int? totalRecords,
    int? backupRecordCount,
  }) {
    return RestorePromptState(
      pending: pending ?? this.pending,
      mostRecentBackup: mostRecentBackup ?? this.mostRecentBackup,
      totalRecords: totalRecords ?? this.totalRecords,
      backupRecordCount: backupRecordCount ?? this.backupRecordCount,
    );
  }

  static const RestorePromptState empty = RestorePromptState();
}

/// Notifier that checks whether a restore prompt should be shown.
///
/// The check runs once after the backup system has finished its startup
/// initialization. It shows the prompt only when ALL of the following are true:
///
///  1. [BackupService.versionChangedOnLastCheck] is `true` — the app version
///     changed since the last launch (i.e. an update was installed).
///  2. The live database is empty (all table counts sum to zero) — the update
///     wiped the user's data (common on Play Store updates that clear app
///     data, or a fresh install after an uninstall).
///  3. At least one backup exists in the registry.
///
/// Call [check] after [_initBackups] in `main.dart` has completed.
class RestorePromptNotifier extends StateNotifier<RestorePromptState> {
  RestorePromptNotifier() : super(RestorePromptState.empty);

  /// Run the restore-prompt check. Safe to call multiple times — it will only
  /// set `pending = true` once per version-change event.
  Future<void> check() async {
    try {
      // 1. Version must have changed on this launch.
      if (!BackupService.versionChangedOnLastCheck) {
        debugPrint('RestorePrompt: version unchanged, skipping');
        return;
      }

      // 2. Database must be empty.
      final stats = await DriftService.getStatistics();
      final totalRecords = stats.values.fold(0, (a, b) => a + b);
      if (totalRecords > 0) {
        debugPrint('RestorePrompt: database has $totalRecords records, '
            'no restore needed');
        return;
      }

      // 3. At least one backup must exist.
      final backups = await BackupRegistry.getAllBackups();
      if (backups.isEmpty) {
        debugPrint('RestorePrompt: no backups found, cannot offer restore');
        return;
      }

      final mostRecent = backups.first;
      final backupRecordCount =
          mostRecent.recordCounts.values.fold(0, (a, b) => a + b);

      debugPrint('RestorePrompt: version changed + empty DB + '
          '${backups.length} backup(s) available → showing prompt');
      state = RestorePromptState(
        pending: true,
        mostRecentBackup: mostRecent,
        totalRecords: totalRecords,
        backupRecordCount: backupRecordCount,
      );
    } catch (e) {
      debugPrint('RestorePrompt: check error: $e');
    }
  }

  /// Dismiss the prompt without restoring.
  void dismiss() {
    state = RestorePromptState.empty;
  }

  /// Mark the prompt as handled (after a successful restore or user skip).
  void resolved() {
    state = state.copyWith(pending: false);
  }
}

final restorePromptProvider =
    StateNotifierProvider<RestorePromptNotifier, RestorePromptState>(
  (ref) => RestorePromptNotifier(),
);
