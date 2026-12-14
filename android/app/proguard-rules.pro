# Keep Flutter & plugin classes intact under R8 minification.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Optional Play Core deferred-components classes referenced by Flutter engine.
-dontwarn com.google.android.play.core.**
