import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Saves and restores the PIN hash to a location that survives app uninstall.
///
/// On Android, [FlutterSecureStorage] (encryptedSharedPreferences) lives in the
/// app's private data directory and is wiped on uninstall. This service writes
/// a backup of the PIN hash + salt to shared external storage so that a freshly
/// installed app can restore the PIN and skip the setup flow.
class PinBackupService {
  static const String _backupDirName = 'Ventures';
  static const String _backupFileName = '.pin_backup.json';

  /// Resolve the backup directory on shared external storage.
  ///
  /// Tries the public Documents directory first (survives uninstall on all
  /// Android versions when MANAGE_EXTERNAL_STORAGE is granted), then falls
  /// back to the app-specific external files directory (may be wiped on
  /// uninstall on Android 11+ but still better than nothing).
  static Future<Directory> _getBackupDir() async {
    // Primary: /storage/emulated/0/Documents/Ventures
    try {
      final docsRoot = Directory('/storage/emulated/0/Documents');
      if (await docsRoot.exists()) {
        final dir = Directory('${docsRoot.path}/$_backupDirName');
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        return dir;
      }
    } catch (e) {
      debugPrint('PinBackup: Documents dir not accessible: $e');
    }

    // Fallback: app-specific external files dir
    try {
      final external = await getExternalStorageDirectory();
      if (external != null) {
        final dir = Directory('${external.path}/$_backupDirName');
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        return dir;
      }
    } catch (e) {
      debugPrint('PinBackup: External storage dir not accessible: $e');
    }

    // Last resort: application documents (also wiped on uninstall, but
    // better than crashing).
    final appDocs = await getApplicationDocumentsDirectory();
    return appDocs;
  }

  static Future<File> _getBackupFile() async {
    final dir = await _getBackupDir();
    return File('${dir.path}/$_backupFileName');
  }

  /// Persist the PIN hash + salt so it can be restored after reinstall.
  static Future<void> savePinBackup({
    required String pinHash,
    required String pinSalt,
  }) async {
    try {
      final file = await _getBackupFile();
      final payload = jsonEncode({
        'pin_hash': pinHash,
        'pin_salt': pinSalt,
        'saved_at': DateTime.now().toIso8601String(),
      });
      await file.writeAsString(payload);
      debugPrint('PinBackup: saved to ${file.path}');
    } catch (e) {
      debugPrint('PinBackup: failed to save: $e');
    }
  }

  /// Load the backed-up PIN hash + salt, or null if no backup exists.
  static Future<({String pinHash, String pinSalt})?> loadPinBackup() async {
    try {
      final file = await _getBackupFile();
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final pinHash = json['pin_hash'] as String?;
      final pinSalt = json['pin_salt'] as String?;
      if (pinHash == null || pinSalt == null) return null;
      return (pinHash: pinHash, pinSalt: pinSalt);
    } catch (e) {
      debugPrint('PinBackup: failed to load: $e');
      return null;
    }
  }

  /// Remove the backup file. Called when the user explicitly clears their PIN
  /// or deletes their account.
  static Future<void> clearPinBackup() async {
    try {
      final file = await _getBackupFile();
      if (await file.exists()) {
        await file.delete();
        debugPrint('PinBackup: cleared');
      }
    } catch (e) {
      debugPrint('PinBackup: failed to clear: $e');
    }
  }
}
