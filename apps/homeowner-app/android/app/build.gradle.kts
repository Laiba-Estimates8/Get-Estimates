import com.android.build.api.dsl.ApplicationExtension
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Play Store release signing: create android/key.properties (gitignored), e.g.
//   storePassword=...
//   keyPassword=...
//   keyAlias=upload
//   storeFile=/absolute/path/to/upload-keystore.jks
// Register upload + Play App Signing SHA-1/SHA-256 in Firebase Console — see LAUNCH_PHONE_AUTH.md.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val metaProperties = Properties()
val metaPropertiesFile = rootProject.file("meta-app-events.properties")
if (metaPropertiesFile.exists()) {
    metaPropertiesFile.inputStream().use { metaProperties.load(it) }
}
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

// Fail closed for the artifact uploaded to Google Play. Local release APKs may keep using the
// debug key for emulator/device profiling, but store release bundles require android/key.properties.
val isStoreBundleTask = gradle.startParameter.taskNames.any {
    it.contains("bundleRelease", ignoreCase = true)
}
if (isStoreBundleTask && !keystorePropertiesFile.exists()) {
    throw GradleException(
        "Store release bundle requires android/key.properties and the private upload keystore.",
    )
}

extensions.configure<ApplicationExtension> {
    namespace = "app.getestimates.hw"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Application ID is uniquely configured below (no suffix used)
        applicationId = "app.getestimates.hw"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(flutter.minSdkVersion, 28)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        resValue("string", "facebook_app_id", metaProperties.getProperty("appId", "28612880348299663"))
        resValue("string", "facebook_client_token", metaProperties.getProperty("clientToken", "unconfigured"))
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Do not set [ndk.abiFilters] here: it conflicts with
            // `flutter build apk --split-per-abi` (smaller per-device APKs). Universal vs split is
            // controlled by the Flutter build command, not this file.
            // Without key.properties, debug signing is used (local `flutter run --release` only).
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // R8 + resource shrinking: smaller APK/AAB, less I/O. If sideload/ADB install fails
            // with "invalid package" on some test devices, try isShrinkResources = false.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    packaging {
        jniLibs {
            // Extract JNI libraries at install time. This avoids device-specific Flutter startup
            // failures where the package loader cannot resolve libflutter.so from an ABI split.
            // The shipped ELF files must still pass the Android 16 KB alignment release gate.
            useLegacyPackaging = true
            // Vulkan validation layer from transitive 3D stacks is unused at runtime for this app.
            excludes += "**/libVkLayer_khronos_validation.so"
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // [WindowCompat] in MainActivity (edge-to-edge with Flutter).
    implementation("androidx.core:core-ktx:1.15.0")
    // Floor Firebase Auth Android SDK at BoM ≥ 33.5.1 (bundles firebase-auth 23.1.0+) for recent
    // phone / reCAPTCHA mitigations; aligns transitive FlutterFire artifacts on this module.
    implementation(platform("com.google.firebase:firebase-bom:33.6.0"))
    implementation("com.google.firebase:firebase-auth")
    // SceneView 2.2.1 resolves Filament 1.52, whose arm64 binaries are only 4 KB aligned.
    // These compatible releases are 16 KB aligned for Android 15+ / Play requirements.
    implementation("com.google.android.filament:filament-android:1.71.5")
    implementation("com.google.android.filament:gltfio-android:1.71.5")
    implementation("com.google.android.filament:filament-utils-android:1.71.5")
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

tasks.matching { it.name == "uploadCrashlyticsMappingFileRelease" }.configureEach {
    // Local release packaging should not hang or fail if mapping upload is unavailable.
    // Opt in when you explicitly want to upload obfuscation mappings:
    // `./gradlew app:uploadCrashlyticsMappingFileRelease -PfirebaseCrashlyticsMappingFileUploadEnabled=true`
    enabled =
        providers.gradleProperty("firebaseCrashlyticsMappingFileUploadEnabled")
            .orNull == "true"
}
