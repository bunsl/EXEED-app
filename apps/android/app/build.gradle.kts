plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

fun buildConfigString(value: String): String =
    "\"" + value.replace("\\", "\\\\").replace("\"", "\\\"") + "\""

android {
    namespace = "com.example.exeed"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.example.exeed"
        minSdk = 26
        targetSdk = 35
        versionCode = 1
        versionName = "0.1.0"
        buildConfigField(
            "String",
            "EXEED_EAPP_APP_ID",
            buildConfigString(System.getenv("EXEED_EAPP_APP_ID")?.trim().orEmpty()),
        )
        buildConfigField(
            "String",
            "EXEED_EAPP_SECRET",
            buildConfigString(System.getenv("EXEED_EAPP_SECRET")?.trim().orEmpty()),
        )
        buildConfigField(
            "String",
            "EXEED_TSP_APP_ID",
            buildConfigString(System.getenv("EXEED_TSP_APP_ID")?.trim().orEmpty()),
        )
        buildConfigField(
            "String",
            "EXEED_TSP_SECRET",
            buildConfigString(System.getenv("EXEED_TSP_SECRET")?.trim().orEmpty()),
        )
        buildConfigField(
            "String",
            "EXEED_EAPP_BASE_URL",
            buildConfigString(System.getenv("EXEED_EAPP_BASE_URL")?.trim().orEmpty()),
        )
        buildConfigField(
            "String",
            "EXEED_TSP_BASE_URL",
            buildConfigString(System.getenv("EXEED_TSP_BASE_URL")?.trim().orEmpty()),
        )
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    packaging {
        resources {
            excludes += "/META-INF/{AL2.0,LGPL2.1}"
        }
    }

    sourceSets {
        getByName("test").resources.srcDir(rootProject.file("../../protocol"))
    }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2024.12.01")

    implementation(composeBom)
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.7")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")

    debugImplementation("androidx.compose.ui:ui-tooling")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
