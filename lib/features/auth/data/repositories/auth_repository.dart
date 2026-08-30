import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/security/secure_storage_service.dart';
import '../../../../services/security/biometric_service.dart';
import '../../../../services/security/encryption_service.dart';
import '../../../../services/security/pin_backup_service.dart';
import '../../../../utils/secure_logger.dart';
import '../../domain/entities/auth_user.dart';
import '../models/auth_user_model.dart';

// Provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

class AuthRepository {
  final SecureStorageService _storage = SecureStorageService();
  final BiometricService _biometric = BiometricService();

  // Get current auth state
  Future<AuthUser?> getCurrentUser() async {
    try {
      final isSetupComplete = await _storage.isPinSetupCompleted();
      final hasPin = await _storage.isPinSet();
      final biometricEnabled = await _storage.isBiometricEnabled();
      final isOnboarded = await _storage.isOnboarded();

      if (!isSetupComplete) {
        return AuthUserModel(
          id: 'local_user',
          hasPin: hasPin,
          hasBiometric: biometricEnabled,
          isSetupComplete: isSetupComplete,
          isOnboarded: isOnboarded,
        );
      }

      return AuthUserModel(
        id: 'local_user',
        hasPin: hasPin,
        hasBiometric: biometricEnabled,
        isSetupComplete: isSetupComplete,
        isOnboarded: isOnboarded,
      );
    } catch (e) {
      SecureLogger.error('Error getting current user', error: e);
      return null;
    }
  }

  // Setup PIN
  Future<bool> setupPin(String pin) async {
    try {
      final salt = EncryptionService.generatePinSalt();
      final pinHash = EncryptionService.hashPIN(pin, salt: salt);
      await _storage.savePinSalt(salt);
      await _storage.savePinHash(pinHash);
      await _storage.setPinSetupCompleted(true);
      // Persist a backup so the PIN survives app reinstall.
      await PinBackupService.savePinBackup(pinHash: pinHash, pinSalt: salt);
      return true;
    } catch (e) {
      SecureLogger.error('Error setting up PIN', error: e);
      return false;
    }
  }

  /// Restore the PIN from the backup file written to shared storage.
  /// Returns true if a backup was found and restored, false otherwise.
  Future<bool> restorePinFromBackup() async {
    try {
      final backup = await PinBackupService.loadPinBackup();
      if (backup == null) return false;
      await _storage.savePinHash(backup.pinHash);
      await _storage.savePinSalt(backup.pinSalt);
      await _storage.setPinSetupCompleted(true);
      SecureLogger.info('PIN restored from backup');
      return true;
    } catch (e) {
      SecureLogger.error('Error restoring PIN from backup', error: e);
      return false;
    }
  }

  /// Quick check whether a PIN hash exists in secure storage.
  Future<bool> hasPin() async {
    try {
      return await _storage.isPinSet();
    } catch (_) {
      return false;
    }
  }

  // Verify PIN
  Future<bool> verifyPin(String pin) async {
    try {
      return await _storage.verifyPin(pin);
    } catch (e) {
      SecureLogger.error('Error verifying PIN', error: e);
      return false;
    }
  }

  // Change PIN
  Future<bool> changePin(String oldPin, String newPin) async {
    try {
      final isValid = await verifyPin(oldPin);
      if (!isValid) {
        return false;
      }
      return await setupPin(newPin);
    } catch (e) {
      SecureLogger.error('Error changing PIN', error: e);
      return false;
    }
  }

  // Check if biometric is available
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _biometric.canCheckBiometrics();
      final isSupported = await _biometric.isDeviceSupported();
      return canCheck && isSupported;
    } catch (e) {
      SecureLogger.error('Error checking biometric availability', error: e);
      return false;
    }
  }

  // Get available biometric types
  Future<List<String>> getAvailableBiometrics() async {
    try {
      final types = await _biometric.getAvailableBiometrics();
      return types.map((t) => t.name).toList();
    } catch (e) {
      SecureLogger.error('Error getting available biometrics', error: e);
      return [];
    }
  }

  // Enable biometric
  Future<bool> enableBiometric() async {
    try {
      // First authenticate to verify
      final authenticated = await _biometric.authenticate(
        localizedReason: 'Authenticate to enable biometric login',
      );

      if (authenticated) {
        await SecureStorageService.setBiometricEnabled(true);
        return true;
      }
      return false;
    } catch (e) {
      SecureLogger.error('Error enabling biometric', error: e);
      return false;
    }
  }

  // Disable biometric
  Future<bool> disableBiometric() async {
    try {
      await SecureStorageService.setBiometricEnabled(false);
      return true;
    } catch (e) {
      SecureLogger.error('Error disabling biometric', error: e);
      return false;
    }
  }

  // Authenticate with biometric
  Future<bool> authenticateWithBiometric() async {
    try {
      return await _biometric.authenticate(
        localizedReason: 'Authenticate to access Inome',
      );
    } catch (e) {
      SecureLogger.error('Biometric authentication error', error: e);
      return false;
    }
  }

  // Setup complete
  Future<void> markSetupComplete() async {
    try {
      await _storage.setOnboarded();
    } catch (e) {
      SecureLogger.error('Error marking setup complete', error: e);
    }
  }

  // Logout
  Future<void> logout() async {
    // In a local-first app, logout just means clearing the auth state
    // We don't delete the data, just require re-authentication
  }

  // Delete all data (for account deletion)
  Future<bool> deleteAccount() async {
    try {
      await _storage.clearAll();
      await PinBackupService.clearPinBackup();
      return true;
    } catch (e) {
      SecureLogger.error('Error deleting account', error: e);
      return false;
    }
  }

  // Get failed attempt count (for temporary lockout)
  Future<int> getFailedAttemptCount() async {
    try {
      final value = await _storage.get('failed_attempts');
      return int.tryParse(value ?? '0') ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // Increment failed attempt count
  Future<void> incrementFailedAttempts() async {
    try {
      final current = await getFailedAttemptCount();
      await _storage.set('failed_attempts', (current + 1).toString());
    } catch (e) {
      SecureLogger.error('Error incrementing failed attempts', error: e);
    }
  }

  // Reset failed attempt count
  Future<void> resetFailedAttempts() async {
    try {
      await _storage.delete('failed_attempts');
    } catch (e) {
      SecureLogger.error('Error resetting failed attempts', error: e);
    }
  }

  // Check if temporarily locked out
  Future<bool> isLockedOut() async {
    final attempts = await getFailedAttemptCount();
    return attempts >= 3; // Lock out after 3 failed attempts
  }

  // Get lockout time remaining
  Future<Duration> getLockoutTimeRemaining() async {
    final lockoutTimeStr = await _storage.get('lockout_until');
    if (lockoutTimeStr == null) return Duration.zero;

    try {
      final lockoutTime = DateTime.parse(lockoutTimeStr);
      final remaining = lockoutTime.difference(DateTime.now());
      return remaining.isNegative ? Duration.zero : remaining;
    } catch (e) {
      return Duration.zero;
    }
  }

  // Generic storage methods
  Future<void> set(String key, String value) async {
    try {
      await _storage.set(key, value);
    } catch (e) {
      SecureLogger.error('Error setting value', error: e);
    }
  }

  Future<String?> get(String key) async {
    try {
      return await _storage.get(key);
    } catch (e) {
      SecureLogger.error('Error getting value', error: e);
      return null;
    }
  }
}
