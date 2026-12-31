import java.io.File
import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Apply Google Services only when google-services.json is present so local dev
// and CI builds without Firebase secrets remain green.
if (file("google-services.json").isFile) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.exma.exma_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.exma.exma_mobile"
        minSdk = maxOf(23, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val keystorePropertiesFile = rootProject.file("key.properties")
    val keystoreProperties = Properties()
    if (keystorePropertiesFile.isFile) {
        FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
    }

    val releaseStorePath = keystoreProperties.getProperty("storeFile")?.trim().orEmpty()
    val releaseStoreFile: File? = if (releaseStorePath.isNotEmpty()) {
        listOf(file(releaseStorePath), rootProject.file(releaseStorePath))
            .firstOrNull { it.isFile }
    } else {
        null
    }
    val releaseStorePassword = keystoreProperties.getProperty("storePassword")?.trim().orEmpty()
    val releaseKeyAlias = keystoreProperties.getProperty("keyAlias")?.trim().orEmpty()
    val releaseKeyPassword = keystoreProperties.getProperty("keyPassword")?.trim().orEmpty()
    val hasReleaseKeystore = releaseStoreFile != null &&
        releaseStorePassword.isNotEmpty() &&
        releaseKeyAlias.isNotEmpty() &&
        releaseKeyPassword.isNotEmpty()
    val requireReleaseSigning =
        System.getenv("EXMA_REQUIRE_RELEASE_SIGNING")?.equals("true", ignoreCase = true) == true ||
            providers.gradleProperty("exmaRequireReleaseSigning").orNull?.equals("true", ignoreCase = true) == true

    if (keystorePropertiesFile.isFile && !hasReleaseKeystore) {
        throw GradleException(
            "Invalid android/key.properties: storeFile, storePassword, keyAlias, and keyPassword must be non-empty and point to an existing keystore file."
        )
    }
    if (requireReleaseSigning && !hasReleaseKeystore) {
        throw GradleException(
            "Release signing is required (EXMA_REQUIRE_RELEASE_SIGNING=true / -PexmaRequireReleaseSigning=true), but a valid android/key.properties and keystore file were not found."
        )
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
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

// Bundled recognizer and local image processing; no Play Services model download.
dependencies {
    implementation("com.google.mlkit:text-recognition:16.0.1")
    implementation("org.opencv:opencv:4.13.0")
    implementation("androidx.exifinterface:exifinterface:1.4.1")
    implementation("androidx.core:core-ktx:1.15.0")
    implementation(platform("com.google.firebase:firebase-bom:33.12.0"))
    implementation("com.google.firebase:firebase-messaging")
}
