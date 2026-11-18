import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "org.saccofms.sacco_fms_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "org.saccofms.sacco_fms_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // A SACCO signs its own releases with its own keystore described in android/key.properties
        // (git-ignored): storeFile, storePassword, keyAlias, keyPassword.
        if (releaseKeyProps.isNotEmpty()) {
            create("release") {
                keyAlias = releaseKeyProps.getProperty("keyAlias")
                keyPassword = releaseKeyProps.getProperty("keyPassword")
                storeFile = rootProject.file(releaseKeyProps.getProperty("storeFile"))
                storePassword = releaseKeyProps.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (releaseKeyProps.isNotEmpty()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        }
    }
}

// Release-signing guard: a distributable (release APK or bundle) is never signed with the debug key.
// Without android/key.properties the build stops, unless the developer states explicitly, for a
// local test build only, SACCO_ALLOW_DEBUG_SIGNING=true (the result must never be distributed).
gradle.taskGraph.whenReady {
    val releasing = allTasks.any { it.name == "assembleRelease" || it.name == "bundleRelease" }
    if (releasing && releaseKeyProps.isEmpty() && System.getenv("SACCO_ALLOW_DEBUG_SIGNING") != "true") {
        throw GradleException(
            "Refusing to build a release signed with the debug key. Create android/key.properties for your SACCO keystore " +
                "(storeFile, storePassword, keyAlias, keyPassword), or set SACCO_ALLOW_DEBUG_SIGNING=true for a local test build that must not be distributed."
        )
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
