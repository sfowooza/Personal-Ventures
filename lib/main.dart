import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/dark_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/theme/page_routes.dart';
import 'core/state/app_lifecycle_observer.dart';
import 'services/database/drift_service.dart';
import 'services/security/secure_storage_service.dart';
import 'services/security/pin_backup_service.dart';
import 'services/recurring_transaction_service.dart';
import 'services/notifications/notification_service.dart';
import 'services/notifications/notification_scheduler.dart';
import 'services/odoo/odoo_service.dart';
import 'services/google_sheets_service.dart';
import 'services/sheets/sheets_auto_sync.dart';
import 'services/backup/backup_registry.dart';
import 'services/backup/backup_service.dart';
import 'services/backup/backup_scheduler.dart';
import 'services/backup/restore_prompt_provider.dart';
import 'services/backup/restore_prompt_dialog.dart';
import 'services/net_worth/net_worth_history_service.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/auth/presentation/screens/onboarding_screen.dart';
import 'features/auth/presentation/screens/pin_setup_screen.dart';
import 'features/auth/presentation/screens/pin_verify_screen.dart' as auth_pin;
import 'features/auth/presentation/providers/auth_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // One-time cleanup: remove a plaintext PIN backup left by older builds.
  await PinBackupService.deleteLegacyPinBackup();

  // Only Drift is required before runApp — everything else is lazy.
  await DriftService.initialize();

  // Take today's net-worth snapshot (upsert by date). Best-effort — never
  // block app startup on it.
  try {
    await NetWorthHistoryService.takeSnapshot();
  } catch (e) {
    debugPrint('Net worth snapshot error: $e');
  }

  // Best-effort Google Sheets service init — must not block app startup.
  try {
    await GoogleSheetsService.initialize();
  } catch (e) {
    debugPrint('GoogleSheetsService init error: $e');
  }

  runApp(
    const ProviderScope(
      child: VenturesApp(),
    ),
  );

  // Fire non-critical init in parallel after the first frame is on screen.
  // These are best-effort — failures are logged but never block the UI.
  Future.wait<void>([
    _initNotifications(),
    _initRecurringTransactions(),
    _initOdoo(),
    _initBackups(),
    _initSheetsAutoSync(),
  ]).catchError((e) {
    debugPrint('Background init error: $e');
    return <void>[];
  });
}

/// Attach the scoped Google Sheets change listener after the first frame.
/// It watches Drift streams but only ever writes to secure storage / Sheets,
/// so it cannot loop back into the database.
Future<void> _initSheetsAutoSync() async {
  try {
    await SheetsAutoSyncNotifier.instance.start();
  } catch (e) {
    debugPrint('Sheets auto-sync init error: $e');
  }
}

Future<void> _initBackups() async {
  try {
    await BackupRegistry.detectBackups();
    await BackupService.autoBackupOnVersionChange();
    await BackupScheduler.initialize();
    // Trigger the restore-prompt check after backup init completes.
    // The AuthWrapper/Dashboard watches the provider and shows the dialog
    // when pending becomes true. Wait for the ProviderContainer to be set
    // by VenturesApp's post-frame callback.
    for (var i = 0; i < 10 && _restorePromptContainer == null; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    await _restorePromptContainer?.read(restorePromptProvider.notifier).check();
  } catch (e) {
    debugPrint('Backup init error: $e');
  }
}

/// ProviderContainer used to trigger the restore-prompt check from
/// [_initBackups] (which runs outside the widget tree). Set by [VenturesApp].
ProviderContainer? _restorePromptContainer;

Future<void> _initNotifications() async {
  try {
    await NotificationService.initialize();
    await NotificationScheduler.initialize();
  } catch (e) {
    debugPrint('Notification init error: $e');
  }
}

Future<void> _initRecurringTransactions() async {
  try {
    final created =
        await RecurringTransactionService.processRecurringTransactions();
    if (created > 0) debugPrint('Created $created recurring transactions');
  } catch (e) {
    debugPrint('Recurring transaction init error: $e');
  }
}

Future<void> _initOdoo() async {
  try {
    await OdooService.instance.initialize();
  } catch (e) {
    debugPrint('Odoo init error: $e');
  }
}

class VenturesApp extends ConsumerStatefulWidget {
  const VenturesApp({super.key});

  @override
  ConsumerState<VenturesApp> createState() => _VenturesAppState();
}

class _VenturesAppState extends ConsumerState<VenturesApp> {
  // Records background locks and raises the dashboard's lock signal on
  // resume. Kept at the app root so it is alive for the whole session.
  final AppLifecycleObserver _lifecycleObserver = AppLifecycleObserver();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_lifecycleObserver);
    // Expose the ProviderContainer so _initBackups can trigger the
    // restore-prompt check from outside the widget tree. Defer to after
    // the first frame so the ProviderScope is available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restorePromptContainer =
          ProviderScope.containerOf(context, listen: false);
    });
    _loadThemePreference();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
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

    // Track whether the user is currently authenticated so the restore
    // prompt listener only fires on the dashboard.
    final isAuthenticated = authState.maybeWhen(
      authenticated: (_) => true,
      orElse: () => false,
    );

    // Show the restore-from-backup dialog when the prompt becomes pending
    // and the user is authenticated (on the dashboard). ref.listen must be
    // called inside build(), not didChangeDependencies.
    ref.listen<RestorePromptState>(restorePromptProvider, (previous, next) {
      if (next.pending && isAuthenticated) {
        RestorePromptDialog.maybeShow(context, ref);
      }
    });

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
              cacheWidth: (120 * 3).toInt(),
              gaplessPlayback: true,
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

class _ErrorScreen extends ConsumerWidget {
  final String message;

  const _ErrorScreen({required this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  // Retry: re-initialize auth state
                  ref.read(authNotifierProvider.notifier).refresh();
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

class _LockScreenFlow extends ConsumerWidget {
  const _LockScreenFlow();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return auth_pin.PinVerifyScreen(
      onVerified: () {
        // verifyPin already set the auth state to authenticated.
        // AuthWrapper will reactively show Dashboard.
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
          // Navigate back to lock screen for retry
          Navigator.of(context).pushAndRemoveUntil(
            SlideRightPageRoute(child: const AuthWrapper()),
            (route) => false,
          );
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
