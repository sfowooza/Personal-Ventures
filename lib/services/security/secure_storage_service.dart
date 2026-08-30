import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'encryption_service.dart';

class SecureStorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  // Storage Keys
  static const String _masterKeyKey = 'master_key';
  static const String _saltKey = 'salt';
  static const String _pinHashKey = 'pin_hash';
  static const String _pinSaltKey = 'pin_salt';
  static const String _biometricEnabledKey = 'biometric_enabled';
  static const String _isFirstLaunchKey = 'is_first_launch';
  static const String _isOnboardedKey = 'is_onboarded';
  static const String _selectedCurrencyKey = 'selected_currency';
  static const String _selectedThemeKey = 'selected_theme';
  static const String _lastBackupKey = 'last_backup';
  static const String _pinSetupCompletedKey = 'pin_setup_completed';
  static const String _appLockRequiredKey = 'app_lock_required';
  static const String _lastAuthTimeKey = 'last_auth_time';
  static const String _lastExportDateKey = 'last_export_date';
  static const String _lastExportPathKey = 'last_export_path';
  static const String _lastAppVersionKey = 'last_app_version';
  static const String _scheduledBackupDateKey = 'scheduled_backup_date';

  // ==================== Master Key ====================
  Future<void> saveMasterKey(String key) async {
    await _storage.write(key: _masterKeyKey, value: key);
  }

  Future<String?> getMasterKey() async {
    return await _storage.read(key: _masterKeyKey);
  }

  Future<void> deleteMasterKey() async {
    await _storage.delete(key: _masterKeyKey);
  }

  // ==================== Salt ====================
  Future<void> saveSalt(String salt) async {
    await _storage.write(key: _saltKey, value: salt);
  }

  Future<String?> getSalt() async {
    return await _storage.read(key: _saltKey);
  }

  Future<String> generateAndSaveSalt() async {
    final salt = EncryptionService.generateSalt();
    await saveSalt(salt);
    return salt;
  }

  // ==================== PIN ====================
  Future<void> savePinHash(String hash) async {
    await _storage.write(key: _pinHashKey, value: hash);
  }

  Future<String?> getPinHash() async {
    return await _storage.read(key: _pinHashKey);
  }

  Future<void> savePinSalt(String salt) async {
    await _storage.write(key: _pinSaltKey, value: salt);
  }

  Future<String?> getPinSalt() async {
    return await _storage.read(key: _pinSaltKey);
  }

  Future<bool> verifyPin(String pin) async {
    final storedHash = await getPinHash();
    if (storedHash == null) return false;

    final storedSalt = await getPinSalt();
    final currentHash = EncryptionService.hashPIN(pin, salt: storedSalt);
    if (storedHash == currentHash) return true;

    // Backward-compatible fallback: accept PINs hashed with the legacy
    // scheme (SHA-256 of 'inome_pin_<pin>', hex) stored by older builds.
    final legacyHash = EncryptionService.hashString('inome_pin_$pin');
    if (storedHash == legacyHash) {
      // Migrate to the current salted scheme so future logins verify fast.
      final salt = EncryptionService.generatePinSalt();
      await savePinSalt(salt);
      await savePinHash(EncryptionService.hashPIN(pin, salt: salt));
      return true;
    }

    return false;
  }

  Future<bool> isPinSet() async {
    final hash = await getPinHash();
    return hash != null && hash.isNotEmpty;
  }

  Future<void> setPinSetupCompleted(bool completed) async {
    await _storage.write(
        key: _pinSetupCompletedKey, value: completed.toString());
  }

  Future<bool> isPinSetupCompleted() async {
    final value = await _storage.read(key: _pinSetupCompletedKey);
    return value == 'true';
  }

  Future<void> clearPin() async {
    await _storage.delete(key: _pinHashKey);
    await setPinSetupCompleted(false);
  }

  // ==================== Biometric Settings ====================
  Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _biometricEnabledKey);
    return value == 'true';
  }

  // ==================== Onboarding ====================
  Future<bool> isFirstLaunch() async {
    final value = await _storage.read(key: _isFirstLaunchKey);
    return value == null || value != 'false';
  }

  Future<void> setFirstLaunchComplete() async {
    await _storage.write(key: _isFirstLaunchKey, value: 'false');
  }

  Future<bool> isOnboarded() async {
    final value = await _storage.read(key: _isOnboardedKey);
    return value == 'true';
  }

  Future<void> setOnboarded() async {
    await _storage.write(key: _isOnboardedKey, value: 'true');
  }

  // ==================== App Settings ====================
  // Static currency helpers
  static Future<void> setSelectedCurrency(String currency) async {
    await _storage.write(key: _selectedCurrencyKey, value: currency);
  }

  static Future<String> getSelectedCurrency() async {
    final value = await _storage.read(key: _selectedCurrencyKey);
    return value ?? 'UGX';
  }

  static Future<void> setSelectedTheme(String theme) async {
    await _storage.write(key: _selectedThemeKey, value: theme);
  }

  static Future<String> getSelectedTheme() async {
    final value = await _storage.read(key: _selectedThemeKey);
    return value ?? 'system';
  }

  // ==================== Backup ====================
  Future<void> setLastBackup(DateTime timestamp) async {
    await _storage.write(
        key: _lastBackupKey, value: timestamp.toIso8601String());
  }

  Future<DateTime?> getLastBackup() async {
    final value = await _storage.read(key: _lastBackupKey);
    if (value == null) return null;
    try {
      return DateTime.parse(value);
    } catch (e) {
      return null;
    }
  }

  // ==================== Generic Storage ====================
  Future<void> set(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  Future<String?> get(String key) async {
    return await _storage.read(key: key);
  }

  Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }

  Future<bool> containsKey(String key) async {
    final value = await _storage.read(key: key);
    return value != null;
  }

  Future<Map<String, String>> getAll() async {
    return await _storage.readAll();
  }

  // ==================== Data Management ====================
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  Future<void> clearAppDataOnly() async {
    final authKeys = {
      _masterKeyKey,
      _saltKey,
      _pinHashKey,
      _biometricEnabledKey,
      _pinSetupCompletedKey,
    };

    final allData = await _storage.readAll();
    for (final key in allData.keys) {
      if (!authKeys.contains(key)) {
        await _storage.delete(key: key);
      }
    }
  }

  Future<Map<String, String>> exportData() async {
    return await _storage.readAll();
  }

  Future<void> importData(Map<String, String> data) async {
    for (final entry in data.entries) {
      await _storage.write(key: entry.key, value: entry.value);
    }
  }

  Future<int> getStorageSize() async {
    final allData = await _storage.readAll();
    int totalSize = 0;
    for (final entry in allData.entries) {
      totalSize += entry.key.length + entry.value.length;
    }
    return totalSize;
  }

  // ==================== App Lock State ====================
  Future<void> setAppLockRequired(bool required) async {
    await _storage.write(key: _appLockRequiredKey, value: required.toString());
  }

  Future<bool> isAppLockRequired() async {
    final value = await _storage.read(key: _appLockRequiredKey);
    return value == 'true';
  }

  Future<void> setLastAuthTime(DateTime time) async {
    await _storage.write(key: _lastAuthTimeKey, value: time.toIso8601String());
  }

  Future<DateTime?> getLastAuthTime() async {
    final value = await _storage.read(key: _lastAuthTimeKey);
    if (value == null) return null;
    try {
      return DateTime.parse(value);
    } catch (e) {
      return null;
    }
  }

  Future<bool> shouldLockOnStartup() async {
    // Check if PIN is set
    if (!await isPinSet()) return false;

    // Check if app lock is required (was backgrounded or manually locked)
    final lockRequired = await isAppLockRequired();
    if (lockRequired) return true;

    // Also lock if it's been more than 5 minutes since last auth
    final lastAuth = await getLastAuthTime();
    if (lastAuth != null) {
      final elapsed = DateTime.now().difference(lastAuth);
      if (elapsed.inMinutes >= 5) return true;
    }

    return false;
  }

  Future<void> clearAppLockRequired() async {
    await _storage.delete(key: _appLockRequiredKey);
  }

  // ==================== Export History ====================
  static Future<void> setLastExportDate(String date) async {
    await _storage.write(key: _lastExportDateKey, value: date);
  }

  static Future<String?> getLastExportDate() async {
    return await _storage.read(key: _lastExportDateKey);
  }

  static Future<void> setLastExportPath(String path) async {
    await _storage.write(key: _lastExportPathKey, value: path);
  }

  static Future<String?> getLastExportPath() async {
    return await _storage.read(key: _lastExportPathKey);
  }

  static Future<void> clearExportHistory() async {
    await _storage.delete(key: _lastExportDateKey);
    await _storage.delete(key: _lastExportPathKey);
  }

  // ==================== App Version (for auto-backup) ====================
  Future<String?> getLastAppVersion() async {
    return await _storage.read(key: _lastAppVersionKey);
  }

  Future<void> setLastAppVersion(String version) async {
    await _storage.write(key: _lastAppVersionKey, value: version);
  }

  // ==================== Scheduled Backup ====================
  Future<DateTime?> getScheduledBackupDate() async {
    final value = await _storage.read(key: _scheduledBackupDateKey);
    if (value == null) return null;
    try {
      return DateTime.parse(value);
    } catch (e) {
      return null;
    }
  }

  Future<void> setScheduledBackupDate(DateTime date) async {
    await _storage.write(
        key: _scheduledBackupDateKey, value: date.toIso8601String());
  }

  // ==================== Static Biometric Methods ====================
  static Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricEnabledKey, value: enabled.toString());
  }

  static Future<bool> getBiometricEnabled() async {
    final value = await _storage.read(key: _biometricEnabledKey);
    return value == 'true';
  }
}
