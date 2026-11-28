import java.util.Properties

val ksProps = Properties().apply {
    val f = listOf("key.properties", "keystore.properties").map { rootProject.file(it) }.firstOrNull { it.exists() }
    if (f != null) f.inputStream().use { load(it) }
}

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    lint { checkReleaseBuilds = false }
    namespace = "com.ryovx.auth"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    packaging {
        jniLibs {
            // Keep the APK honest: only the ABI the Flutter build produced.
            excludes += setOf("lib/armeabi-v7a/**", "lib/x86_64/**")
        }
    }

    defaultConfig {
        applicationId = "com.ryovx.auth"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The Flutter build only produces libapp.so for the requested target
        // platform; without this the bundled plugins still add their 32-bit and
        // x86_64 .so files and the APK claims ABI support it cannot serve.
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    val hasKeystore = ksProps.getProperty("storeFile") != null

    val debugKeystore = file("${System.getProperty("user.home")}/.android/debug.keystore")

    signingConfigs {
        if (hasKeystore) {
            create("ryovx") {
                storeFile = file(ksProps.getProperty("storeFile"))
                storePassword = ksProps.getProperty("storePassword")
                keyAlias = ksProps.getProperty("keyAlias")
                keyPassword = ksProps.getProperty("keyPassword")
            }
        }
        // Explicit debug-keystore config for release builds that are only meant to be
        // installed and tried. The built-in debug config signs with v2 only on
        // minSdk 24+, and some OEM installers reject a v2-only APK as an invalid
        // package, so v1 (JAR), v2 and v3 are all enabled here.
        if (debugKeystore.exists()) {
            create("ryovxDebug") {
                storeFile = debugKeystore
                storePassword = "android"
                keyAlias = "androiddebugkey"
                keyPassword = "android"
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            if (hasKeystore) {
                signingConfig = signingConfigs.getByName("ryovx")
            } else if (project.hasProperty("ryovxTestSign") && debugKeystore.exists()) {
                signingConfig = signingConfigs.getByName("ryovxDebug")
            } else if (project.hasProperty("ryovxTestSign")) {
                signingConfig = signingConfigs.getByName("debug")
            }
            isMinifyEnabled = !project.hasProperty("ryovxNoMinify")
            isShrinkResources = !project.hasProperty("ryovxNoMinify")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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

dependencies {
    implementation("com.google.zxing:core:3.5.3")
    implementation("androidx.activity:activity:1.9.3")
    implementation("androidx.camera:camera-core:1.3.4")
    implementation("androidx.camera:camera-camera2:1.3.4")
    implementation("androidx.camera:camera-lifecycle:1.3.4")
    implementation("androidx.camera:camera-view:1.3.4")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20231013")
}
