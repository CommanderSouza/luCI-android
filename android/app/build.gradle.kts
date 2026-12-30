// The release key lives outside the repo and the cloud: ~/.secrets/luci-android.jks, its password in
// luci-android.pass. Without them, release builds come out unsigned.
val secrets = File(System.getProperty("user.home"), ".secrets")
val releaseKey = File(secrets, "luci-android.jks")
val releasePassword = File(secrets, "luci-android.pass")

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "local.luci.android"
    compileSdk = 37
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        // flutter_local_notifications uses java.time, which needs
        // desugaring to run on the minSdk this app supports.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "local.luci.android"
        // The icon is an adaptive one only, which Android knows from 8 on.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseKey.exists() && releasePassword.exists()) {
            create("release") {
                storeFile = releaseKey
                storePassword = releasePassword.readText().trim()
                keyAlias = "luci"
                keyPassword = storePassword
            }
        }
    }

    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.findByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
        // Both install beside the release, never over it. Escale's test build talks to them, as it checks that
        // the two are signed with one key. Profile is a test build at a release's speed.
        getByName("debug") {
            applicationIdSuffix = ".debug"
        }
        maybeCreate("profile").apply {
            applicationIdSuffix = ".debug"
            isDebuggable = true
        }
    }

    dependenciesInfo {
        // Disables dependency metadata when building APKs (for IzzyOnDroid/F-Droid)
        includeInApk = false
        // Disables dependency metadata when building Android App Bundles (for Google Play)
        includeInBundle = false
    }
}

// A test build is handed around as a file, so it is packed small; a release is packed the way it runs best.
androidComponents {
    onVariants(selector().withBuildType("profile")) {
        it.packaging.jniLibs.useLegacyPackaging.set(true)
        it.packaging.dex.useLegacyPackaging.set(true)
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11
    }
}

dependencies {
    implementation("androidx.core:core:1.12.0")
    implementation("androidx.activity:activity:1.8.2")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
