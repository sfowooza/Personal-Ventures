import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/animations/animation_utils.dart';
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
    final reduceMotion = useReducedMotion(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            children: [
              const SizedBox(height: AppTheme.spaceLg),

              // App icon - Ventures logo
              () {
                final logo = Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.shadowSubtle,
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
                );
                if (reduceMotion) return logo;
                return logo.animate().scale(
                      duration: 400.ms,
                      curve: Curves.elasticOut,
                    );
              }(),

              const SizedBox(height: AppTheme.spaceLg),

              // Title
              () {
                final title = Text(
                  widget.title ?? 'Enter your PIN',
                  style: AppTextStyles.headline(context),
                  textAlign: TextAlign.center,
                );
                if (reduceMotion) return title;
                return title
                    .animate()
                    .fadeIn(duration: AppTheme.normalAnimation);
              }(),

              const SizedBox(height: AppTheme.spaceSm),

              // Subtitle
              () {
                final subtitle = Text(
                  widget.subtitle ?? 'Enter your 4-digit PIN to continue',
                  style: AppTextStyles.body(context).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                );
                if (reduceMotion) return subtitle;
                return subtitle
                    .animate(delay: 100.ms)
                    .fadeIn(duration: AppTheme.normalAnimation);
              }(),

              const SizedBox(height: AppTheme.spaceXxl),

              // PIN dots
              () {
                final dots = Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    AppConstants.pinLength,
                    (index) => _buildPinDot(index, theme),
                  ),
                );
                if (reduceMotion) return dots;
                return dots
                    .animate(delay: 200.ms)
                    .fadeIn(duration: AppTheme.normalAnimation);
              }(),

              const SizedBox(height: AppTheme.spaceLg),

              // Error message
              if (_isError)
                () {
                  final error = Text(
                    'Incorrect PIN. Please try again.',
                    style: AppTextStyles.body(context).copyWith(
                      color: theme.colorScheme.error,
                    ),
                  );
                  if (reduceMotion) return error;
                  return error.animate().shake();
                }(),

              const SizedBox(height: AppTheme.spaceMd),

              // Number pad
              _buildNumberPad(theme),

              const SizedBox(height: AppTheme.spaceMd),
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
                  color: theme.colorScheme.primary.withOpacity(0.2),
                  blurRadius: 6,
                  spreadRadius: 1,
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
                  style: AppTextStyles.headline(context),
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
        final success =
            await ref.read(authNotifierProvider.notifier).verifyPin(pin);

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
