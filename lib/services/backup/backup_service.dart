import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../database/drift_service.dart';
import '../data/data_service.dart';
import '../security/secure_storage_service.dart';
import 'backup_registry.dart';
import 'models/backup_manifest.dart';

/// Orchestrates creating and restoring backups.
///
/// Two backup formats are supported:
/// - **sqlite** — a byte-for-byte copy of the live `inome.db` file. Fast and
///   lossless; the preferred format for automatic backups.
/// - **json** — a human-readable export produced by [DataService.backupData].
///   Useful for sharing / cross-platform restore.
class BackupService {
  BackupService._();

  /// Set to `true` by [autoBackupOnVersionChange] when a version change was
  /// detected on the most recent startup. The restore-prompt provider reads
  /// this to decide whether to offer the user a restore from backup.
  static bool versionChangedOnLastCheck = false;

  // ---------------------------------------------------------------------------
  // App version helper
  // ---------------------------------------------------------------------------

  static Future<String> _currentAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (e) {
      debugPrint('BackupService: package_info unavailable: $e');
      return 'unknown';
    }
  }

  // ---------------------------------------------------------------------------
  // Checksum helper
  // ---------------------------------------------------------------------------

  static Future<String> _sha256OfFile(File file) async {
    final bytes = await file.readAsBytes();
    return sha256.convert(bytes).toString();
  }

  // ---------------------------------------------------------------------------
  // Location resolution
  // ---------------------------------------------------------------------------

  /// Resolve the target directory for a backup.
  /// Returns `(directory, locationLabel)`.
  static Future<(Directory, String)> _resolveTarget({String? customPath}) async {
    if (customPath != null && customPath.isNotEmpty) {
      final dir = Directory(customPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return (dir, 'custom');
    }

    // Default: app private documents directory (always writable, no perms).
    final docs = await getApplicationDocumentsDirectory();
    return (docs, 'app_private');
  }

  static String _backupFileName(String backupType) {
    final ts = DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
    final ext = backupType == 'sqlite' ? 'db' : 'json';
    return 'ventures_backup_${backupType}_$ts.$ext';
  }

  // ---------------------------------------------------------------------------
  // Create backups
  // ---------------------------------------------------------------------------

  /// Create a SQLite backup by copying the live `inome.db` file.
  ///
  /// The database is closed for the duration of the copy to guarantee a
  /// consistent snapshot, then reopened.
  static Future<BackupManifest> createSqliteBackup({
    String? customPath,
    bool isAutoBackup = false,
  }) async {
    debugPrint('BackupService: creating sqlite backup '
        '(auto=$isAutoBackup, customPath=$customPath)');

    final (targetDir, location) = await _resolveTarget(customPath: customPath);
    final fileName = _backupFileName('sqlite');
    final backupFile = File(p.join(targetDir.path, fileName));

    // Record counts BEFORE closing the DB.
    final recordCounts = await DriftService.getStatistics();
    const schemaVersion = 4; // matches DriftService schemaVersion

    // Close → copy → reopen so we get a consistent on-disk snapshot.
    final dbFile = await DriftService.getDatabaseFile();
    await DriftService.close();
    try {
      await dbFile.copy(backupFile.path);
    } finally {
      // Always reopen, even if the copy failed.
      await DriftService.initialize();
    }

    final checksum = await _sha256OfFile(backupFile);
    final stat = await backupFile.stat();
    final appVersion = await _currentAppVersion();

    final manifest = BackupManifest(
      id: const Uuid().v4(),
      backupType: 'sqlite',
      filePath: backupFile.path,
      createdAt: DateTime.now(),
      appVersion: appVersion,
      schemaVersion: schemaVersion,
      fileSize: stat.size,
      checksum: checksum,
      recordCounts: recordCounts,
      location: location,
      customPath: customPath,
      isAutoBackup: isAutoBackup,
      notes: isAutoBackup ? 'Automatic backup' : null,
    );

    await BackupRegistry.registerBackup(manifest);
    await SecureStorageService().setLastBackup(DateTime.now());
    if (customPath != null) {
      await BackupRegistry.setLastBackupFolder(customPath);
    }

    debugPrint('BackupService: sqlite backup created → ${backupFile.path}');
    return manifest;
  }

  /// Create a JSON backup using [DataService.backupData] and register it.
  static Future<BackupManifest> createJsonBackup({
    String? customPath,
    bool isAutoBackup = false,
  }) async {
    debugPrint('BackupService: creating json backup '
        '(auto=$isAutoBackup, customPath=$customPath)');

    final (targetDir, location) = await _resolveTarget(customPath: customPath);
    final fileName = _backupFileName('json');
    final targetFile = File(p.join(targetDir.path, fileName));

    // DataService.backupData() writes to the app documents dir; we then move
    // the file to the requested location.
    final producedPath = await DataService.backupData();
    final produced = File(producedPath);
    if (await produced.exists()) {
      await produced.copy(targetFile.path);
      // Keep the original too (DataService's caller may expect it), but prefer
      // the target path in the manifest.
    }

    final recordCounts = await DriftService.getStatistics();
    final checksum = await _sha256OfFile(targetFile);
    final stat = await targetFile.stat();
    final appVersion = await _currentAppVersion();

    final manifest = BackupManifest(
      id: const Uuid().v4(),
      backupType: 'json',
      filePath: targetFile.path,
      createdAt: DateTime.now(),
      appVersion: appVersion,
      schemaVersion: 4,
      fileSize: stat.size,
      checksum: checksum,
      recordCounts: recordCounts,
      location: location,
      customPath: customPath,
      isAutoBackup: isAutoBackup,
      notes: isAutoBackup ? 'Automatic JSON backup' : null,
    );

    await BackupRegistry.registerBackup(manifest);
    await SecureStorageService().setLastBackup(DateTime.now());
    if (customPath != null) {
      await BackupRegistry.setLastBackupFolder(customPath);
    }

    debugPrint('BackupService: json backup created → ${targetFile.path}');
    return manifest;
  }

  // ---------------------------------------------------------------------------
  // Restore
  // ---------------------------------------------------------------------------

  /// Restore from a [manifest]. Verifies the checksum, then either copies the
  /// sqlite file back over the live DB or parses the JSON backup.
  ///
  /// Returns `true` on success. Throws on checksum mismatch or I/O failure.
  static Future<bool> restoreFromBackup(BackupManifest manifest) async {
    debugPrint('BackupService: restoring ${manifest.backupType} backup '
        'from ${manifest.filePath}');

    final backupFile = File(manifest.filePath);
    if (!await backupFile.exists()) {
      throw FileSystemException('Backup file not found', manifest.filePath);
    }

    // Verify checksum (skip if manifest has no checksum — e.g. detected file).
    if (manifest.checksum.isNotEmpty) {
      final actual = await _sha256OfFile(backupFile);
      if (actual != manifest.checksum) {
        throw StateError('Checksum mismatch: backup file may be corrupted. '
            'Expected ${manifest.checksum}, got $actual');
      }
      debugPrint('BackupService: checksum verified');
    }

    if (manifest.backupType == 'sqlite') {
      return _restoreSqlite(backupFile, manifest);
    } else {
      return _restoreJson(backupFile, manifest);
    }
  }

  static Future<bool> _restoreSqlite(
      File backupFile, BackupManifest manifest) async {
    final dbFile = await DriftService.getDatabaseFile();

    // Close, overwrite, reopen.
    await DriftService.close();
    try {
      // Backup the current DB aside in case restore fails.
      final tempBackup = File('${dbFile.path}.pre_restore');
      if (await dbFile.exists()) {
        await dbFile.copy(tempBackup.path);
      }
      try {
        await backupFile.copy(dbFile.path);
      } catch (e) {
        // Roll back.
        if (await tempBackup.exists()) {
          await tempBackup.copy(dbFile.path);
        }
        rethrow;
      } finally {
        // Clean up the pre-restore copy.
        final tempBackup = File('${dbFile.path}.pre_restore');
        if (await tempBackup.exists()) {
          await tempBackup.delete();
        }
      }
    } finally {
      await DriftService.initialize();
    }

    // Verify record counts if the manifest carries them.
    await _verifyRecordCounts(manifest);
    debugPrint('BackupService: sqlite restore complete');
    return true;
  }

  static Future<bool> _restoreJson(
      File backupFile, BackupManifest manifest) async {
    // Delegate to DataService.restoreData which clears all tables and
    // re-inserts rows from the JSON backup file.
    await DataService.restoreData(backupFile.path);

    await _verifyRecordCounts(manifest);
    debugPrint('BackupService: json restore complete');
    return true;
  }

  static Future<void> _verifyRecordCounts(BackupManifest manifest) async {
    if (manifest.recordCounts.isEmpty) {
      debugPrint('BackupService: no record counts in manifest, skipping verify');
      return;
    }
    final current = await DriftService.getStatistics();
    final mismatches = <String>[];
    for (final entry in manifest.recordCounts.entries) {
      final actual = current[entry.key] ?? 0;
      if (actual != entry.value) {
        mismatches.add('${entry.key}: expected ${entry.value}, got $actual');
      }
    }
    if (mismatches.isNotEmpty) {
      debugPrint('BackupService: record count mismatch after restore: '
          '${mismatches.join("; ")}');
      // Not fatal — log and continue. The data is still restored.
    } else {
      debugPrint('BackupService: record counts verified');
    }
  }

  // ---------------------------------------------------------------------------
  // Auto backup on version change
  // ---------------------------------------------------------------------------

  /// Compare the current app version with the last-recorded version in secure
  /// storage. If they differ (or no version is recorded yet), create an
  /// automatic sqlite backup and persist the new version.
  static Future<void> autoBackupOnVersionChange() async {
    try {
      final current = await _currentAppVersion();
      final stored = await SecureStorageService().getLastAppVersion();

      if (stored == current) {
        debugPrint('BackupService: app version unchanged ($current), '
            'no auto-backup needed');
        versionChangedOnLastCheck = false;
        return;
      }

      debugPrint('BackupService: app version changed '
          '($stored → $current), creating auto-backup');
      versionChangedOnLastCheck = true;
      await createSqliteBackup(isAutoBackup: true);
      await SecureStorageService().setLastAppVersion(current);
    } catch (e) {
      debugPrint('BackupService: autoBackupOnVersionChange error: $e');
      versionChangedOnLastCheck = false;
    }
  }
}
