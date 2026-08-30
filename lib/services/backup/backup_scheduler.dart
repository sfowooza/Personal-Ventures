import 'package:flutter/foundation.dart';

import '../security/secure_storage_service.dart';
import 'backup_service.dart';

/// Schedules periodic automatic backups.
///
/// Currently implements a weekly sqlite backup. The last scheduled backup
/// timestamp is persisted in [SecureStorageService]; on [initialize] we check
/// whether a week has elapsed and create a fresh backup if so.
class BackupScheduler {
  BackupScheduler._();

  /// One week in microseconds (DateTime arithmetic is in microseconds).
  static const Duration _weeklyInterval = Duration(days: 7);

  /// Check whether a weekly backup is due and create one if so.
  static Future<void> initialize() async {
    try {
      final last = await SecureStorageService().getScheduledBackupDate();
      final now = DateTime.now();

      if (last == null || now.difference(last) >= _weeklyInterval) {
        debugPrint('BackupScheduler: weekly backup due '
            '(last=${last?.toIso8601String() ?? "never"})');
        await createWeeklyBackup();
        await SecureStorageService().setScheduledBackupDate(now);
      } else {
        final next = last.add(_weeklyInterval);
        debugPrint('BackupScheduler: weekly backup not due '
            '(next due ${next.toIso8601String()})');
      }
    } catch (e) {
      debugPrint('BackupScheduler: initialize error: $e');
    }
  }

  /// Create a weekly automatic sqlite backup.
  static Future<void> createWeeklyBackup() async {
    try {
      await BackupService.createSqliteBackup(isAutoBackup: true);
      debugPrint('BackupScheduler: weekly backup created');
    } catch (e) {
      debugPrint('BackupScheduler: createWeeklyBackup error: $e');
    }
  }
}
