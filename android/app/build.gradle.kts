import java.io.FileInputStream
import java.util.Properties

// Build aplikasi Android SmartRoom (id.ac.ith.smart_room).
// `flutterfire configure` menambahkan plugin google-services ke blok plugins
// di bawah ini secara otomatis (Tahap 4, lihat docs/FIREBASE.md).

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signing release (Tahap 5): lokasi keystore dan kata sandinya dibaca dari
// android/key.properties. Berkas itu dan keystore .jks TIDAK boleh di-commit
// (sudah ada di .gitignore). Contoh isinya: android/key.properties.example.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "id.ac.ith.smart_room"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.ac.ith.smart_room"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Firebase Auth dan Firestore membutuhkan minimal Android 6.0 (API 23).
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // Tanpa key.properties (misalnya di laptop anggota lain), release
            // memakai kunci debug agar tetap bisa dicoba. APK seperti itu
            // tidak boleh dikumpulkan; lihat docs/RILIS.md.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                project.logger.warn(
                    "PERINGATAN: android/key.properties tidak ada, " +
                        "build release ditandatangani dengan kunci debug."
                )
                signingConfigs.getByName("debug")
            }
            // R8: membuang kode dan resource yang tidak dipakai.
            isMinifyEnabled = true
            isShrinkResources = true
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
