import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing reads android/key.properties (gitignored; the release workflow writes it
// from secrets). Without it, release builds fall back to the debug key so `flutter run --release`
// still works; the release workflow refuses any APK not signed with the release key.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasReleaseKey = keystoreProperties.isNotEmpty()

android {
    namespace = "app.kiyo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // The reminder's scheduled notifications (flutter_local_notifications) need java.time on Android 8.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.kiyo"
        // Android 8 and later (docs/PLAN.md, Defaults).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }
}

// Each release APK carries one processor family (--target-platform android-arm64 or android-arm),
// so plugins' native libraries for the others are dropped; otherwise a phone of another kind would
// install the APK and then fail to start it. Debug builds keep them all for the emulator.
val keptAbi = when (project.findProperty("target-platform")) {
    "android-arm64" -> "arm64-v8a"
    "android-arm" -> "armeabi-v7a"
    else -> null
}
androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        if (keptAbi != null) {
            listOf("arm64-v8a", "armeabi-v7a", "x86", "x86_64")
                .filter { it != keptAbi }
                .forEach { variant.packaging.jniLibs.excludes.add("lib/$it/**") }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
