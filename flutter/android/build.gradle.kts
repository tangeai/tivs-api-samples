import com.android.build.gradle.LibraryExtension

extra["rapidNdkVersion"] = "27.0.12077973"

subprojects {
    if (name != "integration_test") return@subprojects
    afterEvaluate {
        extensions.getByType<LibraryExtension>().ndkVersion = rootProject.extra["rapidNdkVersion"] as String
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://maven.aliyun.com/repository/public") }
        maven { url = uri("https://maven.aliyun.com/repository/central") }
        maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
    }
    configurations.configureEach {
        resolutionStrategy.eachDependency {
            when ("${requested.group}:${requested.name}:${requested.version}") {
                "androidx.test:runner:1.2+" -> useVersion("1.3.0")
                "androidx.test:rules:1.2+" -> useVersion("1.2.0")
                "androidx.test.espresso:espresso-core:3.3+" -> useVersion("3.3.0")
            }
        }
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
