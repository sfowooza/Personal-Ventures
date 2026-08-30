import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'models/backup_manifest.dart';

/// Manages the on-disk backup registry (`backup_registry.json`) and detects
/// orphaned backup files in the standard locations.
///
/// The registry is a JSON file stored in the app documents directory. It keeps
/// a list of [BackupManifest] entries so the UI can show backup history and
/// the restore flow can verify checksums / record counts without re-reading
/// every file.
class BackupRegistry {
  BackupRegistry._();

  static const String _registryFileName = 'backup_registry.json';
  static const String _lastBackupFolderKey = 'last_backup_folder';

  // ---------------------------------------------------------------------------
  // Registry file helpers
  // ---------------------------------------------------------------------------

  static Future<File> _registryFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _registryFileName));
  }

  static Future<List<BackupManifest>> _readRegistry() async {
    try {
      final file = await _registryFile();
      if (!await file.exists()) return [];
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(BackupManifest.fromJson)
          .toList();
    } catch (e) {
      debugPrint('BackupRegistry: failed to read registry: $e');
      return [];
    }
  }

  static Future<void> _writeRegistry(List<BackupManifest> entries) async {
    try {
      final file = await _registryFile();
      final encoded = jsonEncode(entries.map((m) => m.toJson()).toList());
      await file.writeAsString(encoded);
    } catch (e) {
      debugPrint('BackupRegistry: failed to write registry: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Add a new [manifest] to the registry. If an entry with the same file path
  /// already exists it is replaced.
  static Future<void> registerBackup(BackupManifest manifest) async {
    final entries = await _readRegistry();
    entries.removeWhere((m) => m.filePath == manifest.filePath);
    entries.add(manifest);
    await _writeRegistry(entries);
    debugPrint('BackupRegistry: registered backup ${manifest.id} '
        '(${manifest.backupType}) at ${manifest.filePath}');
  }

  /// Return all registered backups sorted by [createdAt] descending.
  static Future<List<BackupManifest>> getAllBackups() async {
    final entries = await _readRegistry();
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  /// Scan the standard backup locations for `.db` and `.json` backup files and
  /// merge any newly discovered files into the registry.
  ///
  /// Scanned locations:
  /// - App private documents directory
  /// - `<Documents>/Ventures/`
  /// - `<Downloads>/VenturesBackups/`
  ///
  /// Returns the merged list (also persisted to the registry file).
  static Future<List<BackupManifest>> detectBackups() async {
    final registered = await _readRegistry();
    final byPath = <String, BackupManifest>{
      for (final m in registered) m.filePath: m,
    };

    final dirs = <Directory>[];

    // App private dir
    try {
      dirs.add(await getApplicationDocumentsDirectory());
    } catch (e) {
      debugPrint('BackupRegistry: app docs dir unavailable: $e');
    }
    // Public Documents/Ventures
    try {
      final docs = await getExternalStorageDirectory();
      if (docs != null) {
        dirs.add(Directory(p.join(docs.path, 'Ventures')));
        dirs.add(Directory(p.join(docs.path, 'Documents', 'Ventures')));
      }
    } catch (e) {
      debugPrint('BackupRegistry: external storage dir unavailable: $e');
    }
    // Downloads/VenturesBackups (best-effort)
    try {
      final downloads = await getDownloadsDirectory();
      if (downloads != null) {
        dirs.add(Directory(p.join(downloads.path, 'VenturesBackups')));
      }
    } catch (e) {
      debugPrint('BackupRegistry: downloads dir unavailable: $e');
    }

    const uuid = Uuid();

    for (final dir in dirs) {
      if (!await dir.exists()) continue;
      try {
        final entities = dir.listSync(followLinks: false);
        for (final entity in entities) {
          if (entity is! File) continue;
          final ext = p.extension(entity.path).toLowerCase();
          if (ext != '.db' && ext != '.json') continue;

          final path = entity.path;
          if (byPath.containsKey(path)) continue;

          // Build a minimal manifest for the orphaned file. Real checksum /
          // record counts are filled in lazily by the restore flow if needed.
          final stat = await entity.stat();
          final backupType = ext == '.db' ? 'sqlite' : 'json';
          final location = _classifyLocation(dir, path);

          byPath[path] = BackupManifest(
            id: uuid.v4(),
            backupType: backupType,
            filePath: path,
            createdAt: stat.modified,
            appVersion: 'unknown',
            schemaVersion: 0,
            fileSize: stat.size,
            checksum: '',
            recordCounts: const {},
            location: location,
            isAutoBackup: false,
            notes: 'Detected on disk',
          );
        }
      } catch (e) {
        debugPrint('BackupRegistry: scan error in ${dir.path}: $e');
      }
    }

    final merged = byPath.values.toList();
    merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _writeRegistry(merged);
    debugPrint('BackupRegistry: detected ${merged.length} backup(s) '
        '(${registered.length} previously registered, '
        '${merged.length - registered.length} new)');
    return merged;
  }

  static String _classifyLocation(Directory dir, String filePath) {
    final lower = dir.path.toLowerCase();
    if (lower.contains('downloads')) return 'downloads';
    if (lower.contains('documents') || lower.contains('ventures')) {
      return 'documents';
    }
    // Fallback: app private
    return 'app_private';
  }

  // ---------------------------------------------------------------------------
  // Last-used folder persistence (stored alongside the registry file)
  // ---------------------------------------------------------------------------

  static Future<File> _prefsFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'backup_prefs.json'));
  }

  /// Return the last folder the user picked for a backup, or `null`.
  static Future<String?> getLastBackupFolder() async {
    try {
      final file = await _prefsFile();
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded[_lastBackupFolderKey] as String?;
    } catch (e) {
      debugPrint('BackupRegistry: getLastBackupFolder error: $e');
      return null;
    }
  }

  /// Persist [folder] as the last-used backup folder.
  static Future<void> setLastBackupFolder(String folder) async {
    try {
      final file = await _prefsFile();
      Map<String, dynamic> prefs = {};
      if (await file.exists()) {
        final raw = await file.readAsString();
        if (raw.trim().isNotEmpty) {
          final decoded = jsonDecode(raw);
          if (decoded is Map) prefs = Map<String, dynamic>.from(decoded);
        }
      }
      prefs[_lastBackupFolderKey] = folder;
      await file.writeAsString(jsonEncode(prefs));
    } catch (e) {
      debugPrint('BackupRegistry: setLastBackupFolder error: $e');
    }
  }

  /// Remove a manifest entry from the registry (does NOT delete the file).
  static Future<void> removeBackup(String id) async {
    final entries = await _readRegistry();
    entries.removeWhere((m) => m.id == id);
    await _writeRegistry(entries);
  }
}
