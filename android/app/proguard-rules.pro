# Proteksi semua class TensorFlow Lite, termasuk GPU delegate
-keep class org.tensorflow.** { *; }
-dontwarn org.tensorflow.**

# Proteksi model dan interpreter
-keep class org.tensorflow.lite.** { *; }
-keep class org.tensorflow.lite.support.** { *; }
-keep class org.tensorflow.lite.task.** { *; }

# Flutter & Dart related
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Plugin & assets dinamis (ubah com.yourpackage ke nama asli)
-keep class com.example.ecomvisicom.** { *; }

# Provider / reflection-related (misalnya untuk json/model)
-keep class **.*Model { *; }
-keep class **.*Provider { *; }

# Gson / JSON (kalau kamu pake)
-keepattributes Signature
-keepattributes *Annotation*
-keep class sun.misc.Unsafe { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-keep class com.google.gson.** { *; }

# Untuk Flutter SVG
-keep class com.example.ecomvisicom.** { *; }

# Kalau pakai Firebase
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# Kalau pakai ML Kit atau plugin lain yang pakai native/refleksi
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
