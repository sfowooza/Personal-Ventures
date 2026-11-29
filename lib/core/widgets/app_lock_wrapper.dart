import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../utils/app_lock_provider.dart';
import '../theme/app_theme.dart';
import '../constants/text_styles.dart';
import '../../features/auth/presentation/providers/auth_notifier.dart';
import '../../services/security/secure_storage_service.dart';

// Export requestAppLock for use in other files
export '../utils/app_lock_provider.dart' show requestAppLock;

/// Widget that wraps the app and shows PIN lock when returning from background
class AppLockWrapper extends ConsumerStatefulWidget {
  final Widget child;

  const AppLockWrapper({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends ConsumerState<AppLockWrapper>
    with WidgetsBindingObserver {
  bool _isLocked = false;
  bool _isInitialized = false;
  final SecureStorageService _storage = SecureStorageService();

  /// Method to lock the app
  void _lockApp() {
    debugPrint(
        'AppLockWrapper: _lockApp() called, mounted=$mounted, _isLocked=$_isLocked');
    if (mounted && !_isLocked) {
      // Set persistent lock flag
      _storage.setAppLockRequired(true);
      setState(() {
        _isLocked = true;
      });
      debugPrint(
          'AppLockWrapper: _isLocked set to true, lock screen should show');
    }
  }

  /// Method to unlock the app
  void _unlockApp() {
    debugPrint('AppLockWrapper: _unlockApp() called');
    if (mounted && _isLocked) {
      setState(() {
        _isLocked = false;
      });
      debugPrint('AppLockWrapper: _isLocked set to false');
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    debugPrint('AppLockWrapper: initState');

    // Register the global callback for lock requests
    onLockRequest = () {
      debugPrint('AppLockWrapper: onLockRequest called, mounted=$mounted');
      if (mounted && !_isLocked) {
        _lockApp();
      }
    };
    debugPrint('AppLockWrapper: initState, registered onLockRequest callback');

    // Check if we should lock the app on startup
    _checkInitialLockState();
  }

  Future<void> _checkInitialLockState() async {
    // Check if user has a PIN set
    final hasPin = await _storage.isPinSet();
    debugPrint(
        'AppLockWrapper: _checkInitialLockState, hasPin=$hasPin, mounted=$mounted');

    // Check if this is a fresh setup (no last auth time = first time after PIN creation)
    final lastAuthTime = await _storage.getLastAuthTime();
    final isFirstTimeAfterSetup = lastAuthTime == null;
    debugPrint(
        'AppLockWrapper: isFirstTimeAfterSetup=$isFirstTimeAfterSetup, mounted=$mounted');

    // Lock if PIN is set and this is NOT the first time after setup
    if (hasPin && !isFirstTimeAfterSetup && mounted) {
      _isInitialized = true;
      setState(() {
        _isLocked = true;
      });
      debugPrint(
          'AppLockWrapper: Initial lock state set to true (has PIN and not first setup)');
    } else if (hasPin && isFirstTimeAfterSetup) {
      // First time after PIN setup - set auth time so next time will lock
      await _storage.setLastAuthTime(DateTime.now());
      _isInitialized = true;
      debugPrint(
          'AppLockWrapper: First time after PIN setup, not locking, set auth time');
    } else {
      _isInitialized = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    onLockRequest = null;
    debugPrint('AppLockWrapper: dispose, cleared listeners');
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('AppLockWrapper: lifecycle state changed to $state');
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // App went to background — mark as should lock in persistent storage.
        // Only lock on `paused`/`detached`, NOT on `inactive`/`hidden`:
        // `inactive` fires during normal system UI interactions (notification
        // shade, accessibility scans, permission dialogs) and locking then
        // would trap the user behind the PIN screen excessively.
        _storage.setAppLockRequired(true);
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        // Transient states — do not lock. The app is still partially visible.
        break;
      case AppLifecycleState.resumed:
        // App came back to foreground — lock if PIN is set and a background
        // cycle was actually completed (appLockRequired was set by `paused`).
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          final hasPin = await _storage.isPinSet();
          final shouldLock = await _storage.shouldLockOnStartup();
          debugPrint(
              'AppLockWrapper: resumed, hasPin=$hasPin, shouldLock=$shouldLock');
          if (hasPin && shouldLock && mounted && !_isLocked) {
            _lockApp();
          }
        });
        break;
    }
  }

  void _unlock() {
    debugPrint('AppLockWrapper: _unlock called');
    _unlockApp();

    // Clear the persistent lock flag and update auth time
    _storage.clearAppLockRequired();
    _storage.setLastAuthTime(DateTime.now());

    // Also reset the notifier
    appLockNotifier.value = false;
  }

  @override
  Widget build(BuildContext context) {
    // Listen to ValueNotifier changes - this is the key!
    // We use ValueListenableBuilder to rebuild when the notifier changes
    return ValueListenableBuilder<bool>(
      valueListenable: appLockNotifier,
      builder: (context, shouldLockNotifier, _) {
        debugPrint(
            'AppLockWrapper: ValueListenableBuilder, shouldLockNotifier=$shouldLockNotifier, _isLocked=$_isLocked, mounted=$mounted');

        // Always try to update the callback reference when building
        // This ensures the callback points to the current (mounted) widget
        if (mounted) {
          onLockRequest = () {
            debugPrint(
                'AppLockWrapper: onLockRequest called (from build), mounted=$mounted');
            if (mounted && !_isLocked) {
              _lockApp();
            }
          };
        }

        // If notifier says lock and we're not locked, trigger lock immediately
        // Don't use PostFrameCallback - do it directly
        if (shouldLockNotifier && !_isLocked && _isInitialized && mounted) {
          debugPrint(
              'AppLockWrapper: Triggering lock from ValueListenableBuilder');
          _lockApp();
          // Reset the notifier after handling
          appLockNotifier.value = false;
          // Force rebuild to show lock screen
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {});
            }
          });
        }

        // Also watch the provider for additional lock triggers
        final shouldLockProvider = ref.watch(appLockProvider);
        if (shouldLockProvider && !_isLocked && _isInitialized && mounted) {
          debugPrint('AppLockWrapper: Triggering lock from Provider');
          _lockApp();
          // Clear the provider state after consuming it
          ref.read(appLockProvider.notifier).state = false;
        }

        // If not locked, show the child
        if (!_isLocked) {
          debugPrint('AppLockWrapper: Showing child (dashboard)');
          return widget.child;
        }

        debugPrint('AppLockWrapper: Showing lock screen');
        // Show lock screen
        return _AppLockScreen(
          onUnlock: _unlock,
        );
      },
    );
  }
}

/// The lock screen that appears when app resumes from background or manual lock
class _AppLockScreen extends ConsumerWidget {
  final VoidCallback onUnlock;

  const _AppLockScreen({
    required this.onUnlock,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PinVerifyLockScreen(
      onVerified: onUnlock,
      title: 'Welcome back',
      subtitle: 'Enter your PIN to unlock',
    );
  }
}

/// PIN verify screen for app lock
class _PinVerifyLockScreen extends ConsumerStatefulWidget {
  final VoidCallback onVerified;
  final String title;
  final String subtitle;

  const _PinVerifyLockScreen({
    required this.onVerified,
    this.title = 'Welcome back',
    this.subtitle = 'Enter your PIN to unlock',
  });

  @override
  ConsumerState<_PinVerifyLockScreen> createState() =>
      _PinVerifyLockScreenState();
}

class _PinVerifyLockScreenState extends ConsumerState<_PinVerifyLockScreen> {
  final List<String> _pin = [];
  final List<TextEditingController> _controllers = List.generate(
    4,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (index) => FocusNode());
  bool _isError = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    debugPrint('AppLockWrapper: _PinVerifyLockScreen initState');
    // Auto-focus first field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        debugPrint('AppLockWrapper: Requesting focus for first PIN field');
        _focusNodes[0].requestFocus();
      }
    });
  }

  @override
  void dispose() {
    // CRITICAL FIX: Wrap dispose calls in try-catch to prevent cascading failures
    for (var controller in _controllers) {
      try {
        controller.dispose();
      } catch (_) {
        // Silently handle dispose errors to prevent cascading failures
      }
    }
    for (var node in _focusNodes) {
      try {
        node.dispose();
      } catch (_) {
        // Silently handle dispose errors to prevent cascading failures
      }
    }
    super.dispose();
  }

  void _onPinChanged(String value, int index) {
    debugPrint(
        'AppLockWrapper: _onPinChanged called: value=$value, index=$index');
    if (value.isNotEmpty) {
      // Make sure we have enough space in the _pin list
      while (_pin.length <= index) {
        _pin.add('');
      }
      _pin[index] = value;

      if (index < 3) {
        debugPrint('AppLockWrapper: Requesting focus for index ${index + 1}');
        _focusNodes[index + 1].requestFocus();
      } else {
        debugPrint('AppLockWrapper: PIN complete, verifying');
        // PIN complete, verify
        _verifyPin();
      }
    }
  }

  Future<void> _verifyPin() async {
    if (_pin.length != 4) return;

    final pin = _pin.join();
    if (pin.length != 4) return;

    if (mounted) {
      setState(() => _isLoading = true);
    }

    final notifier = ref.read(authNotifierProvider.notifier);
    final isValid = await notifier.verifyPin(pin);

    if (!mounted) return;

    if (isValid) {
      widget.onVerified();
    } else {
      if (mounted) {
        setState(() {
          _isError = true;
          _isLoading = false;
        });
      }
      _clearPin();
      _focusNodes[0].requestFocus();
    }
  }

  void _clearPin() {
    _pin.clear();
    for (var controller in _controllers) {
      controller.clear();
    }
  }

  void _onBackspace(int index) {
    if (_pin.isNotEmpty && index > 0) {
      _pin.removeLast();
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
    }
    setState(() => _isError = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Status bar spacer
            const SizedBox(height: AppTheme.spaceLg),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.screenPadding,
                vertical: AppTheme.spaceMd,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Icon(
                      Icons.lock,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: AppTextStyles.sectionTitle(context),
                        ),
                        Text(
                          widget.subtitle,
                          style: AppTextStyles.label(context).copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(flex: 2),

            // PIN input fields
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(4, (index) {
                  return _PinDigitField(
                    controller: _controllers[index],
                    focusNode: _focusNodes[index],
                    isError: _isError,
                    isLoading: _isLoading,
                    onChanged: (value) => _onPinChanged(value, index),
                    onBackspace: () => _onBackspace(index),
                  );
                }),
              ),
            ),

            const SizedBox(height: AppTheme.spaceMd),

            // Error message
            if (_isError)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppTheme.spaceXl),
                child: Text(
                  'Incorrect PIN. Please try again.',
                  style: AppTextStyles.body(context).copyWith(
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

            const Spacer(flex: 3),

            // Number pad
            _NumberPad(
              onNumber: (number) {
                final index = _pin.length;
                debugPrint(
                    'AppLockWrapper: Number pad pressed: $number, current PIN length: ${_pin.length}, index: $index');
                if (index < 4) {
                  debugPrint(
                      'AppLockWrapper: Setting controller[$index].text = $number');
                  _controllers[index].text = number;
                }
              },
              onBackspace: () {
                final index = _pin.length;
                debugPrint(
                    'AppLockWrapper: Backspace pressed, PIN length: $index');
                if (index > 0) {
                  _onBackspace(index);
                }
              },
              isLoading: _isLoading,
            ),

            const SizedBox(height: AppTheme.spaceXl),
          ],
        ),
      ),
    );
  }
}

class _PinDigitField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isError;
  final bool isLoading;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspace;

  const _PinDigitField({
    required this.controller,
    required this.focusNode,
    required this.isError,
    required this.isLoading,
    required this.onChanged,
    required this.onBackspace,
  });

  @override
  State<_PinDigitField> createState() => _PinDigitFieldState();
}

class _PinDigitFieldState extends State<_PinDigitField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    debugPrint(
        'AppLockWrapper: _PinDigitField text changed: ${widget.controller.text}');
    if (widget.controller.text.isNotEmpty) {
      widget.onChanged(widget.controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: widget.isError
              ? theme.colorScheme.error
              : widget.focusNode.hasFocus
                  ? theme.colorScheme.primary
                  : Colors.transparent,
          width: 2,
        ),
      ),
      child: Center(
        child: TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          textAlign: TextAlign.center,
          style: AppTextStyles.display(context).copyWith(fontSize: 28),
          keyboardType: TextInputType.none,
          maxLength: 1,
          decoration: const InputDecoration(
            counterText: '',
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
          ],
        ),
      ),
    );
  }
}

class _NumberPad extends StatelessWidget {
  final ValueChanged<String> onNumber;
  final VoidCallback onBackspace;
  final bool isLoading;

  const _NumberPad({
    required this.onNumber,
    required this.onBackspace,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMd),
      child: Column(
        children: [
          Row(
            children: [
              _NumberButton(
                number: '1',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              _NumberButton(
                number: '2',
                letters: 'ABC',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              _NumberButton(
                number: '3',
                letters: 'DEF',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Row(
            children: [
              _NumberButton(
                number: '4',
                letters: 'GHI',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              _NumberButton(
                number: '5',
                letters: 'JKL',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              _NumberButton(
                number: '6',
                letters: 'MNO',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Row(
            children: [
              _NumberButton(
                number: '7',
                letters: 'PQRS',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              _NumberButton(
                number: '8',
                letters: 'TUV',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              _NumberButton(
                number: '9',
                letters: 'WXYZ',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Row(
            children: [
              const SizedBox(width: 76, height: 64),
              const SizedBox(width: AppTheme.spaceMd),
              _NumberButton(
                number: '0',
                onPressed: onNumber,
                isLoading: isLoading,
              ),
              const SizedBox(width: AppTheme.spaceMd),
              _BackspaceButton(
                onPressed: onBackspace,
                isLoading: isLoading,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NumberButton extends StatelessWidget {
  final String number;
  final String? letters;
  final ValueChanged<String> onPressed;
  final bool isLoading;

  const _NumberButton({
    required this.number,
    this.letters,
    required this.onPressed,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: GestureDetector(
        onTap: isLoading ? null : () => onPressed(number),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: isLoading
                ? theme.colorScheme.surfaceContainerHighest.withOpacity(0.5)
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                number,
                style: AppTextStyles.headline(context).copyWith(
                  color: isLoading ? Colors.grey : null,
                ),
              ),
              if (letters != null)
                Text(
                  letters!,
                  style: AppTextStyles.labelSmall(context).copyWith(
                    color: isLoading
                        ? Colors.grey
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackspaceButton extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isLoading;

  const _BackspaceButton({
    required this.onPressed,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: GestureDetector(
        onTap: isLoading ? null : onPressed,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: Icon(
            Icons.backspace_outlined,
            color: isLoading ? Colors.grey : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
