package com.reelguard.reel_guard

import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.util.ArrayDeque

/**
 * Inspects accessibility events & bounded node trees to detect when the user is actively
 * watching short-form video feeds (Instagram Reels, YouTube Shorts, TikTok, Facebook Reels,
 * Snapchat Spotlight, X Video) and deduplicates transitions between individual reels.
 */
class ReelDetector {

    data class DetectionResult(
        val isInReelsFeed: Boolean,
        val isNewReel: Boolean,
    )

    private var activePackage: String? = null
    private var inReelsFeed: Boolean = false
    private var lastReelSignature: String? = null
    private var lastCountTimestampMs: Long = 0L
    private var lastScrollIndex: Int = -1

    fun resetSession() {
        activePackage = null
        inReelsFeed = false
        lastReelSignature = null
        lastScrollIndex = -1
    }

    fun processEvent(
        packageName: String,
        event: AccessibilityEvent,
        rootNode: AccessibilityNodeInfo?,
        nowMs: Long = System.currentTimeMillis(),
    ): DetectionResult {
        if (packageName != activePackage) {
            activePackage = packageName
            inReelsFeed = false
            lastReelSignature = null
            lastScrollIndex = -1
        }

        val scan = scanTree(packageName, rootNode)
        val currentlyInReels = scan.isReelsScreen

        if (!currentlyInReels) {
            // Keep brief grace period for transient popups (like share sheets or volume UI)
            if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
                inReelsFeed = false
                lastReelSignature = null
                lastScrollIndex = -1
            }
            return DetectionResult(isInReelsFeed = inReelsFeed, isNewReel = false)
        }

        val justEnteredReels = !inReelsFeed
        inReelsFeed = true

        val elapsed = nowMs - lastCountTimestampMs
        val signature = scan.contentSignature

        // 1) Entering Reels/Shorts for the first time counts the initial reel (with debounce)
        if (justEnteredReels) {
            if (elapsed >= MIN_DWELL_MS) {
                lastCountTimestampMs = nowMs
                lastReelSignature = signature
                return DetectionResult(isInReelsFeed = true, isNewReel = true)
            }
            return DetectionResult(isInReelsFeed = true, isNewReel = false)
        }

        // 2) Vertical scroll inside a reels pager/recycler
        if (event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED) {
            val idx = event.fromIndex
            val hasIndexShift = idx >= 0 && idx != lastScrollIndex
            val hasVerticalDelta = event.scrollY != 0 || event.itemCount > 1

            if ((hasIndexShift || hasVerticalDelta) && elapsed >= MIN_DWELL_MS) {
                if (idx >= 0) lastScrollIndex = idx
                lastCountTimestampMs = nowMs
                if (signature != null) lastReelSignature = signature
                return DetectionResult(isInReelsFeed = true, isNewReel = true)
            }
        }

        // 3) Content signature changed significantly (catches ViewPager swipes that emit content-changed)
        if (
            event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED &&
            signature != null &&
            lastReelSignature != null &&
            signature != lastReelSignature &&
            elapsed >= CONTENT_CHANGE_COOLDOWN_MS
        ) {
            lastReelSignature = signature
            lastCountTimestampMs = nowMs
            return DetectionResult(isInReelsFeed = true, isNewReel = true)
        }

        if (lastReelSignature == null && signature != null) {
            lastReelSignature = signature
        }

        return DetectionResult(isInReelsFeed = true, isNewReel = false)
    }

    private data class TreeScan(
        val isReelsScreen: Boolean,
        val contentSignature: String?,
    )

    private fun scanTree(packageName: String, root: AccessibilityNodeInfo?): TreeScan {
        if (root == null) return TreeScan(isReelsScreen = false, contentSignature = null)

        var matchedReelsSignal = false
        var hasVerticalPager = false
        var hasLikeOrCommentControl = false
        val signatureParts = mutableListOf<String>()

        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        var visited = 0

        while (queue.isNotEmpty() && visited < MAX_NODES_TO_SCAN) {
            val node = queue.removeFirst()
            visited++

            val viewId = node.viewIdResourceName?.lowercase() ?: ""
            val className = node.className?.toString()?.lowercase() ?: ""
            val desc = node.contentDescription?.toString()?.trim() ?: ""
            val descLower = desc.lowercase()
            val text = node.text?.toString()?.trim() ?: ""

            if (className.contains("viewpager") || className.contains("recyclerview")) {
                if (node.isScrollable) {
                    hasVerticalPager = true
                }
            }

            if (
                descLower.contains("like") ||
                descLower.contains("comment") ||
                descLower.contains("share") ||
                descLower.contains("remix")
            ) {
                hasLikeOrCommentControl = true
            }

            if (matchesAppSpecificReelSignal(packageName, viewId, descLower, text.lowercase())) {
                matchedReelsSignal = true
            }

            // Collect short, stable creator/caption tokens for reel change fingerprinting
            if (signatureParts.size < 4) {
                val candidate = when {
                    text.length in 3..48 && !text.all { it.isDigit() || it == ',' || it == '.' || it == ':' } -> text
                    desc.length in 5..64 && !descLower.startsWith("like") && !descLower.startsWith("comment") -> desc
                    else -> null
                }
                if (candidate != null) {
                    signatureParts.add(candidate)
                }
            }

            val childCount = node.childCount
            for (i in 0 until childCount) {
                val child = node.getChild(i)
                if (child != null) {
                    queue.add(child)
                }
            }
        }

        val isReels = when (packageName) {
            "com.zhiliaoapp.musically", "com.ss.android.ugc.trill" -> {
                // TikTok main feed is inherently short-form video when a vertical pager + controls are visible
                matchedReelsSignal || (hasVerticalPager && hasLikeOrCommentControl)
            }
            else -> matchedReelsSignal
        }

        val signature = if (signatureParts.isEmpty()) null else signatureParts.joinToString("|")
        return TreeScan(isReelsScreen = isReels, contentSignature = signature)
    }

    private fun matchesAppSpecificReelSignal(
        packageName: String,
        viewId: String,
        descLower: String,
        textLower: String,
    ): Boolean {
        return when (packageName) {
            "com.instagram.android" -> {
                viewId.contains("clips_viewer") ||
                    viewId.contains("clips_video") ||
                    viewId.contains("reel_viewer") ||
                    viewId.contains("clips_media") ||
                    viewId.contains("clips_author") ||
                    descLower.contains("reel by") ||
                    descLower.contains("original audio")
            }
            "com.google.android.youtube" -> {
                viewId.contains("reel_recycler") ||
                    viewId.contains("reel_player") ||
                    viewId.contains("reel_watch") ||
                    viewId.contains("shorts_player") ||
                    viewId.contains("shorts_container") ||
                    descLower.contains("shorts player") ||
                    descLower.contains("remix this short")
            }
            "com.zhiliaoapp.musically", "com.ss.android.ugc.trill" -> {
                viewId.contains("view_pager") ||
                    viewId.contains("feed_pager") ||
                    descLower.contains("for you") ||
                    descLower.contains("following") ||
                    textLower == "for you"
            }
            "com.facebook.katana", "com.facebook.lite" -> {
                viewId.contains("reels") ||
                    viewId.contains("fb_shorts") ||
                    viewId.contains("short_form_video") ||
                    descLower.contains("reels")
            }
            "com.snapchat.android" -> {
                viewId.contains("spotlight") ||
                    descLower.contains("spotlight")
            }
            "com.twitter.android" -> {
                viewId.contains("immersive_video") ||
                    viewId.contains("video_player_pager") ||
                    descLower.contains("immersive video")
            }
            else -> false
        }
    }

    companion object {
        private const val MAX_NODES_TO_SCAN = 120
        private const val MIN_DWELL_MS = 1400L
        private const val CONTENT_CHANGE_COOLDOWN_MS = 2200L
    }
}
