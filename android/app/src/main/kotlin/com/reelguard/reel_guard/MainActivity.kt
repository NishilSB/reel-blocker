package com.reelguard.reel_guard

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private lateinit var storage: ReelGuardStorage
    private lateinit var alertController: AlertController
    private lateinit var overlayController: OverlayController

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        storage = ReelGuardStorage(applicationContext)
        alertController = AlertController(applicationContext)
        overlayController = OverlayController.getInstance(applicationContext)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        ).setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                ReelEventBus.attach(events)
            }

            override fun onCancel(arguments: Any?) {
                ReelEventBus.attach(null)
            }
        })
    }

    override fun onResume() {
        super.onResume()
        // Clear any leftover floating pill or blocker whenever the user opens ReelGuard
        if (::overlayController.isInitialized) {
            overlayController.hideAll()
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPermissions" -> {
                result.success(
                    mapOf(
                        "accessibilityEnabled" to isAccessibilityServiceEnabled(),
                        "overlayEnabled" to Settings.canDrawOverlays(this),
                    )
                )
            }
            "openAccessibilitySettings" -> {
                val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                result.success(true)
            }
            "openOverlaySettings" -> {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName"),
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                result.success(true)
            }
            "getInstalledSocialApps" -> {
                val installed = SupportedSocialApps.all
                    .filter { isPackageInstalled(it.packageName) }
                    .map { it.packageName }
                result.success(installed)
            }
            "getSettings" -> {
                result.success(storage.loadSettings().toMap())
            }
            "saveSettings" -> {
                @Suppress("UNCHECKED_CAST")
                val args = call.arguments as? Map<String, Any?> ?: emptyMap()
                val settings = ReelGuardSettings.fromMap(args)
                storage.saveSettings(settings)
                if (!settings.overlayEnabled) {
                    overlayController.hideCounter()
                }
                result.success(settings.toMap())
            }
            "getStats" -> {
                result.success(storage.loadTodayStats().toMap())
            }
            "resetTodayStats" -> {
                val cleared = storage.resetTodayStats()
                overlayController.hideAll()
                ReelEventBus.emit(
                    mapOf(
                        "type" to "stats_update",
                        "stats" to cleared.toMap(),
                    )
                )
                result.success(cleared.toMap())
            }
            "testAlert" -> {
                val settings = storage.loadSettings()
                alertController.testAlert(settings)
                result.success(true)
            }
            "previewOverlay" -> {
                if (!overlayController.canDrawOverlays()) {
                    result.success(false)
                    return
                }
                val settings = storage.loadSettings()
                val stats = storage.loadTodayStats()
                overlayController.showPreviewCounter(
                    appLabel = "IG Reels",
                    totalReels = stats.totalReels,
                    dailyLimit = settings.dailyReelLimit,
                    warningBeforeCount = settings.warningBeforeCount,
                    warningEnabled = settings.warningEnabled,
                    accentColor = 0xFFE1306C.toInt(),
                    durationMs = 5000L,
                )
                result.success(true)
            }
            "simulateReel" -> {
                val pkg = (call.arguments as? Map<*, *>)?.get("packageName") as? String
                    ?: "com.instagram.android"
                val settings = storage.loadSettings()
                val stats = storage.incrementReel(pkg)
                val blockReason = settings.evaluateBlockReason(stats)

                if (settings.isApproachingLimit(stats.totalReels)) {
                    alertController.triggerApproachingAlert(settings)
                } else if (blockReason != null || (settings.dailyReelLimit > 0 && stats.totalReels >= settings.dailyReelLimit)) {
                    alertController.triggerLimitReachedAlert(settings)
                }

                ReelEventBus.emit(
                    mapOf(
                        "type" to "stats_update",
                        "stats" to stats.toMap(),
                        "activePackage" to pkg,
                        "blockedReason" to blockReason?.code,
                    )
                )
                result.success(
                    mapOf(
                        "stats" to stats.toMap(),
                        "blockedReason" to blockReason?.code,
                        "isApproaching" to settings.isApproachingLimit(stats.totalReels),
                    )
                )
            }
            else -> result.notImplemented()
        }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        if (ReelAccessibilityService.isServiceConnected) return true
        val expectedComponent = ComponentName(this, ReelAccessibilityService::class.java)
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
        ) ?: return false

        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabledServices)
        while (splitter.hasNext()) {
            val componentName = ComponentName.unflattenFromString(splitter.next())
            if (componentName != null && componentName == expectedComponent) {
                return true
            }
        }
        return false
    }

    private fun isPackageInstalled(pkg: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(pkg, 0)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    override fun onDestroy() {
        if (::overlayController.isInitialized) {
            overlayController.hideAll()
        }
        super.onDestroy()
    }

    companion object {
        private const val METHOD_CHANNEL = "com.reelguard/native"
        private const val EVENT_CHANNEL = "com.reelguard/events"
    }
}
