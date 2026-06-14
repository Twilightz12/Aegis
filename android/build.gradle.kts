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

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Some plugins (e.g. battery_plus) hardcode an old compileSdk (33) whose
// AndroidX transitive deps now demand compileSdk 34+. Bump every plugin
// module to a modern compileSdk after it has configured itself. (:app is
// excluded: it's force-evaluated above and already targets a modern SDK.)
subprojects {
    if (name != "app") {
        afterEvaluate {
            val android = extensions.findByName("android")
            if (android is com.android.build.api.dsl.LibraryExtension) {
                android.compileSdk = 36
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
