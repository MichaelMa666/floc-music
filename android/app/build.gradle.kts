plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.floc.floc_music"
    // mobile_scanner (扫一扫) requires compileSdk 36; SDKs are backward
    // compatible so this is safe for the other plugins pinned to 35.
    compileSdk = 36
    // audio_service / just_audio / sqlite3_flutter_libs etc. all require
    // NDK 27+. Pin explicitly so Gradle doesn't pick the older default.
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.floc.floc_music"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Flutter's --target-platform only strips its OWN engine .so for the
        // chosen ABI; third-party plugin native libs (sqlite3, …) still ship
        // every ABI and bloat the APK. Mirror the requested ABIs onto
        // abiFilters so plugin libs are stripped too. Absent property
        // (universal build) → no filter.
        val targetPlatform = project.findProperty("target-platform") as String?
        if (targetPlatform != null) {
            val abis = targetPlatform.split(",").mapNotNull {
                when (it.trim()) {
                    "android-arm64" -> "arm64-v8a"
                    "android-arm" -> "armeabi-v7a"
                    "android-x64" -> "x86_64"
                    "android-x86" -> "x86"
                    else -> null
                }
            }
            if (abis.isNotEmpty()) {
                ndk { abiFilters.addAll(abis) }
            }
        }
    }

    buildTypes {
        release {
            // Personal app, no Play Store — debug keystore is fine. If you
            // lose the debug keystore, Flutter regenerates it on next build;
            // you just reinstall the APK (uninstall first).
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
