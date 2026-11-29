# PenRX+ v2.1 R8 / ProGuard Rules
-keep class com.penrxplus.app.** { *; }
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class androidx.core.content.FileProvider { *; }
-keep class androidx.biometric.** { *; }

-dontwarn java.lang.invoke.**
-dontwarn javax.annotation.**
-dontwarn org.bouncycastle.**
-dontwarn com.google.android.play.core.**
