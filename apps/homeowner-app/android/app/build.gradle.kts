plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "app.getestimates.hw"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.getestimates.hw"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Single universal APK: real devices only (smaller than including x86/x86_64).
        ndk {
            abiFilters += listOf("armeabi-v7a", "arm64-v8a")
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            // R8 keeps size down; resource shrink can break sideload installs ("invalid package").
            isMinifyEnabled = true
            isShrinkResources = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    packaging {
        jniLibs {
            // Uncompressed native libs in the APK — required on many devices (API < 23 and
            // several OEM installers) or PackageManager reports "invalid package" / corrupt.
            useLegacyPackaging = true
            // Phone-only ABIs (smaller APK; x86 is for emulators only).
            excludes += listOf("**/x86/**", "**/x86_64/**")
        }
    }
}

flutter {
    source = "../.."
}

// Flutter writes release APKs under <project>/build/app/outputs/flutter-apk/ (not android/app/build).
val flutterApkOutputDir =
    rootProject.projectDir.resolve("../build/app/outputs/flutter-apk").normalize()

tasks.register<Copy>("copyUniversalReleaseApk") {
    group = "build"
    description =
        "After `flutter build apk --release`, copies app-release.apk to Get Estimates-universal.apk"
    onlyIf { flutterApkOutputDir.resolve("app-release.apk").isFile }
    from(flutterApkOutputDir)
    include("app-release.apk")
    rename { "Get Estimates-universal.apk" }
    into(flutterApkOutputDir)
    duplicatesStrategy = DuplicatesStrategy.INCLUDE
}
