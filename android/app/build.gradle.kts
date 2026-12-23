plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "io.github.datahearth.pecule"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    val keystorePassword = System.getenv("KEYSTORE_PASSWORD")

    defaultConfig {
        applicationId = "io.github.datahearth.pecule"
        // Builds made without the release key install next to the edge APK
        // instead of clashing with its signature.
        if (keystorePassword == null) applicationIdSuffix = ".debug"
        manifestPlaceholders["appLabel"] = if (keystorePassword == null) "Pécule debug" else "Pécule"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePassword != null) {
            create("release") {
                storeFile = file("release.jks")
                storePassword = keystorePassword
                keyAlias = "pecule"
                keyPassword = keystorePassword
            }
        }
    }

    buildTypes {
        release {
            // Without the key (any local build), fall back to the debug keys
            // so `flutter run --release` still works.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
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
