import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// release 签名：android/key.properties + 仓库外的 keystore（均在 .gitignore 中）。
// 没有配置时回退到 debug 签名，保证别人 clone 后也能直接 build。
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}
val releaseStoreFile = keystorePropertiesFile.takeIf { it.exists() }
    ?.let { keystoreProperties.getProperty("storeFile") }
    ?.let { file(it) }
val hasReleaseKey = releaseStoreFile?.exists() == true

android {
    namespace = "com.fitmark.fitmark_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.fitmark.fitmark_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // 有 release keystore 时用正式签名（v1+v2+v3），否则回退 debug 签名。
            signingConfig = if (hasReleaseKey) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
            // ML Kit 的加速度模块带 WorkManager 2.7.0，R8 会把 Room 生成的
            // WorkDatabase_Impl 裁掉/改名，导致启动时 androidx.startup 崩
            // （Failed to create an instance of androidx.work.impl.WorkDatabase）。
            // 本阶段先关掉压缩/混淆；以后要开，必须补 proguard 保留规则再真机验证。
            isMinifyEnabled = false
            isShrinkResources = false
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
