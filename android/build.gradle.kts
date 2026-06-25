allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

// IMPORTANT: register this subprojects {} block BEFORE the one
// below that calls `evaluationDependsOn(":app")`. Otherwise Gradle
// throws "Cannot run Project.afterEvaluate(Action) when the project
// is already evaluated" — see gray_part_pitfalls #7.
subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // Several plugins on the gray side (firebase_messaging,
    // file_picker, flutter_local_notifications, …) still ship
    // android-library modules with compileSdk = 34. Their
    // transitive deps (flutter_plugin_android_lifecycle for one)
    // require compileSdk ≥ 36. Force everyone up.
    afterEvaluate {
        extensions
            .findByType(com.android.build.gradle.LibraryExtension::class.java)
            ?.apply {
                if ((compileSdk ?: 0) < 36) {
                    compileSdk = 36
                }
            }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
