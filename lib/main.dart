import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/dark_theme.dart';
import 'services/database/drift_service.dart';
import 'services/database/seed_data.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/auth/presentation/screens/lock_screen.dart';
import 'features/auth/presentation/screens/onboarding_screen.dart';
import 'features/auth/presentation/screens/pin_setup_screen.dart';
import 'features/auth/presentation/screens/pin_verify_screen.dart';
import 'features/auth/presentation/screens/biometric_enrollment_screen.dart';
import 'features/auth/presentation/providers/auth_notifier.dart';
import 'features/auth/presentation/providers/auth_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Drift database
  await DriftService.initialize();

  // Seed sample data for testing (will only add if tables are empty)
  try {
    await SeedData.seedAll();
  } catch (e) {
    // Ignore seeding errors - app will work without sample data
    print('Note: Sample data not added: $e');
  }

  runApp(
    const ProviderScope(
      child: VenturesApp(),
    ),
  );
}

class VenturesApp extends ConsumerStatefulWidget {
  const VenturesApp({super.key});

  @override
  ConsumerState<VenturesApp> createState() => _VenturesAppState();
}

class _VenturesAppState extends ConsumerState<VenturesApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    // Theme preference loading will be implemented with settings
    // For now, use system default
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ventures',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppDarkTheme.darkTheme,
      themeMode: _themeMode,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    // Use the when method for type-safe state handling
    return authState.when(
      initial: () => const _LoadingScreen(),
      loading: () => const _LoadingScreen(),
      authenticated: (user) => const DashboardScreen(),
      unauthenticated: () => const _LockScreenFlow(),
      needsSetup: () => const _SetupFlow(),
      lockedOut: (remainingTime) => _LockoutScreen(remainingTime: remainingTime),
      error: (message) => _ErrorScreen(message: message),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.primary.withOpacity(0.7),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Image.asset('assets/ventures.png'),
              ),
              const SizedBox(height: 32),
              Text(
                'Ventures',
                style: theme.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 48),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  final String message;

  const _ErrorScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Something went wrong',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // Trigger a retry by refreshing auth state
                  // In a real app, you'd have a retry mechanism
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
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

class _LockScreenFlow extends StatelessWidget {
  const _LockScreenFlow();

  @override
  Widget build(BuildContext context) {
    return PinVerifyScreen(
      onVerified: () {
        // Navigate to dashboard after verification
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const DashboardScreen(),
          ),
        );
      },
      title: 'Welcome back',
      subtitle: 'Enter your PIN to continue',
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
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.remainingTime;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remaining.inSeconds <= 0) {
        timer.cancel();
        if (mounted) {
          // Navigate back or refresh
        }
      } else {
        setState(() {
          _remaining -= const Duration(seconds: 1);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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
              Text(
                'Too many attempts',
                style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              Text(
                'You have entered the wrong PIN too many times. Please wait before trying again.',
                style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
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
