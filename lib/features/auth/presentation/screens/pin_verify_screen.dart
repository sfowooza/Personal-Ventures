import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_constants.dart';
import '../providers/auth_notifier.dart';

class PinVerifyScreen extends ConsumerStatefulWidget {
  final VoidCallback? onVerified;
  final String? title;
  final String? subtitle;

  const PinVerifyScreen({
    super.key,
    this.onVerified,
    this.title,
    this.subtitle,
  });

  @override
  ConsumerState<PinVerifyScreen> createState() => _PinVerifyScreenState();
}

class _PinVerifyScreenState extends ConsumerState<PinVerifyScreen> {
  final List<String> _pin = [];
  bool _isError = false;
  bool _isLoading = false;
  bool _isLockedOut = false;
  DateTime? _lockoutUntil;

  @override
  void initState() {
    super.initState();
    _checkLockoutStatus();
  }

  Future<void> _checkLockoutStatus() async {
    final authState = ref.read(authNotifierProvider);
    authState.maybeWhen(
      lockedOut: (remainingTime) {
        if (mounted) {
          setState(() {
            _isLockedOut = true;
            _lockoutUntil = DateTime.now().add(remainingTime);
          });
          // Start countdown
          _startLockoutCountdown(remainingTime);
        }
      },
      orElse: () {},
    );
  }

  void _startLockoutCountdown(Duration remaining) {
    Future.delayed(remaining, () {
      if (mounted) {
        setState(() {
          _isLockedOut = false;
          _lockoutUntil = null;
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
            children: [
              const SizedBox(height: 48),

              // App icon - Ventures logo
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
              ).animate().scale(
                duration: 400.ms,
                curve: Curves.elasticOut,
              ),

              const SizedBox(height: 32),

              // Title
              Text(
                widget.title ?? 'Enter your PIN',
                style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(),

              const SizedBox(height: 8),

              // Subtitle
              Text(
                widget.subtitle ?? 'Enter your 4-digit PIN to continue',
                style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 100.ms),

              const SizedBox(height: 48),

              // PIN dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  AppConstants.pinLength,
                  (index) => _buildPinDot(index, theme),
                ),
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 24),

              // Error message
              if (_isError)
                Text(
                  'Incorrect PIN. Please try again.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                ).animate().shake(),

              const SizedBox(height: 16),

              // Number pad
              _buildNumberPad(theme),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinDot(int index, ThemeData theme) {
    final isFilled = index < _pin.length;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _isError
            ? theme.colorScheme.error
            : isFilled
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant.withOpacity(0.3),
        boxShadow: isFilled && !_isError
            ? [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
    );
  }

  Widget _buildNumberPad(ThemeData theme) {
    return Column(
      children: [
        for (int i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                3,
                (j) => _buildNumberButton(
                  (i * 3 + j + 1).toString(),
                  theme,
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              const SizedBox(width: 72),
              _buildNumberButton('0', theme),
              SizedBox(
                width: 72,
                child: IconButton(
                  onPressed: _isLoading ? null : _backspace,
                  icon: Icon(
                    Icons.backspace_outlined,
                    color: _isLoading
                        ? theme.colorScheme.outlineVariant
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNumberButton(String number, ThemeData theme) {
    return SizedBox(
      width: 72,
      height: 72,
      child: InkWell(
        onTap: _isLoading ? null : () => _onNumberPressed(number),
        borderRadius: BorderRadius.circular(36),
        child: Center(
          child: _isLoading
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.primary,
                  ),
                )
              : Text(
                  number,
                  style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
        ),
      ),
    );
  }

  void _onNumberPressed(String number) async {
    // CRITICAL FIX: Check lockout status before allowing PIN input
    if (_isLockedOut) {
      setState(() {
        _isError = true;
      });
      return;
    }

    if (_pin.length < AppConstants.pinLength) {
      setState(() {
        _pin.add(number);
        _isError = false;
      });

      if (_pin.length == AppConstants.pinLength) {
        setState(() {
          _isLoading = true;
        });

        final pin = _pin.join();
        final success = await ref.read(authNotifierProvider.notifier).verifyPin(pin);

        if (mounted) {
          if (success) {
            widget.onVerified?.call();
          } else {
            // Check if we're now locked out
            final authState = ref.read(authNotifierProvider);
            bool wasLockedOut = false;
            authState.maybeWhen(
              lockedOut: (remainingTime) {
                wasLockedOut = true;
                if (mounted) {
                  setState(() {
                    _isLockedOut = true;
                    _lockoutUntil = DateTime.now().add(remainingTime);
                    _isLoading = false;
                    _pin.clear();
                  });
                  _startLockoutCountdown(remainingTime);
                }
              },
              orElse: () {},
            );

            if (!wasLockedOut && mounted) {
              setState(() {
                _isError = true;
                _isLoading = false;
                _pin.clear();
              });
            }
          }
        }
      }
    }
  }

  void _backspace() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin.removeLast();
        _isError = false;
      });
    }
  }
}
