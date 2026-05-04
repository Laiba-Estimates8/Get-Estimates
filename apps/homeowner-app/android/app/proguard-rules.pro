# Flutter (R8/ProGuard) — see https://docs.flutter.dev/platform-integration/android/building
# Avoid extra broad -keep rules: they bloat DEX and block optimizations without speeding up runtime.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Crashlytics / readable stack traces (release)
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# Gson: only keep annotated fields (does not add reflection at runtime; prevents R8 from stripping required names)
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Firebase: Android SDKs ship embedded consumer ProGuard rules; do not add aggressive
# -keep com.google.firebase.** { *; } unless release crashes with ClassNotFoundException.
# That style of keep prevents shrinking/obfuscation and can hurt size, not "speed up" reflection.
