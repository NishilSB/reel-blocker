import 'package:material_ui/material_ui.dart';
import '../models/reel_guard_models.dart';
import '../state/reel_guard_controller.dart';
import '../theme/app_theme.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key, required this.controller});

  final ReelGuardController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final maxWarn = (settings.dailyReelLimit - 1).clamp(1, 25);
    final warnBefore = settings.warningBeforeCount.clamp(1, maxWarn);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Daily Reel Limit Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daily Reel Limit',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Set how many reels you want to allow yourself per day across all monitored apps.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _StepButton(
                      icon: Icons.remove_rounded,
                      onTap: () {
                        final next = (settings.dailyReelLimit - 5).clamp(
                          5,
                          200,
                        );
                        controller.updateSettings(
                          settings.copyWith(dailyReelLimit: next),
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          Text(
                            '${settings.dailyReelLimit}',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Text(
                            'reels / day',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StepButton(
                      icon: Icons.add_rounded,
                      onTap: () {
                        final next = (settings.dailyReelLimit + 5).clamp(
                          5,
                          200,
                        );
                        controller.updateSettings(
                          settings.copyWith(dailyReelLimit: next),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Slider(
                  value: settings.dailyReelLimit.clamp(5, 200).toDouble(),
                  min: 5,
                  max: 200,
                  divisions: 39,
                  label: '${settings.dailyReelLimit} reels',
                  onChanged: (v) => controller.updateSettings(
                    settings.copyWith(dailyReelLimit: v.round()),
                  ),
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Auto-Block When Limit Reached',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Blocks reels on your active days once you hit the limit',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: settings.autoBlockOnReelLimit,
                      onChanged: (val) => controller.updateSettings(
                        settings.copyWith(autoBlockOnReelLimit: val),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Feature 3: Approaching Limit Sound & Vibration Alerts
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Approaching Limit Alerts',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Make sound & vibrate as you get close to your reel limit',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: settings.warningEnabled,
                      onChanged: (val) => controller.updateSettings(
                        settings.copyWith(warningEnabled: val),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: settings.warningEnabled ? 1.0 : 0.45,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Start alerting when remaining <=',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.amber.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$warnBefore reels left',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: warnBefore.toDouble(),
                        min: 1,
                        max: maxWarn.toDouble(),
                        divisions: maxWarn > 1 ? maxWarn - 1 : 1,
                        activeColor: AppColors.amber,
                        onChanged: settings.warningEnabled
                            ? (v) => controller.updateSettings(
                                settings.copyWith(
                                  warningBeforeCount: v.round(),
                                ),
                              )
                            : null,
                      ),
                      const Divider(height: 22),

                      // Sound Toggle & Style
                      Row(
                        children: [
                          const Icon(
                            Icons.volume_up_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Alert Sound',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Switch(
                            value: settings.soundEnabled,
                            onChanged: settings.warningEnabled
                                ? (val) => controller.updateSettings(
                                    settings.copyWith(soundEnabled: val),
                                  )
                                : null,
                          ),
                        ],
                      ),
                      if (settings.soundEnabled) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: SoundStyle.values.map((style) {
                            final selected = settings.soundStyle == style;
                            return ChoiceChip(
                              label: Text(style.label),
                              selected: selected,
                              selectedColor: AppColors.primarySoft,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              onSelected: (_) => controller.updateSettings(
                                settings.copyWith(soundStyle: style),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Vibration Toggle & Style
                      Row(
                        children: [
                          const Icon(
                            Icons.vibration_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Vibration Feedback',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Switch(
                            value: settings.vibrationEnabled,
                            onChanged: settings.warningEnabled
                                ? (val) => controller.updateSettings(
                                    settings.copyWith(vibrationEnabled: val),
                                  )
                                : null,
                          ),
                        ],
                      ),
                      if (settings.vibrationEnabled) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: VibrationStyle.values.map((style) {
                            final selected = settings.vibrationStyle == style;
                            return ChoiceChip(
                              label: Text(style.label),
                              selected: selected,
                              selectedColor: AppColors.primarySoft,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              onSelected: (_) => controller.updateSettings(
                                settings.copyWith(vibrationStyle: style),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            await controller.testAlert();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Triggered alert sound & vibration test.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.notifications_active_outlined,
                            size: 18,
                          ),
                          label: const Text('Test Sound & Vibration'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Floating Overlay Settings
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Floating Reel Counter Overlay',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Shows a draggable reel count pill on top of social apps',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: settings.overlayEnabled,
                      onChanged: (val) => controller.updateSettings(
                        settings.copyWith(overlayEnabled: val),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final shown = await controller.previewOverlay();
                      if (context.mounted && !shown) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Grant "Display Over Other Apps" permission first to preview the floating counter.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.layers_outlined, size: 18),
                    label: const Text('Preview Floating Counter (5s)'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 22),
      ),
    );
  }
}
