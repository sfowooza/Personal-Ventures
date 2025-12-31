import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/dark_theme.dart';
import 'core/theme/theme_provider.dart';
import 'services/database/drift_service.dart';
import 'services/database/seed_data.dart';
import 'services/security/secure_storage_service.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/auth/presentation/screens/lock_screen.dart';
import 'features/auth/presentation/screens/onboarding_screen.dart';
import 'features/auth/presentation/screens/pin_setup_screen.dart';
import 'features/auth/presentation/screens/pin_verify_screen.dart' as auth_pin;
import 'features/auth/presentation/providers/auth_notifier.dart';
import 'features/auth/presentation/providers/auth_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Drift database
  await DriftService.initialize();

  // Clear all existing data for fresh start (REMOVE THIS IN PRODUCTION)
  try {
    await DriftService.clearAll();
    print('Database cleared for fresh start');
  } catch (e) {
    print('Note: Could not clear database: $e');
  }

  // Reset secure storage for fresh start (REMOVE THIS IN PRODUCTION)
  try {
    final storage = SecureStorageService();
    await storage.clearAppDataOnly();
    print('App data cleared for fresh start');
  } catch (e) {
    print('Note: Could not clear app data: $e');
  }

  // Also clear onboarding flag for testing
  try {
    final storage = SecureStorageService();
    // Reset onboarding by deleting the key
    await storage.delete('onboarded');
    print('Onboarding flag cleared');
  } catch (e) {
    print('Note: Could not clear onboarding: $e');
  }

  // Seed sample data for testing - DISABLED for fresh start
  // try {
  //   await SeedData.seedAll();
  // } catch (e) {
  //   print('Note: Sample data not added: $e');
  // }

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
  @override
  void initState() {
    super.initState();
    _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    try {
      final pref = await SecureStorageService.getSelectedTheme();
      ThemeMode mode;
      if (pref == 'dark') {
        mode = ThemeMode.dark;
      } else if (pref == 'light') {
        mode = ThemeMode.light;
      } else {
        mode = ThemeMode.system;
      }
      // Update provider so UI can reactively switch themes
      ref.read(themeModeProvider.notifier).state = mode;
    } catch (_) {
      // ignore, fall back to system
      ref.read(themeModeProvider.notifier).state = ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Ventures',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppDarkTheme.darkTheme,
      themeMode: mode,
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
      needsOnboarding: () => const _OnboardingFlow(),
      lockedOut: (remainingTime) =>
          _LockoutScreen(remainingTime: remainingTime),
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
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Logo
            Image.asset(
              'assets/ventures.png',
              width: 120,
              height: 120,
            ),
            const SizedBox(height: 24),
            // App Name
            Text(
              'Ventures',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Personal Finance Tracker',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 48),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.black54),
            ),
          ],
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
                  // Retry handler can be wired to auth notifier in real app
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

class _LoadingLockout extends StatelessWidget {
  const _LoadingLockout();
  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class _LockScreenFlow extends StatelessWidget {
  const _LockScreenFlow();
  @override
  Widget build(BuildContext context) {
    return auth_pin.PinVerifyScreen(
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

class _SetupFlow extends StatefulWidget {
  const _SetupFlow();
  @override
  State<_SetupFlow> createState() => _SetupFlowState();
}

class _SetupFlowState extends State<_SetupFlow> {
  int _setupStep = 0;
  @override
  Widget build(BuildContext context) {
    // Navigate to PIN setup for users who haven't completed setup
    return const PinSetupScreen();
  }
}

class _OnboardingFlow extends ConsumerWidget {
  const _OnboardingFlow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OnboardingScreen(
      onOnboardingComplete: () async {
        // Mark onboarding as complete and re-evaluate auth state
        await ref.read(authNotifierProvider.notifier).completeOnboarding();
      },
    );
  }
}
