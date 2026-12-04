import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reel_guard/main.dart';
import 'package:reel_guard/models/reel_guard_models.dart';
import 'package:reel_guard/services/reel_guard_bridge.dart';
import 'package:reel_guard/state/reel_guard_controller.dart';

void main() {
  group('ReelGuardSettings rules', () {
    test('checks active days of the week correctly', () {
      final settings = ReelGuardSettings(activeDays: {1, 3, 5}); // Mon, Wed, Fri
      expect(settings.isDayActive(DateTime(2026, 11, 23)), isTrue); // Mon
      expect(settings.isDayActive(DateTime(2026, 11, 24)), isFalse); // Tue
      expect(settings.isDayActive(DateTime(2026, 11, 25)), isTrue); // Wed
      expect(settings.isDayActive(DateTime(2026, 11, 28)), isFalse); // Sat
    });

    test('evaluates daytime and overnight schedule windows accurately', () {
      final daytime = ReelGuardSettings(
        scheduleEnabled: true,
        scheduleStartMinutes: 9 * 60,
        scheduleEndMinutes: 17 * 60,
      );
      expect(daytime.isWithinScheduleWindow(DateTime(2026, 11, 25, 8, 59)), isFalse);
      expect(daytime.isWithinScheduleWindow(DateTime(2026, 11, 25, 9, 0)), isTrue);
      expect(daytime.isWithinScheduleWindow(DateTime(2026, 11, 25, 16, 59)), isTrue);
      expect(daytime.isWithinScheduleWindow(DateTime(2026, 11, 25, 17, 0)), isFalse);

      final overnight = ReelGuardSettings(
        scheduleEnabled: true,
        scheduleStartMinutes: 22 * 60,
        scheduleEndMinutes: 7 * 60,
      );
      expect(overnight.isOvernightSchedule, isTrue);
      expect(overnight.isWithinScheduleWindow(DateTime(2026, 11, 25, 21, 59)), isFalse);
      expect(overnight.isWithinScheduleWindow(DateTime(2026, 11, 25, 22, 30)), isTrue);
      expect(overnight.isWithinScheduleWindow(DateTime(2026, 11, 26, 3, 15)), isTrue);
      expect(overnight.isWithinScheduleWindow(DateTime(2026, 11, 26, 7, 0)), isFalse);
    });

    test('evaluates approaching threshold and blocking triggers', () {
      final settings = ReelGuardSettings(
        blockingEnabled: true,
        scheduleEnabled: false,
        dailyTimeLimitEnabled: true,
        dailyTimeLimitMinutes: 20,
        activeDays: {3}, // Wednesday only
        dailyReelLimit: 10,
        autoBlockOnReelLimit: true,
        warningEnabled: true,
        warningBeforeCount: 3,
      );

      expect(settings.isApproachingLimit(6), isFalse);
      expect(settings.isApproachingLimit(7), isTrue);
      expect(settings.isApproachingLimit(9), isTrue);
      expect(settings.isApproachingLimit(10), isFalse);

      final wednesday = DateTime(2026, 11, 25, 14, 0); // Wed
      final thursday = DateTime(2026, 11, 26, 14, 0); // Thu

      const hitReelLimit = DailyStats(dateKey: '2026-11-25', totalReels: 10, watchSeconds: 60);
      expect(settings.evaluateBlockReason(hitReelLimit, wednesday), 'reel_limit_reached');
      // Inactive day should not block
      expect(settings.evaluateBlockReason(hitReelLimit, thursday), isNull);

      const hitTimeLimit = DailyStats(dateKey: '2026-11-25', totalReels: 4, watchSeconds: 1200);
      expect(settings.evaluateBlockReason(hitTimeLimit, wednesday), 'daily_time_limit');
    });

    test('serializes and deserializes cleanly', () {
      final original = ReelGuardSettings(
        blockingEnabled: true,
        blockMode: BlockMode.entireApp,
        scheduleEnabled: true,
        scheduleStartMinutes: 21 * 60 + 30,
        scheduleEndMinutes: 6 * 60 + 15,
        dailyTimeLimitEnabled: true,
        dailyTimeLimitMinutes: 45,
        activeDays: {1, 2, 5, 7},
        dailyReelLimit: 35,
        autoBlockOnReelLimit: false,
        warningEnabled: true,
        warningBeforeCount: 6,
        soundEnabled: true,
        soundStyle: SoundStyle.alarm,
        vibrationEnabled: true,
        vibrationStyle: VibrationStyle.strong,
        overlayEnabled: true,
      );

      final restored = ReelGuardSettings.fromMap(original.toMap());
      expect(restored.blockMode, BlockMode.entireApp);
      expect(restored.scheduleStartMinutes, 21 * 60 + 30);
      expect(restored.scheduleEndMinutes, 6 * 60 + 15);
      expect(restored.activeDays, {1, 2, 5, 7});
      expect(restored.dailyReelLimit, 35);
      expect(restored.soundStyle, SoundStyle.alarm);
      expect(restored.vibrationStyle, VibrationStyle.strong);
    });
  });

  group('ReelGuardApp UI', () {
    testWidgets('navigates tabs and simulates reel increment', (tester) async {
      final controller = ReelGuardController(bridge: _FakeReelGuardBridge());
      await tester.pumpWidget(ReelGuardApp(controller: controller));
      await tester.pumpAndSettle();

      // Dashboard renders
      expect(find.text("Today's Reels"), findsOneWidget);
      expect(controller.stats.totalReels, 0);

      // Simulate +1 Reel
      final dashboardScrollable = find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      );
      final simulateBtn = find.text('Simulate +1 Reel');
      await tester.scrollUntilVisible(
        simulateBtn,
        250,
        scrollable: dashboardScrollable,
      );
      await tester.ensureVisible(simulateBtn);
      await tester.pumpAndSettle();
      await tester.tap(simulateBtn);
      await tester.pumpAndSettle();
      expect(controller.stats.totalReels, 1);

      // Scroll back to top and verify the hero ring displays 1
      await tester.drag(find.byType(ListView).first, const Offset(0, 1400));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsWidgets);

      // Switch to Schedule tab
      await tester.tap(find.text('Schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Active Days of the Week'), findsOneWidget);
      expect(find.text('Daily Blocking Time Window'), findsOneWidget);

      // Switch to Limits & Alerts tab
      await tester.tap(find.text('Limits & Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('Daily Reel Limit'), findsOneWidget);
      expect(find.text('Approaching Limit Alerts'), findsOneWidget);
      expect(find.text('Test Sound & Vibration'), findsOneWidget);

      controller.dispose();
    });
  });
}

class _FakeReelGuardBridge extends ReelGuardBridge {
  ReelGuardSettings _saved = ReelGuardSettings();

  @override
  Future<PermissionStatus> getPermissions() async =>
      const PermissionStatus(accessibilityEnabled: true, overlayEnabled: true);

  @override
  Future<Set<String>> getInstalledSocialApps() async => {
    'com.instagram.android',
    'com.google.android.youtube',
  };

  @override
  Future<ReelGuardSettings> getSettings() async => _saved;

  @override
  Future<ReelGuardSettings> saveSettings(ReelGuardSettings settings) async {
    _saved = settings;
    return _saved;
  }

  @override
  Future<DailyStats> getStats() async => DailyStats.empty();

  @override
  Future<DailyStats> resetTodayStats() async => DailyStats.empty();

  @override
  Future<Map<String, dynamic>?> simulateReel(String packageName) async => null;

  @override
  Stream<Map<String, dynamic>> liveEvents() => const Stream.empty();
}
