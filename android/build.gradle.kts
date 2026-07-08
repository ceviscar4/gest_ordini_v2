buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Firebase aggiunto in modo 100% nativo per Kotlin DSL
        classpath("com.google.gms:google-services:4.4.1")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// ---> BLOCCO MAGICO SPOSTATO QUI! <---
// Mettendolo PRIMA di "evaluationDependsOn", Gradle lo accetterà senza errori
// e sovrascriverà l'API di file_picker in modo infallibile.
subprojects {
    afterEvaluate {
        val androidExt = extensions.findByName("android")
        if (androidExt != null) {
            try {
                // 1. Prova il metodo moderno: compileSdk = 36 (Numero Intero)
                val method = androidExt.javaClass.getMethod("setCompileSdk", Int::class.javaPrimitiveType)
                method.invoke(androidExt, 36)
            } catch (e: Exception) {
                try {
                    // 2. Fallback per vecchi plugin: compileSdkVersion("android-36") (Testo String)
                    val methodStr = androidExt.javaClass.getMethod("setCompileSdkVersion", String::class.java)
                    methodStr.invoke(androidExt, "android-36")
                } catch (e2: Exception) {
                    try {
                        // 3. Ultimo fallback: compileSdkVersion(36) (Numero Intero su vecchio metodo)
                        val methodInt = androidExt.javaClass.getMethod("setCompileSdkVersion", Int::class.javaPrimitiveType)
                        methodInt.invoke(androidExt, 36)
                    } catch (e3: Exception) {
                        // Ignora se non trova nulla
                    }
                }
            }
        }
    }
}

// Questo comando valuta l'app e i plugin (ORA SI TROVA DOPO IL NOSTRO BLOCCO)
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}