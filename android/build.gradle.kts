buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Kotlin Gradle Plugin (versi baru, fix EnumEntriesKt error)
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.1.0")

        // Android Gradle Plugin (cocok untuk Kotlin 1.9+ dan Gradle 8.7)
        classpath("com.android.tools.build:gradle:8.9.1")

        classpath("com.google.gms:google-services:4.4.3")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.set(newSubprojectBuildDir)
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
