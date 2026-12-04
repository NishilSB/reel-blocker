# Keep ReelGuard native Android components and AccessibilityService intact under R8
-keep class com.reelguard.reel_guard.MainActivity { *; }
-keep class com.reelguard.reel_guard.ReelAccessibilityService { *; }
-keep class com.reelguard.reel_guard.** { *; }
