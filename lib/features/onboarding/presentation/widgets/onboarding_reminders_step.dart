import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/theme/app_spacing.dart';
import 'package:deduzai/core/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Step 2 of initial onboarding: selects reminder frequency and time of day.
class OnboardingRemindersStep extends StatelessWidget {
  const OnboardingRemindersStep({
    required this.frequency,
    required this.timeOfDay,
    required this.isSaving,
    required this.onFrequencyChanged,
    required this.onTimeOfDayChanged,
    required this.onContinue,
    super.key,
  });

  final ReminderFrequency frequency;
  final ReminderTimeOfDay timeOfDay;
  final bool isSaving;
  final ValueChanged<ReminderFrequency> onFrequencyChanged;
  final ValueChanged<ReminderTimeOfDay> onTimeOfDayChanged;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        size: 36,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Nunca esqueça de registrar um gasto',
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Escolha com que frequência deseja receber lembretes para '
                    'guardar recibos e despesas dedutíveis.',
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Frequência',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ReminderFrequency>(
                              segments: ReminderFrequency.values
                                  .map(
                                    (f) => ButtonSegment(
                                      value: f,
                                      label: Text(f.label),
                                    ),
                                  )
                                  .toList(),
                              selected: {frequency},
                              showSelectedIcon: false,
                              style: ButtonStyle(
                                textStyle: WidgetStateProperty.all(
                                  AppTextStyles.labelMedium,
                                ),
                              ),
                              onSelectionChanged: isSaving
                                  ? null
                                  : (selected) =>
                                        onFrequencyChanged(selected.single),
                            ),
                          ),
                          if (frequency != ReminderFrequency.none) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Horário',
                              style: AppTextStyles.labelMedium.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<ReminderTimeOfDay>(
                                segments: ReminderTimeOfDay.values
                                    .map(
                                      (t) => ButtonSegment(
                                        value: t,
                                        label: Text(t.label),
                                      ),
                                    )
                                    .toList(),
                                selected: {timeOfDay},
                                showSelectedIcon: false,
                                style: ButtonStyle(
                                  textStyle: WidgetStateProperty.all(
                                    AppTextStyles.labelMedium,
                                  ),
                                ),
                                onSelectionChanged: isSaving
                                    ? null
                                    : (selected) =>
                                          onTimeOfDayChanged(selected.single),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: isSaving ? null : onContinue,
            child: isSaving
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onPrimary,
                    ),
                  )
                : const Text('Continuar'),
          ),
        ],
      ),
    );
  }
}
