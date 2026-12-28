import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'gradle_text.dart';

/// Abnahme AP1 (Issue #84 – „Release-Signing aus Secret: Factory signiert statt
/// Debug-Schlüssel des Runners“).
///
/// Geprüftes Akzeptanzkriterium der Spezifikation (AK1, `[test]`):
/// „Der Build-Typ `release` in `android/app/build.gradle.kts` hat keine
/// `signingConfig` mehr; die Debug-Signierung ist an beiden Stellen entfernt,
/// das Projekt enthält keine Keystore-Datei, und keine Gradle-Datei liest
/// `SIGNIER_SCHLUESSEL`, `SIGNIER_PASSWORT` oder `SIGNIER_ALIAS`.“
///
/// Die Signatur ist aus dem Bau in die Auslieferung gewandert: Das Projekt
/// baut die Release-APK ohne jeden Schlüssel, die Factory signiert das fertige
/// Artefakt mit dem Schlüssel aus dem Environment `wizzydo`. Bis zum 18.12.
/// signierte der Release-Build-Typ mit dem Debug-Schlüssel des Runners
/// (`signingConfig = signingConfigs.getByName("debug")`, zwei Stellen) – weil
/// dieser Schlüssel mit dem Runner wechselt, scheiterte jedes Update, das ein
/// anderer Runner gebaut hatte. Dieser Test sichert den schlüsselfreien Zustand
/// dauerhaft; er ist ein reiner Dateitest (Entwurf, Abschnitt 7): Die App wird
/// nicht gestartet, es braucht weder Schlüssel noch APK.
///
/// - AK1-1: Der `release`-Block in `buildTypes` von
///   `android/app/build.gradle.kts` (per Klammermatching extrahiert,
///   Kommentare ignoriert) enthält kein `signingConfig`; die Debug-Signatur des
///   Runners steht nirgends mehr in der Datei – weder
///   `signingConfigs.getByName("debug")` noch ein Fallback auf
///   `signingConfigs.debug`. Und außerhalb der Build-Typen (z. B. in
///   `defaultConfig`, von der AGP die Angabe an Build-Typen ohne eigene
///   vererbt) steht ebenfalls keine `signingConfig` – nur der `debug`-Typ
///   dürfte eine haben (AGP signiert Debug-Builds ohnehin implizit).
/// - AK1-2: Keine Gradle-Datei im Projekt (`*.gradle`, `*.gradle.kts`,
///   `gradle.properties`; die liegen unter `android/`, gesucht wird überall
///   außerhalb der Bau- und Cache-Ordner) enthält `SIGNIER_SCHLUESSEL`,
///   `SIGNIER_PASSWORT` oder `SIGNIER_ALIAS`. Gesucht wird nur in
///   Gradle-Dateien: Eine Suche über das ganze Projekt fände die
///   Zeichenketten in diesem Test selbst und schläge immer fehl.
/// - AK1-3: Keine Keystore-Datei im Projekt (`*.jks`, `*.keystore`, `*.p12`,
///   dazu die zugehörige Passwortdatei `key.properties`), gesucht außerhalb
///   von `build/`, `.dart_tool/` und `.git/` – dort liegen Zwischenerzeugnisse
///   des Baus, keine Projektdateien.
/// - AK1 (Erkennung): Die Block-Extraktion und die Muster erkennen den alten
///   Zustand (Debug-Signatur im `release`-Block, auch in verschachtelten
///   Klammern und neben Zeichenketten mit Klammern; eine `signingConfig` in
///   `defaultConfig`) und melden eine Signaturkonfiguration, die nur in einem
///   Kommentar oder im `debug`-Typ steht, nicht – so wie in AP10-23a
///   (Erkennung) ist hier die Erkennung selbst getestet.
void main() {
  /// Muster für die Debug-Signatur des Runners in der Kotlin-DSL: als
  /// Accessor (`signingConfigs.debug`, auch mit sicherem Zugriff) oder über
  /// `getByName("debug")`.
  final debugSignatur = RegExp(
    r'signingConfigs\s*(?:\??\.\s*debug\b|\.\s*getByName\s*\(\s*"debug"\s*\))',
  );

  /// `signingConfig` (Eigenschaft des Build-Typs), nicht der Container
  /// `signingConfigs`.
  final signingConfig = RegExp(r'\bsigningConfig\b');
  const geheimnisse = <String>[
    'SIGNIER_SCHLUESSEL',
    'SIGNIER_PASSWORT',
    'SIGNIER_ALIAS',
  ];
  bool istKeystore(String pfad) {
    final name = pfad.split('/').last.toLowerCase();
    return name.endsWith('.jks') ||
        name.endsWith('.keystore') ||
        name.endsWith('.p12') ||
        name == 'key.properties';
  }

  /// [code] (ohne Kommentare) ohne den `debug`-Block unter `buildTypes`: In
  /// diesem Rest darf keine `signingConfig` stehen – weder im `release`-Block
  /// noch außerhalb der Build-Typen. Ein `defaultConfig { signingConfig = … }`
  /// z. B. unterschlösse der Prüfung des `release`-Blocks, obwohl Android
  /// Gradle Plugin die Angabe an Build-Typen ohne eigene vererbt – der
  /// Release-Bau wäre signiert. Nur der `debug`-Typ darf eine haben (AGP
  /// signiert Debug-Builds ohnehin implizit).
  String ohneDebugBlock(String code) {
    final buildTypes = blockSpanne(code, 'buildTypes');
    if (buildTypes == null) return code;
    final inhalt = code.substring(buildTypes.anfang, buildTypes.ende);
    final debug = blockSpanne(inhalt, 'debug');
    if (debug == null) return code;
    final inhaltOhneDebug =
        inhalt.substring(0, debug.anfang) +
        (' ' * (debug.ende - debug.anfang)) +
        inhalt.substring(debug.ende);
    return code.substring(0, buildTypes.anfang) +
        inhaltOhneDebug +
        code.substring(buildTypes.ende);
  }

  group('AP1 (Issue 84) Release ohne Signierschlüssel – AK1', () {
    test('AK1-1: Der Build-Typ `release` in android/app/build.gradle.kts hat '
        'keine `signingConfig` mehr – auch nicht über defaultConfig oder eine '
        'andere Stelle außerhalb der Build-Typen; die Debug-Signierung ist an '
        'beiden Stellen entfernt – nirgends `signingConfigs.getByName("debug")`, '
        'kein Fallback auf `signingConfigs.debug`', () {
      final gradle = File('android/app/build.gradle.kts');
      expect(gradle.existsSync(), isTrue, reason: '${gradle.path} fehlt.');
      final code = ohneKommentare(gradle.readAsStringSync());

      final buildTypes = block(code, 'buildTypes');
      expect(
        buildTypes,
        isNotNull,
        reason:
            'In ${gradle.path} ist kein `buildTypes { … }`-Block auffindbar – '
            'der Release-Build-Typ muss dort ohne Signatur bleiben.',
      );
      final release = block(buildTypes!, 'release');
      expect(
        release,
        isNotNull,
        reason: 'In `buildTypes` von ${gradle.path} fehlt der `release`-Block.',
      );
      expect(
        signingConfig.hasMatch(release!),
        isFalse,
        reason:
            'Der Build-Typ `release` in ${gradle.path} setzt eine '
            '`signingConfig` – die Release-APK würde mit einem Schlüssel aus '
            'dem Bau signiert (Issue #84, AK1). Block:\n$release',
      );

      // Beide Stellen der bisherigen Zuweisung
      // `signingConfig = signingConfigs.getByName("debug")` sind entfernt:
      // Nirgends in der Datei verweist der Bau noch auf die Debug-Signatur
      // des Runners – auch nicht als Fallback.
      expect(
        debugSignatur.hasMatch(code),
        isFalse,
        reason:
            '${gradle.path} referenziert noch die Debug-Signatur des Runners '
            '(`signingConfigs.getByName("debug")` bzw. `signingConfigs.debug`) '
            '– Issue #84, AK1: an beiden Stellen entfernen, kein Fallback.',
      );

      // Außerhalb des `debug`-Typs steht nirgends eine `signingConfig`: Der
      // Release-Bau enthält keinen Schlüssel (Anforderung 1), und Android
      // Gradle Plugin vererbt die Angabe aus `defaultConfig` an Build-Typen
      // ohne eigene – der Release-Bau wäre signiert, ohne dass der
      // `release`-Block etwas davon zeigt. Nur der `debug`-Typ darf eine haben
      // (AGP signiert Debug-Builds ohnehin implizit; der Typ bleibt
      // unverändert).
      final rest = ohneDebugBlock(code);
      expect(
        signingConfig.hasMatch(rest),
        isFalse,
        reason:
            'Außerhalb des `debug`-Build-Typs setzt ${gradle.path} eine '
            '`signingConfig` (z. B. in `defaultConfig`) – damit wäre auch der '
            'Release-Bau mit einem Schlüssel aus dem Bau signiert (Issue #84, '
            'AK1; Entwurf: „Nichts hinzufügen: keine neue signingConfig“).',
      );
    });

    test('AK1-2: Keine Gradle-Datei im Projekt (*.gradle, *.gradle.kts, '
        'gradle.properties – unter android/) enthält SIGNIER_SCHLUESSEL, '
        'SIGNIER_PASSWORT oder SIGNIER_ALIAS – der Release-Bau liest keine '
        'Signier-Geheimnisse', () {
      // Gesucht wird im ganzen Projekt (ohne Bau- und Cache-Ordner), nicht
      // nur unter android/: Auch eine Gradle-Datei an anderer Stelle darf
      // keine Signier-Geheimnisse lesen.
      final dateien = gradleDateienUnter('.');
      // Die Suche muss die Gradle-Dateien des Projekts wirklich finden –
      // sonst bestünde der Test leer.
      expect(
        dateien,
        containsAll(<String>[
          'android/app/build.gradle.kts',
          'android/build.gradle.kts',
          'android/settings.gradle.kts',
          'android/gradle.properties',
        ]),
        reason: 'Gradle-Dateien des Projekts nicht gefunden: $dateien',
      );

      final verstoesse = <String>[];
      for (final pfad in dateien) {
        final text = File(pfad).readAsStringSync();
        for (final geheimnis in geheimnisse) {
          if (text.contains(geheimnis)) verstoesse.add('$pfad: $geheimnis');
        }
      }
      expect(
        verstoesse,
        isEmpty,
        reason:
            'Eine Gradle-Datei liest Signier-Geheimnisse aus dem Environment '
            '`wizzydo` – die Signatur gehört zur Auslieferung (Factory), nicht '
            'zum Bau (Issue #84, AK1): $verstoesse',
      );
    });

    test('AK1-3: Das Projekt enthält keine Keystore-Datei (*.jks, *.keystore, '
        '*.p12) und keine key.properties – außerhalb von build/, .dart_tool/ '
        'und .git/', () {
      final dateien = dateienUnter('.').toList();
      // Die Suche muss das Projekt wirklich durchmustern – sonst bestünde
      // der Test leer.
      expect(
        dateien,
        containsAll(<String>[
          'android/app/build.gradle.kts',
          'pubspec.yaml',
          'lib/main.dart',
        ]),
        reason: 'Projektdateien nicht gefunden (${dateien.length} Dateien).',
      );

      final keystores = dateien.where(istKeystore).toList()..sort();
      expect(
        keystores,
        isEmpty,
        reason:
            'Keystore- bzw. Schlüsseldatei im Projekt – kein Schlüssel und '
            'keine Geheimnisse im Repo (Issue #84, AK1): $keystores',
      );
    });

    test('AK1 (Erkennung): Die Block-Extraktion liest den `release`-Block '
        'auch bei verschachtelten Klammern, Zeichenketten mit Klammern und '
        'Schablonen; die Muster melden die Debug-Signatur im Code und nicht in '
        'einem Kommentar, eine `signingConfig` außerhalb der Build-Typen und '
        'nicht im `debug`-Typ', () {
      // Der alte Zustand (bis 18.12.): Debug-Signatur im release-Block, dazu
      // Klammern in Zeichenketten und ein Kommentar mit } – der Block muss
      // bis zu seiner eigenen schließenden Klammer reichen.
      const alt = '''
android {
    defaultConfig { applicationId = "x" }
    buildTypes {
        release {
            // Bis 18.12.: signingConfig = signingConfigs.getByName("debug")
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false  // } Klammer im Kommentar
            val begruessung = "}" + "\${if (true) "{" else "}"}" + "x"
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
        debug { }
    }
}
''';
      final code = ohneKommentare(alt);
      final release = block(block(code, 'buildTypes')!, 'release')!;
      expect(signingConfig.hasMatch(release), isTrue);
      expect(debugSignatur.hasMatch(release), isTrue);
      expect(release, contains('isMinifyEnabled'));
      expect(release, contains('val begruessung'));
      expect(release, contains('proguard-rules.pro'));
      expect(release, isNot(contains('debug { }')));
      expect(release, isNot(contains('Bis 18.12.')));

      // Die Zeichenkette „}" allein beendet den Block nicht: Er reicht bis
      // hinter proguardFiles.
      expect(block(code, 'buildTypes'), contains('debug { }'));
      expect(block(code, 'android'), contains('release'));

      // Eine Signaturkonfiguration, die nur im Kommentar steht, ist keine.
      const nurKommentar = '''
buildTypes {
    release {
        // Kein signingConfig = signingConfigs.getByName("debug") mehr
    }
}
''';
      final releaseOhne = block(
        block(ohneKommentare(nurKommentar), 'buildTypes')!,
        'release',
      )!;
      expect(signingConfig.hasMatch(releaseOhne), isFalse);
      expect(debugSignatur.hasMatch(ohneKommentare(nurKommentar)), isFalse);

      // Ein `//` in einer Zeichenkette (URL) ist kein Kommentar und wird
      // nicht entfernt.
      expect(
        ohneKommentare('val u = "https://example.invalid/x" // c'),
        'val u = "https://example.invalid/x"     ',
      );

      // Beide Schreibweisen der Debug-Signatur erkennt das Muster, andere
      // Signatur-Konfigurationen nicht.
      for (final text in const <String>[
        'signingConfig = signingConfigs.getByName("debug")',
        'signingConfig = signingConfigs.debug',
        'signingConfig = signingConfigs?.debug',
        'signingConfigs.getByName(\n    "debug"\n)',
      ]) {
        expect(debugSignatur.hasMatch(text), isTrue, reason: text);
      }
      expect(
        debugSignatur.hasMatch('signingConfigs.getByName("release")'),
        isFalse,
      );
      expect(
        debugSignatur.hasMatch('signingConfigs.create("release")'),
        isFalse,
      );

      // Der Container `signingConfigs` ist nicht die Eigenschaft
      // `signingConfig`.
      expect(signingConfig.hasMatch('signingConfigs { }'), isFalse);
      expect(
        signingConfig.hasMatch('signingConfig = signingConfigs.debug'),
        isTrue,
      );

      // Ohne den `debug`-Block: Eine `signingConfig` in `defaultConfig` (von
      // AGP an Build-Typen ohne eigene vererbt) und im `release`-Block bleibt
      // im Rest stehen und wird gemeldet; nur die Angabe im `debug`-Typ
      // ist herausgenommen. Die Lage (BlockSpanne) zählt vom Bezeichner bis
      // hinter die schließende Klammer.
      const vererbt = '''
android {
    defaultConfig { signingConfig = signingConfigs.getByName("x") }
    buildTypes {
        release { signingConfig = signingConfigs.getByName("y") }
        debug { signingConfig = signingConfigs.getByName("z") }
    }
}
''';
      final restVererbt = ohneDebugBlock(ohneKommentare(vererbt));
      expect(signingConfig.hasMatch(restVererbt), isTrue);
      expect(restVererbt, contains('defaultConfig'));
      expect(restVererbt, contains('"x"'));
      expect(restVererbt, contains('"y"'));
      expect(restVererbt, isNot(contains('"z"')));
      expect(restVererbt, contains('android'));
      final vererbtCode = ohneKommentare(vererbt);
      final bt = blockSpanne(vererbtCode, 'buildTypes')!;
      expect(
        vererbtCode.substring(bt.anfang, bt.ende),
        startsWith('buildTypes'),
      );
      expect(vererbtCode.substring(bt.anfang, bt.ende), endsWith('}'));
      expect(vererbtCode.substring(bt.anfang, bt.ende), contains('"z"'));
      expect(
        blockSpanne(block(vererbtCode, 'buildTypes')!, 'debug')!.anfang,
        greaterThan(0),
      );
      expect(blockSpanne(ohneKommentare('foo { }'), 'buildTypes'), isNull);
      expect(
        blockSpanne(ohneKommentare('buildTypes { release {'), 'buildTypes'),
        isNull,
      );

      // Nur der `debug`-Typ hat eine Signatur – der Rest bleibt frei.
      const nurDebug = '''
buildTypes {
    release { }
    debug { signingConfig = signingConfigs.getByName("z") }
}
''';
      expect(
        signingConfig.hasMatch(ohneDebugBlock(ohneKommentare(nurDebug))),
        isFalse,
      );
      expect(
        signingConfig.hasMatch(ohneDebugBlock(ohneKommentare(nurKommentar))),
        isFalse,
      );
      // Ohne buildTypes-Block (oder ohne debug-Block darin) bleibt der Code
      // unverändert.
      expect(
        ohneDebugBlock('android { defaultConfig { } }'),
        'android { defaultConfig { } }',
      );
      expect(
        ohneDebugBlock(ohneKommentare(nurKommentar)),
        ohneKommentare(nurKommentar),
      );

      // Kein Block → null; ungeschlossene Klammer → null; ein Block, dessen
      // schließende Klammer das Ende der Datei ist, ist geschlossen.
      expect(block('foo { }', 'buildTypes'), isNull);
      expect(block('buildTypes { release {', 'buildTypes'), isNull);
      expect(
        block('buildTypes { release { } }', 'buildTypes'),
        ' release { } ',
      );

      // Keystore-Erkennung: Endungen unabhängig von der Schreibweise, die
      // Passwortdatei nach Namen.
      for (final pfad in const <String>[
        'android/app/release.jks',
        'android/release.keystore',
        '/tmp/x/Key.P12',
        'android/key.properties',
      ]) {
        expect(istKeystore(pfad), isTrue, reason: pfad);
      }
      for (final pfad in const <String>[
        'android/app/build.gradle.kts',
        'android/gradle.properties',
        'lib/main.dart',
      ]) {
        expect(istKeystore(pfad), isFalse, reason: pfad);
      }
    });
  });
}
