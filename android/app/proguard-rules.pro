# Flutter & Dart R8/ProGuard rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class androidx.lifecycle.** { *; }

# Keep Vetra native SMS bridge & receiver
-keep class com.abthedev.vetra.** { *; }

# Keep biometric prompt & SQLite JNI symbols
-keep class androidx.biometric.** { *; }
-keep class org.sqlite.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn com.google.android.play.core.**
