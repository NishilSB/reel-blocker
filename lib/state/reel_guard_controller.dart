import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/reel_guard_models.dart';
import '../services/reel_guard_bridge.dart';

class ReelGuardController extends ChangeNotifier {
  ReelGuardController({ReelGuardBridge? bridge})
    : _bridge = bridge ?? ReelGuardBridge();

  final ReelGuardBridge _bridge;

  ReelGuardSettings _settings = ReelGuardSettings();
  DailyStats _stats = DailyStats.empty();
  PermissionStatus _permissions = const PermissionStatus();
  Set<String> _installedPackages = const {};
  bool _loading = true;
  String? _lastBlockReason;
  StreamSubscription<Map<String, dynamic>>? _eventSub;

  ReelGuardSettings get settings => _settings;
  DailyStats get stats => _stats;
  PermissionStatus get permissions => _permissions;
  Set<String> get installedPackages => _installedPackages;
  bool get isLoading => _loading;
  String? get lastBlockReason => _lastBlockReason;

  String? get activeBlockReason =>
      _settings.evaluateBlockReason(_stats, DateTime.now());

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();

    await refreshAll();

    _eventSub?.cancel();
    _eventSub = _bridge.liveEvents().listen(
      (event) {
        final statsMap = event['stats'];
        if (statsMap is Map) {
          _stats = DailyStats.fromMap(statsMap);
          _lastBlockReason = event['blockedReason']?.toString();
          notifyListeners();
        }
      },
      onError: (_) {
        // Ignore stream errors in non-Android/test environments
      },
    );

    _loading = false;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    final results = await Future.wait([
      _bridge.getPermissions(),
      _bridge.getSettings(),
      _bridge.getStats(),
      _bridge.getInstalledSocialApps(),
    ]);

    _permissions = results[0] as PermissionStatus;
    _settings = results[1] as ReelGuardSettings;
    _stats = results[2] as DailyStats;
    _installedPackages = results[3] as Set<String>;
    notifyListeners();
  }

  Future<void> refreshPermissions() async {
    _permissions = await _bridge.getPermissions();
    notifyListeners();
  }

  Future<void> updateSettings(ReelGuardSettings next) async {
    _settings = next;
    notifyListeners();
    _settings = await _bridge.saveSettings(next);
    notifyListeners();
  }

  Future<void> toggleWeekday(int isoDay) async {
    final nextDays = Set<int>.from(_settings.activeDays);
    if (nextDays.contains(isoDay)) {
      nextDays.remove(isoDay);
    } else {
      nextDays.add(isoDay);
    }
    await updateSettings(_settings.copyWith(activeDays: nextDays));
  }

  Future<void> setWeekdaysPreset(Set<int> days) async {
    await updateSettings(_settings.copyWith(activeDays: days));
  }

  Future<void> toggleApp(SocialAppMeta app, bool enabled) async {
    final nextPkgs = Set<String>.from(_settings.enabledPackages);
    if (enabled) {
      nextPkgs.addAll(app.packages);
    } else {
      nextPkgs.removeAll(app.packages);
    }
    await updateSettings(_settings.copyWith(enabledPackages: nextPkgs));
  }

  Future<void> openAccessibilitySettings() =>
      _bridge.openAccessibilitySettings();

  Future<void> openOverlaySettings() => _bridge.openOverlaySettings();

  Future<bool> testAlert() => _bridge.testAlert();

  Future<bool> previewOverlay() => _bridge.previewOverlay();

  Future<void> resetTodayStats() async {
    _stats = await _bridge.resetTodayStats();
    _lastBlockReason = null;
    notifyListeners();
  }

  Future<String?> simulateReel(String packageName) async {
    final res = await _bridge.simulateReel(packageName);
    if (res != null && res['stats'] is Map) {
      _stats = DailyStats.fromMap(res['stats'] as Map);
      _lastBlockReason = res['blockedReason']?.toString();
      notifyListeners();
      return _lastBlockReason;
    }

    // Fallback when running in unit/widget tests without Android platform channel
    final nextPerApp = Map<String, int>.from(_stats.perAppReels);
    nextPerApp[packageName] = (nextPerApp[packageName] ?? 0) + 1;
    _stats = DailyStats(
      dateKey: _stats.dateKey,
      totalReels: _stats.totalReels + 1,
      watchSeconds: _stats.watchSeconds + 15,
      perAppReels: nextPerApp,
      lastDetectedPackage: packageName,
      history: _stats.history,
    );
    _lastBlockReason = _settings.evaluateBlockReason(_stats, DateTime.now());
    notifyListeners();
    return _lastBlockReason;
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }
}
