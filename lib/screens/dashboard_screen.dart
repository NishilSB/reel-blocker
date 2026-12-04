import 'package:material_ui/material_ui.dart';
import '../models/reel_guard_models.dart';
import '../state/reel_guard_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/permission_setup_card.dart';
import '../widgets/reel_progress_ring.dart';
import '../widgets/weekly_chart.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller});

  final ReelGuardController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final stats = controller.stats;
    final isApproaching = settings.isApproachingLimit(stats.totalReels);
    final activeBlock = controller.activeBlockReason;
    final remaining = settings.remainingReels(stats.totalReels);

    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          PermissionSetupCard(
            permissions: controller.permissions,
            onEnableAccessibility: controller.openAccessibilitySettings,
            onEnableOverlay: controller.openOverlaySettings,
          ),
          const SizedBox(height: 16),

          // Hero Counter Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Today's Reels",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      _StatusChip(
                        activeBlock: activeBlock,
                        blockingEnabled: settings.blockingEnabled,
                        isTodayActive: settings.isDayActive(DateTime.now()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ReelProgressRing(
                    totalReels: stats.totalReels,
                    dailyLimit: settings.dailyReelLimit,
                    isApproaching: isApproaching,
                    isBlocked: activeBlock != null,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniStatTile(
                          icon: Icons.timer_outlined,
                          label: 'Watch Time',
                          value: stats.formattedWatchTime,
                          sub: settings.dailyTimeLimitEnabled
                              ? 'of ${settings.dailyTimeLimitMinutes}m cap'
                              : 'no time cap',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniStatTile(
                          icon: Icons.flag_outlined,
                          label: 'Remaining',
                          value: '$remaining reels',
                          sub: settings.warningEnabled
                              ? 'warn at ${settings.warningBeforeCount} left'
                              : 'alerts off',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Per-App Breakdown
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Detected By App',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${settings.enabledPackages.length} packages monitored',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...SocialAppMeta.supportedApps.map((app) {
                    final count = stats.countForApp(app);
                    final share = stats.totalReels > 0
                        ? count / stats.totalReels
                        : 0.0;
                    final enabled = settings.isAppEnabled(app);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: app.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(app.icon, color: app.color, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      app.displayName,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: enabled
                                            ? AppColors.textPrimary
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                    Text(
                                      enabled ? '$count reels' : 'Paused',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: enabled
                                            ? AppColors.textSecondary
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: share,
                                    minHeight: 5,
                                    backgroundColor: AppColors.surfaceElevated,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      app.color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 7-Day Trend
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: WeeklyChart(
                stats: stats,
                dailyLimit: settings.dailyReelLimit,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Quick Test & Reset Tools
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Quick Diagnostics',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Simulate a watched reel to verify approaching alerts & limit blocks, or reset today.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final blockReason = await controller.simulateReel(
                              'com.instagram.android',
                            );
                            if (context.mounted && blockReason != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Block triggered: ${_formatBlockReason(blockReason)}',
                                  ),
                                  backgroundColor: AppColors.crimson,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.add_circle_outline, size: 18),
                          label: const Text('Simulate +1 Reel'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await controller.resetTodayStats();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Today's reel counter reset."),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Reset'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatBlockReason(String reason) {
    return switch (reason) {
      'schedule_window' => 'Scheduled focus window is active',
      'daily_time_limit' => 'Daily watch timer limit reached',
      'reel_limit_reached' => 'Daily reel count limit reached',
      _ => reason,
    };
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.activeBlock,
    required this.blockingEnabled,
    required this.isTodayActive,
  });

  final String? activeBlock;
  final bool blockingEnabled;
  final bool isTodayActive;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;

    if (activeBlock != null) {
      color = AppColors.crimson;
      label = 'Blocking Now';
    } else if (!blockingEnabled) {
      color = AppColors.textMuted;
      label = 'Blocking Off';
    } else if (!isTodayActive) {
      color = AppColors.amber;
      label = 'Day Off';
    } else {
      color = AppColors.emerald;
      label = 'Guarding';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatTile extends StatelessWidget {
  const _MiniStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
