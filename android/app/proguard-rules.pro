# Flutter & plugins
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
# media_kit (libmpv JNI)
-keep class com.alexmercerind.** { *; }
-keep class media.kit.** { *; }
# Our method channel plugin is referenced from Dart by channel name only
-keep class ir.hamnama.app.security.** { *; }
-dontwarn com.google.errorprone.annotations.**

# Flutter's deferred-components support references Play Core classes the app does not ship (no dynamic
# feature modules). R8 must not fail on them.
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
