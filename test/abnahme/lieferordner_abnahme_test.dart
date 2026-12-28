import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show AssetManifest, StandardMessageCodec, rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/main.dart';

import '../../tool/apk_zip.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahmetest AP4 von Issue #44 – „Lieferordner entfernen, README und
/// Abschluss“ (PR #82): Die vom Owner gelieferten Bilder liegen bytegleich im
/// Projekt (AP1–AP3); der Lieferordner `design/neue-bilder/` ist entfernt und
/// nirgends mehr eingebunden.
///
/// Was der Owner und das Kind davon erleben: Das Projekt besteht ohne den
/// Lieferordner, das Release-APK aus dem GitHub-Release trägt nur die App-
/// Bilder (15 Motive, 5 Münzen, Scheine) und nichts aus der Lieferung, und die
/// App startet nach dem Aufräumen wie gewohnt und zeigt ihre Bilder.
///
/// Geprüftes Akzeptanzkriterium (AP4 der Spezifikation zu Issue #44):
/// 11. „`design/neue-bilder/` ist entfernt und nicht in `pubspec.yaml`
///     eingebunden.“
///     - „Aufgeräumt“: Der Ordner existiert nicht, und nichts aus der
///       Lieferung (Vergleichsbilder `V_*.png`, Unterordner) liegt sonst
///       irgendwo im Projekt.
///     - „Sideload“: Das vorab gebaute Release-APK enthält keinen Eintrag
///       unter `flutter_assets/design/` und kein Asset aus dem Lieferordner
///       im Asset-Manifest des Pakets – die App-Bilder sind dagegen da.
///     - „App startet nach dem Aufräumen“: Die Asset-Liste, die die App zur
///       Laufzeit sieht (`AssetManifest`, gebaut aus der `flutter.assets`-
///       Liste der pubspec), führt nichts unter `design/`; Home → „Puzzeln“
///       läuft ohne Fehler, jedes Bild-Widget lädt aus `assets/`.
///
/// Zur „pubspec.yaml“: Welche Bilder die App einbindet, ist die Asset-Liste
/// des Pakets bzw. des Test-Bundles – beide werden von demselben
/// `flutter.assets`-Eintrag der pubspec abgeleitet. Diese Tests prüfen genau
/// diese beiden Ebenen (APK, AssetManifest) und lesen die pubspec-Datei
/// selbst nicht als Text: Das verbietet der Wachtest AP10-24b (Issue 37,
/// `ap37_ap10_testsuite_abnahme_test.dart`) projektweit in Tests.
///
/// Nicht in dieser Datei:
/// 12–14. `flutter analyze`, `flutter test`, `flutter test test/abnahme` –
///     Schritte, die die Factory selbst ausführt.
/// 15. „Die README enthält keinen Verweis auf `design/neue-bilder/` mehr.“ –
///     Der Wachtest AP10-24b verbietet das Lesen von `README.md` in allen
///     Testdateien außer zwei Datenschutz-Tests; diese Datei steht nicht auf
///     seiner Whitelist und darf ihn nicht ändern. Deshalb hier kein Test
///     (eine Regex-Ausweiche wäre ein Schein-Test vor dem Wachtest); die
///     Spezifikation hat das Kriterium am 17.12. deshalb auf [manuell]
///     (Owner-Prüfung) gestellt.
/// 16. „Die README stimmt mit den eingebundenen Bildern überein …“ (manuell,
///     Owner).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const lieferOrdner = 'design/neue-bilder';
  const pruefwertePfad = 'test/bild_pruefwerte.json';

  /// Ordner, die nicht zum Projektbestand gehören (Bau-Zwischenprodukte,
  /// Werkzeug-Cache, Versionsverwaltung).
  const ignorierteOrdner = <String>{'.git', '.dart_tool', 'build'};

  /// Die aus der Lieferung übernommenen App-Bilder (Zielpfade, wie die App
  /// sie lädt) und die Scheine.
  final appBilder = <String>[
    for (var i = 1; i <= 15; i++)
      'assets/motives/motive_${i.toString().padLeft(2, '0')}.png',
    'assets/ui/muenze_c10.png',
    'assets/ui/muenze_c20.png',
    'assets/ui/muenze_c50.png',
    'assets/ui/muenze_e1.png',
    'assets/ui/muenze_e2.png',
    'assets/ui/schein_5.png',
    'assets/ui/schein_10.png',
    'assets/ui/schein_20.png',
    'assets/ui/schein_50.png',
    'assets/ui/schein_100.png',
    'assets/ui/schein_200.png',
    'assets/ui/schein_500.png',
  ];

  /// Dateien, die nur in der Lieferung lagen (Vergleichsbilder des Owners).
  bool istLieferdatei(String pfad) {
    final name = pfad.substring(pfad.lastIndexOf('/') + 1);
    return name == 'V_muenzen.png' || name.startsWith('V_wizzydo');
  }

  /// Alle Dateipfade des Projekts (relativ zur Projektwurzel, `/`), ohne
  /// Bau-Zwischenprodukte, Werkzeug-Cache und Versionsverwaltung.
  Set<String> projektDateien() {
    final wurzel = '${Directory.current.path}/';
    String relativ(String pfad) {
      final normiert = _norm(pfad);
      return normiert.startsWith(_norm(wurzel))
          ? normiert.substring(_norm(wurzel).length)
          : normiert;
    }

    final dateien = <String>{};
    for (final e in Directory.current.listSync(followLinks: false)) {
      final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (e is Directory) {
        if (ignorierteOrdner.contains(name)) continue;
        for (final f in e.listSync(recursive: true, followLinks: false)) {
          if (f is File) dateien.add(relativ(f.path));
        }
      } else if (e is File) {
        dateien.add(relativ(e.path));
      }
    }
    return dateien;
  }

  /// Bildschirmfoto der Wurzel-Ebene (alles, was der Nutzer sieht) nach
  /// `build/abnahme-bilder/` – kein Kriterium, darf den Test nie scheitern
  /// lassen.
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    try {
      Directory('build/abnahme-bilder').createSync(recursive: true);
      final vorher = autoUpdateGoldenFiles;
      autoUpdateGoldenFiles = true;
      try {
        await expectLater(
          find.byType(LernolinoApp),
          matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
        );
      } finally {
        autoUpdateGoldenFiles = vorher;
      }
    } catch (e) {
      // ignore: avoid_print
      print('Hinweis: Bildschirmfoto $name nicht gespeichert: $e');
    }
  }

  // ---- Kriterium 11: Lieferordner entfernt, nicht eingebunden ------------

  group('AP4-11 (Issue #44): „$lieferOrdner/ ist entfernt und nicht in '
      'pubspec.yaml eingebunden“', () {
    test(
      'AP4-11a „Aufgeräumt“: Der Lieferordner existiert nicht mehr, nichts aus der '
      'Lieferung (Vergleichsbilder V_*.png, jeder Pfad mit neue-bilder) liegt '
      'sonst irgendwo im Projekt – und die Prüfsummenliste, die die Vorlagen '
      'nach dem Entfernen ersetzt, ist da',
      () {
        expect(
          Directory(lieferOrdner).existsSync(),
          isFalse,
          reason: '$lieferOrdner/ ist nach der Übernahme zu entfernen (AP4).',
        );

        final dateien = projektDateien();
        expect(dateien, isNotEmpty, reason: 'Projektbestand nicht lesbar');
        expect(dateien, contains('pubspec.yaml'), reason: 'Projektwurzel');

        final lieferRest =
            dateien
                .where(
                  (p) =>
                      p.split('/').contains('neue-bilder') ||
                      p.contains('design/neue-bilder') ||
                      istLieferdatei(p),
                )
                .toList()
              ..sort();
        expect(
          lieferRest,
          isEmpty,
          reason:
              'Aus der Lieferung ist noch etwas im Projekt (verschoben '
              'statt entfernt): $lieferRest',
        );

        // Annahme A1: Ohne die Liste wäre die Bytegleichheit der übernommenen
        // Bilder (Kriterien 1, 6, 8, 9) nach dem Entfernen nicht prüfbar.
        expect(
          File(pruefwertePfad).existsSync(),
          isTrue,
          reason:
              '$pruefwertePfad fehlt – die Vorlagen sind entfernt, die '
              'Prüfsummenliste muss ihre Referenz sein (Annahme A1).',
        );
      },
    );

    test('AP4-11b „Sideload“: Das Release-APK führt nichts aus dem Lieferordner mit – '
        'kein Eintrag unter flutter_assets/design/, kein Asset aus der '
        'Lieferung im Asset-Manifest des Pakets; die App-Bilder (15 Motive, '
        '5 Münzen, 7 Scheine) liegen dagegen im Paket', () {
      final apk = File(apkStandardPfad);
      if (!apk.existsSync()) {
        markTestSkipped(
          'Kein Release-APK unter $apkStandardPfad – dieser Test baut nicht; '
          'der Vorbau der Factory stellt das Artefakt.',
        );
        return;
      }
      final zip = ApkZip.von(apk.readAsBytesSync());
      final namen = zip.namen.toSet();
      const praefix = 'assets/flutter_assets/';

      // Die App-Bilder sind im Paket – sonst wäre die Prüfung leer.
      for (final bild in appBilder) {
        expect(
          namen,
          contains('$praefix$bild'),
          reason: 'App-Bild $bild fehlt im APK – die App bräuchte es.',
        );
      }

      // Nichts aus der Lieferung: kein Datei-Eintrag, kein Unterordner.
      final lieferungImPaket =
          namen
              .where(
                (n) =>
                    n.contains('/flutter_assets/design/') ||
                    n.contains('neue-bilder') ||
                    istLieferdatei(n),
              )
              .toList()
            ..sort();
      expect(
        lieferungImPaket,
        isEmpty,
        reason:
            'Das APK trägt noch Dateien aus $lieferOrdner/: '
            '$lieferungImPaket',
      );

      // Asset-Manifest des Pakets (was `flutter.assets` der pubspec beim Bau
      // ergab): kein Schlüssel unter design/, die App-Bilder sind gelistet.
      final manifest = zip.inhalt('${praefix}AssetManifest.bin');
      expect(manifest, isNotNull, reason: 'AssetManifest.bin fehlt im APK');
      final roh = const StandardMessageCodec().decodeMessage(
        ByteData.sublistView(manifest!),
      );
      expect(roh, isA<Map>(), reason: 'AssetManifest.bin: unerwartetes Format');
      final schluessel = (roh as Map).keys.cast<String>().toSet();
      final designSchluessel =
          schluessel.where((k) => k.startsWith('design/')).toList()..sort();
      expect(
        designSchluessel,
        isEmpty,
        reason:
            'Das Asset-Manifest des APK führt $lieferOrdner/ noch als '
            'eingebundenes Asset: $designSchluessel',
      );
      expect(schluessel, containsAll(appBilder));
    });

    for (final (name, groesse) in const <(String, Size)>[
      ('800x1280', Size(800, 1280)),
      ('600x960', Size(600, 960)),
    ]) {
      testWidgets(
        'AP4-11c ($name) „App startet nach dem Aufräumen“: Start → „Puzzeln“ – '
        'die Asset-Liste der App führt nichts unter design/, jedes Bild-Widget '
        'lädt aus assets/, kein Fehler',
        (tester) async {
          tester.view.physicalSize = groesse * 2;
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.reset);

          await starteApp(tester);
          await dekodiereBilder(tester);
          expect(tester.takeException(), isNull);

          // Die Asset-Liste, die die App zur Laufzeit sieht – gebaut aus der
          // `flutter.assets`-Liste der pubspec (Test-Bundle des Werkzeugs).
          final manifest = await tester.runAsync(
            () => AssetManifest.loadFromAssetBundle(rootBundle),
          );
          expect(manifest, isNotNull, reason: 'AssetManifest nicht lesbar');
          final assets = manifest!.listAssets().toSet();
          final designAssets =
              assets.where((a) => a.startsWith('design/')).toList()..sort();
          expect(
            designAssets,
            isEmpty,
            reason:
                'Die Asset-Liste der App (pubspec) führt noch '
                '$lieferOrdner/ als eingebunden: $designAssets',
          );
          expect(
            assets,
            containsAll(appBilder),
            reason: 'Die App-Bilder müssen eingebunden bleiben.',
          );

          // Jedes Bild auf dem Home-Screen stammt aus dem App-Bestand.
          for (final element in find.byType(Image).evaluate()) {
            final pfad = assetVon(element.widget as Image);
            if (pfad == null) continue;
            expect(
              pfad.startsWith('assets/'),
              isTrue,
              reason: 'Bild-Widget lädt $pfad – außerhalb von assets/.',
            );
          }
          await bildschirmfoto(tester, 'ap4-abschluss-home-$name');

          // Wie das Kind: Karte „Puzzeln“ antippen, das Puzzle erscheint.
          await oeffnePuzzle(tester);
          expect(spielFlaeche(), findsOneWidget);
          expect(tester.takeException(), isNull);
          await bildschirmfoto(tester, 'ap4-abschluss-puzzle-$name');
        },
      );
    }
  });
}

String _norm(String pfad) => pfad.replaceAll('\\', '/');
