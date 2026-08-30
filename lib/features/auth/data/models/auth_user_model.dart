import '../../domain/entities/auth_user.dart';

class AuthUserModel extends AuthUser {
  const AuthUserModel({
    required super.id,
    required super.hasPin,
    required super.hasBiometric,
    required super.isSetupComplete,
    super.isOnboarded = false,
  });

  factory AuthUserModel.create() {
    return AuthUserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      hasPin: false,
      hasBiometric: false,
      isSetupComplete: false,
      isOnboarded: false,
    );
  }

  AuthUserModel copyWith({
    String? id,
    bool? hasPin,
    bool? hasBiometric,
    bool? isSetupComplete,
    bool? isOnboarded,
  }) {
    return AuthUserModel(
      id: id ?? this.id,
      hasPin: hasPin ?? this.hasPin,
      hasBiometric: hasBiometric ?? this.hasBiometric,
      isSetupComplete: isSetupComplete ?? this.isSetupComplete,
      isOnboarded: isOnboarded ?? this.isOnboarded,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hasPin': hasPin,
      'hasBiometric': hasBiometric,
      'isSetupComplete': isSetupComplete,
      'isOnboarded': isOnboarded,
    };
  }

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    return AuthUserModel(
      id: json['id'] as String,
      hasPin: json['hasPin'] as bool? ?? false,
      hasBiometric: json['hasBiometric'] as bool? ?? false,
      isSetupComplete: json['isSetupComplete'] as bool? ?? false,
      isOnboarded: json['isOnboarded'] as bool? ?? false,
    );
  }
}
