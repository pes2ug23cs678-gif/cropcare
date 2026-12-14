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
// Force every Android plugin subproject to compile against API 36.
// Some plugins (e.g. file_picker) baseline to 34, but a transitive AAR
// (flutter_plugin_android_lifecycle) now requires consumers at 36+.
// Registered BEFORE evaluationDependsOn(":app") below, so the hook is in
// place before that line forces :app to evaluate.
subprojects {
    fun configureAndroid() {
        val androidExt = extensions.findByName("android")
        if (androidExt is com.android.build.gradle.BaseExtension) {
            androidExt.compileSdkVersion(36)
            // The lint bundled with this AGP needs JDK 21 (uses List.removeLast);
            // on JDK 17 it crashes. Lint is not needed to produce the APK, so skip it.
            androidExt.lintOptions.apply {
                isCheckReleaseBuilds = false
                isAbortOnError = false
            }
        }
    }
    if (state.executed) configureAndroid() else afterEvaluate { configureAndroid() }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
