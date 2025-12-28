import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../security/encryption_service.dart';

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
  static const String _biometricEnabledKey = 'biometric_enabled';
  static const String _isFirstLaunchKey = 'is_first_launch';
  static const String _isOnboardedKey = 'is_onboarded';
  static const String _selectedCurrencyKey = 'selected_currency';
  static const String _selectedThemeKey = 'selected_theme';
  static const String _lastBackupKey = 'last_backup';
  static const String _pinSetupCompletedKey = 'pin_setup_completed';

  // ==================== Master Key ====================

  /// Save master encryption key
  Future<void> saveMasterKey(String key) async {
    await _storage.write(key: _masterKeyKey, value: key);
  }

  /// Get master encryption key
  Future<String?> getMasterKey() async {
    return await _storage.read(key: _masterKeyKey);
  }

  /// Delete master key (for data reset)
  Future<void> deleteMasterKey() async {
    await _storage.delete(key: _masterKeyKey);
  }

  // ==================== Salt ====================

  /// Save salt for password derivation
  Future<void> saveSalt(String salt) async {
    await _storage.write(key: _saltKey, value: salt);
  }

  /// Get salt
  Future<String?> getSalt() async {
    return await _storage.read(key: _saltKey);
  }

  /// Generate and save new salt
  Future<String> generateAndSaveSalt() async {
    final salt = EncryptionService.generateSalt();
    await saveSalt(salt);
    return salt;
  }

  // ==================== PIN ====================

  /// Save PIN hash
  Future<void> savePinHash(String hash) async {
    await _storage.write(key: _pinHashKey, value: hash);
  }

  /// Get PIN hash
  Future<String?> getPinHash() async {
    return await _storage.read(key: _pinHashKey);
  }

  /// Verify PIN
  Future<bool> verifyPin(String pin) async {
    final storedHash = await getPinHash();
    if (storedHash == null) return false;
    final inputHash = EncryptionService.hashPIN(pin);
    return storedHash == inputHash;
  }

  /// Check if PIN is set
  Future<bool> isPinSet() async {
    final hash = await getPinHash();
    return hash != null && hash.isNotEmpty;
  }

  /// Mark PIN setup as completed
  Future<void> setPinSetupCompleted(bool completed) async {
    await _storage.write(key: _pinSetupCompletedKey, value: completed.toString());
  }

  /// Check if PIN setup is completed
  Future<bool> isPinSetupCompleted() async {
    final value = await _storage.read(key: _pinSetupCompletedKey);
    return value == 'true';
  }

  /// Clear PIN
  Future<void> clearPin() async {
    await _storage.delete(key: _pinHashKey);
    await setPinSetupCompleted(false);
  }

  // ==================== Biometric Settings ====================

  /// Enable biometric authentication
  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricEnabledKey, value: enabled.toString());
  }

  /// Check if biometric is enabled
  Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _biometricEnabledKey);
    return value == 'true';
  }

  // ==================== Onboarding ====================

  /// Check if first launch
  Future<bool> isFirstLaunch() async {
    final value = await _storage.read(key: _isFirstLaunchKey);
    return value == null || value != 'false';
  }

  /// Mark first launch complete
  Future<void> setFirstLaunchComplete() async {
    await _storage.write(key: _isFirstLaunchKey, value: 'false');
  }

  /// Check if onboarding is completed
  Future<bool> isOnboarded() async {
    final value = await _storage.read(key: _isOnboardedKey);
    return value == 'true';
  }

  /// Mark onboarding as completed
  Future<void> setOnboarded() async {
    await _storage.write(key: _isOnboardedKey, value: 'true');
  }

  // ==================== App Settings ====================

  /// Save selected currency
  Future<void> setSelectedCurrency(String currency) async {
    await _storage.write(key: _selectedCurrencyKey, value: currency);
  }

  /// Get selected currency
  Future<String> getSelectedCurrency() async {
    final value = await _storage.read(key: _selectedCurrencyKey);
    return value ?? 'UGX';
  }

  /// Save selected theme
  Future<void> setSelectedTheme(String theme) async {
    await _storage.write(key: _selectedThemeKey, value: theme);
  }

  /// Get selected theme
  Future<String> getSelectedTheme() async {
    final value = await _storage.read(key: _selectedThemeKey);
    return value ?? 'system';
  }

  // ==================== Backup ====================

  /// Save last backup timestamp
  Future<void> setLastBackup(DateTime timestamp) async {
    await _storage.write(key: _lastBackupKey, value: timestamp.toIso8601String());
  }

  /// Get last backup timestamp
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

  /// Save any key-value pair
  Future<void> set(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  /// Get value by key
  Future<String?> get(String key) async {
    return await _storage.read(key: key);
  }

  /// Delete value by key
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }

  /// Check if key exists
  Future<bool> containsKey(String key) async {
    final value = await _storage.read(key: key);
    return value != null;
  }

  /// Get all keys
  Future<Map<String, String>> getAll() async {
    return await _storage.readAll();
  }

  // ==================== Data Management ====================

  /// Clear all data (for logout/reset)
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  /// Clear all except authentication data
  Future<void> clearAppDataOnly() async {
    // Keep auth-related keys, clear others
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

  /// Export data (for backup)
  Future<Map<String, String>> exportData() async {
    return await _storage.readAll();
  }

  /// Import data (for restore)
  Future<void> importData(Map<String, String> data) async {
    for (final entry in data.entries) {
      await _storage.write(key: entry.key, value: entry.value);
    }
  }

  /// Get storage size estimate
  Future<int> getStorageSize() async {
    final allData = await _storage.readAll();
    int totalSize = 0;
    for (final entry in allData.entries) {
      totalSize += entry.key.length + entry.value.length;
    }
    return totalSize;
  }
}
