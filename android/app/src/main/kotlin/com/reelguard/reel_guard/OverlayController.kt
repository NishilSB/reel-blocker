package com.reelguard.reel_guard

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs

/**
 * Process-wide singleton managing native Android system overlays (requires SYSTEM_ALERT_WINDOW):
 *  1) A single draggable floating counter pill shown on top while watching reels.
 *  2) A single full-screen blocker shield shown when blocking rules trigger.
 *
 * All WindowManager mutations execute synchronously on the main thread when already on main,
 * track every attached view in explicit sets, and remove via removeViewImmediate without gating
 * on isAttachedToWindow — preventing duplicate or orphaned overlays.
 */
class OverlayController private constructor(private val appContext: Context) {
    private val windowManager =
        appContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val mainHandler = Handler(Looper.getMainLooper())

    private val activeCounterViews = LinkedHashSet<View>()
    private val activeBlockerViews = LinkedHashSet<View>()

    private var counterView: View? = null
    private var counterParams: WindowManager.LayoutParams? = null
    private var dotView: View? = null
    private var appLabelView: TextView? = null
    private var countTextView: TextView? = null
    private var subTextView: TextView? = null
    private var pillBackground: GradientDrawable? = null

    private var blockerView: View? = null
    private var previewHideRunnable: Runnable? = null

    private var lastX: Int = dp(16)
    private var lastY: Int = dp(84)

    fun canDrawOverlays(): Boolean = Settings.canDrawOverlays(appContext)

    fun showOrUpdateCounter(
        appLabel: String,
        totalReels: Int,
        dailyLimit: Int,
        warningBeforeCount: Int,
        warningEnabled: Boolean,
        accentColor: Int,
    ) {
        if (!canDrawOverlays()) return
        runOnMain {
            cancelPreviewTimerLocked()
            showOrUpdateCounterLocked(
                appLabel = appLabel,
                totalReels = totalReels,
                dailyLimit = dailyLimit,
                warningBeforeCount = warningBeforeCount,
                warningEnabled = warningEnabled,
                accentColor = accentColor,
            )
        }
    }

    fun showPreviewCounter(
        appLabel: String,
        totalReels: Int,
        dailyLimit: Int,
        warningBeforeCount: Int,
        warningEnabled: Boolean,
        accentColor: Int,
        durationMs: Long = 5000L,
    ) {
        if (!canDrawOverlays()) return
        runOnMain {
            cancelPreviewTimerLocked()
            showOrUpdateCounterLocked(
                appLabel = appLabel,
                totalReels = totalReels,
                dailyLimit = dailyLimit,
                warningBeforeCount = warningBeforeCount,
                warningEnabled = warningEnabled,
                accentColor = accentColor,
            )
            val hideTask = Runnable { hideCounterLocked() }
            previewHideRunnable = hideTask
            mainHandler.postDelayed(hideTask, durationMs)
        }
    }

    fun hideCounter() {
        runOnMain {
            cancelPreviewTimerLocked()
            hideCounterLocked()
        }
    }

    fun showBlocker(
        appName: String,
        reason: BlockReason,
        settings: ReelGuardSettings,
        stats: DailyStats,
        onDismissAction: () -> Unit,
    ) {
        if (!canDrawOverlays()) return
        runOnMain {
            cancelPreviewTimerLocked()
            // Always clear any floating counter pill when showing the full-screen blocker
            hideCounterLocked()

            if (blockerView != null && activeBlockerViews.contains(blockerView)) {
                return@runOnMain
            }
            // Defensive cleanup of any stale blocker views
            hideBlockerLocked()

            try {
                val root = LinearLayout(appContext).apply {
                    orientation = LinearLayout.VERTICAL
                    gravity = Gravity.CENTER
                    setBackgroundColor(0xF20B0E14.toInt())
                    setPadding(dp(28), dp(48), dp(28), dp(48))
                }

                val cardBg = GradientDrawable().apply {
                    setColor(0xFF151A24.toInt())
                    cornerRadius = dp(24).toFloat()
                    setStroke(dp(1.5f), 0xFFEF4444.toInt())
                }

                val card = LinearLayout(appContext).apply {
                    orientation = LinearLayout.VERTICAL
                    gravity = Gravity.CENTER_HORIZONTAL
                    background = cardBg
                    setPadding(dp(24), dp(28), dp(24), dp(24))
                }

                val badgeBg = GradientDrawable().apply {
                    setColor(0x33EF4444)
                    cornerRadius = dp(20).toFloat()
                }
                val badge = TextView(appContext).apply {
                    text = "REELGUARD ACTIVE"
                    setTextColor(0xFFFCA5A5.toInt())
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
                    typeface = Typeface.DEFAULT_BOLD
                    background = badgeBg
                    setPadding(dp(14), dp(6), dp(14), dp(6))
                }

                val titleText = when (reason) {
                    BlockReason.SCHEDULE_WINDOW -> "Focus Schedule Active"
                    BlockReason.DAILY_TIME_LIMIT -> "Daily Watch Timer Reached"
                    BlockReason.REEL_LIMIT_REACHED -> "Daily Reel Limit Reached"
                }

                val detailText = when (reason) {
                    BlockReason.SCHEDULE_WINDOW ->
                        "$appName is blocked during your scheduled focus window (${settings.formatScheduleWindow()})."
                    BlockReason.DAILY_TIME_LIMIT ->
                        "You have reached your ${settings.dailyTimeLimitMinutes} min daily reels timer on $appName."
                    BlockReason.REEL_LIMIT_REACHED ->
                        "You watched ${stats.totalReels} / ${settings.dailyReelLimit} reels today. Time to take a break!"
                }

                val title = TextView(appContext).apply {
                    text = titleText
                    setTextColor(Color.WHITE)
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
                    typeface = Typeface.DEFAULT_BOLD
                    gravity = Gravity.CENTER
                    setPadding(0, dp(18), 0, dp(10))
                }

                val subtitle = TextView(appContext).apply {
                    text = detailText
                    setTextColor(0xFF94A3B8.toInt())
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                    gravity = Gravity.CENTER
                    setPadding(0, 0, 0, dp(20))
                }

                val mins = stats.watchSeconds / 60
                val secs = stats.watchSeconds % 60
                val statsLine = TextView(appContext).apply {
                    text = "Today: ${stats.totalReels} reels  •  ${mins}m ${secs}s watched"
                    setTextColor(0xFFCBD5E1.toInt())
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
                    typeface = Typeface.DEFAULT_BOLD
                    gravity = Gravity.CENTER
                    setPadding(0, 0, 0, dp(24))
                }

                val btnBg = GradientDrawable().apply {
                    setColor(0xFF7C6BFF.toInt())
                    cornerRadius = dp(14).toFloat()
                }
                val actionButton = Button(appContext).apply {
                    text = if (settings.blockMode == "reels_only") "Leave Reels" else "Exit App"
                    setTextColor(Color.WHITE)
                    isAllCaps = false
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
                    typeface = Typeface.DEFAULT_BOLD
                    background = btnBg
                    setPadding(dp(28), dp(12), dp(28), dp(12))
                    setOnClickListener {
                        hideBlocker()
                        onDismissAction()
                    }
                }

                card.addView(badge)
                card.addView(title)
                card.addView(subtitle)
                card.addView(statsLine)
                card.addView(actionButton)

                val cardLp = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                )
                root.addView(card, cardLp)

                val params = WindowManager.LayoutParams(
                    WindowManager.LayoutParams.MATCH_PARENT,
                    WindowManager.LayoutParams.MATCH_PARENT,
                    overlayWindowType(),
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                    PixelFormat.TRANSLUCENT,
                )

                windowManager.addView(root, params)
                activeBlockerViews.add(root)
                blockerView = root
            } catch (_: Exception) {
                hideBlockerLocked()
            }
        }
    }

    fun hideBlocker() {
        runOnMain {
            hideBlockerLocked()
        }
    }

    fun hideAll() {
        runOnMain {
            cancelPreviewTimerLocked()
            hideCounterLocked()
            hideBlockerLocked()
        }
    }

    private fun showOrUpdateCounterLocked(
        appLabel: String,
        totalReels: Int,
        dailyLimit: Int,
        warningBeforeCount: Int,
        warningEnabled: Boolean,
        accentColor: Int,
    ) {
        try {
            ensureCounterViewLocked()
            val remaining = if (dailyLimit > 0) dailyLimit - totalReels else Int.MAX_VALUE
            val isOverLimit = dailyLimit > 0 && totalReels >= dailyLimit
            val isApproaching = warningEnabled && dailyLimit > 0 && remaining in 1..warningBeforeCount

            val borderColor = when {
                isOverLimit -> 0xFFEF4444.toInt()
                isApproaching -> 0xFFF59E0B.toInt()
                else -> 0xFF334155.toInt()
            }
            val dotColor = when {
                isOverLimit -> 0xFFEF4444.toInt()
                isApproaching -> 0xFFF59E0B.toInt()
                else -> accentColor
            }

            pillBackground?.setStroke(dp(1.5f), borderColor)
            (dotView?.background as? GradientDrawable)?.setColor(dotColor)

            appLabelView?.text = appLabel
            countTextView?.text = if (dailyLimit > 0) "$totalReels / $dailyLimit" else "$totalReels"
            countTextView?.setTextColor(
                when {
                    isOverLimit -> 0xFFFCA5A5.toInt()
                    isApproaching -> 0xFFFDE68A.toInt()
                    else -> Color.WHITE
                }
            )

            val subLabel = when {
                isOverLimit -> "Limit reached"
                isApproaching -> "$remaining left!"
                else -> "reels today"
            }
            subTextView?.text = subLabel
            subTextView?.setTextColor(
                when {
                    isOverLimit -> 0xFFF87171.toInt()
                    isApproaching -> 0xFFFBBF24.toInt()
                    else -> 0xFF94A3B8.toInt()
                }
            )

            counterView?.visibility = View.VISIBLE
        } catch (_: Exception) {
            hideCounterLocked()
        }
    }

    private fun hideCounterLocked() {
        val toRemove = activeCounterViews.toList()
        activeCounterViews.clear()
        for (view in toRemove) {
            removeViewSafely(view)
        }
        counterView?.let { view ->
            if (!toRemove.contains(view)) {
                removeViewSafely(view)
            }
        }
        counterView = null
        counterParams = null
        dotView = null
        appLabelView = null
        countTextView = null
        subTextView = null
        pillBackground = null
    }

    private fun hideBlockerLocked() {
        val toRemove = activeBlockerViews.toList()
        activeBlockerViews.clear()
        for (view in toRemove) {
            removeViewSafely(view)
        }
        blockerView?.let { view ->
            if (!toRemove.contains(view)) {
                removeViewSafely(view)
            }
        }
        blockerView = null
    }

    private fun removeViewSafely(view: View) {
        try {
            windowManager.removeViewImmediate(view)
        } catch (_: IllegalArgumentException) {
            // Already removed from WindowManager
        } catch (_: Exception) {
            try {
                windowManager.removeView(view)
            } catch (_: Exception) {
            }
        }
    }

    private fun cancelPreviewTimerLocked() {
        previewHideRunnable?.let { mainHandler.removeCallbacks(it) }
        previewHideRunnable = null
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun ensureCounterViewLocked() {
        // Reuse the single active counter pill if already registered
        val existing = counterView
        if (existing != null && activeCounterViews.contains(existing)) {
            return
        }

        // Defensively clear any stray counter views before creating a fresh one
        if (activeCounterViews.isNotEmpty() || existing != null) {
            hideCounterLocked()
        }

        val bg = GradientDrawable().apply {
            setColor(0xEB0F172A.toInt())
            cornerRadius = dp(24).toFloat()
            setStroke(dp(1.5f), 0xFF334155.toInt())
        }
        pillBackground = bg

        val container = LinearLayout(appContext).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            background = bg
            elevation = dp(8).toFloat()
            setPadding(dp(12), dp(8), dp(14), dp(8))
        }

        val dotBg = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(0xFF7C6BFF.toInt())
        }
        val dot = View(appContext).apply {
            background = dotBg
        }
        val dotLp = LinearLayout.LayoutParams(dp(9), dp(9)).apply {
            marginEnd = dp(8)
        }
        dotView = dot

        val textCol = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
        }

        val topRow = LinearLayout(appContext).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val appLabel = TextView(appContext).apply {
            text = "Reels"
            setTextColor(0xFFCBD5E1.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(0, 0, dp(6), 0)
        }
        appLabelView = appLabel

        val countText = TextView(appContext).apply {
            text = "0"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            typeface = Typeface.DEFAULT_BOLD
        }
        countTextView = countText

        topRow.addView(appLabel)
        topRow.addView(countText)

        val subText = TextView(appContext).apply {
            text = "reels today"
            setTextColor(0xFF94A3B8.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 10f)
        }
        subTextView = subText

        textCol.addView(topRow)
        textCol.addView(subText)

        container.addView(dot, dotLp)
        container.addView(textCol)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            overlayWindowType(),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = lastX
            y = lastY
        }

        // Allow dragging the floating counter pill anywhere on screen
        var initialX = 0
        var initialY = 0
        var initialTouchX = 0f
        var initialTouchY = 0f

        container.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    initialX = params.x
                    initialY = params.y
                    initialTouchX = event.rawX
                    initialTouchY = event.rawY
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - initialTouchX).toInt()
                    val dy = (event.rawY - initialTouchY).toInt()
                    if (abs(dx) > 3 || abs(dy) > 3) {
                        params.x = initialX + dx
                        params.y = initialY + dy
                        lastX = params.x
                        lastY = params.y
                        try {
                            if (activeCounterViews.contains(container)) {
                                windowManager.updateViewLayout(container, params)
                            }
                        } catch (_: Exception) {
                        }
                    }
                    true
                }
                else -> false
            }
        }

        windowManager.addView(container, params)
        activeCounterViews.add(container)
        counterView = container
        counterParams = params
    }

    private fun runOnMain(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            block()
        } else {
            mainHandler.post(block)
        }
    }

    private fun overlayWindowType(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
    }

    private fun dp(value: Int): Int = dp(value.toFloat())

    private fun dp(value: Float): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value,
            appContext.resources.displayMetrics,
        ).toInt()
    }

    companion object {
        @Volatile
        private var instance: OverlayController? = null

        fun getInstance(context: Context): OverlayController {
            return instance ?: synchronized(this) {
                instance ?: OverlayController(context.applicationContext).also { instance = it }
            }
        }
    }
}
