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
    "appOpen" to "ca-app-pub-3940256099942544/9257395921",
)
val realAdIds = Properties().apply {
    val file = rootProject.file("ad_ids.local.properties")
    if (file.exists()) file.reader().use { load(it) }
}

// Khóa ký bản đưa lên Play, chỉ có trên máy phát hành.
val uploadKeyFile = rootProject.file("key.properties")
val uploadKey = Properties().apply {
    if (uploadKeyFile.exists()) uploadKeyFile.reader().use { load(it) }
}

android {
    namespace = "com.renolation.sinhton"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.renolation.sinhton"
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

    signingConfigs {
        if (uploadKeyFile.exists()) {
            create("upload") {
                storeFile = file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKey.getProperty("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Chưa có khóa thì để trống, không ký tạm bằng khóa debug.
            signingConfig = signingConfigs.findByName("upload")
            proguardFiles("proguard-rules.pro")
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

// Play từ chối AAB chưa ký, nên dừng sớm thay vì tạo ra file không dùng được.
tasks.matching { it.name == "bundleRelease" }.configureEach {
    doFirst {
        if (!uploadKeyFile.exists()) {
            throw GradleException(
                "android/key.properties is missing. It must set storeFile, " +
                    "storePassword, keyAlias and keyPassword of the upload key.",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Chỉ để biên dịch lớp Application; bản dùng lúc chạy do posthog_flutter chọn.
    compileOnly("com.posthog:posthog-android:4.4.0")
}

flutter {
    source = "../.."
}
