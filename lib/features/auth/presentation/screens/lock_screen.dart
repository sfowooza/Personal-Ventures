import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../providers/auth_notifier.dart';
import '../providers/auth_state.dart';
import 'onboarding_screen.dart';
import 'pin_setup_screen.dart';
import 'pin_verify_screen.dart';
import 'biometric_enrollment_screen.dart';

class LockScreen extends ConsumerStatefulWidget {
  final Widget child;

  const LockScreen({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _isLocked = true;
  bool _showBiometricPrompt = true;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    final authState = ref.read(authNotifierProvider);

    authState.maybeWhen(
      authenticated: (user) {
        _tryBiometricUnlock();
      },
      orElse: () {},
    );
  }

  Future<void> _tryBiometricUnlock() async {
    if (!_showBiometricPrompt) return;

    final authState = ref.read(authNotifierProvider);
    final user = authState.maybeWhen(
      authenticated: (user) => user,
      orElse: () => null,
    );
    if (user == null || !user.canUseBiometric) return;

    // Small delay to allow UI to settle
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    final notifier = ref.read(authNotifierProvider.notifier);
    final available = await notifier.isBiometricAvailable();

    if (available && mounted) {
      final success = await notifier.authenticateWithBiometric();
      if (success && mounted) {
        setState(() {
          _isLocked = false;
        });
      }
    }
  }

  void _unlock() {
    setState(() {
      _isLocked = false;
    });
  }

  void _lock() {
    setState(() {
      _isLocked = true;
      _showBiometricPrompt = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLocked) {
      return widget.child;
    }

    return _LockScreenUI(
      onUnlock: _unlock,
      onBiometricFailed: () {
        setState(() {
          _showBiometricPrompt = false;
        });
      },
    );
  }
}

class _LockScreenUI extends ConsumerWidget {
  final VoidCallback onUnlock;
  final VoidCallback onBiometricFailed;

  const _LockScreenUI({
    required this.onUnlock,
    required this.onBiometricFailed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    // Handle locked out state
    return authState.when(
      initial: () => PinVerifyScreen(
        onVerified: onUnlock,
        title: 'Ventures is locked',
        subtitle: 'Enter your PIN to unlock',
      ),
      loading: () => PinVerifyScreen(
        onVerified: onUnlock,
        title: 'Ventures is locked',
        subtitle: 'Enter your PIN to unlock',
      ),
      authenticated: (user) => PinVerifyScreen(
        onVerified: onUnlock,
        title: 'Ventures is locked',
        subtitle: 'Enter your PIN to unlock',
      ),
      unauthenticated: () => PinVerifyScreen(
        onVerified: onUnlock,
        title: 'Ventures is locked',
        subtitle: 'Enter your PIN to unlock',
      ),
      needsSetup: () => PinVerifyScreen(
        onVerified: onUnlock,
        title: 'Ventures is locked',
        subtitle: 'Enter your PIN to unlock',
      ),
      needsOnboarding: () => PinVerifyScreen(
        onVerified: onUnlock,
        title: 'Ventures is locked',
        subtitle: 'Enter your PIN to unlock',
      ),
      lockedOut: (remainingTime) => _LockoutScreen(
        remainingTime: remainingTime,
      ),
      error: (message) => PinVerifyScreen(
        onVerified: onUnlock,
        title: 'Ventures is locked',
        subtitle: 'Enter your PIN to unlock',
      ),
    );
  }
}

class _LockoutScreen extends StatefulWidget {
  final Duration remainingTime;

  const _LockoutScreen({required this.remainingTime});

  @override
  State<_LockoutScreen> createState() => _LockoutScreenState();
}

class _LockoutScreenState extends State<_LockoutScreen> {
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.remainingTime;
    _startTimer();
  }

  void _startTimer() {
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining.inSeconds <= 0) {
        timer.cancel();
        // Trigger auth refresh
        if (mounted) {
          // The parent will handle the refresh
        }
      } else {
        setState(() {
          _remaining -= const Duration(seconds: 1);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Lock icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_clock,
                  size: 50,
                  color: theme.colorScheme.error,
                ),
              ),

              const SizedBox(height: 32),

              // Title
              Text(
                'Too many attempts',
                style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              // Description
              Text(
                'You have entered the wrong PIN too many times. Please wait before trying again.',
                style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // Countdown
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _formatDuration(_remaining),
                  style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.error,
                      ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                _remaining.inSeconds == 1 ? 'second remaining' : 'seconds remaining',
                style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

// Export for use in other parts of the app
class AppLockHandler extends ConsumerWidget {
  final Widget child;

  const AppLockHandler({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    // Use when for type-safe state handling
    return authState.when(
      initial: () => const _LoadingScreen(),
      loading: () => const _LoadingScreen(),
      authenticated: (user) => child,
      unauthenticated: () => LockScreen(child: child),
      needsSetup: () => const _SetupFlow(),
      needsOnboarding: () => const _SetupFlow(),
      lockedOut: (remainingTime) => LockScreen(child: child),
      error: (message) => LockScreen(child: child),
    );
  }
}

class _SetupFlow extends ConsumerStatefulWidget {
  const _SetupFlow();

  @override
  ConsumerState<_SetupFlow> createState() => _SetupFlowState();
}

class _SetupFlowState extends ConsumerState<_SetupFlow> {
  int _setupStep = 0;

  @override
  Widget build(BuildContext context) {
    switch (_setupStep) {
      case 0:
        return OnboardingScreen(
          onOnboardingComplete: () {
            setState(() {
              _setupStep = 1;
            });
          },
        );
      case 1:
        return PinSetupScreen(
          onSetupComplete: () {
            setState(() {
              _setupStep = 2;
            });
          },
        );
      case 2:
        return BiometricEnrollmentScreen(
          onEnrollComplete: () {
            _completeSetup();
          },
          onSkip: () {
            _completeSetup();
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _completeSetup() {
    ref.read(authNotifierProvider.notifier).completeSetup();
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ventures Logo
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/ventures.png',
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                  cacheWidth: (80 * 3).toInt(),
                  gaplessPlayback: true,
                ),
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Loading...',
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
