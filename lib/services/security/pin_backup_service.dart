import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Deprecated compatibility shim — PIN backups are disabled.
///
/// The previous implementation wrote `pin_hash` + `pin_salt` as plaintext JSON
/// to `/storage/emulated/0/Documents/Ventures/.pin_backup.json`. That allowed
/// an attacker with filesystem access to brute-force a 4-digit PIN offline,
/// and the auth notifier auto-restored it after reinstall. Both behaviours
/// have been removed: PIN material now lives only in [SecureStorageService]
/// (Android Keystore-backed `encryptedSharedPreferences`).
///
/// Reinstalling the app now requires the user to re-enroll their PIN — this
/// is intentional. The class and its public signatures are retained purely
/// so any stale call sites still compile; every method is a no-op.
@Deprecated(
    'PIN backups are disabled; PIN material lives only in secure storage.')
class PinBackupService {
  /// No-op. Kept for source compatibility; never writes PIN material to disk.
  @Deprecated('Do not persist PIN material outside secure storage.')
  static Future<void> savePinBackup({
    required String pinHash,
    required String pinSalt,
  }) async {
    // Intentionally empty. The plaintext external-storage write was removed.
  }

  /// Always returns `null`. Kept for source compatibility; there is no backup
  /// to restore and reinstalls require PIN re-enrolment.
  @Deprecated('PIN restoration from external storage is disabled.')
  static Future<({String pinHash, String pinSalt})?> loadPinBackup() async {
    return null;
  }

  /// No-op. Kept for source compatibility; no backup file is ever created.
  @Deprecated('No PIN backup file is created any more.')
  static Future<void> clearPinBackup() async {
    // Intentionally empty.
  }

  /// One-time migration: deletes a plaintext PIN backup left by older builds.
  ///
  /// New builds never write this file, but devices upgrading from an older
  /// version may still have it on shared external storage. Safe to call on
  /// every startup — it is a cheap existence check and a single delete.
  static Future<void> deleteLegacyPinBackup() async {
    const fileName = '.pin_backup.json';
    final candidates = <String>[
      '/storage/emulated/0/Documents/Ventures/$fileName',
    ];
    try {
      final external = await getExternalStorageDirectory();
      if (external != null) candidates.add('${external.path}/$fileName');
    } catch (e) {
      debugPrint('PinBackup: could not resolve app external dir: $e');
    }

    for (final path in candidates) {
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
          debugPrint('PinBackup: removed legacy plaintext PIN backup');
        }
      } catch (e) {
        debugPrint('PinBackup: could not remove legacy file: $e');
      }
    }
  }
}
