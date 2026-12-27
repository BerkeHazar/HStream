import java.io.File
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // Flutter Gradle eklentisi Android ve Kotlin eklentilerinden sonra uygulanır.
    id("dev.flutter.flutter-gradle-plugin")
}

// Kalıcı sürüm imzası: `android/key.properties` ya da `.secrets/key.properties`
// dosyasından okunur. Dosya yoksa release derlemesi hata ayıklama anahtarına
// düşer; bu durumda APK eski sürümün üzerine kurulamaz.
val keystoreProperties = Properties()
var hasReleaseKeystore = false
val keystoreCandidates = listOf(
    rootProject.file("key.properties"),
    rootProject.file("../.secrets/key.properties"),
)
for (candidate in keystoreCandidates) {
    if (!candidate.exists()) continue
    FileInputStream(candidate).use { input -> keystoreProperties.load(input) }
    val storePath = keystoreProperties.getProperty("storeFile")
    val alias = keystoreProperties.getProperty("keyAlias")
    if (storePath.isNullOrBlank() || alias.isNullOrBlank()) continue
    var storeFile = File(storePath)
    if (!storeFile.isAbsolute) storeFile = File(candidate.parentFile, storePath)
    if (!storeFile.exists()) {
        val fallback = File(candidate.parentFile, "hstream-release.jks")
        if (fallback.exists()) {
            storeFile = fallback
            keystoreProperties.setProperty("storeFile", storeFile.absolutePath)
        }
    }
    if (storeFile.exists()) {
        // Göreli yolları her zaman mutlak yola çevir; Gradle göreli storeFile
        // değerini app modülüne göre çözer ve imzalama bozulur.
        keystoreProperties.setProperty("storeFile", storeFile.absolutePath)
        hasReleaseKeystore = true
        break
    }
}

android {
    // Yeni kaynak kodu paketi: com.hstream.app.
    namespace = "com.hstream.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Kurulum kimliği eski sürümle aynıdır; böylece mevcut kurulumların
        // üzerine güncelleme kurulabilir. Kotlin namespace'i com.hstream.app'dir.
        applicationId = "io.github.berkehazar.hstream"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = File(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                storeType = keystoreProperties.getProperty("storeType") ?: "pkcs12"
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    packaging {
        // libmpv / FFmpeg yerel kütüphanelerini sıkıştırmadan paketle.
        jniLibs {
            useLegacyPackaging = true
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
