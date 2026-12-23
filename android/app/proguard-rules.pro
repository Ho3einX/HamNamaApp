# Flutter & plugins
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
# media_kit (libmpv JNI)
-keep class com.alexmercerind.** { *; }
-keep class media.kit.** { *; }
# Our method channel plugin is referenced from Dart by channel name only
-keep class ir.hampardeh.hampardeh.security.** { *; }
-dontwarn com.google.errorprone.annotations.**
