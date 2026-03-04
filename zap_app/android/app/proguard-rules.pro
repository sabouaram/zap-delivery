# Flutter ProGuard rules for R8
# Keep Flutter engine and plugin classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class com.google.firebase.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.yourcompany.** { *; }
# Keep classes used by reflection
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
# Keep entry points
-keepclassmembers class * extends android.app.Activity {
   public void *(android.view.View);
}
# Keep native method names
-keepclassmembers class * {
    native <methods>;
}
# Remove logging
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
    public static *** w(...);
    public static *** e(...);
}
