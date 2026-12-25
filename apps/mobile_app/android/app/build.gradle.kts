plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.rc_design_suite_app"
    compileSdk = flutter.compileSdkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.rc_design_suite_app"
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

        // One ABI, arm64-v8a, which is every phone made since about 2016 and
        // his own. Passing --target-platform android-arm64 was not enough: the
        // APK still carried the arm32 and x86_64 engines, 24.4 MB of download
        // on metered data where 13 MB does the same job. This is a filter, not
        // a split: one file, one APK, still the same app.
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    // The release key is not in this repository and not in this file: the
    // repository is public, and a key anyone can download is a key anyone can
    // sign a fake update with. The build here produces the unsigned file; the
    // key signs it afterwards, where the key is kept. A build given a keystore
    // in its environment signs with it, so the same file can be produced on a
    // machine that holds the key.
    val keystorePath: String? = System.getenv("KEYSTORE_PATH")
    signingConfigs {
        if (!keystorePath.isNullOrBlank()) {
            create("rc") {
                storeFile = file(keystorePath)
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = System.getenv("KEY_ALIAS")
                keyPassword = System.getenv("KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePath.isNullOrBlank()) null else signingConfigs.getByName("rc")
        }
    }

    // One ABI in the file: arm64-v8a, which is his phone and every phone made
    // since about 2016. The ndk filter above and --target-platform
    // android-arm64 were both ignored by the Flutter plugin, which put the
    // arm32 and x86_64 engines back in (24.4 MB against 13 MB for the same
    // app). Excluding the other engines' folders is done by the packaging step
    // after the plugin has had its say, so nothing can add them back.
    packaging {
        jniLibs {
            excludes += setOf("lib/armeabi-v7a/**", "lib/x86/**", "lib/x86_64/**")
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
