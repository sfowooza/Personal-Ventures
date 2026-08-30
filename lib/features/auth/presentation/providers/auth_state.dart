import 'package:freezed_annotation/freezed_annotation.dart';
import '../../domain/entities/auth_user.dart';

part 'auth_state.freezed.dart';

@freezed
class AuthState with _$AuthState {
  const factory AuthState.initial() = _Initial;
  const factory AuthState.loading() = _Loading;
  const factory AuthState.authenticated(AuthUser user) = _Authenticated;
  const factory AuthState.unauthenticated() = _Unauthenticated;
  const factory AuthState.needsSetup() = _NeedsSetup;
  const factory AuthState.needsOnboarding() = _NeedsOnboarding;
  const factory AuthState.lockedOut(Duration remainingTime) = _LockedOut;
  const factory AuthState.error(String message) = _Error;
}
