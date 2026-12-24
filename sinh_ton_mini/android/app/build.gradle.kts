import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ID thử nghiệm của Google. Debug và profile luôn dùng bộ này; release dùng ID
// thật trong ad_ids.local.properties.
val testAdIds = mapOf(
    "app" to "ca-app-pub-3940256099942544~3347511713",
    "banner" to "ca-app-pub-3940256099942544/6300978111",
    "interstitial" to "ca-app-pub-3940256099942544/1033173712",
    "rewarded" to "ca-app-pub-3940256099942544/5224354917",
)
val realAdIds = Properties().apply {
    val file = rootProject.file("ad_ids.local.properties")
    if (file.exists()) file.reader().use { load(it) }
}

android {
    namespace = "com.example.sinh_ton_mini"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.sinh_ton_mini"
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
        for ((name, id) in testAdIds) manifestPlaceholders["ad_$name"] = id
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            for (name in testAdIds.keys) {
                manifestPlaceholders["ad_$name"] = realAdIds.getProperty(name, "")
            }
        }
    }
}

// Chặn build release khi thiếu ID thật, để không lỡ phát hành bản dùng ID thử
// nghiệm.
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        for ((name, testId) in testAdIds) {
            val separator = if ('~' in testId) "~" else "/"
            val id = realAdIds.getProperty(name, "")
            val isReal = Regex("ca-app-pub-\\d{16}$separator\\d{10}").matches(id) &&
                "3940256099942544" !in id
            if (!isReal) {
                throw GradleException(
                    "Ad ID '$name' is missing or not a real AdMob ID. Copy " +
                        "android/ad_ids.example.properties to ad_ids.local.properties and fill it in.",
                )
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
