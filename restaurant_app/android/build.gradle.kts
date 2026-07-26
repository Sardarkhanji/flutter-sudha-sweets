allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

fun forceLibraryCompileSdk35(androidExtension: Any) {
    runCatching {
        val setCompileSdk = androidExtension.javaClass.methods.find {
            it.name == "setCompileSdk" && it.parameterCount == 1
        }
        val setCompileSdkVersion = androidExtension.javaClass.methods.find {
            it.name == "setCompileSdkVersion" && it.parameterCount == 1
        }
        val compileSdkVersion = androidExtension.javaClass.methods.find {
            it.name == "compileSdkVersion" && it.parameterCount == 1
        }

        fun invokeWithBestArg(method: java.lang.reflect.Method) {
            val param = method.parameterTypes.firstOrNull()
            val arg: Any = if (param == String::class.java) "android-35" else 35
            method.invoke(androidExtension, arg)
        }

        when {
            setCompileSdk != null -> invokeWithBestArg(setCompileSdk)
            setCompileSdkVersion != null -> invokeWithBestArg(setCompileSdkVersion)
            compileSdkVersion != null -> invokeWithBestArg(compileSdkVersion)
        }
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

subprojects {
    plugins.withId("com.android.library") {
        val androidExtension = extensions.findByName("android") ?: return@withId
        forceLibraryCompileSdk35(androidExtension)
        val getNamespace = androidExtension.javaClass.methods.find {
            it.name == "getNamespace" && it.parameterCount == 0
        }
        val setNamespace = androidExtension.javaClass.methods.find {
            it.name == "setNamespace" && it.parameterCount == 1
        }

        if (getNamespace != null && setNamespace != null) {
            val currentNamespace = getNamespace.invoke(androidExtension) as? String
            if (currentNamespace.isNullOrBlank()) {
                val fallbackNamespace = "dev.local.${project.name.replace('-', '_')}"
                setNamespace.invoke(androidExtension, fallbackNamespace)
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
