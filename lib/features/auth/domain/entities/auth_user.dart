import '../../../../core/constants/enums.dart';

class AuthUser {
  final String id;
  final bool hasPin;
  final bool hasBiometric;
  final bool isSetupComplete;
  final bool isOnboarded;

  const AuthUser({
    required this.id,
    required this.hasPin,
    required this.hasBiometric,
    required this.isSetupComplete,
    this.isOnboarded = false,
  });

  bool get isAuthenticated => hasPin;

  bool get canUseBiometric => hasBiometric && hasPin;

  bool get needsSetup => !isSetupComplete;

  bool get needsOnboarding => !isOnboarded;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthUser && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
