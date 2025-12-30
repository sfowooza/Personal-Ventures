import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/security/secure_storage_service.dart';
import '../../../../services/security/biometric_service.dart';
import '../../../../services/security/encryption_service.dart';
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
      print('Error getting current user: $e');
      return null;
    }
  }

  // Setup PIN
  Future<bool> setupPin(String pin) async {
    try {
      final pinHash = EncryptionService.hashPIN(pin);
      await _storage.savePinHash(pinHash);
      await _storage.setPinSetupCompleted(true);
      return true;
    } catch (e) {
      print('Error setting up PIN: $e');
      return false;
    }
  }

  // Verify PIN
  Future<bool> verifyPin(String pin) async {
    try {
      return await _storage.verifyPin(pin);
    } catch (e) {
      print('Error verifying PIN: $e');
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
      print('Error changing PIN: $e');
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
      print('Error checking biometric availability: $e');
      return false;
    }
  }

  // Get available biometric types
  Future<List<String>> getAvailableBiometrics() async {
    try {
      final types = await _biometric.getAvailableBiometrics();
      return types.map((t) => t.name).toList();
    } catch (e) {
      print('Error getting available biometrics: $e');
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
        await _storage.setBiometricEnabled(true);
        return true;
      }
      return false;
    } catch (e) {
      print('Error enabling biometric: $e');
      return false;
    }
  }

  // Disable biometric
  Future<bool> disableBiometric() async {
    try {
      await _storage.setBiometricEnabled(false);
      return true;
    } catch (e) {
      print('Error disabling biometric: $e');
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
      print('Biometric authentication error: $e');
      return false;
    }
  }

  // Setup complete
  Future<void> markSetupComplete() async {
    try {
      await _storage.setOnboarded();
    } catch (e) {
      print('Error marking setup complete: $e');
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
      return true;
    } catch (e) {
      print('Error deleting account: $e');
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
      print('Error incrementing failed attempts: $e');
    }
  }

  // Reset failed attempt count
  Future<void> resetFailedAttempts() async {
    try {
      await _storage.delete('failed_attempts');
    } catch (e) {
      print('Error resetting failed attempts: $e');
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
      print('Error setting value: $e');
    }
  }

  Future<String?> get(String key) async {
    try {
      return await _storage.get(key);
    } catch (e) {
      print('Error getting value: $e');
      return null;
    }
  }
}
