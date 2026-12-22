import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. The keystore and its passwords never live in the repo.
// The build reads a key.properties file from, in order:
//   1. the FLIQ_KEY_PROPERTIES environment variable (a path), or
//   2. android/key.properties (git ignores it).
// android/key.properties may hold the four keys itself, or a single line
//   include=/path/to/real.properties
// that points at a file kept outside the repo. See RELEASING.md.
val keystoreProperties = Properties()
val envKeyProperties = System.getenv("FLIQ_KEY_PROPERTIES")?.takeIf { it.isNotBlank() }
val keystorePropertiesFile: File? = when {
    envKeyProperties != null -> file(envKeyProperties).also {
        if (!it.exists()) throw GradleException("FLIQ_KEY_PROPERTIES points at a missing file: $envKeyProperties")
    }
    rootProject.file("key.properties").exists() -> rootProject.file("key.properties")
    else -> null
}
keystorePropertiesFile?.let { f ->
    FileInputStream(f).use { keystoreProperties.load(it) }
    keystoreProperties.getProperty("include")?.let { inc ->
        val target = file(inc)
        if (!target.exists()) throw GradleException("key.properties include points at a missing file: $inc")
        keystoreProperties.clear()
        FileInputStream(target).use { keystoreProperties.load(it) }
    }
}
val hasReleaseKey = keystoreProperties.getProperty("storeFile") != null

android {
    namespace = "cash.fliq.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "cash.fliq.app"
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
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // With a release key (see above) the APK is signed for the store;
            // without one, with the debug key so `flutter run --release`
            // still works on your own phone. Store builds must never use the
            // debug key: set FLIQ_REQUIRE_RELEASE_KEY=1 to fail instead.
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                if (System.getenv("FLIQ_REQUIRE_RELEASE_KEY") == "1") {
                    throw GradleException("No release key found. Set FLIQ_KEY_PROPERTIES or create android/key.properties.")
                }
                signingConfigs.getByName("debug")
            }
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
