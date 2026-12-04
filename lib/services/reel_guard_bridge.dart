import 'dart:async';
import 'package:flutter/services.dart';
import '../models/reel_guard_models.dart';

class ReelGuardBridge {
  static const MethodChannel _methodChannel = MethodChannel(
    'com.reelguard/native',
  );
  static const EventChannel _eventChannel = EventChannel('com.reelguard/events');

  Future<PermissionStatus> getPermissions() async {
    try {
      final result = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'getPermissions',
      );
      if (result == null) return const PermissionStatus();
      return PermissionStatus.fromMap(result);
    } on MissingPluginException {
      return const PermissionStatus();
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _methodChannel.invokeMethod<void>('openAccessibilitySettings');
    } on MissingPluginException {
      // No-op in non-Android test environments
    }
  }

  Future<void> openOverlaySettings() async {
    try {
      await _methodChannel.invokeMethod<void>('openOverlaySettings');
    } on MissingPluginException {
      // No-op in non-Android test environments
    }
  }

  Future<Set<String>> getInstalledSocialApps() async {
    try {
      final list = await _methodChannel.invokeMethod<List<dynamic>>(
        'getInstalledSocialApps',
      );
      return list?.map((e) => e.toString()).toSet() ?? const {};
    } on MissingPluginException {
      return const {};
    }
  }

  Future<ReelGuardSettings> getSettings() async {
    try {
      final map = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'getSettings',
      );
      if (map == null) return ReelGuardSettings();
      return ReelGuardSettings.fromMap(map);
    } on MissingPluginException {
      return ReelGuardSettings();
    }
  }

  Future<ReelGuardSettings> saveSettings(ReelGuardSettings settings) async {
    try {
      final map = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'saveSettings',
        settings.toMap(),
      );
      if (map == null) return settings;
      return ReelGuardSettings.fromMap(map);
    } on MissingPluginException {
      return settings;
    }
  }

  Future<DailyStats> getStats() async {
    try {
      final map = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'getStats',
      );
      if (map == null) return DailyStats.empty();
      return DailyStats.fromMap(map);
    } on MissingPluginException {
      return DailyStats.empty();
    }
  }

  Future<DailyStats> resetTodayStats() async {
    try {
      final map = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'resetTodayStats',
      );
      if (map == null) return DailyStats.empty();
      return DailyStats.fromMap(map);
    } on MissingPluginException {
      return DailyStats.empty();
    }
  }

  Future<bool> testAlert() async {
    try {
      return await _methodChannel.invokeMethod<bool>('testAlert') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> previewOverlay() async {
    try {
      return await _methodChannel.invokeMethod<bool>('previewOverlay') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Map<String, dynamic>?> simulateReel(String packageName) async {
    try {
      final result = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
        'simulateReel',
        {'packageName': packageName},
      );
      if (result == null) return null;
      return Map<String, dynamic>.from(result);
    } on MissingPluginException {
      return null;
    }
  }

  Stream<Map<String, dynamic>> liveEvents() {
    try {
      return _eventChannel.receiveBroadcastStream().map((event) {
        if (event is Map) {
          return Map<String, dynamic>.from(event);
        }
        return <String, dynamic>{};
      });
    } on MissingPluginException {
      return const Stream.empty();
    }
  }
}
