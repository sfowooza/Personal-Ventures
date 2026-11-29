import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/animations/animation_utils.dart';
import '../providers/auth_notifier.dart';

class PinSetupScreen extends ConsumerStatefulWidget {
  final VoidCallback? onSetupComplete;
  final bool isChangingPin;

  const PinSetupScreen(
      {super.key, this.onSetupComplete, this.isChangingPin = false});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  final List<String> _pin = [];
  final List<String> _confirmPin = [];
  PinSetupStep _step = PinSetupStep.enter;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create PIN'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            children: [
              const SizedBox(height: AppTheme.spaceLg),

              // Header
              () {
                final title = Text(
                  _getTitle(),
                  style: AppTextStyles.headline(context),
                  textAlign: TextAlign.center,
                );
                if (reduceMotion) return title;
                return title
                    .animate()
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .slideY(
                        begin: -0.2,
                        end: 0,
                        duration: AppTheme.normalAnimation,
                        curve: AppTheme.easeOutCurve);
              }(),

              const SizedBox(height: AppTheme.spaceMd),

              () {
                final subtitle = Text(
                  _getSubtitle(),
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
              if (_errorMessage != null)
                () {
                  final error = Text(
                    _errorMessage!,
                    style: AppTextStyles.body(context).copyWith(
                      color: theme.colorScheme.error,
                    ),
                  );
                  if (reduceMotion) return error;
                  return error.animate().shake();
                }(),

              const SizedBox(height: AppTheme.spaceLg),

              // Number pad
              _buildNumberPad(theme),

              const SizedBox(height: AppTheme.spaceMd),

              // Clear button
              TextButton(
                onPressed:
                    _pin.isEmpty || _confirmPin.isEmpty ? null : _clearPin,
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getTitle() {
    final prefix = widget.isChangingPin ? 'Change' : 'Create';
    switch (_step) {
      case PinSetupStep.enter:
        return '$prefix your PIN';
      case PinSetupStep.confirm:
        return 'Confirm your PIN';
    }
  }

  String _getSubtitle() {
    switch (_step) {
      case PinSetupStep.enter:
        return widget.isChangingPin
            ? 'Enter a new 4-digit PIN'
            : 'Enter a 4-digit PIN to secure your account';
      case PinSetupStep.confirm:
        return 'Enter your PIN again to confirm';
    }
  }

  Widget _buildPinDot(int index, ThemeData theme) {
    final currentPin = _step == PinSetupStep.confirm ? _confirmPin : _pin;
    final isFilled = index < currentPin.length;
    final hasError = _errorMessage != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hasError
            ? theme.colorScheme.error
            : isFilled
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant.withOpacity(0.5),
        boxShadow: hasError
            ? [
                BoxShadow(
                  color: theme.colorScheme.error.withOpacity(0.3),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ]
            : isFilled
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
                  onPressed: _backspace,
                  icon: Icon(
                    Icons.backspace_outlined,
                    color: theme.colorScheme.onSurfaceVariant,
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
        onTap: () => _onNumberPressed(number),
        borderRadius: BorderRadius.circular(36),
        child: Center(
          child: Text(
            number,
            style: AppTextStyles.headline(context),
          ),
        ),
      ),
    );
  }

  // Hidden keyboard input for testing via adb
  Widget _buildHiddenKeyboardInput() {
    return Padding(
      padding: const EdgeInsets.only(top: 400),
      child: TextField(
        autofocus: true,
        keyboardType: TextInputType.number,
        obscureText: false,
        decoration: const InputDecoration(
          border: InputBorder.none,
          counterText: '',
        ),
        onChanged: (value) {
          if (value.isNotEmpty) {
            final lastChar = value.substring(value.length - 1);
            if (lastChar.contains(RegExp(r'[0-9]'))) {
              _onNumberPressed(lastChar);
            }
          }
        },
      ),
    );
  }

  void _onNumberPressed(String number) {
    setState(() {
      _errorMessage = null;

      if (_step == PinSetupStep.enter) {
        if (_pin.length < AppConstants.pinLength) {
          _pin.add(number);
          if (_pin.length == AppConstants.pinLength) {
            // Move to confirm step
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) {
                setState(() {
                  _step = PinSetupStep.confirm;
                });
              }
            });
          }
        }
      } else {
        if (_confirmPin.length < AppConstants.pinLength) {
          _confirmPin.add(number);
          if (_confirmPin.length == AppConstants.pinLength) {
            // Verify PINs match
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) {
                _verifyPinMatch();
              }
            });
          }
        }
      }
    });
  }

  void _backspace() {
    setState(() {
      _errorMessage = null;
      if (_step == PinSetupStep.enter) {
        if (_pin.isNotEmpty) {
          _pin.removeLast();
        }
      } else {
        if (_confirmPin.isNotEmpty) {
          _confirmPin.removeLast();
        } else {
          _step = PinSetupStep.enter;
        }
      }
    });
  }

  void _clearPin() {
    setState(() {
      _errorMessage = null;
      _pin.clear();
      _confirmPin.clear();
      _step = PinSetupStep.enter;
    });
  }

  Future<void> _verifyPinMatch() async {
    final pin = _pin.join();
    final confirmPin = _confirmPin.join();

    if (pin != confirmPin) {
      setState(() {
        _errorMessage = 'PINs do not match. Please try again.';
        _confirmPin.clear();
        _step = PinSetupStep.enter;
      });
      return;
    }

    // Setup PIN
    final success = await ref.read(authNotifierProvider.notifier).setupPin(pin);

    if (success && mounted) {
      widget.onSetupComplete?.call();
    } else if (mounted) {
      setState(() {
        _errorMessage = 'Failed to setup PIN. Please try again.';
        _pin.clear();
        _confirmPin.clear();
        _step = PinSetupStep.enter;
      });
    }
  }
}

enum PinSetupStep {
  enter,
  confirm,
}
