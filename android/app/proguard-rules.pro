# Keep AppsFlyer + Firebase + push notification entry points
# so R8 doesn't strip the JNI-reflected classes when minify is on.
-keep class com.appsflyer.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class io.flutter.plugins.firebase.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Flutter Play Store split — required for `flutter build appbundle`
# on AGP 8.x. Without these, R8 strips the broadcast receivers and
# the deferred-import loadLibrary() call throws at runtime.
-keep class io.flutter.embedding.engine.deferredcomponents.** { *; }
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# AppCheck native interop.
-keep class com.google.firebase.appcheck.** { *; }
-dontwarn com.google.firebase.appcheck.**
