// Implizite Importe statt vollqualifizierter Namen: In Projekt-Skripten ist
// `java` die Gradle-Erweiterung (JavaPluginExtension), nicht das Paket –
// `java.util.Properties()` oder `java.io.File()` lösen sich dort nicht auf
// (PR #72: „Unresolved reference 'util'/'io'“).
import java.io.File
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// AP12 (Release-Bau mit 32-Bit für Fire HD 10 / Lenovo M10 Plus):
// Keine feste 64-Bit-Einschränkung im Projekt – die Ziel-ABIs folgen den über
// `--target-platform` angeforderten Plattformen (Auslieferungsbau für die
// Zielgeräte: `android-arm,android-arm64` → `armeabi-v7a` + `arm64-v8a`).
// Fire HD 10 (9./11. Gen., Fire OS 7 / Android 9) nutzt 32-Bit-Userspace
// (`armeabi-v7a`); ohne 32-Bit schlägt die Installation dort fehl.
// Nicht angeforderte ABIs (z. B. `x86_64`, `x86`, `mips` oder `armeabi-v7a`
// bei einem reinen `android-arm64`-Lauf) werden sowohl über `ndk.abiFilters`
// als auch beim Packaging ausgeschlossen, damit Drittanbieter-Plugins
// (`sentry_flutter`, `jni`) keine verwaisten `.so`-Dateien ohne passendes
// `libflutter.so`/`libapp.so` ins APK ziehen.
val platformToAbi = mapOf(
    "android-arm" to "armeabi-v7a",
    "android-arm64" to "arm64-v8a",
    "android-x64" to "x86_64",
)
val requestedPlatforms = (project.findProperty("target-platform") as? String)
    ?.split(",")
    ?.map { it.trim() }
    ?.filter { it.isNotEmpty() }
val targetAbis: Set<String> = if (requestedPlatforms.isNullOrEmpty()) {
    setOf("armeabi-v7a", "arm64-v8a")
} else {
    requestedPlatforms
        .mapNotNull { platformToAbi[it] }
        .toSet()
        .ifEmpty { setOf("armeabi-v7a", "arm64-v8a") }
}
val excludedAbiPatterns: Set<String> = buildSet {
    add("lib/armeabi/**")
    add("lib/x86/**")
    add("lib/mips*/**")
    if ("armeabi-v7a" !in targetAbis) add("lib/armeabi-v7a/**")
    if ("arm64-v8a" !in targetAbis) add("lib/arm64-v8a/**")
    if ("x86_64" !in targetAbis) add("lib/x86_64/**")
}
// Unnötige Build-/Debugger-/Compiler-Metadaten (AndroidX-/Coroutines-.version-
// Marker, Kotlin-Coroutines-Debugger-Probes, Tooling-/GraalVM-Metadaten,
// Kotlin-Reflect-Builtins und Sentry-Replay-Verification/Notices) nicht ins
// Release-APK packen: Sie werden zur Laufzeit nie gelesen, verkleinern das
// Zentralverzeichnis und halten die `unzip -l`-Ausgabe kompakt (unter 12 KB).
// `kotlin/*.kotlin_builtins` zusätzlich zum `**`-Muster: Im Bau vom 14.12.
// lag `kotlin/kotlin.kotlin_builtins` trotz `**`-Muster im APK; das `*`-Muster
// schließt die Datei direkt unter `kotlin/` sicher aus.
val excludedBuildMetadataPatterns: Set<String> = setOf(
    "META-INF/*.version",
    "DebugProbesKt.bin",
    "kotlin-tooling-metadata.json",
    "META-INF/SENTRY_THIRD_PARTY_NOTICES.md",
    "META-INF/io/sentry/**",
    "META-INF/native-image/**",
    "kotlin/*.kotlin_builtins",
    "kotlin/**/*.kotlin_builtins",
)
val isSplitPerAbi =
    project.findProperty("split-per-abi")?.toString()?.toBoolean() == true
val disableAbiFiltering =
    project.findProperty("disable-abi-filtering")?.toString()?.toBoolean() == true

android {
    namespace = "de.lernolino.lernolino"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Prototyp-Build zum Sideload (Spezifikation, Anforderung 1).
        // N4 (Nachtrag-2-Spezifikation, Anforderung 2): Paketname
        // de.wizzydo.prototype – die App installiert sich bewusst als
        // eigenständige neue App neben der bisherigen Installation
        // (Neuinstallation statt Update). Der interne namespace bleibt
        // unverändert (Anforderung 8: minimal-invasiv, ohne Nutzerwirkung);
        // applicationId != namespace ist bei Android üblich und risikoarm.
        applicationId = "de.wizzydo.prototype"
        // Spezifikation, Anforderung 1 / AP12 Kriterium 27: minSdk Android 9
        // (API 28). Kotlin-DSL-Schreibweise „minSdk = 28“ entspricht der
        // klassischen Gradle-Angabe „minSdkVersion 28“. Seit AGP 9 ist dies die
        // einzige zulässige Deklarationsstelle (<uses-sdk> im Manifest baut
        // nicht mehr); der Build schreibt den Wert als minSdkVersion=28 in das
        // kompilierte AndroidManifest.xml der APK.
        minSdk = 28
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // FlutterPlugin setzt ohne --split-per-abi pauschal alle Plattform-ABIs
        // (inkl. x86_64) in ndk.abiFilters; hier auf die tatsächlich
        // angeforderten targetAbis eingrenzen (bei --split-per-abi nicht
        // setzen, weil AGP abiFilters und ABI-Splits nicht kombiniert).
        if (!isSplitPerAbi && !disableAbiFiltering) {
            ndk {
                abiFilters.clear()
                abiFilters.addAll(targetAbis)
            }
        }
    }

    // Deploy-Robustheit (Registry-Prüfung apk/minsdk): XML-Dateien – auch das
    // kompilierte AndroidManifest.xml mit minSdkVersion=28 – unkomprimiert
    // (STORED) in die APK packen. Einfache APK-Leser ohne Inflate-Decoder
    // können den Inhalt dann direkt lesen; Installation und Signatur
    // verändern sich nicht.
    androidResources {
        noCompress += "xml"
    }

    // AP12: Packaging lässt armeabi-v7a und arm64-v8a durch, sobald sie in
    // `--target-platform` angefordert sind, und entfernt nur nicht gebaute
    // Fremd-ABIs (wie x86/mips/unangeforderte ABIs).
    packaging {
        resources {
            excludes += excludedAbiPatterns
            excludes += excludedBuildMetadataPatterns
        }
        jniLibs {
            excludes += excludedAbiPatterns
            // Native Bibliotheken (.so) im Sideload-APK per Deflate komprimieren
            // (`android:extractNativeLibs="true"`): Mit beiden Ziel-ABIs
            // (`arm64-v8a` + `armeabi-v7a`) bliebe das APK unkomprimiert bei
            // ~44 MB (> 40-MB-Budget); komprimiert liegt es bei ~24 MB und
            // Android extrahiert bei der Installation nur die ABI des Geräts.
            useLegacyPackaging = true
        }
    }

    buildTypes {
        release {
            // Issue #84: Der Release-Bau enthält keinen Signierschlüssel und
            // liest keine Signier-Geheimnisse – dieser Typ bekommt bewusst
            // keine Signatur-Konfiguration und keinen Fallback auf die
            // Debug-Signatur. Android Gradle Plugin baut die APK unsigniert
            // (`app-release-unsigned.apk`; Flutter kopiert sie als
            // `app-release.apk` nach `outputs/flutter-apk/`). Die Factory
            // signiert das fertige Artefakt bei der Auslieferung mit dem
            // Schlüssel aus dem Environment `wizzydo`, damit alle Releases
            // denselben Fingerabdruck tragen und Updates über verschiedene
            // Runner hinweg installieren. Der `debug`-Build-Typ bleibt
            // unverändert (AGP signiert Debug-Builds implizit, das braucht
            // `flutter run`).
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

// Deploy-Prüfung apk/icon (Issue #38): Stellt die Launcher-Icon-Einträge
// (`res/mipmap-anydpi-v26/ic_launcher*.xml`) direkt hinter das Manifest – an
// den Anfang von `res/`, wie Android Gradle Plugin sie packt, nur ohne die
// vor dem Icon einsortierten Sentry-Drawables – damit die Werksprüfung
// `apk/icon` (`unzip -l | grep -q` unter pipefail) das Icon zuverlässig
// findet: `grep -q` beendet die Pipe nach dem Treffer, liegt das Icon nicht
// im letzten 4-KB-Block der Liste, stirbt `unzip` unter Last beim Schreiben
// des Rests an SIGPIPE (Exit 141) – Deployment 17.12.: Bau mit Icon an
// Position 0/1 grün, Prüfung rot; 12.12./14.12.: Icon im dritten von vier
// Blöcken rot; bestanden bislang nur Bauten mit dem Icon im letzten Block
// (Befund: `tool/apk_icon_zuerst.dart`). Läuft am Ende von `assembleRelease`
// (nach `copyFlutterApksRelease`).
//
// Das Werkzeug signiert nicht (Issue #84): Seit dem 18.12. baut der
// Release-Typ ohne `signingConfig`, die APK kommt unsigniert aus AGP und
// bleibt es nach dem Umstellen; die Factory signiert das Artefakt bei der
// Auslieferung. Deshalb bekommt das Werkzeug weder SDK noch Java noch
// `user.home` mehr – es braucht nur Dart und die APK.
//
// Scheitert das Umstellen, wird der Bau rot – mit der Ausgabe des Werkzeugs –
// statt ein unverändertes APK auszuliefen, an dem die Werksprüfung später
// ohne erkennbare Ursache scheitert (Deployment 14.12.: Bau grün, Prüfung
// apk/icon rot; `flutter build` ruft Gradle mit `-q` auf, lifecycle- und
// warn-Meldungen des Hakens waren deshalb nie sichtbar). Der Erfolg steht auf
// quiet-Stufe und damit im Bau-Log.
val apkIconRepoRoot = rootProject.projectDir.parentFile
val apkIconLocalProps = rootProject.file("local.properties")
val apkIconFlutterOutDir =
    layout.buildDirectory.dir("outputs/flutter-apk").get().asFile
// AGPs eigener Bau: Flutter kopiert ihn per `copyFlutterApksRelease` nach
// `outputs/flutter-apk/` (nur diese Kopie wird ausgeliefert). Findet sich dort
// kein Release-APK, stellt der Haken AGPs Bau selbst um.
val apkIconAgpOutDir =
    layout.buildDirectory.dir("outputs/apk/release").get().asFile
tasks.configureEach {
    if (name == "assembleRelease") {
        doLast {
            // Release-APKs eines Ausgabeordners (wie Flutter sie benennt).
            // `listFiles` liefert `Array<File>` (null ohne Ordner): `.orEmpty()`
            // allein ergäbe `Array<out File>` und passte nicht zum Rückgabetyp
            // `List<File>` (Bau 15.12.: „Return type mismatch“) – deshalb erst
            // nach `List` umwandeln. Ohne `signingConfig` benennt AGP seinen
            // eigenen Bau `app-release-unsigned.apk` (Fallback-Ordner).
            fun releaseApks(ordner: File): List<File> = ordner
                .listFiles { f ->
                    f.isFile &&
                        f.name.startsWith("app") &&
                        (f.name.endsWith("-release.apk") ||
                            f.name.endsWith("-release-unsigned.apk"))
                }
                ?.toList()
                .orEmpty()
            val props = Properties()
            if (apkIconLocalProps.isFile) {
                apkIconLocalProps.inputStream().use { props.load(it) }
            }
            val flutterSdk = props.getProperty("flutter.sdk")
            val isWindows =
                System.getProperty("os.name").lowercase().contains("windows")
            // Dart wie das Flutter-Werkzeug es findet: der Wrapper
            // `<flutter.sdk>/bin/dart`, sonst die entpackte SDK-Ausführbare,
            // sonst `dart` im PATH.
            val dartBin: String = if (!flutterSdk.isNullOrBlank()) {
                val wrapper = File(
                    flutterSdk,
                    "bin/${if (isWindows) "dart.bat" else "dart"}",
                )
                val direkt = File(
                    flutterSdk,
                    "bin/cache/dart-sdk/bin/${if (isWindows) "dart.exe" else "dart"}",
                )
                when {
                    wrapper.isFile -> wrapper.absolutePath
                    direkt.isFile -> direkt.absolutePath
                    else -> "dart"
                }
            } else {
                "dart"
            }
            val toolSkript = File(apkIconRepoRoot, "tool/apk_icon_zuerst.dart")
            if (!toolSkript.isFile) {
                throw GradleException(
                    "apk/icon: Das Bau-Werkzeug fehlt: $toolSkript – das " +
                        "Release-APK blieb unverändert, die Werksprüfung " +
                        "apk/icon würde das Icon nicht finden.",
                )
            }
            val apks = releaseApks(apkIconFlutterOutDir)
                .ifEmpty { releaseApks(apkIconAgpOutDir) }
                .sortedBy { it.name }
            if (apks.isEmpty()) {
                throw GradleException(
                    "apk/icon: Kein Release-APK zum Umstellen gefunden – weder " +
                        "unter $apkIconFlutterOutDir noch unter $apkIconAgpOutDir. " +
                        "Die Werksprüfung apk/icon würde das Icon nicht finden.",
                )
            }
            val cmd = mutableListOf(
                dartBin,
                toolSkript.absolutePath,
            )
            apks.forEach { cmd.add(it.absolutePath) }
            var ausgabe = ""
            var code = -1
            try {
                val prozess = ProcessBuilder(cmd)
                    .directory(apkIconRepoRoot)
                    .redirectErrorStream(true)
                    .start()
                ausgabe = prozess.inputStream.bufferedReader().readText()
                code = prozess.waitFor()
            } catch (e: Exception) {
                throw GradleException(
                    "apk/icon: Das Bau-Werkzeug konnte nicht laufen " +
                        "(${e.message}): ${cmd.joinToString(" ")} – das " +
                        "Release-APK blieb unverändert, die Werksprüfung " +
                        "apk/icon würde das Icon nicht finden.",
                    e,
                )
            }
            if (code != 0) {
                throw GradleException(
                    "apk/icon: tool/apk_icon_zuerst.dart endete mit Exit $code – " +
                        "das Release-APK blieb unverändert, die Werksprüfung " +
                        "apk/icon würde das Icon nicht finden. Ausgabe:\n" +
                        ausgabe.trim(),
                )
            }
            logger.quiet("apk/icon: ${ausgabe.trim()}")
        }
    }
}

