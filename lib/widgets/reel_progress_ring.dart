import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class ReelProgressRing extends StatelessWidget {
  const ReelProgressRing({
    super.key,
    required this.totalReels,
    required this.dailyLimit,
    required this.isApproaching,
    required this.isBlocked,
  });

  final int totalReels;
  final int dailyLimit;
  final bool isApproaching;
  final bool isBlocked;

  @override
  Widget build(BuildContext context) {
    final progress = dailyLimit > 0
        ? (totalReels / dailyLimit).clamp(0.0, 1.0)
        : 0.0;

    final Color activeColor;
    final String statusLabel;
    if (isBlocked || (dailyLimit > 0 && totalReels >= dailyLimit)) {
      activeColor = AppColors.crimson;
      statusLabel = 'LIMIT REACHED';
    } else if (isApproaching) {
      activeColor = AppColors.amber;
      statusLabel = 'APPROACHING LIMIT';
    } else {
      activeColor = AppColors.primary;
      statusLabel = 'ON TRACK';
    }

    return SizedBox(
      width: 204,
      height: 204,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(204, 204),
            painter: _RingPainter(progress: progress, activeColor: activeColor),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: activeColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$totalReels',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  letterSpacing: -1.5,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dailyLimit > 0 ? 'of $dailyLimit reels today' : 'reels today',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.activeColor});

  final double progress;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 12;
    const strokeWidth = 14.0;
    const startAngle = math.pi * 0.75;
    const totalSweep = math.pi * 1.5;

    final trackPaint = Paint()
      ..color = AppColors.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      totalSweep,
      false,
      trackPaint,
    );

    if (progress > 0) {
      final glowPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final sweep = totalSweep * progress;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        glowPaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}
