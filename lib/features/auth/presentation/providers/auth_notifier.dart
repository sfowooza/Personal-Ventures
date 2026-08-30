import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/models/auth_user_model.dart';
import '../../../../services/security/secure_storage_service.dart';
import 'auth_state.dart';

part 'auth_notifier.g.dart';

@riverpod
class AuthNotifier extends _$AuthNotifier {
  late final AuthRepository _repository;

  // CRITICAL FIX: Guard against concurrent initialization
  bool _isInitializing = false;

  @override
  AuthState build() {
    _repository = ref.read(authRepositoryProvider);
    _initAuth();
    return const AuthState.initial();
  }

  Future<void> _initAuth() async {
    // CRITICAL FIX: Prevent concurrent initialization
    if (_isInitializing) return;
    _isInitializing = true;

    state = const AuthState.loading();
    try {
      // Before checking the user, attempt to restore the PIN from the
      // shared-storage backup. This is a no-op when no backup exists, but
      // when the app has been reinstalled (secure storage wiped) it
      // restores the previous PIN so the user isn't forced through setup
      // again.
      final hasPinInSecureStorage = await _repository.hasPin();
      if (!hasPinInSecureStorage) {
        final restored = await _repository.restorePinFromBackup();
        if (restored) {
          // Also restore onboarding flag so the user goes straight to the
          // PIN verify screen instead of the onboarding/setup flow.
          await _storage.setOnboarded();
        }
      }

      final user = await _repository.getCurrentUser();

      if (user == null) {
        state = const AuthState.needsSetup();
        return;
      }

      // Check if user needs onboarding (first time user)
      if (!user.isOnboarded) {
        state = const AuthState.needsOnboarding();
        return;
      }

      if (!user.isSetupComplete) {
        state = const AuthState.needsSetup();
        return;
      }

      // Check if locked out
      if (await _repository.isLockedOut()) {
        final remaining = await _repository.getLockoutTimeRemaining();
        if (remaining > Duration.zero) {
          state = AuthState.lockedOut(remaining);
          return;
        }
      }

      if (user.hasPin) {
        state = AuthState.unauthenticated();
      } else {
        state = const AuthState.needsSetup();
      }
    } catch (e) {
      state = AuthState.error('Failed to initialize authentication: $e');
    } finally {
      _isInitializing = false;
    }
  }

  // Setup PIN
  Future<bool> setupPin(String pin) async {
    state = const AuthState.loading();
    try {
      final success = await _repository.setupPin(pin);
      if (success) {
        final user = await _repository.getCurrentUser();
        if (user != null) {
          state = AuthState.authenticated(user);
        }
      }
      return success;
    } catch (e) {
      state = AuthState.error('Failed to setup PIN: $e');
      return false;
    }
  }

  // Verify PIN
  Future<bool> verifyPin(String pin) async {
    try {
      final isValid = await _repository.verifyPin(pin);

      if (isValid) {
        await _repository.resetFailedAttempts();
        final user = await _repository.getCurrentUser();
        if (user != null) {
          state = AuthState.authenticated(user);
        } else {
          // PIN is valid but getCurrentUser failed — still authenticate
          // with a minimal user so the user isn't stuck on the PIN screen
          state = AuthState.authenticated(
            AuthUserModel(
              id: 'local_user',
              hasPin: true,
              hasBiometric: false,
              isSetupComplete: true,
              isOnboarded: true,
            ),
          );
        }
        return true;
      } else {
        await _repository.incrementFailedAttempts();

        // Check if should lock out
        final attempts = await _repository.getFailedAttemptCount();
        if (attempts >= 3) {
          // Escalating lockout: 3 attempts = 30s, 6 = 2min, 9+ = 5min
          final lockoutSeconds = attempts >= 9 ? 300 : (attempts >= 6 ? 120 : 30);
          final lockoutUntil = DateTime.now().add(Duration(seconds: lockoutSeconds));
          await _repository.set('lockout_until', lockoutUntil.toIso8601String());
          state = AuthState.lockedOut(Duration(seconds: lockoutSeconds));
        }
        return false;
      }
    } catch (e) {
      state = AuthState.error('Failed to verify PIN: $e');
      return false;
    }
  }

  // Authenticate with biometric
  Future<bool> authenticateWithBiometric() async {
    try {
      final success = await _repository.authenticateWithBiometric();
      if (success) {
        await _repository.resetFailedAttempts();
        final user = await _repository.getCurrentUser();
        if (user != null) {
          state = AuthState.authenticated(user);
        } else {
          state = AuthState.authenticated(
            AuthUserModel(
              id: 'local_user',
              hasPin: true,
              hasBiometric: true,
              isSetupComplete: true,
              isOnboarded: true,
            ),
          );
        }
      }
      return success;
    } catch (e) {
      state = AuthState.error('Biometric authentication failed: $e');
      return false;
    }
  }

  // Enable biometric
  Future<bool> enableBiometric() async {
    try {
      final success = await _repository.enableBiometric();
      if (success) {
        final user = await _repository.getCurrentUser();
        if (user != null) {
          state = AuthState.authenticated(user);
        }
      }
      return success;
    } catch (e) {
      state = AuthState.error('Failed to enable biometric: $e');
      return false;
    }
  }

  // Disable biometric
  Future<bool> disableBiometric() async {
    try {
      final success = await _repository.disableBiometric();
      if (success) {
        final user = await _repository.getCurrentUser();
        if (user != null) {
          state = AuthState.authenticated(user);
        }
      }
      return success;
    } catch (e) {
      state = AuthState.error('Failed to disable biometric: $e');
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await _repository.logout();
      state = const AuthState.unauthenticated();
    } catch (e) {
      state = AuthState.error('Failed to logout: $e');
    }
  }

  // Check biometric availability
  Future<bool> isBiometricAvailable() async {
    return await _repository.isBiometricAvailable();
  }

  // Mark setup complete
  Future<void> completeSetup() async {
    try {
      await _repository.markSetupComplete();
      final user = await _repository.getCurrentUser();
      if (user != null) {
        state = AuthState.authenticated(user);
      }
    } catch (e) {
      state = AuthState.error('Failed to complete setup: $e');
    }
  }

  // Complete onboarding
  Future<void> completeOnboarding() async {
    try {
      final storage = _storage;
      await storage.setOnboarded();
      await _initAuth();
    } catch (e) {
      state = AuthState.error('Failed to complete onboarding: $e');
    }
  }

  // Get storage service (access via repository)
  SecureStorageService get _storage => SecureStorageService();

  // Reset error state
  void resetError() {
    state.maybeWhen(
      authenticated: (user) {
        state = AuthState.authenticated(user);
      },
      orElse: () {
        state = const AuthState.unauthenticated();
      },
    );
  }

  // Refresh user state
  Future<void> refresh() async {
    await _initAuth();
  }
}

// Convenience providers - these will be regenerated by build_runner
// For now, use authNotifierProvider directly and check state with .maybeWhen()

