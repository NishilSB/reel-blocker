import 'package:material_ui/material_ui.dart';

enum BlockMode {
  reelsOnly('reels_only', 'Block Reels Only', 'Keeps DMs & normal feeds open'),
  entireApp('entire_app', 'Block Entire App', 'Exits the social app completely');

  const BlockMode(this.wireValue, this.label, this.subtitle);
  final String wireValue;
  final String label;
  final String subtitle;

  static BlockMode fromWire(String? value) {
    return BlockMode.values.firstWhere(
      (mode) => mode.wireValue == value,
      orElse: () => BlockMode.reelsOnly,
    );
  }
}

enum SoundStyle {
  chime('chime', 'Chime'),
  beep('beep', 'Quick Beep'),
  alarm('alarm', 'Urgent Alarm');

  const SoundStyle(this.wireValue, this.label);
  final String wireValue;
  final String label;

  static SoundStyle fromWire(String? value) {
    return SoundStyle.values.firstWhere(
      (style) => style.wireValue == value,
      orElse: () => SoundStyle.chime,
    );
  }
}

enum VibrationStyle {
  gentle('gentle', 'Gentle'),
  pulse('pulse', 'Double Pulse'),
  strong('strong', 'Strong');

  const VibrationStyle(this.wireValue, this.label);
  final String wireValue;
  final String label;

  static VibrationStyle fromWire(String? value) {
    return VibrationStyle.values.firstWhere(
      (style) => style.wireValue == value,
      orElse: () => VibrationStyle.pulse,
    );
  }
}

class SocialAppMeta {
  const SocialAppMeta({
    required this.id,
    required this.displayName,
    required this.shortLabel,
    required this.packages,
    required this.color,
    required this.icon,
  });

  final String id;
  final String displayName;
  final String shortLabel;
  final List<String> packages;
  final Color color;
  final IconData icon;

  String get primaryPackage => packages.first;

  static const List<SocialAppMeta> supportedApps = [
    SocialAppMeta(
      id: 'instagram',
      displayName: 'Instagram',
      shortLabel: 'IG Reels',
      packages: ['com.instagram.android'],
      color: Color(0xFFE1306C),
      icon: Icons.camera_alt_rounded,
    ),
    SocialAppMeta(
      id: 'youtube',
      displayName: 'YouTube Shorts',
      shortLabel: 'YT Shorts',
      packages: ['com.google.android.youtube'],
      color: Color(0xFFFF0033),
      icon: Icons.play_circle_fill_rounded,
    ),
    SocialAppMeta(
      id: 'tiktok',
      displayName: 'TikTok',
      shortLabel: 'TikTok',
      packages: ['com.zhiliaoapp.musically', 'com.ss.android.ugc.trill'],
      color: Color(0xFF00F2EA),
      icon: Icons.music_note_rounded,
    ),
    SocialAppMeta(
      id: 'facebook',
      displayName: 'Facebook Reels',
      shortLabel: 'FB Reels',
      packages: ['com.facebook.katana', 'com.facebook.lite'],
      color: Color(0xFF1877F2),
      icon: Icons.ondemand_video_rounded,
    ),
    SocialAppMeta(
      id: 'snapchat',
      displayName: 'Snapchat Spotlight',
      shortLabel: 'Spotlight',
      packages: ['com.snapchat.android'],
      color: Color(0xFFFACC15),
      icon: Icons.bolt_rounded,
    ),
    SocialAppMeta(
      id: 'x',
      displayName: 'X (Twitter) Video',
      shortLabel: 'X Video',
      packages: ['com.twitter.android'],
      color: Color(0xFF38BDF8),
      icon: Icons.smart_display_rounded,
    ),
  ];

  static Set<String> get allPackageNames =>
      supportedApps.expand((app) => app.packages).toSet();

  static SocialAppMeta? findByPackage(String packageName) {
    for (final app in supportedApps) {
      if (app.packages.contains(packageName)) return app;
    }
    return null;
  }
}

class ReelGuardSettings {
  ReelGuardSettings({
    this.blockingEnabled = true,
    this.blockMode = BlockMode.reelsOnly,
    this.scheduleEnabled = false,
    this.scheduleStartMinutes = 9 * 60,
    this.scheduleEndMinutes = 17 * 60,
    this.dailyTimeLimitEnabled = true,
    this.dailyTimeLimitMinutes = 30,
    Set<int>? activeDays,
    this.dailyReelLimit = 20,
    this.autoBlockOnReelLimit = true,
    this.warningEnabled = true,
    this.warningBeforeCount = 5,
    this.soundEnabled = true,
    this.soundStyle = SoundStyle.chime,
    this.vibrationEnabled = true,
    this.vibrationStyle = VibrationStyle.pulse,
    this.overlayEnabled = true,
    Set<String>? enabledPackages,
  }) : activeDays = activeDays ?? const {1, 2, 3, 4, 5},
       enabledPackages = enabledPackages ?? SocialAppMeta.allPackageNames;

  final bool blockingEnabled;
  final BlockMode blockMode;
  final bool scheduleEnabled;
  final int scheduleStartMinutes;
  final int scheduleEndMinutes;
  final bool dailyTimeLimitEnabled;
  final int dailyTimeLimitMinutes;
  final Set<int> activeDays; // ISO 1=Mon .. 7=Sun
  final int dailyReelLimit;
  final bool autoBlockOnReelLimit;
  final bool warningEnabled;
  final int warningBeforeCount;
  final bool soundEnabled;
  final SoundStyle soundStyle;
  final bool vibrationEnabled;
  final VibrationStyle vibrationStyle;
  final bool overlayEnabled;
  final Set<String> enabledPackages;

  ReelGuardSettings copyWith({
    bool? blockingEnabled,
    BlockMode? blockMode,
    bool? scheduleEnabled,
    int? scheduleStartMinutes,
    int? scheduleEndMinutes,
    bool? dailyTimeLimitEnabled,
    int? dailyTimeLimitMinutes,
    Set<int>? activeDays,
    int? dailyReelLimit,
    bool? autoBlockOnReelLimit,
    bool? warningEnabled,
    int? warningBeforeCount,
    bool? soundEnabled,
    SoundStyle? soundStyle,
    bool? vibrationEnabled,
    VibrationStyle? vibrationStyle,
    bool? overlayEnabled,
    Set<String>? enabledPackages,
  }) {
    return ReelGuardSettings(
      blockingEnabled: blockingEnabled ?? this.blockingEnabled,
      blockMode: blockMode ?? this.blockMode,
      scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
      scheduleStartMinutes: scheduleStartMinutes ?? this.scheduleStartMinutes,
      scheduleEndMinutes: scheduleEndMinutes ?? this.scheduleEndMinutes,
      dailyTimeLimitEnabled:
          dailyTimeLimitEnabled ?? this.dailyTimeLimitEnabled,
      dailyTimeLimitMinutes:
          dailyTimeLimitMinutes ?? this.dailyTimeLimitMinutes,
      activeDays: activeDays ?? this.activeDays,
      dailyReelLimit: dailyReelLimit ?? this.dailyReelLimit,
      autoBlockOnReelLimit: autoBlockOnReelLimit ?? this.autoBlockOnReelLimit,
      warningEnabled: warningEnabled ?? this.warningEnabled,
      warningBeforeCount: warningBeforeCount ?? this.warningBeforeCount,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      soundStyle: soundStyle ?? this.soundStyle,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      vibrationStyle: vibrationStyle ?? this.vibrationStyle,
      overlayEnabled: overlayEnabled ?? this.overlayEnabled,
      enabledPackages: enabledPackages ?? this.enabledPackages,
    );
  }

  Map<String, dynamic> toMap() => {
    'blockingEnabled': blockingEnabled,
    'blockMode': blockMode.wireValue,
    'scheduleEnabled': scheduleEnabled,
    'scheduleStartMinutes': scheduleStartMinutes,
    'scheduleEndMinutes': scheduleEndMinutes,
    'dailyTimeLimitEnabled': dailyTimeLimitEnabled,
    'dailyTimeLimitMinutes': dailyTimeLimitMinutes,
    'activeDays': activeDays.toList()..sort(),
    'dailyReelLimit': dailyReelLimit,
    'autoBlockOnReelLimit': autoBlockOnReelLimit,
    'warningEnabled': warningEnabled,
    'warningBeforeCount': warningBeforeCount,
    'soundEnabled': soundEnabled,
    'soundStyle': soundStyle.wireValue,
    'vibrationEnabled': vibrationEnabled,
    'vibrationStyle': vibrationStyle.wireValue,
    'overlayEnabled': overlayEnabled,
    'enabledPackages': enabledPackages.toList()..sort(),
  };

  factory ReelGuardSettings.fromMap(Map<dynamic, dynamic> map) {
    final daysList = (map['activeDays'] as List?)
        ?.map((e) => (e as num).toInt())
        .toSet();
    final pkgsList = (map['enabledPackages'] as List?)
        ?.map((e) => e.toString())
        .toSet();
    return ReelGuardSettings(
      blockingEnabled: map['blockingEnabled'] as bool? ?? true,
      blockMode: BlockMode.fromWire(map['blockMode'] as String?),
      scheduleEnabled: map['scheduleEnabled'] as bool? ?? false,
      scheduleStartMinutes:
          (map['scheduleStartMinutes'] as num?)?.toInt() ?? 9 * 60,
      scheduleEndMinutes:
          (map['scheduleEndMinutes'] as num?)?.toInt() ?? 17 * 60,
      dailyTimeLimitEnabled: map['dailyTimeLimitEnabled'] as bool? ?? true,
      dailyTimeLimitMinutes:
          (map['dailyTimeLimitMinutes'] as num?)?.toInt() ?? 30,
      activeDays: daysList ?? const {1, 2, 3, 4, 5},
      dailyReelLimit: (map['dailyReelLimit'] as num?)?.toInt() ?? 20,
      autoBlockOnReelLimit: map['autoBlockOnReelLimit'] as bool? ?? true,
      warningEnabled: map['warningEnabled'] as bool? ?? true,
      warningBeforeCount: (map['warningBeforeCount'] as num?)?.toInt() ?? 5,
      soundEnabled: map['soundEnabled'] as bool? ?? true,
      soundStyle: SoundStyle.fromWire(map['soundStyle'] as String?),
      vibrationEnabled: map['vibrationEnabled'] as bool? ?? true,
      vibrationStyle: VibrationStyle.fromWire(map['vibrationStyle'] as String?),
      overlayEnabled: map['overlayEnabled'] as bool? ?? true,
      enabledPackages: pkgsList ?? SocialAppMeta.allPackageNames,
    );
  }

  bool isDayActive(DateTime dateTime) => activeDays.contains(dateTime.weekday);

  bool isWithinScheduleWindow(DateTime dateTime) {
    if (!scheduleEnabled) return false;
    final nowMinutes = dateTime.hour * 60 + dateTime.minute;
    if (scheduleStartMinutes == scheduleEndMinutes) {
      return true;
    }
    if (scheduleStartMinutes < scheduleEndMinutes) {
      return nowMinutes >= scheduleStartMinutes &&
          nowMinutes < scheduleEndMinutes;
    }
    // Overnight window (e.g. 22:00 - 07:00)
    return nowMinutes >= scheduleStartMinutes ||
        nowMinutes < scheduleEndMinutes;
  }

  String? evaluateBlockReason(DailyStats stats, DateTime now) {
    if (!blockingEnabled || !isDayActive(now)) return null;
    if (isWithinScheduleWindow(now)) return 'schedule_window';
    if (dailyTimeLimitEnabled &&
        stats.watchSeconds >= dailyTimeLimitMinutes * 60) {
      return 'daily_time_limit';
    }
    if (autoBlockOnReelLimit &&
        dailyReelLimit > 0 &&
        stats.totalReels >= dailyReelLimit) {
      return 'reel_limit_reached';
    }
    return null;
  }

  bool isApproachingLimit(int totalReels) {
    if (!warningEnabled || dailyReelLimit <= 0) return false;
    final remaining = dailyReelLimit - totalReels;
    return remaining > 0 && remaining <= warningBeforeCount;
  }

  int remainingReels(int totalReels) {
    if (dailyReelLimit <= 0) return 0;
    final rem = dailyReelLimit - totalReels;
    return rem < 0 ? 0 : rem;
  }

  bool get isOvernightSchedule => scheduleEndMinutes < scheduleStartMinutes;

  bool isAppEnabled(SocialAppMeta app) =>
      app.packages.any(enabledPackages.contains);

  static String formatMinutes(int minutes) {
    final normalized = ((minutes % 1440) + 1440) % 1440;
    final h = normalized ~/ 60;
    final m = normalized % 60;
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final mm = m.toString().padLeft(2, '0');
    return '$h12:$mm $period';
  }
}

class DailyHistoryEntry {
  const DailyHistoryEntry({
    required this.dateKey,
    required this.totalReels,
    required this.watchSeconds,
  });

  final String dateKey;
  final int totalReels;
  final int watchSeconds;

  factory DailyHistoryEntry.fromMap(Map<dynamic, dynamic> map) {
    return DailyHistoryEntry(
      dateKey: map['dateKey']?.toString() ?? '',
      totalReels: (map['totalReels'] as num?)?.toInt() ?? 0,
      watchSeconds: (map['watchSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class DailyStats {
  const DailyStats({
    required this.dateKey,
    this.totalReels = 0,
    this.watchSeconds = 0,
    this.perAppReels = const {},
    this.lastDetectedPackage,
    this.history = const [],
  });

  final String dateKey;
  final int totalReels;
  final int watchSeconds;
  final Map<String, int> perAppReels;
  final String? lastDetectedPackage;
  final List<DailyHistoryEntry> history;

  factory DailyStats.empty() {
    final now = DateTime.now();
    final key =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return DailyStats(dateKey: key);
  }

  factory DailyStats.fromMap(Map<dynamic, dynamic> map) {
    final rawPerApp = map['perAppReels'] as Map?;
    final perApp = <String, int>{};
    rawPerApp?.forEach((key, value) {
      perApp[key.toString()] = (value as num?)?.toInt() ?? 0;
    });

    final rawHistory = map['history'] as List? ?? const [];
    final history = rawHistory
        .whereType<Map>()
        .map(DailyHistoryEntry.fromMap)
        .toList();

    return DailyStats(
      dateKey: map['dateKey']?.toString() ?? DailyStats.empty().dateKey,
      totalReels: (map['totalReels'] as num?)?.toInt() ?? 0,
      watchSeconds: (map['watchSeconds'] as num?)?.toInt() ?? 0,
      perAppReels: perApp,
      lastDetectedPackage: map['lastDetectedPackage']?.toString(),
      history: history,
    );
  }

  int countForApp(SocialAppMeta app) {
    int sum = 0;
    for (final pkg in app.packages) {
      sum += perAppReels[pkg] ?? 0;
    }
    return sum;
  }

  String get formattedWatchTime {
    final mins = watchSeconds ~/ 60;
    final secs = watchSeconds % 60;
    if (mins == 0) return '${secs}s';
    return '${mins}m ${secs}s';
  }
}

class PermissionStatus {
  const PermissionStatus({
    this.accessibilityEnabled = false,
    this.overlayEnabled = false,
  });

  final bool accessibilityEnabled;
  final bool overlayEnabled;

  bool get allGranted => accessibilityEnabled && overlayEnabled;

  factory PermissionStatus.fromMap(Map<dynamic, dynamic> map) {
    return PermissionStatus(
      accessibilityEnabled: map['accessibilityEnabled'] as bool? ?? false,
      overlayEnabled: map['overlayEnabled'] as bool? ?? false,
    );
  }
}
