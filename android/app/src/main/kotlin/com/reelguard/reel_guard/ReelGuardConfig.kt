package com.reelguard.reel_guard

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

data class SocialAppSpec(
    val packageName: String,
    val displayName: String,
    val shortLabel: String,
    val accentColor: Int,
)

object SupportedSocialApps {
    val all: List<SocialAppSpec> = listOf(
        SocialAppSpec("com.instagram.android", "Instagram", "IG Reels", 0xFFE1306C.toInt()),
        SocialAppSpec("com.google.android.youtube", "YouTube", "YT Shorts", 0xFFFF0033.toInt()),
        SocialAppSpec("com.zhiliaoapp.musically", "TikTok", "TikTok", 0xFF00F2EA.toInt()),
        SocialAppSpec("com.ss.android.ugc.trill", "TikTok", "TikTok", 0xFF00F2EA.toInt()),
        SocialAppSpec("com.facebook.katana", "Facebook", "FB Reels", 0xFF1877F2.toInt()),
        SocialAppSpec("com.facebook.lite", "Facebook Lite", "FB Reels", 0xFF1877F2.toInt()),
        SocialAppSpec("com.snapchat.android", "Snapchat", "Spotlight", 0xFFFFFC00.toInt()),
        SocialAppSpec("com.twitter.android", "X", "X Video", 0xFF1DA1F2.toInt()),
    )

    val defaultEnabledPackages: Set<String> = all.map { it.packageName }.toSet()

    fun findByPackage(packageName: String?): SocialAppSpec? {
        if (packageName == null) return null
        return all.firstOrNull { it.packageName == packageName }
    }
}

enum class BlockReason(val code: String) {
    SCHEDULE_WINDOW("schedule_window"),
    DAILY_TIME_LIMIT("daily_time_limit"),
    REEL_LIMIT_REACHED("reel_limit_reached"),
}

data class ReelGuardSettings(
    val blockingEnabled: Boolean = true,
    val blockMode: String = "reels_only", // "reels_only" or "entire_app"
    val scheduleEnabled: Boolean = false,
    val scheduleStartMinutes: Int = 9 * 60, // 09:00
    val scheduleEndMinutes: Int = 17 * 60,  // 17:00
    val dailyTimeLimitEnabled: Boolean = true,
    val dailyTimeLimitMinutes: Int = 30,
    val activeDays: Set<Int> = setOf(1, 2, 3, 4, 5), // ISO 1=Mon .. 7=Sun
    val dailyReelLimit: Int = 20,
    val autoBlockOnReelLimit: Boolean = true,
    val warningEnabled: Boolean = true,
    val warningBeforeCount: Int = 5,
    val soundEnabled: Boolean = true,
    val soundStyle: String = "chime", // "chime", "beep", "alarm"
    val vibrationEnabled: Boolean = true,
    val vibrationStyle: String = "pulse", // "gentle", "pulse", "strong"
    val overlayEnabled: Boolean = true,
    val enabledPackages: Set<String> = SupportedSocialApps.defaultEnabledPackages,
) {
    fun toMap(): Map<String, Any> = mapOf(
        "blockingEnabled" to blockingEnabled,
        "blockMode" to blockMode,
        "scheduleEnabled" to scheduleEnabled,
        "scheduleStartMinutes" to scheduleStartMinutes,
        "scheduleEndMinutes" to scheduleEndMinutes,
        "dailyTimeLimitEnabled" to dailyTimeLimitEnabled,
        "dailyTimeLimitMinutes" to dailyTimeLimitMinutes,
        "activeDays" to activeDays.sorted(),
        "dailyReelLimit" to dailyReelLimit,
        "autoBlockOnReelLimit" to autoBlockOnReelLimit,
        "warningEnabled" to warningEnabled,
        "warningBeforeCount" to warningBeforeCount,
        "soundEnabled" to soundEnabled,
        "soundStyle" to soundStyle,
        "vibrationEnabled" to vibrationEnabled,
        "vibrationStyle" to vibrationStyle,
        "overlayEnabled" to overlayEnabled,
        "enabledPackages" to enabledPackages.sorted(),
    )

    fun toJson(): JSONObject = JSONObject().apply {
        put("blockingEnabled", blockingEnabled)
        put("blockMode", blockMode)
        put("scheduleEnabled", scheduleEnabled)
        put("scheduleStartMinutes", scheduleStartMinutes)
        put("scheduleEndMinutes", scheduleEndMinutes)
        put("dailyTimeLimitEnabled", dailyTimeLimitEnabled)
        put("dailyTimeLimitMinutes", dailyTimeLimitMinutes)
        put("activeDays", JSONArray(activeDays.sorted()))
        put("dailyReelLimit", dailyReelLimit)
        put("autoBlockOnReelLimit", autoBlockOnReelLimit)
        put("warningEnabled", warningEnabled)
        put("warningBeforeCount", warningBeforeCount)
        put("soundEnabled", soundEnabled)
        put("soundStyle", soundStyle)
        put("vibrationEnabled", vibrationEnabled)
        put("vibrationStyle", vibrationStyle)
        put("overlayEnabled", overlayEnabled)
        put("enabledPackages", JSONArray(enabledPackages.sorted()))
    }

    fun isDayActive(calendar: Calendar = Calendar.getInstance()): Boolean {
        val isoDay = when (calendar.get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> 1
            Calendar.TUESDAY -> 2
            Calendar.WEDNESDAY -> 3
            Calendar.THURSDAY -> 4
            Calendar.FRIDAY -> 5
            Calendar.SATURDAY -> 6
            Calendar.SUNDAY -> 7
            else -> 1
        }
        return activeDays.contains(isoDay)
    }

    fun isWithinScheduleWindow(calendar: Calendar = Calendar.getInstance()): Boolean {
        if (!scheduleEnabled) return false
        val nowMinutes = calendar.get(Calendar.HOUR_OF_DAY) * 60 + calendar.get(Calendar.MINUTE)
        return if (scheduleStartMinutes == scheduleEndMinutes) {
            true // 24-hour block window
        } else if (scheduleStartMinutes < scheduleEndMinutes) {
            nowMinutes in scheduleStartMinutes until scheduleEndMinutes
        } else {
            // Overnight wrap-around (e.g., 22:00 -> 07:00)
            nowMinutes >= scheduleStartMinutes || nowMinutes < scheduleEndMinutes
        }
    }

    fun evaluateBlockReason(
        stats: DailyStats,
        calendar: Calendar = Calendar.getInstance(),
    ): BlockReason? {
        if (!blockingEnabled) return null
        if (!isDayActive(calendar)) return null

        if (isWithinScheduleWindow(calendar)) {
            return BlockReason.SCHEDULE_WINDOW
        }
        if (dailyTimeLimitEnabled && stats.watchSeconds >= dailyTimeLimitMinutes * 60) {
            return BlockReason.DAILY_TIME_LIMIT
        }
        if (autoBlockOnReelLimit && dailyReelLimit > 0 && stats.totalReels >= dailyReelLimit) {
            return BlockReason.REEL_LIMIT_REACHED
        }
        return null
    }

    fun isApproachingLimit(totalReels: Int): Boolean {
        if (!warningEnabled || dailyReelLimit <= 0) return false
        val remaining = dailyReelLimit - totalReels
        return remaining in 1..warningBeforeCount
    }

    fun formatScheduleWindow(): String {
        return "${formatMinutes(scheduleStartMinutes)} – ${formatMinutes(scheduleEndMinutes)}"
    }

    companion object {
        fun formatMinutes(totalMinutes: Int): String {
            val clamped = ((totalMinutes % 1440) + 1440) % 1440
            val hours = clamped / 60
            val mins = clamped % 60
            return String.format(Locale.US, "%02d:%02d", hours, mins)
        }

        fun fromMap(map: Map<String, Any?>): ReelGuardSettings {
            val defaults = ReelGuardSettings()
            val daysRaw = (map["activeDays"] as? List<*>)?.mapNotNull { (it as? Number)?.toInt() }?.toSet()
            val pkgsRaw = (map["enabledPackages"] as? List<*>)?.mapNotNull { it as? String }?.toSet()
            return ReelGuardSettings(
                blockingEnabled = (map["blockingEnabled"] as? Boolean) ?: defaults.blockingEnabled,
                blockMode = (map["blockMode"] as? String) ?: defaults.blockMode,
                scheduleEnabled = (map["scheduleEnabled"] as? Boolean) ?: defaults.scheduleEnabled,
                scheduleStartMinutes = (map["scheduleStartMinutes"] as? Number)?.toInt() ?: defaults.scheduleStartMinutes,
                scheduleEndMinutes = (map["scheduleEndMinutes"] as? Number)?.toInt() ?: defaults.scheduleEndMinutes,
                dailyTimeLimitEnabled = (map["dailyTimeLimitEnabled"] as? Boolean) ?: defaults.dailyTimeLimitEnabled,
                dailyTimeLimitMinutes = (map["dailyTimeLimitMinutes"] as? Number)?.toInt() ?: defaults.dailyTimeLimitMinutes,
                activeDays = daysRaw ?: defaults.activeDays,
                dailyReelLimit = (map["dailyReelLimit"] as? Number)?.toInt() ?: defaults.dailyReelLimit,
                autoBlockOnReelLimit = (map["autoBlockOnReelLimit"] as? Boolean) ?: defaults.autoBlockOnReelLimit,
                warningEnabled = (map["warningEnabled"] as? Boolean) ?: defaults.warningEnabled,
                warningBeforeCount = (map["warningBeforeCount"] as? Number)?.toInt() ?: defaults.warningBeforeCount,
                soundEnabled = (map["soundEnabled"] as? Boolean) ?: defaults.soundEnabled,
                soundStyle = (map["soundStyle"] as? String) ?: defaults.soundStyle,
                vibrationEnabled = (map["vibrationEnabled"] as? Boolean) ?: defaults.vibrationEnabled,
                vibrationStyle = (map["vibrationStyle"] as? String) ?: defaults.vibrationStyle,
                overlayEnabled = (map["overlayEnabled"] as? Boolean) ?: defaults.overlayEnabled,
                enabledPackages = pkgsRaw ?: defaults.enabledPackages,
            )
        }

        fun fromJson(json: JSONObject): ReelGuardSettings {
            val defaults = ReelGuardSettings()
            val daysSet = mutableSetOf<Int>()
            val daysArr = json.optJSONArray("activeDays")
            if (daysArr != null) {
                for (i in 0 until daysArr.length()) {
                    daysSet.add(daysArr.optInt(i))
                }
            }
            val pkgsSet = mutableSetOf<String>()
            val pkgsArr = json.optJSONArray("enabledPackages")
            if (pkgsArr != null) {
                for (i in 0 until pkgsArr.length()) {
                    val pkg = pkgsArr.optString(i)
                    if (pkg.isNotEmpty()) pkgsSet.add(pkg)
                }
            }
            return ReelGuardSettings(
                blockingEnabled = json.optBoolean("blockingEnabled", defaults.blockingEnabled),
                blockMode = json.optString("blockMode", defaults.blockMode),
                scheduleEnabled = json.optBoolean("scheduleEnabled", defaults.scheduleEnabled),
                scheduleStartMinutes = json.optInt("scheduleStartMinutes", defaults.scheduleStartMinutes),
                scheduleEndMinutes = json.optInt("scheduleEndMinutes", defaults.scheduleEndMinutes),
                dailyTimeLimitEnabled = json.optBoolean("dailyTimeLimitEnabled", defaults.dailyTimeLimitEnabled),
                dailyTimeLimitMinutes = json.optInt("dailyTimeLimitMinutes", defaults.dailyTimeLimitMinutes),
                activeDays = if (daysArr != null) daysSet else defaults.activeDays,
                dailyReelLimit = json.optInt("dailyReelLimit", defaults.dailyReelLimit),
                autoBlockOnReelLimit = json.optBoolean("autoBlockOnReelLimit", defaults.autoBlockOnReelLimit),
                warningEnabled = json.optBoolean("warningEnabled", defaults.warningEnabled),
                warningBeforeCount = json.optInt("warningBeforeCount", defaults.warningBeforeCount),
                soundEnabled = json.optBoolean("soundEnabled", defaults.soundEnabled),
                soundStyle = json.optString("soundStyle", defaults.soundStyle),
                vibrationEnabled = json.optBoolean("vibrationEnabled", defaults.vibrationEnabled),
                vibrationStyle = json.optString("vibrationStyle", defaults.vibrationStyle),
                overlayEnabled = json.optBoolean("overlayEnabled", defaults.overlayEnabled),
                enabledPackages = if (pkgsArr != null) pkgsSet else defaults.enabledPackages,
            )
        }
    }
}

data class DailyHistoryEntry(
    val dateKey: String,
    val totalReels: Int,
    val watchSeconds: Int,
) {
    fun toMap(): Map<String, Any> = mapOf(
        "dateKey" to dateKey,
        "totalReels" to totalReels,
        "watchSeconds" to watchSeconds,
    )

    fun toJson(): JSONObject = JSONObject().apply {
        put("dateKey", dateKey)
        put("totalReels", totalReels)
        put("watchSeconds", watchSeconds)
    }

    companion object {
        fun fromJson(json: JSONObject): DailyHistoryEntry = DailyHistoryEntry(
            dateKey = json.optString("dateKey", ""),
            totalReels = json.optInt("totalReels", 0),
            watchSeconds = json.optInt("watchSeconds", 0),
        )
    }
}

data class DailyStats(
    val dateKey: String,
    val totalReels: Int = 0,
    val watchSeconds: Int = 0,
    val perAppReels: Map<String, Int> = emptyMap(),
    val lastDetectedPackage: String? = null,
    val history: List<DailyHistoryEntry> = emptyList(),
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "dateKey" to dateKey,
        "totalReels" to totalReels,
        "watchSeconds" to watchSeconds,
        "perAppReels" to perAppReels,
        "lastDetectedPackage" to lastDetectedPackage,
        "history" to history.map { it.toMap() },
    )

    fun toJson(): JSONObject = JSONObject().apply {
        put("dateKey", dateKey)
        put("totalReels", totalReels)
        put("watchSeconds", watchSeconds)
        val perAppObj = JSONObject()
        perAppReels.forEach { (k, v) -> perAppObj.put(k, v) }
        put("perAppReels", perAppObj)
        if (lastDetectedPackage != null) {
            put("lastDetectedPackage", lastDetectedPackage)
        }
        val histArr = JSONArray()
        history.forEach { histArr.put(it.toJson()) }
        put("history", histArr)
    }

    companion object {
        fun fromJson(json: JSONObject, fallbackDate: String): DailyStats {
            val perApp = mutableMapOf<String, Int>()
            val perAppObj = json.optJSONObject("perAppReels")
            if (perAppObj != null) {
                val keys = perAppObj.keys()
                while (keys.hasNext()) {
                    val key = keys.next()
                    perApp[key] = perAppObj.optInt(key, 0)
                }
            }
            val hist = mutableListOf<DailyHistoryEntry>()
            val histArr = json.optJSONArray("history")
            if (histArr != null) {
                for (i in 0 until histArr.length()) {
                    val item = histArr.optJSONObject(i)
                    if (item != null) hist.add(DailyHistoryEntry.fromJson(item))
                }
            }
            return DailyStats(
                dateKey = json.optString("dateKey", fallbackDate),
                totalReels = json.optInt("totalReels", 0),
                watchSeconds = json.optInt("watchSeconds", 0),
                perAppReels = perApp,
                lastDetectedPackage = json.optString("lastDetectedPackage", "").ifEmpty { null },
                history = hist,
            )
        }
    }
}

class ReelGuardStorage(context: Context) {
    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    @Synchronized
    fun loadSettings(): ReelGuardSettings {
        val raw = prefs.getString(KEY_SETTINGS, null) ?: return ReelGuardSettings()
        return try {
            ReelGuardSettings.fromJson(JSONObject(raw))
        } catch (_: Exception) {
            ReelGuardSettings()
        }
    }

    @Synchronized
    fun saveSettings(settings: ReelGuardSettings) {
        prefs.edit().putString(KEY_SETTINGS, settings.toJson().toString()).apply()
    }

    @Synchronized
    fun loadTodayStats(): DailyStats {
        val today = todayDateKey()
        val raw = prefs.getString(KEY_STATS, null)
        if (raw == null) {
            return DailyStats(dateKey = today)
        }
        val loaded = try {
            DailyStats.fromJson(JSONObject(raw), today)
        } catch (_: Exception) {
            return DailyStats(dateKey = today)
        }

        if (loaded.dateKey == today) {
            return loaded
        }

        // Day rolled over: archive previous day into 7-day history and reset today's counters.
        val updatedHistory = (loaded.history + DailyHistoryEntry(
            dateKey = loaded.dateKey,
            totalReels = loaded.totalReels,
            watchSeconds = loaded.watchSeconds,
        )).takeLast(7)

        val rolled = DailyStats(
            dateKey = today,
            totalReels = 0,
            watchSeconds = 0,
            perAppReels = emptyMap(),
            lastDetectedPackage = null,
            history = updatedHistory,
        )
        saveStats(rolled)
        return rolled
    }

    @Synchronized
    fun saveStats(stats: DailyStats) {
        prefs.edit().putString(KEY_STATS, stats.toJson().toString()).apply()
    }

    @Synchronized
    fun incrementReel(packageName: String): DailyStats {
        val current = loadTodayStats()
        val updatedPerApp = current.perAppReels.toMutableMap()
        updatedPerApp[packageName] = (updatedPerApp[packageName] ?: 0) + 1
        val next = current.copy(
            totalReels = current.totalReels + 1,
            perAppReels = updatedPerApp,
            lastDetectedPackage = packageName,
        )
        saveStats(next)
        return next
    }

    @Synchronized
    fun addWatchSeconds(deltaSeconds: Int): DailyStats {
        val current = loadTodayStats()
        val next = current.copy(watchSeconds = current.watchSeconds + deltaSeconds)
        saveStats(next)
        return next
    }

    @Synchronized
    fun resetTodayStats(): DailyStats {
        val current = loadTodayStats()
        val cleared = current.copy(
            totalReels = 0,
            watchSeconds = 0,
            perAppReels = emptyMap(),
            lastDetectedPackage = null,
        )
        saveStats(cleared)
        return cleared
    }

    companion object {
        private const val PREFS_NAME = "reel_guard_prefs"
        private const val KEY_SETTINGS = "settings_json"
        private const val KEY_STATS = "stats_json"

        fun todayDateKey(): String {
            val formatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            return formatter.format(Date())
        }
    }
}
