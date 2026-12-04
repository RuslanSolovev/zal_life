# ─── MLKit Text Recognition ───
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.**

# ─── Google Play Core (deferred components — не нужны в обычном APK) ───
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
-dontwarn com.google.android.play.core.**

# ─── Flutter ───
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# ─── Permission Handler ───
-keep class com.baseflow.permissionhandler.** { *; }

# ─── Step Counter / Pedometer ───
-keep class com.example.accurate_step_counter.** { *; }
-keep class com.example.pedometer.** { *; }

# ─── Mobile Scanner ───
-keep class dev.steenbakker.mobile_scanner.** { *; }

# ─── Общие правила ───
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception