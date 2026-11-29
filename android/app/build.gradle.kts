import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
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
            val storeFileName = keystoreProperties.getProperty("storeFile") ?: "penrx-release.keystore"
            val keystoreFile = file(storeFileName)
            val resolvedStorePass = (System.getenv("KEYSTORE_PASSWORD") ?: keystoreProperties.getProperty("storePassword"))?.trim()
            val resolvedKeyAlias = (System.getenv("KEY_ALIAS") ?: keystoreProperties.getProperty("keyAlias"))?.trim()
            val resolvedKeyPass = (System.getenv("KEY_PASSWORD") ?: keystoreProperties.getProperty("keyPassword"))?.trim()

            if (keystoreFile.exists() && !resolvedStorePass.isNullOrEmpty() && !resolvedKeyAlias.isNullOrEmpty() && !resolvedKeyPass.isNullOrEmpty()) {
                storeFile = keystoreFile
                storePassword = resolvedStorePass
                keyAlias = resolvedKeyAlias
                keyPassword = resolvedKeyPass
            }
        }
    }

    buildTypes {
        release {
            val storeFileName = keystoreProperties.getProperty("storeFile") ?: "penrx-release.keystore"
            val keystoreFile = file(storeFileName)
            val hasCreds = !(System.getenv("KEYSTORE_PASSWORD") ?: keystoreProperties.getProperty("storePassword")).isNullOrBlank()
            signingConfig = if (keystoreFile.exists() && hasCreds) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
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
