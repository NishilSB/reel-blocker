package com.reelguard.reel_guard

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * Lightweight singleton bus bridging live updates from ReelAccessibilityService
 * to Flutter's EventChannel on the main thread.
 */
object ReelEventBus {
    private val mainHandler = Handler(Looper.getMainLooper())
    @Volatile
    private var sink: EventChannel.EventSink? = null

    fun attach(eventSink: EventChannel.EventSink?) {
        sink = eventSink
    }

    fun emit(payload: Map<String, Any?>) {
        val activeSink = sink ?: return
        mainHandler.post {
            try {
                activeSink.success(payload)
            } catch (_: Exception) {
            }
        }
    }
}
