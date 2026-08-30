import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  /// Check if biometric authentication is available
  Future<bool> canCheckBiometrics() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      return canCheck;
    } on PlatformException catch (e) {
      debugPrint('Error checking biometrics: $e');
      return false;
    }
  }

  /// Check if device supports biometric authentication
  Future<bool> isDeviceSupported() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      return isSupported;
    } on PlatformException catch (e) {
      debugPrint('Error checking device support: $e');
      return false;
    }
  }

  /// Get available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      debugPrint('Error getting available biometrics: $e');
      return <BiometricType>[];
    }
  }

  /// Authenticate user with biometrics
  Future<bool> authenticate({
    String localizedReason = 'Authenticate to access your financial data',
    bool useErrorDialogs = true,
    bool stickyAuth = true,
    bool biometricOnly = false,
  }) async {
    try {
      final isAuthenticated = await _auth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          stickyAuth: stickyAuth,
          useErrorDialogs: useErrorDialogs,
          biometricOnly: biometricOnly,
        ),
        authMessages: [
          AndroidAuthMessages(
            signInTitle: 'Biometric Authentication',
            biometricHint: 'Touch sensor',
            biometricNotRecognized: 'Biometric not recognized, try again',
            biometricSuccess: 'Biometric recognized',
            biometricRequiredTitle: 'Biometric Required',
            cancelButton: 'Cancel',
            deviceCredentialsSetupDescription: 'Setup device credentials',
            goToSettingsButton: 'Go to settings',
            goToSettingsDescription: 'Biometric is not configured',
          ),
          IOSAuthMessages(
            cancelButton: 'Cancel',
            goToSettingsButton: 'Go to settings',
            goToSettingsDescription: 'Biometric is not configured',
            lockOut: 'Too many attempts. Try again later.',
            localizedFallbackTitle: 'Use Passcode',
          ),
        ],
      );
      return isAuthenticated;
    } on PlatformException catch (e) {
      debugPrint('Authentication error: $e');
      return false;
    }
  }

  /// Stop authentication
  Future<void> stopAuthentication() async {
    try {
      await _auth.stopAuthentication();
    } on PlatformException catch (e) {
      debugPrint('Error stopping authentication: $e');
    }
  }

  /// Check if biometric is enrolled
  Future<bool> isBiometricEnrolled() async {
    try {
      final availableBiometrics = await _auth.getAvailableBiometrics();
      return availableBiometrics.isNotEmpty;
    } on PlatformException catch (e) {
      debugPrint('Error checking biometric enrollment: $e');
      return false;
    }
  }

  /// Get the name of the available biometric type
  Future<String> getBiometricTypeName() async {
    final availableBiometrics = await getAvailableBiometrics();
    if (availableBiometrics.isEmpty) {
      return 'Biometric';
    }

    final type = availableBiometrics.first;
    switch (type) {
      case BiometricType.face:
        return 'Face ID';
      case BiometricType.fingerprint:
      case BiometricType.iris:
        return 'Fingerprint';
      case BiometricType.strong:
        return 'Biometric';
      case BiometricType.weak:
        return 'Device PIN';
    }
  }

  /// Check if Face ID is available
  Future<bool> isFaceIdAvailable() async {
    final availableBiometrics = await getAvailableBiometrics();
    return availableBiometrics.contains(BiometricType.face);
  }

  /// Check if Fingerprint is available
  Future<bool> isFingerprintAvailable() async {
    final availableBiometrics = await getAvailableBiometrics();
    return availableBiometrics.contains(BiometricType.fingerprint) ||
        availableBiometrics.contains(BiometricType.iris);
  }
}
