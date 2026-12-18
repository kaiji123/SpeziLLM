plugins {
    id("com.android.application")
    kotlin("android")
}
android {
    namespace = "demo.chat"
    compileSdk = 35
    defaultConfig {
        applicationId = "dev.kaiji123.spezillmpilot"
        minSdk = 31
        targetSdk = 35
        versionCode = 1
        versionName = "0.1"
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
kotlin { jvmToolchain(17) }
dependencies { implementation(project(":llm")) }
