plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.alchemistlab.watersort.android"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.alchemistlab.watersort.android"
        minSdk = 24
        targetSdk = 35
        versionCode = 1
        versionName = "1.0.0"
    }

    signingConfigs {
        create("release") {
            storeFile = file("watersort-release.jks")
            storePassword = System.getenv("WS_STORE_PASS") ?: "WaterSort2026!"
            keyAlias = System.getenv("WS_KEY_ALIAS") ?: "watersort_key"
            keyPassword = System.getenv("WS_KEY_PASS") ?: "WaterSort2026!"
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            signingConfig = signingConfigs.getByName("release")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("com.google.android.gms:play-services-ads:23.6.0")
    implementation("com.android.billingclient:billing-ktx:7.1.1")
}
