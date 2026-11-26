plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.penrxplus.app"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.penrxplus.app"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val keystoreFile = file("penrx-release.keystore")
            if (keystoreFile.exists()) {
                storeFile = keystoreFile
                val envStorePass = System.getenv("KEYSTORE_PASSWORD")
                val envKeyAlias = System.getenv("KEY_ALIAS")
                val envKeyPass = System.getenv("KEY_PASSWORD")

                storePassword = if (!envStorePass.isNullOrBlank()) envStorePass.trim() else "penrx123456"
                keyAlias = if (!envKeyAlias.isNullOrBlank()) envKeyAlias.trim() else "penrx"
                keyPassword = if (!envKeyPass.isNullOrBlank()) envKeyPass.trim() else "penrx123456"
            }
        }
    }

    buildTypes {
        release {
            val keystoreFile = file("penrx-release.keystore")
            signingConfig = if (keystoreFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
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
