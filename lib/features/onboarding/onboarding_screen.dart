import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/router/app_router.dart';
import '../../core_imports.dart';
import '../settings/widgets/language_option_list.dart';
import '../settings/widgets/theme_palette_selector.dart';

/// Calm 3-step onboarding configuring language/RTL, theme palette, and privacy.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _stepIndex = 0;
  static const int _totalSteps = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleNext() async {
    if (_stepIndex < _totalSteps - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      await ref.read(onboardingCompletedProvider.notifier).completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 8),
              child: Row(
                children: <Widget>[
                  Text(
                    l10n.appName,
                    style: textTheme.titleLarge?.copyWith(
                      color: tokens.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Text(
                      l10n.onboardingStepOf(_stepIndex + 1, _totalSteps),
                      style: textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (int index) {
                  setState(() => _stepIndex = index);
                },
                children: <Widget>[
                  _StepContainer(
                    title: l10n.onboardingWelcomeTitle,
                    subtitle: l10n.onboardingWelcomeSubtitle,
                    sectionTitle: l10n.onboardingLanguageTitle,
                    sectionSubtitle: l10n.onboardingLanguageSubtitle,
                    child: const LanguageOptionList(),
                  ),
                  _StepContainer(
                    title: l10n.onboardingThemeTitle,
                    subtitle: l10n.onboardingThemeSubtitle,
                    child: const ThemePaletteSelector(),
                  ),
                  _PrivacyStep(l10n: l10n),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _handleNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.primary,
                    foregroundColor: tokens.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _stepIndex == _totalSteps - 1
                        ? l10n.onboardingGetStarted
                        : l10n.onboardingContinue,
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepContainer extends StatelessWidget {
  const _StepContainer({
    required this.title,
    required this.subtitle,
    required this.child,
    this.sectionTitle,
    this.sectionSubtitle,
  });

  final String title;
  final String subtitle;
  final String? sectionTitle;
  final String? sectionSubtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: <Widget>[
        Text(title, style: textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(subtitle, style: textTheme.bodyMedium),
        if (sectionTitle != null) ...<Widget>[
          const SizedBox(height: 22),
          Text(sectionTitle!, style: textTheme.titleMedium),
          if (sectionSubtitle != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(sectionSubtitle!, style: textTheme.bodySmall),
          ],
        ],
        const SizedBox(height: 16),
        child,
      ],
    );
  }
}

class _PrivacyStep extends StatelessWidget {
  const _PrivacyStep({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final tokens = context.zikrTokens;
    final textTheme = Theme.of(context).textTheme;

    final pledges = <({IconData icon, String text})>[
      (
        icon: Icons.wifi_off_rounded,
        text: l10n.onboardingPrivacyPointOffline,
      ),
      (
        icon: Icons.lock_outline_rounded,
        text: l10n.onboardingPrivacyPointPrivate,
      ),
      (
        icon: Icons.auto_awesome_outlined,
        text: l10n.onboardingPrivacyPointSacred,
      ),
    ];

    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: <Widget>[
        Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.primarySoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(
            Icons.verified_user_outlined,
            size: 30,
            color: tokens.primary,
          ),
        ),
        const SizedBox(height: 20),
        Text(l10n.onboardingPrivacyTitle, style: textTheme.headlineMedium),
        const SizedBox(height: 10),
        Text(l10n.onboardingPrivacyBody, style: textTheme.bodyMedium),
        const SizedBox(height: 22),
        ...pledges.map((({IconData icon, String text}) item) {
          return Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 12),
            child: CalmCard(
              padding: const EdgeInsetsDirectional.all(16),
              child: Row(
                children: <Widget>[
                  Icon(item.icon, color: tokens.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(item.text, style: textTheme.titleSmall),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
