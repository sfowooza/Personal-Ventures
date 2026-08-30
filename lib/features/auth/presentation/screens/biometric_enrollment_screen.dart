import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/widgets/custom_button.dart';
import '../providers/auth_notifier.dart';

class BiometricEnrollmentScreen extends ConsumerStatefulWidget {
  final VoidCallback? onEnrollComplete;
  final VoidCallback? onSkip;

  const BiometricEnrollmentScreen({
    super.key,
    this.onEnrollComplete,
    this.onSkip,
  });

  @override
  ConsumerState<BiometricEnrollmentScreen> createState() =>
      _BiometricEnrollmentScreenState();
}

class _BiometricEnrollmentScreenState
    extends ConsumerState<BiometricEnrollmentScreen> {
  bool _isLoading = false;
  String? _biometricType;

  @override
  void initState() {
    super.initState();
    _checkBiometricType();
  }

  Future<void> _checkBiometricType() async {
    final notifier = ref.read(authNotifierProvider.notifier);
    final available = await notifier.isBiometricAvailable();
    if (available && mounted) {
      setState(() {
        _biometricType = 'Biometric';
      });
    }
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

              // Ventures Logo
              Container(
                width: 120,
                height: 120,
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
                    width: 120,
                    height: 120,
                    fit: BoxFit.cover,
                    cacheWidth: (120 * 3).toInt(),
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
                'Enable ${_biometricType ?? 'Biometric'}?',
                style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(),

              const SizedBox(height: 16),

              // Description
              Text(
                'Quickly access your account using ${_biometricType?.toLowerCase() ?? 'biometric'} authentication. You can always enable this later in settings.',
                style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 100.ms),

              const Spacer(),

              // Illustration
              _buildIllustration(theme).animate().fadeIn(delay: 200.ms),

              const Spacer(),

              // Enable button
              CustomButton(
                text: 'Enable ${_biometricType ?? 'Biometric'}',
                icon: _getIconForType(),
                isLoading: _isLoading,
                onPressed: _enableBiometric,
              ).animate().slideY(begin: 0.3, end: 0, delay: 300.ms),

              const SizedBox(height: 16),

              // Skip button
              TextButton(
                onPressed: _isLoading ? null : widget.onSkip,
                child: const Text('Skip for now'),
              ).animate().fadeIn(delay: 400.ms),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForType() {
    // Default to fingerprint
    return Icons.fingerprint;
  }

  Widget _buildIllustration(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _buildBenefitRow(
            Icons.flash_on,
            'Quick access',
            'No need to enter PIN every time',
            theme,
          ),
          const SizedBox(height: 16),
          _buildBenefitRow(
            Icons.security,
            'Secure',
            'Protected by device security',
            theme,
          ),
          const SizedBox(height: 16),
          _buildBenefitRow(
            Icons.smartphone,
            'Convenient',
            'Use your face or fingerprint',
            theme,
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitRow(
    IconData icon,
    String title,
    String description,
    ThemeData theme,
  ) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: theme.colorScheme.primary,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall,
              ),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _enableBiometric() async {
    setState(() {
      _isLoading = true;
    });

    final success = await ref.read(authNotifierProvider.notifier).enableBiometric();

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (success) {
        widget.onEnrollComplete?.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to enable biometric. You can try again in settings.'),
          ),
        );
        widget.onSkip?.call();
      }
    }
  }
}
