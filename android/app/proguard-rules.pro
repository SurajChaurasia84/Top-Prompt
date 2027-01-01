# Keep RoomDatabase subclasses (fixes WorkDatabase crash under R8)
-keep class * extends androidx.room.RoomDatabase
-keep @androidx.room.Entity class *
-dontwarn androidx.room.paging.**

# Keep WorkManager & App Startup classes (used by google_mobile_ads)
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.Worker
-keep class * extends androidx.work.ListenableWorker
-keep class * extends androidx.work.InputMerger
-keep class * extends androidx.startup.Initializer

# Google Mobile Ads
-keep class com.google.android.gms.ads.** { *; }

# Keep flutter_local_notifications (prevents R8/Gson stripping in release)
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepattributes *Annotation*
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
