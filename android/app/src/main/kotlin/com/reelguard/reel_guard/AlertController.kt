package com.reelguard.reel_guard

import android.content.Context
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

class AlertController(private val context: Context) {
    private val mainHandler = Handler(Looper.getMainLooper())

    fun triggerApproachingAlert(settings: ReelGuardSettings) {
        if (settings.vibrationEnabled) {
            vibrate(settings.vibrationStyle, urgent = false)
        }
        if (settings.soundEnabled) {
            playTone(settings.soundStyle, urgent = false)
        }
    }

    fun triggerLimitReachedAlert(settings: ReelGuardSettings) {
        if (settings.vibrationEnabled) {
            vibrate(settings.vibrationStyle, urgent = true)
        }
        if (settings.soundEnabled) {
            playTone(settings.soundStyle, urgent = true)
        }
    }

    fun testAlert(settings: ReelGuardSettings) {
        if (settings.vibrationEnabled) {
            vibrate(settings.vibrationStyle, urgent = false)
        }
        if (settings.soundEnabled) {
            playTone(settings.soundStyle, urgent = false)
        }
    }

    private fun vibrate(style: String, urgent: Boolean) {
        try {
            val vibrator = getVibrator() ?: return
            if (!vibrator.hasVibrator()) return

            val timings: LongArray = when {
                urgent -> longArrayOf(0, 220, 100, 220, 100, 320)
                style == "gentle" -> longArrayOf(0, 140, 100, 140)
                style == "strong" -> longArrayOf(0, 260, 90, 260, 90, 260)
                else -> longArrayOf(0, 180, 90, 220) // "pulse"
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val amp = if (urgent || style == "strong") 255 else if (style == "gentle") 140 else 210
                val amplitudes = IntArray(timings.size) { index ->
                    if (index % 2 == 0) 0 else amp
                }
                val effect = VibrationEffect.createWaveform(timings, amplitudes, -1)
                vibrator.vibrate(effect)
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(timings, -1)
            }
        } catch (_: Exception) {
            // Gracefully ignore devices without vibrator access
        }
    }

    private fun playTone(style: String, urgent: Boolean) {
        try {
            val volume = if (urgent) 100 else 85
            val toneGen = ToneGenerator(AudioManager.STREAM_NOTIFICATION, volume)
            val toneType = when {
                urgent || style == "alarm" -> ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD
                style == "beep" -> ToneGenerator.TONE_PROP_BEEP2
                else -> ToneGenerator.TONE_PROP_ACK // "chime"
            }
            val durationMs = if (urgent) 450 else 280
            toneGen.startTone(toneType, durationMs)

            if (urgent) {
                mainHandler.postDelayed({
                    try {
                        toneGen.startTone(ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD, 400)
                    } catch (_: Exception) {
                    }
                }, 520)
            }

            mainHandler.postDelayed({
                try {
                    toneGen.release()
                } catch (_: Exception) {
                }
            }, if (urgent) 1100L else 500L)
        } catch (_: Exception) {
            // Gracefully ignore audio initialization failures on muted/headless devices
        }
    }

    private fun getVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }
}
