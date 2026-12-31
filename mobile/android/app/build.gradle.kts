import java.io.File

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.movieboxpro.android"
    compileSdk = flutter.compileSdkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.movieboxpro.android"
        minSdk = 28 // Android 9+ (also TV: Android TV runs A9+)
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    // TV variant: same codebase, different applicationId + manifest
    // (leanback categories, banner, media features, remote-friendly config)
    flavorDimensions += "device"
    productFlavors {
        create("phone") {
            dimension = "device"
            // applicationId stays com.movieboxpro.android (namespace default)
        }
        create("tv") {
            dimension = "device"
            applicationId = "com.movieboxpro.android.tv"
            // AGP auto-merges src/tv/AndroidManifest.xml for this flavor
            // (leanback launcher, banner, media features) - no extra wiring.
        }
    }

    // Release signing: keys are injected as gradle properties by CI
    // (.github/workflows/build.yml) and never committed to the repo.
    val keystorePath: String? = rootProject.properties["signing.storeFile"] as? String
    val keystoreFile = if (keystorePath != null) File(keystorePath) else null
    val keystoreConfigured = keystoreFile != null && keystoreFile.exists()

    signingConfigs {
        create("release") {
            if (keystoreConfigured) {
                storeFile = keystoreFile
                storePassword = rootProject.properties["signing.storePassword"] as? String
                keyAlias = rootProject.properties["signing.keyAlias"] as? String
                keyPassword = rootProject.properties["signing.keyPassword"] as? String
            }
        }
    }

    buildTypes {
        release {
            if (keystoreConfigured) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // No keystore configured (secrets absent) -> sign release with the
                // debug key so CI still produces installable APKs.
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }

}

flutter {
    source = "../.."
}
