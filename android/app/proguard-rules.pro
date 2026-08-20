# Keep AppsFlyer, Firebase, and Push Notification plugins for R8 minification
-keep class com.appsflyer.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class io.flutter.plugins.firebase.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Firebase AppCheck
-keep class com.google.firebase.appcheck.** { *; }
-dontwarn com.google.firebase.appcheck.**
