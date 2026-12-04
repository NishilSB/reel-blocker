import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/reel_guard_models.dart';
import '../theme/app_theme.dart';

class WeeklyChart extends StatelessWidget {
  const WeeklyChart({
    super.key,
    required this.stats,
    required this.dailyLimit,
  });

  final DailyStats stats;
  final int dailyLimit;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final historyByDate = {
      for (final item in stats.history) item.dateKey: item.totalReels,
    };

    final days = List.generate(7, (index) {
      final date = now.subtract(Duration(days: 6 - index));
      final key =
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final isToday = index == 6;
      final count = isToday ? stats.totalReels : (historyByDate[key] ?? 0);
      return _BarDay(
        label: _weekdayShort(date.weekday),
        count: count,
        isToday: isToday,
      );
    });

    final maxCount = days.fold<int>(
      math.max(dailyLimit, 10),
      (prev, element) => math.max(prev, element.count),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '7-Day Reel Activity',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Limit: $dailyLimit/day',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 126,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: days.map((day) {
              final ratio = maxCount > 0 ? (day.count / maxCount) : 0.0;
              final barHeight = math.max(6.0, ratio * 84.0);
              final isOverLimit = dailyLimit > 0 && day.count >= dailyLimit;
              final barColor = isOverLimit
                  ? AppColors.crimson
                  : (day.isToday ? AppColors.primary : const Color(0xFF3B455C));

              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${day.count}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: day.isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: day.isToday
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      width: 22,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      day.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: day.isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: day.isToday
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  static String _weekdayShort(int weekday) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[(weekday - 1).clamp(0, 6)];
  }
}

class _BarDay {
  const _BarDay({
    required this.label,
    required this.count,
    required this.isToday,
  });

  final String label;
  final int count;
  final bool isToday;
}
