import 'dart:async';

import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:deduzai/features/onboarding/presentation/widgets/onboarding_dependents_step.dart';
import 'package:deduzai/features/onboarding/presentation/widgets/onboarding_ready_step.dart';
import 'package:deduzai/features/onboarding/presentation/widgets/onboarding_reminders_step.dart';
import 'package:deduzai/features/onboarding/presentation/widgets/onboarding_welcome_step.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Four-step guided initial onboarding flow presented once on first launch.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  static const totalSteps = 4;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentStep = 0;
  ReminderFrequency _reminderFrequency = ReminderFrequency.monthly;
  ReminderTimeOfDay _reminderTimeOfDay = ReminderTimeOfDay.morning;
  bool _isSaving = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToStep(int step) async {
    if (_isSaving) return;
    await _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  Future<bool> _save(
    Future<void> Function(OnboardingController) save,
  ) async {
    if (_isSaving) return false;
    setState(() => _isSaving = true);
    try {
      await save(ref.read(onboardingControllerProvider.notifier));
      return mounted;
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar. Tente novamente.'),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveRemindersAndContinue() async {
    final saved = await _save(
      (controller) => controller.saveReminderPreferences(
        frequency: _reminderFrequency,
        timeOfDay: _reminderTimeOfDay,
      ),
    );
    if (saved && mounted) await _goToStep(2);
  }

  Future<void> _finishAndNavigate(String location) async {
    final saved = await _save((controller) => controller.completeOnboarding());
    if (saved && mounted) {
      context.go(location);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: _currentStep == 0 && !_isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentStep > 0) {
          unawaited(_goToStep(_currentStep - 1));
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: _currentStep > 0
                          ? IconButton(
                              onPressed: _isSaving
                                  ? null
                                  : () => _goToStep(_currentStep - 1),
                              tooltip: 'Voltar',
                              icon: const Icon(Icons.arrow_back),
                            )
                          : null,
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          OnboardingScreen.totalSteps,
                          (index) {
                            final isActive = index == _currentStep;
                            final isCompleted = index < _currentStep;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: isActive ? 24 : 8,
                              decoration: BoxDecoration(
                                color: isActive || isCompleted
                                    ? colorScheme.primary
                                    : colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _isSaving
                          ? null
                          : () => _finishAndNavigate('/expenses'),
                      child: const Text('Pular'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) {
                    if (index != _currentStep) {
                      setState(() => _currentStep = index);
                    }
                  },
                  children: [
                    OnboardingWelcomeStep(
                      onStart: () => _goToStep(1),
                    ),
                    OnboardingRemindersStep(
                      frequency: _reminderFrequency,
                      timeOfDay: _reminderTimeOfDay,
                      isSaving: _isSaving,
                      onFrequencyChanged: (frequency) =>
                          setState(() => _reminderFrequency = frequency),
                      onTimeOfDayChanged: (timeOfDay) =>
                          setState(() => _reminderTimeOfDay = timeOfDay),
                      onContinue: _saveRemindersAndContinue,
                    ),
                    OnboardingDependentsStep(
                      onContinue: () => _goToStep(3),
                    ),
                    OnboardingReadyStep(
                      onRegisterFirstExpense: _isSaving
                          ? null
                          : () => _finishAndNavigate('/expenses/new'),
                      onExploreApp: _isSaving
                          ? null
                          : () => _finishAndNavigate('/expenses'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
