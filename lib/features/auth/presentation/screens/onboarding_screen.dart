import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/constants/colors.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:personal_ventures/core/theme/page_routes.dart';
import 'package:personal_ventures/core/widgets/custom_button.dart';
import 'package:personal_ventures/services/security/secure_storage_service.dart';
import 'package:personal_ventures/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:personal_ventures/features/auth/presentation/screens/widgets/animated_logo_widget.dart';
import 'package:personal_ventures/features/auth/presentation/screens/widgets/feature_card_widget.dart';
import 'package:personal_ventures/features/auth/presentation/screens/widgets/pin_security_demo_widget.dart';
import 'package:personal_ventures/features/auth/presentation/screens/widgets/progress_indicator_widget.dart';
import 'package:personal_ventures/features/auth/presentation/screens/widgets/get_started_widget.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOnboardingComplete;

  const OnboardingScreen({Key? key, this.onOnboardingComplete})
      : super(key: key);

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPage> _pages = const [
    OnboardingPage(
      title: 'Welcome to Ventures',
      description:
          'Your personal finance companion for tracking income, expenses, and achieving your financial goals.',
      icon: Icons.account_balance_wallet_outlined,
      color: AppColors.primary,
      subtitle: 'Simplify Your Financial Journey',
      animationType: AnimationType.logo,
    ),
    OnboardingPage(
      title: 'Track Everything',
      description:
          'Monitor your income, expenses, investments, savings, and debts all in one place.',
      icon: Icons.analytics_outlined,
      color: AppColors.primaryBlue,
      subtitle: 'Complete Financial Visibility',
      animationType: AnimationType.features,
    ),
    OnboardingPage(
      title: 'AI-Powered Insights',
      description:
          'Get smart recommendations and insights to help you make better financial decisions.',
      icon: Icons.lightbulb_outline,
      color: AppColors.primaryPurple,
      subtitle: 'Smart Financial Intelligence',
      animationType: AnimationType.insights,
    ),
    OnboardingPage(
      title: 'Secure & Private',
      description:
          'Your data stays on your device. Protected by PIN and biometric authentication.',
      icon: Icons.lock_outline,
      color: AppColors.primaryOrange,
      subtitle: 'Your Data, Your Control',
      animationType: AnimationType.security,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skip() {
    _completeOnboarding();
  }

  void _completeOnboarding() async {
    if (widget.onOnboardingComplete != null) {
      widget.onOnboardingComplete?.call();
    } else {
      // Persist onboarding completion and navigate to Dashboard
      try {
        final storage = SecureStorageService();
        await storage.setOnboarded();
      } catch (_) {
        // Ignore persistence errors
      }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        FadeScalePageRoute(child: const DashboardScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_currentPage < _pages.length - 1)
                    TextButton(
                      onPressed: _skip,
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return _buildOnboardingPage(page, theme, index);
                },
              ),
            ),

            // Animated page indicators
            ProgressIndicatorWidget(
              currentPage: _currentPage,
              totalPages: _pages.length,
              primaryColor: AppTheme.venturesPrimary,
            ),

            // Next button with enhanced animation
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    child: _currentPage == _pages.length - 1
                        ? GetStartedWidget(onPressed: _completeOnboarding)
                        : CustomButton(
                            text: 'Next',
                            onPressed: _nextPage,
                            icon: Icons.arrow_forward,
                          ),
                  ),
                ),
              ),
            ).animate()
                .fadeIn(duration: 400.ms)
                .slideY(begin: 0.2, end: 0),
          ],
        ),
      ),
    );
  }
}

class OnboardingPage {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String subtitle;
  final AnimationType animationType;

  const OnboardingPage({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.subtitle,
    required this.animationType,
  });
}

enum AnimationType {
  logo,
  features,
  insights,
  security,
}

// Animated page content builder
Widget _buildOnboardingPage(OnboardingPage page, ThemeData theme, int pageIndex) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: SingleChildScrollView(
      child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Animated illustration based on type
        _buildAnimatedIllustration(page).animate().fadeIn(duration: 800.ms),

        const SizedBox(height: 40),

        // Subtitle with typewriter effect
        Text(
          page.subtitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: page.color,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          textAlign: TextAlign.center,
        )
            .animate()
            .fadeIn(duration: 600.ms, delay: 200.ms)
            .slideY(begin: 0.2, end: 0)
            .then(delay: 300.ms)
            .shimmer(duration: 1200.ms, color: page.color.withOpacity(0.3)),

        const SizedBox(height: 16),

        // Title with scale animation
        Text(
          page.title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.grey900,
          ),
          textAlign: TextAlign.center,
        )
            .animate()
            .fadeIn(duration: 600.ms, delay: 400.ms)
            .slideY(begin: 0.3, end: 0)
            .scale(begin: Offset(0.8, 0.8), end: Offset(1.0, 1.0)),

        const SizedBox(height: 20),

        // Description with fade-in
        Text(
          page.description,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: AppColors.grey600,
            height: 1.6,
          ),
          textAlign: TextAlign.center,
        )
            .animate()
            .fadeIn(duration: 600.ms, delay: 600.ms)
            .slideY(begin: 0.3, end: 0),
      ],
    ),
    ),
  );
}

// Build animated illustration based on animation type
Widget _buildAnimatedIllustration(OnboardingPage page) {
  switch (page.animationType) {
    case AnimationType.logo:
      return AnimatedLogoWidget(primaryColor: page.color);
    case AnimationType.features:
      return FeatureCardWidget(color: page.color);
    case AnimationType.insights:
      return _buildInsightsIllustration(page.color);
    case AnimationType.security:
      return PinSecurityDemoWidget(color: page.color);
  }
}

// Build insights illustration with floating elements
Widget _buildInsightsIllustration(Color color) {
  return SizedBox(
    height: 200,
    child: Stack(
      alignment: Alignment.center,
      children: [
        // Background glow
        Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.1),
          ),
        ).animate().fadeIn(duration: 1200.ms)
            .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.2, 1.2)),

        // Central icon
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.lightbulb_outlined,
            size: 60,
            color: color,
          ),
        ).animate().scale(
          duration: 800.ms,
          curve: Curves.elasticOut,
          begin: Offset(0, 0),
          end: Offset(1, 1),
        ).then().shimmer(duration: 1500.ms, color: color.withOpacity(0.4)),

        // Floating elements — use a single fade+slide, no long chains
        _buildFloatingIcon(Icons.trending_up, color, Offset(-50, -30), 0),
        _buildFloatingIcon(Icons.pie_chart, color, Offset(50, -20), 200),
        _buildFloatingIcon(Icons.bar_chart, color, Offset(-40, 40), 400),
        _buildFloatingIcon(Icons.insights, color, Offset(40, 50), 600),
      ],
    ),
  );
}

// Create floating icon with a simple fade-in + slide animation.
// Avoids long .then().moveY() chains that keep tickers alive and block touch.
Widget _buildFloatingIcon(IconData icon, Color color, Offset position, int delay) {
  return Positioned(
    left: 60 + position.dx,
    top: 80 + position.dy,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: color),
    ),
  ).animate(delay: Duration(milliseconds: delay))
      .fadeIn(duration: 600.ms)
      .slideY(begin: 0.2, end: 0);
}
