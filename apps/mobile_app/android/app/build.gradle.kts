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

    signingConfigs {
        // A development key committed with the project, so every build has the
        // same signing identity and an update installs over the previous one.
        // It is not a store key: a release for distribution needs its own.
        create("rc") {
            storeFile = file("rc-release.jks")
            storePassword = "rcdesignsuite"
            keyAlias = "rc"
            keyPassword = "rcdesignsuite"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("rc")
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
