import 'package:material_ui/material_ui.dart';
import '../models/reel_guard_models.dart';
import '../theme/app_theme.dart';

class PermissionSetupCard extends StatelessWidget {
  const PermissionSetupCard({
    super.key,
    required this.permissions,
    required this.onEnableAccessibility,
    required this.onEnableOverlay,
  });

  final PermissionStatus permissions;
  final VoidCallback onEnableAccessibility;
  final VoidCallback onEnableOverlay;

  @override
  Widget build(BuildContext context) {
    if (permissions.allGranted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.emerald.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.emerald.withValues(alpha: 0.35)),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_user_rounded, color: AppColors.emerald, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Auto-detection & floating reel counter are active',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.shield_outlined,
                    color: AppColors.amber,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Finish Android Setup',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Grant 2 permissions to count & block reels across apps',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _PermissionRow(
              title: 'Accessibility Service',
              subtitle: 'Auto-detects social apps, counts reels & enforces blocks',
              granted: permissions.accessibilityEnabled,
              onAction: onEnableAccessibility,
            ),
            const SizedBox(height: 10),
            _PermissionRow(
              title: 'Display Over Other Apps',
              subtitle: 'Shows the floating reel count badge on top of reels',
              granted: permissions.overlayEnabled,
              onAction: onEnableOverlay,
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: granted
              ? AppColors.emerald.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: granted ? AppColors.emerald : AppColors.textMuted,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            const Text(
              'Ready',
              style: TextStyle(
                color: AppColors.emerald,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            )
          else
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 32),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Enable'),
            ),
        ],
      ),
    );
  }
}
