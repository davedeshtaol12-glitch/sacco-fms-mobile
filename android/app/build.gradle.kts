import java.util.Base64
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

// ---- Application identity (the SACCO decides it; nothing here invents one) ----
// The Android Application ID is the SACCO's own, for example org.yoursacco.member. It is read from, in this order:
//   1. the Gradle property  -PsaccoApplicationId=...   2. the environment variable SACCO_APPLICATION_ID
//   3. the line  applicationId=...  in android/key.properties (git-ignored, next to the keystore description)
// The server binds device attestation to this exact value (mobile banking setting attestationPackage), so it must be
// chosen BEFORE any phone registers and must never change afterwards. A release build refuses to run without it, and
// refuses Flutter's template value and obvious placeholders. Debug builds use a fixed DEVELOPMENT id that is
// not a SACCO identity and is refused by a release build.
val developmentApplicationId = "org.saccofms.member.dev"
val templateApplicationIds = setOf("org.saccofms.sacco_fms_mobile", "com.example.sacco_fms_mobile")
val configuredApplicationId: String? = (
    (project.findProperty("saccoApplicationId") as String?)
        ?: System.getenv("SACCO_APPLICATION_ID")
        ?: releaseKeyProps.getProperty("applicationId")
    )?.trim()?.takeIf { it.isNotEmpty() }
val applicationIdPattern = Regex("[A-Za-z][A-Za-z0-9_]*([.][A-Za-z][A-Za-z0-9_]*)+")
fun applicationIdProblem(id: String?): String? = when {
    id == null -> "no Application ID is configured"
    !applicationIdPattern.matches(id) -> "\"$id\" is not a valid Android Application ID"
    id in templateApplicationIds || id == developmentApplicationId -> "\"$id\" is a template or development value, not a SACCO identity"
    id.startsWith("com.example.") || id.contains("your", ignoreCase = true) || id.contains("placeholder", ignoreCase = true) -> "\"$id\" looks like a placeholder"
    else -> null
}
val allowLocalTestRelease = System.getenv("SACCO_ALLOW_DEBUG_SIGNING") == "true"

// The installation file chosen at build time (--dart-define=SACCO_INSTALLATION=name), as Flutter passes it to Gradle.
val chosenInstallation: String? = (project.findProperty("dart-defines") as String?)
    ?.split(",")
    ?.mapNotNull { runCatching { String(Base64.getDecoder().decode(it)) }.getOrNull() }
    ?.firstOrNull { it.startsWith("SACCO_INSTALLATION=") }
    ?.substringAfter("=")

android {
    namespace = "org.saccofms.sacco_fms_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // The SACCO's own Application ID (see the block above); the development id when none is configured (never accepted in a release build).
        applicationId = configuredApplicationId?.takeIf { applicationIdProblem(it) == null } ?: developmentApplicationId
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
            // Not minified or obfuscated by default (finding F5: the SACCO decides; see docs/MOBILE_RELEASE_READINESS.md).
            signingConfig = if (releaseKeyProps.isNotEmpty()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
        }
    }
}

// Release-signing guard: a distributable (release APK or bundle) is never signed with the debug key.
// Without android/key.properties the build stops, unless the developer states explicitly, for a
// local test build only, SACCO_ALLOW_DEBUG_SIGNING=true (the result must never be distributed).
gradle.taskGraph.whenReady {
    val releasing = allTasks.any { it.name == "assembleRelease" || it.name == "bundleRelease" }
    if (releasing && !allowLocalTestRelease) {
        // Identity and installation guards: a distributable carries the SACCO's own Application ID and installation file.
        applicationIdProblem(configuredApplicationId)?.let {
            throw GradleException(
                "Refusing to build a release: $it. Set the SACCO's Application ID with -PsaccoApplicationId=... , SACCO_APPLICATION_ID, or applicationId= in android/key.properties " +
                    "(a SACCO decision; it must equal the attestationPackage setting on the server and must not change after phones register)."
            )
        }
        if (chosenInstallation == null || chosenInstallation == "development" || chosenInstallation.endsWith(".example") || chosenInstallation == "installation.example") {
            throw GradleException(
                "Refusing to build a release without the SACCO's own installation file. Put it in assets/config/<name>.json and build with --dart-define=SACCO_INSTALLATION=<name> " +
                    "(the development and example files are never part of a release)."
            )
        }
    }
    if (releasing && releaseKeyProps.isEmpty() && System.getenv("SACCO_ALLOW_DEBUG_SIGNING") != "true") {
        throw GradleException(
            "Refusing to build a release signed with the debug key. Create android/key.properties for your SACCO keystore " +
                "(storeFile, storePassword, keyAlias, keyPassword), or set SACCO_ALLOW_DEBUG_SIGNING=true for a local test build that must not be distributed."
        )
    }
}

// Development and example installation files are never shipped in a distributable: they are removed from the
// release asset bundle (a release also refuses to start with them: AppConfig).
val neverShippedAssets = listOf("development.json", "installation.example.json")
tasks.matching { it.name == "copyFlutterAssetsRelease" }.configureEach {
    doLast {
        (this as? org.gradle.api.tasks.Copy)?.destinationDir?.let { dir ->
            neverShippedAssets.forEach { n -> fileTree(dir).matching { include("**/assets/config/$n") }.files.forEach { it.delete() } }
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
