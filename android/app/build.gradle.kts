plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.visionhr.hr_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    val releaseKeyPath = System.getenv("VISIONHR_KEYSTORE_PATH")
    val releaseKeyAlias = System.getenv("VISIONHR_KEY_ALIAS")
    val releaseKeyPassword = System.getenv("VISIONHR_KEY_PASSWORD")
    val releaseStorePassword = System.getenv("VISIONHR_STORE_PASSWORD")
    val hasReleaseSigning = listOf(
        releaseKeyPath, releaseKeyAlias, releaseKeyPassword, releaseStorePassword
    ).all { !it.isNullOrBlank() }
    if (!hasReleaseSigning && gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }) {
        throw GradleException("Android release signing requires VISIONHR_KEYSTORE_PATH, VISIONHR_KEY_ALIAS, VISIONHR_KEY_PASSWORD and VISIONHR_STORE_PASSWORD")
    }
    if (hasReleaseSigning) {
        signingConfigs {
            create("release") {
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                storeFile = file(releaseKeyPath!!)
                storePassword = releaseStorePassword
            }
        }
    }

    defaultConfig {
        applicationId = "com.visionhr.hr_mobile"
        manifestPlaceholders["appLabel"] = "Vision HR"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        debug {
            if (providers.gradleProperty("visionhrSideBySide").orNull == "true") {
                applicationIdSuffix = ".preview"
                manifestPlaceholders["appLabel"] = "Vision HR Sinov"
            }
        }
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}
