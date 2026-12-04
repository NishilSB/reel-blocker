package com.reelguard.reel_guard

import android.accessibilityservice.AccessibilityService
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent

/**
 * Core background AccessibilityService that:
 *  - Auto-detects monitored social media apps (Instagram, YouTube, TikTok, Facebook, Snapchat, X)
 *  - Counts individual Reels/Shorts watched
 *  - Shows a single live floating reel counter overlay on top (and clears it immediately on exit)
 *  - Fires sound & vibration alerts when approaching or reaching the configured reel limit
 *  - Enforces daily schedule windows, weekday selection, daily watch timer, and reel count blocks
 */
class ReelAccessibilityService : AccessibilityService() {

    private lateinit var storage: ReelGuardStorage
    private lateinit var alertController: AlertController
    private lateinit var overlayController: OverlayController
    private val detector = ReelDetector()

    private val mainHandler = Handler(Looper.getMainLooper())
    private var currentMonitoredApp: SocialAppSpec? = null
    private var isActivelyWatchingReels: Boolean = false
    private var lastBlockActionMs: Long = 0L

    private val watchTimerRunnable = object : Runnable {
        override fun run() {
            if (!isActivelyWatchingReels) return
            val app = currentMonitoredApp ?: return

            // Failsafe: verify the foreground window is still the monitored app
            // (handles OEM launchers/gesture navigation that suppress window-state events)
            val activeRootPkg = rootInActiveWindow?.packageName?.toString()
            if (
                activeRootPkg != null &&
                activeRootPkg != app.packageName &&
                !isTransientSystemPackage(activeRootPkg)
            ) {
                stopWatchingSession()
                return
            }

            val settings = storage.loadSettings()
            val stats = storage.addWatchSeconds(1)

            // Emit periodic tick every 5 seconds so Flutter UI stays fresh without flooding
            if (stats.watchSeconds % 5 == 0) {
                emitLiveUpdate(stats, app.packageName, blockedReason = null)
            }

            // Re-evaluate blocking rules (catches daily watch timer expiry or schedule window start mid-session)
            val blockReason = settings.evaluateBlockReason(stats)
            if (blockReason != null) {
                enforceBlock(app, blockReason, settings, stats)
                return
            }

            mainHandler.postDelayed(this, 1000L)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        storage = ReelGuardStorage(applicationContext)
        alertController = AlertController(applicationContext)
        overlayController = OverlayController.getInstance(applicationContext)
        isServiceConnected = true
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString() ?: return

        // Ignore transient system UI (volume slider, status bar, notification shade, keyboard)
        if (isTransientSystemPackage(pkg)) return

        // User switched to our own app
        if (pkg == applicationContext.packageName) {
            stopWatchingSession()
            return
        }

        val settings = storage.loadSettings()
        val appSpec = SupportedSocialApps.findByPackage(pkg)

        if (appSpec == null || !settings.enabledPackages.contains(pkg)) {
            // Clear overlays immediately whenever any non-monitored app/launcher takes focus
            val activeRootPkg = rootInActiveWindow?.packageName?.toString()
            if (
                event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
                (activeRootPkg != null && activeRootPkg != currentMonitoredApp?.packageName && !isTransientSystemPackage(activeRootPkg))
            ) {
                stopWatchingSession()
            }
            return
        }

        currentMonitoredApp = appSpec
        val currentStats = storage.loadTodayStats()

        // If configured to block the ENTIRE app and blocking is active right now, block immediately
        if (settings.blockMode == "entire_app") {
            val blockReason = settings.evaluateBlockReason(currentStats)
            if (blockReason != null) {
                enforceBlock(appSpec, blockReason, settings, currentStats)
                return
            }
        }

        val detection = detector.processEvent(pkg, event, rootInActiveWindow)
        if (!detection.isInReelsFeed) {
            pauseReelsSession()
            return
        }

        // Check if already blocked BEFORE incrementing or showing the counter pill
        val preBlockReason = settings.evaluateBlockReason(currentStats)
        if (preBlockReason != null) {
            emitLiveUpdate(currentStats, pkg, preBlockReason.code)
            enforceBlock(appSpec, preBlockReason, settings, currentStats)
            return
        }

        // User is actively inside Reels / Shorts / Spotlight!
        startWatchTimerIfNeeded()

        val updatedStats = if (detection.isNewReel) {
            storage.incrementReel(pkg)
        } else {
            currentStats
        }

        // Check whether this reel just crossed a blocking threshold BEFORE drawing/updating the counter
        val postBlockReason = settings.evaluateBlockReason(updatedStats)
        if (postBlockReason != null) {
            emitLiveUpdate(updatedStats, pkg, postBlockReason.code)
            enforceBlock(appSpec, postBlockReason, settings, updatedStats)
            return
        }

        if (settings.overlayEnabled) {
            overlayController.showOrUpdateCounter(
                appLabel = appSpec.shortLabel,
                totalReels = updatedStats.totalReels,
                dailyLimit = settings.dailyReelLimit,
                warningBeforeCount = settings.warningBeforeCount,
                warningEnabled = settings.warningEnabled,
                accentColor = appSpec.accentColor,
            )
        } else {
            overlayController.hideCounter()
        }

        // Handle approaching limit sound + vibration warning when a new reel is counted
        if (detection.isNewReel) {
            if (settings.isApproachingLimit(updatedStats.totalReels)) {
                alertController.triggerApproachingAlert(settings)
            } else if (
                settings.warningEnabled &&
                settings.dailyReelLimit > 0 &&
                updatedStats.totalReels >= settings.dailyReelLimit
            ) {
                // Even if auto-block is off or today isn't a blocking day, still alert when hitting/passing limit
                alertController.triggerLimitReachedAlert(settings)
            }
            emitLiveUpdate(updatedStats, pkg, blockedReason = null)
        }
    }

    private fun enforceBlock(
        app: SocialAppSpec,
        reason: BlockReason,
        settings: ReelGuardSettings,
        stats: DailyStats,
    ) {
        // Always stop watching timer & clear the counter pill immediately, even during cooldown
        pauseReelsSession()

        val now = System.currentTimeMillis()
        if (now - lastBlockActionMs < BLOCK_COOLDOWN_MS) return
        lastBlockActionMs = now

        alertController.triggerLimitReachedAlert(settings)

        val navigateAway = {
            if (settings.blockMode == "reels_only") {
                performGlobalAction(GLOBAL_ACTION_BACK)
            } else {
                performGlobalAction(GLOBAL_ACTION_HOME)
            }
            Unit
        }

        if (overlayController.canDrawOverlays()) {
            overlayController.showBlocker(
                appName = app.displayName,
                reason = reason,
                settings = settings,
                stats = stats,
                onDismissAction = navigateAway,
            )
        } else {
            // Even without overlay permission, still navigate the user out of Reels / the app
            navigateAway()
        }
    }

    private fun isTransientSystemPackage(pkg: String): Boolean {
        return pkg == "com.android.systemui" ||
            pkg == "android" ||
            pkg.contains("inputmethod") ||
            pkg.contains("keyboard") ||
            pkg.contains("gboard")
    }

    private fun startWatchTimerIfNeeded() {
        if (!isActivelyWatchingReels) {
            isActivelyWatchingReels = true
            mainHandler.removeCallbacks(watchTimerRunnable)
            mainHandler.postDelayed(watchTimerRunnable, 1000L)
        }
    }

    private fun pauseReelsSession() {
        isActivelyWatchingReels = false
        mainHandler.removeCallbacks(watchTimerRunnable)
        overlayController.hideCounter()
    }

    private fun stopWatchingSession() {
        isActivelyWatchingReels = false
        currentMonitoredApp = null
        detector.resetSession()
        mainHandler.removeCallbacks(watchTimerRunnable)
        overlayController.hideAll()
    }

    private fun emitLiveUpdate(
        stats: DailyStats,
        activePackage: String?,
        blockedReason: String?,
    ) {
        ReelEventBus.emit(
            mapOf(
                "type" to "stats_update",
                "stats" to stats.toMap(),
                "activePackage" to activePackage,
                "blockedReason" to blockedReason,
            )
        )
    }

    override fun onInterrupt() {
        stopWatchingSession()
    }

    override fun onDestroy() {
        isServiceConnected = false
        stopWatchingSession()
        super.onDestroy()
    }

    companion object {
        private const val BLOCK_COOLDOWN_MS = 2500L

        @Volatile
        var isServiceConnected: Boolean = false
            private set
    }
}
