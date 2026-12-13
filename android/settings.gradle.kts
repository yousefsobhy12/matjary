pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
        // Paymob Flutter SDK resolves its native dependencies
        // from JitPack (official SDK setup).
        maven { url = uri("https://jitpack.io") }
    }
}

// The Paymob Flutter SDK bundles a local Maven repo with its
// native Android SDK; official setup injects it here, reading
// the plugin path from .flutter-plugins-dependencies so the
// path stays correct for git installs.
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)

    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://storage.googleapis.com/download.flutter.io") }
        maven { url = uri("https://jitpack.io") }

        val flutterPluginsDeps = file("../.flutter-plugins-dependencies")
        if (flutterPluginsDeps.exists()) {
            @Suppress("UNCHECKED_CAST")
            val json =
                groovy.json.JsonSlurper().parse(flutterPluginsDeps)
                    as Map<String, Any>
            @Suppress("UNCHECKED_CAST")
            val androidPlugins =
                ((json["plugins"] as? Map<String, Any>)?.get("android")
                    as? List<Map<String, Any>>) ?: emptyList()
            androidPlugins
                .find { it["name"] == "flutter_paymob_sdk" }
                ?.get("path")
                ?.let { maven { url = uri("${it}android/libs") } }
        }
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
    id("org.jetbrains.kotlin.android") version "2.4.20" apply false
}

include(":app")
