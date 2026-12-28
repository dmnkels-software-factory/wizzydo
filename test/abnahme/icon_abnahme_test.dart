import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'manifest_helfer.dart';

/// Ressourcen-Verzeichnis der Android-App (Quellbestand, nicht APK).
const resDir = 'android/app/src/main/res';

/// Abnahmetests AP1 von Issue #44 – „App-Symbol ersetzen (klassisch und
/// adaptiv)“ (PR #75): Die vom Owner freigegebenen Wizzy-Bilder ersetzen das
/// Launcher-Symbol; der Hintergrund des adaptiven Symbols ist #3A2490.
///
/// Der Nutzer erlebt das Launcher-Symbol außerhalb der App: Er lädt das APK,
/// sideloadet es auf Fire HD 10 / Lenovo M10 Plus – und der Launcher zeigt
/// Wizzy auf dunkellilam Grund, im Homescreen und in der App-Übersicht
/// (Recents). In der Testumgebung „keine“ gibt es kein Gerät und keinen
/// Launcher; der Weg des Nutzers wird deshalb auf der Ebene nachgebildet, die
/// den Launcher speist: die Android-Icon-Ressourcen, ihre Verdrahtung im
/// Manifest und im Adaptive Icon sowie die unveränderte App selbst. Das echte
/// Artefakt (APK) prüft `apk_icon_paket_abnahme_test.dart` (Icon-Pfade,
/// Hintergrundfarbe über resources.arsc) und die Artefakt-Prüfungen
/// `apk/icon` und `apk/minsdk` der Factory.
///
/// Geprüfte Akzeptanzkriterien (AP1 der Spezifikation zu Issue #44):
/// 1. „`ic_launcher.png`, `ic_launcher_round.png` und
///    `ic_launcher_foreground.png` in jedem Ordner
///    `android/app/src/main/res/mipmap-*/` sind bytegleich mit den neuen
///    Bildern.“ – solange `design/neue-bilder/` existiert, direkt gegen die
///    Vorlagen; nach dem Entfernen (AP4) gegen die Prüfsummenliste
///    `test/bild_pruefwerte.json` (Annahme A1).
/// 2. „Der Hintergrund des adaptiven Symbols (`mipmap-anydpi-v26`) hat die
///    Farbe #3A2490.“ – Farbressource + Verdrahtung beider Drawables.
/// 3. „Das adaptive Symbol zeigt Wizzy vollständig innerhalb der sicheren
///    Zone“ (manuell) – der Test malt die Launcher-Vorschau (Kreis- und
///    Squircle-Maske, sichere Zone ⌀ 66 dp markiert) als Bildschirmfoto nach
///    `build/abnahme-bilder/`, damit der Owner am Bild prüfen kann; er
/// schließt selbst nicht auf das Kriterium.
///
/// Dazu unverändert gültige Versicherungen des früheren N2-Tests (PR #8):
/// Manifest verdrahtet genau ein Icon + Rund-Icon, PNG-Größen je Dichte
/// (48 dp Legacy, 108 dp Adaptive-Layer), quadratisches und rundes Icon
/// zeigen dieselbe Kunst, alle referenzierten Ressourcen liegen lokal, und
/// die App selbst verhält sich unverändert (Puzzle-Ablauf).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const manifestPath = 'android/app/src/main/AndroidManifest.xml';
  const lieferOrdner = 'design/neue-bilder';
  const lieferRes = '$lieferOrdner/android/app/src/main/res';
  const pruefwertePfad = 'test/bild_pruefwerte.json';

  /// Hintergrund des adaptiven Symbols laut Spezifikation (dunkles Lila).
  const hintergrundFarbe = 0x3A2490;

  /// Android-Vorgaben je Dichte: Legacy-Icons 48 dp, Adaptive-Layer 108 dp.
  const dichten = <String, double>{
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };
  int legacyPx(String dichte) => (48 * dichten[dichte]!).round();
  int layerPx(String dichte) => (108 * dichten[dichte]!).round();

  /// Die drei Symbol-Dateien je Dichte-Ordner.
  const symbolDateien = <String>[
    'ic_launcher.png',
    'ic_launcher_round.png',
    'ic_launcher_foreground.png',
  ];

  /// Alle Dichte-Ordner `mipmap-*` unter [resPfad] (ohne `mipmap-anydpi-v26`,
  /// das nur die Adaptive-Icon-XMLs hält).
  Set<String> mipmapOrdner(String resPfad) {
    final ordner = Directory(resPfad);
    expect(ordner.existsSync(), isTrue, reason: '$resPfad fehlt');
    return {
      for (final e in ordner.listSync())
        if (e is Directory) e.uri.pathSegments.where((s) => s.isNotEmpty).last,
    }.where((n) => n.startsWith('mipmap-') && n != 'mipmap-anydpi-v26').toSet();
  }

  // ---- Kriterium 1: Symbol-PNGs bytegleich mit den neuen Bildern ----------

  group('AP1-1 (Issue #44): „Neues Symbol installiert“ – ic_launcher.png, '
      'ic_launcher_round.png und ic_launcher_foreground.png in jedem Ordner '
      'mipmap-* sind bytegleich mit den neuen Bildern', () {
    test('„Sideload“: Jede Symbol-Datei in jedem Dichte-Ordner ist bytegleich '
        'mit der Vorlage aus design/neue-bilder/ (bzw. der Prüfsummenliste) – '
        'nicht neu gezeichnet, skaliert oder neu kodiert', () {
      final zielOrdner = mipmapOrdner(resDir);
      expect(
        zielOrdner,
        containsAll(dichten.keys.map((d) => 'mipmap-$d')),
        reason:
            'Launcher auf Fire HD 10 / Lenovo M10 Plus brauchen die '
            'fünf Standarddichten; gefunden: ${zielOrdner.toList()..sort()}',
      );

      // Referenz 1 (bis AP4): die Vorlagen im Lieferordner.
      if (Directory(lieferRes).existsSync()) {
        final vorlagenOrdner = mipmapOrdner(lieferRes);
        expect(
          zielOrdner,
          containsAll(vorlagenOrdner),
          reason:
              'Jeder Lieferordner muss 1:1 gespiegelt sein (A5); es '
              'fehlen: ${vorlagenOrdner.difference(zielOrdner).toList()}',
        );
        for (final ordner in zielOrdner) {
          expect(
            vorlagenOrdner,
            contains(ordner),
            reason:
                '$resDir/$ordner hat keine Vorlage in $lieferRes – '
                'seine Bilder können nicht „die neuen Bilder“ sein.',
          );
          for (final datei in symbolDateien) {
            final ziel = lies('$resDir/$ordner/$datei');
            final vorlage = lies('$lieferRes/$ordner/$datei');
            expect(
              ziel,
              orderedEquals(vorlage),
              reason:
                  '$ordner/$datei weicht von der Vorlage ab '
                  '(${ziel.length} vs. ${vorlage.length} Bytes, SHA-256 '
                  '${sha256.convert(ziel)} vs. ${sha256.convert(vorlage)}) '
                  '– die Bilder werden unverändert übernommen.',
            );
          }
        }
        return;
      }

      // Referenz 2 (nach AP4): Prüfsummenliste Zielpfad → SHA-256.
      expect(
        Directory(lieferOrdner).existsSync(),
        isFalse,
        reason:
            '$lieferOrdner existiert, aber $lieferRes fehlt – dann '
            'ist unklar, welche Dateien die Vorlagen sind.',
      );
      expect(
        File(pruefwertePfad).existsSync(),
        isTrue,
        reason:
            'Weder Vorlagen ($lieferRes) noch Prüfsummenliste '
            '($pruefwertePfad) vorhanden – die Bytegleichheit ist nicht '
            'prüfbar. AP4 legt die Liste vor dem Entfernen des Ordners an '
            '(Annahme A1).',
      );
      final pruefwerte = _lesePruefwerte(
        File(pruefwertePfad).readAsStringSync(),
      );
      for (final ordner in zielOrdner) {
        for (final datei in symbolDateien) {
          final pfad = '$resDir/$ordner/$datei';
          expect(
            pruefwerte,
            contains(pfad),
            reason: 'Prüfsummenliste $pruefwertePfad enthält $pfad nicht.',
          );
          final ist = sha256.convert(lies(pfad)).toString();
          expect(
            ist,
            pruefwerte[pfad],
            reason:
                '$pfad weicht von der Prüfsumme der Vorlage ab – '
                'die Bilder werden unverändert übernommen.',
          );
        }
      }
    });

    test('„scharf auf dem Tablet“: In jeder Dichte liegt das Legacy-Icon in '
        '48 dp und der Adaptive-Vordergrund in 108 dp vor (exakte '
        'Android-Größen der gelieferten Bilder)', () {
      for (final dichte in dichten.keys) {
        _erwartePngGroesse(
          File('$resDir/mipmap-$dichte/ic_launcher.png'),
          legacyPx(dichte),
        );
        _erwartePngGroesse(
          File('$resDir/mipmap-$dichte/ic_launcher_round.png'),
          legacyPx(dichte),
        );
        _erwartePngGroesse(
          File('$resDir/mipmap-$dichte/ic_launcher_foreground.png'),
          layerPx(dichte),
        );
      }
    });

    test('„Homescreen zeigt Wizzy auf lila Grund, nicht das alte Candy-Icon“: '
        'Die committeten Bilder dekodieren in jeder Dichte, das quadratische '
        'und das runde Icon sind deckend und lila-dominant, das alte '
        'Türkis/Gelb-Puzzlestück ist weg', () async {
      for (final dichte in dichten.keys) {
        final px = legacyPx(dichte);
        final quadrat = await _leseRgba(
          '$resDir/mipmap-$dichte/ic_launcher.png',
          px,
        );
        final rund = await _leseRgba(
          '$resDir/mipmap-$dichte/ic_launcher_round.png',
          px,
        );
        final vordergrund = await _leseRgba(
          '$resDir/mipmap-$dichte/ic_launcher_foreground.png',
          layerPx(dichte),
        );

        for (final (name, bytes, kante) in [
          ('ic_launcher.png', quadrat, px),
          ('ic_launcher_round.png', rund, px),
          ('ic_launcher_foreground.png', vordergrund, layerPx(dichte)),
        ]) {
          expect(
            _alpha(bytes, kante, kante ~/ 2, kante ~/ 2),
            255,
            reason: '$dichte/$name: Bildmitte muss deckend sein',
          );
          final (r, g, b) = _mittelwert(bytes);
          expect(
            b,
            greaterThan(r),
            reason: '$dichte/$name: Lila-Grund (Blau > Rot)',
          );
          expect(
            b,
            greaterThan(g),
            reason: '$dichte/$name: Lila-Grund (Blau > Grün)',
          );
          // Altes Candy-Icon: vollflächiger Türkis-Verlauf ab (3,3).
          final (r3, g3, b3, a3) = _pixel(bytes, kante, 3, 3);
          expect(
            (r3, g3, b3),
            isNot((47, 196, 178)),
            reason:
                '$dichte/$name: Ecke (3,3) trägt noch das alte '
                'Candy-Türkis (RGB $r3,$g3,$b3, Alpha $a3).',
          );
        }
      }
    });
  });

  // ---- Kriterium 2: Hintergrund des adaptiven Symbols #3A2490 ------------

  group('AP1-2 (Issue #44): Der Hintergrund des adaptiven Symbols '
      '(mipmap-anydpi-v26) hat die Farbe #3A2490', () {
    test('„Installation“: Das Manifest verdrahtet Icon und Rund-Icon mit dem '
        'Adaptive Icon; beide Drawables tragen die Farbressource '
        '@color/ic_launcher_background als Hintergrund und das Wizzy-Bild als '
        'Vordergrund – das alte Gradient-Drawable gibt es nicht mehr', () {
      final manifest = File(manifestPath).readAsStringSync();
      expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
      expect(
        manifest,
        contains('android:roundIcon="@mipmap/ic_launcher_round"'),
      );

      for (final name in const ['ic_launcher.xml', 'ic_launcher_round.xml']) {
        final xml = File('$resDir/mipmap-anydpi-v26/$name').readAsStringSync();
        expect(xml, contains('<adaptive-icon'), reason: name);
        expect(
          RegExp(
            r'<background\s+android:drawable="@color/ic_launcher_background"',
          ).hasMatch(xml),
          isTrue,
          reason:
              '$name: Hintergrund muss die Farbressource '
              '@color/ic_launcher_background sein:\n$xml',
        );
        expect(
          xml,
          isNot(contains('@drawable/ic_launcher_background')),
          reason: '$name referenziert noch das alte Gradient-Drawable.',
        );
        expect(
          xml,
          contains('@mipmap/ic_launcher_foreground'),
          reason: '$name: Vordergrund muss das Wizzy-Bild sein.',
        );
        // Nur lokale Ressourcen (@color/@mipmap/@drawable), keine Farben,
        // Bitmaps oder Fremd-Verweise im Drawable.
        expect(
          RegExp(
            r'(android:foreground|android:background|android:drawable)\s*=\s*"(?!@)',
          ).hasMatch(xml),
          isFalse,
          reason:
              '$name referenziert eine nicht-lokale oder direkte Ressource.',
        );
      }

      // Das alte Gradient-Drawable ist entfernt (sonst würde es den
      // #3A2490-Grund überdecken bzw. als Vorlage kollidieren).
      expect(
        Directory(resDir)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('/ic_launcher_background.xml')),
        isEmpty,
        reason:
            'res/**/ic_launcher_background.xml existiert noch – seit '
            'Issue #44 ist der Hintergrund die Farbressource aus '
            'values/colors.xml (Annahme A2).',
      );
    });

    test('„Homescreen zeigt dunkles Lila“: values/colors.xml hält #3A2490 als '
        'ic_launcher_background', () {
      final xml = File('$resDir/values/colors.xml').readAsStringSync();
      final treffer = RegExp(
        r'<color\s+name="ic_launcher_background"\s*>\s*#(?:FF)?([0-9A-Fa-f]{6})\s*</color>',
      ).firstMatch(xml);
      expect(
        treffer,
        isNotNull,
        reason:
            'Farbressource ic_launcher_background fehlt in values/colors.xml:\n$xml',
      );
      expect(
        treffer!.group(1)!.toUpperCase(),
        hintergrundFarbe.toRadixString(16).toUpperCase().padLeft(6, '0'),
        reason:
            'Hintergrund des adaptiven Symbols muss #3A2490 sein, ist '
            '#${treffer.group(1)}.',
      );
    });
  });

  // ---- Kriterium 3 (manuell): Launcher-Vorschau als Bildschirmfoto --------

  testWidgets(
    '„Launcher-Vorschau“ (Kriterium 3, manuell): Adaptive Icon mit Kreis- und '
    'Squircle-Maske samt markierter sicherer Zone (⌀ 66 dp) und die '
    'klassischen Symbole – Bildschirmfoto für den Owner, keine Prüfung',
    (tester) async {
      // Tablet-Format (800×1280 dp bei 2 px/dp).
      tester.view.physicalSize = const Size(800 * 2, 1280 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final vorschau = await _SymbolVorschau.lade(tester);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(child: vorschau),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Bildschirmfoto nach build/abnahme-bilder/ – kein Kriterium, darf den
      // Test nie scheitern lassen.
      try {
        Directory('build/abnahme-bilder').createSync(recursive: true);
        final vorher = autoUpdateGoldenFiles;
        autoUpdateGoldenFiles = true;
        try {
          await expectLater(
            find.byType(_SymbolVorschau),
            matchesGoldenFile(
              '../../build/abnahme-bilder/ap1-app-symbol-launcher-vorschau.png',
            ),
          );
        } finally {
          autoUpdateGoldenFiles = vorher;
        }
      } catch (e) {
        // ignore: avoid_print
        print(
          'Hinweis: Bildschirmfoto der Launcher-Vorschau nicht gespeichert: $e',
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  // ---- Unverändert gültig: Ressourcen vollständig und lokal ---------------

  group('Symbol-Ressourcen vollständig und lokal (unverändert gültig seit N2)', () {
    test('„vollständig offline bis auf die Fehlerbericht-Berechtigung“: '
        'Adaptive-Icon-XMLs referenzieren nur lokale Ressourcen, die Icon-Ordner '
        'enthalten ausschließlich die Symbol-Dateien, das Quell-Manifest '
        'deklariert als einzige Berechtigung INTERNET (nur für die '
        'Fehlerberichte) und der Anwendungscode enthält keine Netzwerkpfade', () {
      // Netz nur für die Fehlerberichte an Sentry: Das Quell-Manifest
      // deklariert als einzige Berechtigung INTERNET (Spezifikation
      // „Fehlerberichte an Sentry“, Anforderung 7; löst die alte
      // Offline-Regel „keine INTERNET-Permission“ ab, Owner-Freigabe 1A).
      // Der XML-Namespace http://schemas.android.com/apk/res/android ist ein
      // Schema-Identifier, kein Netzwerkzugriff, und fällt nicht darunter.
      final manifest = File(manifestPath).readAsStringSync();
      expect(
        quellManifestBerechtigungen(manifest),
        {internetBerechtigung},
        reason: 'Im Quell-Manifest darf nur android.permission.INTERNET '
            'stehen (Fehlerberichte) – keine weiteren Berechtigungen.',
      );

      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);
      final netzwerkTreffer = <String>[];
      for (final datei in libDir.listSync(recursive: true).whereType<File>()) {
        if (!datei.path.endsWith('.dart')) continue;
        if (RegExp(r'https?://|HttpClient|ServerSocket|RawDatagramSocket')
            .hasMatch(datei.readAsStringSync())) {
          netzwerkTreffer.add(datei.path);
        }
      }
      expect(
        netzwerkTreffer,
        isEmpty,
        reason: 'Netzwerk-Referenzen in der Offline-App: $netzwerkTreffer',
      );

      for (final ordner in mipmapOrdner(resDir)) {
        final namen = Directory('$resDir/$ordner')
            .listSync()
            .map((e) => e.uri.pathSegments.last)
            .toSet();
        expect(
          namen,
          symbolDateien.toSet(),
          reason: '$ordner enthält unerwartete Dateien: $namen',
        );
      }
      expect(
        Directory('$resDir/mipmap-anydpi-v26')
            .listSync()
            .map((e) => e.uri.pathSegments.last)
            .toSet(),
        {'ic_launcher.xml', 'ic_launcher_round.xml'},
      );
    });

    test(
      '„Installation“: Die komplette Symbol-Familie liegt ohne fehlende Dichte '
      'und ohne Alt-Rest unter res/',
      () {
        final erwarteteDateien = <String>{
          'values/colors.xml',
          'mipmap-anydpi-v26/ic_launcher.xml',
          'mipmap-anydpi-v26/ic_launcher_round.xml',
          for (final dichte in dichten.keys) ...[
            for (final datei in symbolDateien) 'mipmap-$dichte/$datei',
          ],
        };
        for (final datei in erwarteteDateien) {
          expect(
            File('$resDir/$datei').existsSync(),
            isTrue,
            reason: '$datei fehlt unter res/ – sie würde im APK fehlen.',
          );
        }

        // Keine Icon-Datei an unerwarteter Stelle (Alt-Drawable oder
        // konkurrierende Quelle), die das neue Symbol überdecken könnte.
        final gefundeneIconDateien = <String>{
          for (final datei in Directory(
            resDir,
          ).listSync(recursive: true).whereType<File>())
            if (datei.path.split('/').last.startsWith('ic_launcher'))
              datei.path.substring(datei.path.indexOf('res/') + 4),
        };
        expect(
          gefundeneIconDateien,
          erwarteteDateien.difference({'values/colors.xml'}),
          reason:
              'Unerwartete Icon-Dateien unter res/: '
              '${gefundeneIconDateien.difference(erwarteteDateien).toList()}',
        );
      },
    );
  });

  // ---- Unverändert gültig: Homescreen und Recents dasselbe Branding -------

  test(
    '„Homescreen und Recents zeigen dasselbe Symbol“: genau eine Icon-Quelle im '
    'Manifest, quadratisches und rundes Icon zeigen identische Kunst',
    () async {
      final manifest = File(manifestPath).readAsStringSync();
      expect(
        RegExp('android:icon\\s*=').allMatches(manifest).length,
        1,
        reason: 'Mehr als ein android:icon im Manifest.',
      );
      expect(
        RegExp('android:roundIcon\\s*=').allMatches(manifest).length,
        1,
        reason: 'Mehr als ein android:roundIcon im Manifest.',
      );
      expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
      expect(
        manifest,
        contains('android:roundIcon="@mipmap/ic_launcher_round"'),
      );
      expect(manifest, isNot(contains('activity-alias')));

      // Punkte sicher innerhalb der Rundmaske müssen byte-identisch sein.
      final px = legacyPx('xxxhdpi');
      final quadrat = await _leseRgba(
        '$resDir/mipmap-xxxhdpi/ic_launcher.png',
        px,
      );
      final rund = await _leseRgba(
        '$resDir/mipmap-xxxhdpi/ic_launcher_round.png',
        px,
      );
      for (final (x, y) in [
        (px ~/ 2, px ~/ 2),
        ((px * 0.3).round(), (px * 0.3).round()),
        ((px * 0.7).round(), (px * 0.3).round()),
        ((px * 0.3).round(), (px * 0.7).round()),
      ]) {
        expect(
          _pixel(rund, px, x, y),
          _pixel(quadrat, px, x, y),
          reason:
              'Quadrat- und Rund-Icon unterscheiden sich bei ($x,$y) – '
              'Launcher und runde Darstellung würden Verschiedenes zeigen.',
        );
      }
    },
  );

  // ---- Regression: Inhalt und Verhalten der App unverändert ---------------

  group('Regression: Inhalt und Verhalten der App unverändert', () {
    testWidgets(
      'App startet wie ausgeliefert: Puzzle per Touch lösen → Erfolgsmoment '
      'und Belohnung (Teil 1 von 3) → „Weiter“ → Fortschritt „Sticker 1 · '
      'Teil 1 von 3“ → Stickerbuch mit 5 Slots erreichbar',
      (tester) async {
        stellePixelDarstellungEin(tester);
        await starteApp(tester);
        await oeffnePuzzle(tester);

        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

        final game = spielVon(tester);
        await lostPuzzleDurchTouch(tester, game);
        await erwarteBelohnungsOverlay(
          tester,
          erwartetesTeil: 1,
          erwarteterTitel: 'Super gemacht!',
        );
        expect(
          find.text('Geschafft!'),
          findsNothing,
          reason:
              'Seit Entwurf 03_puzzle_geschafft heißt die Belohnung '
              '„Super gemacht!“.',
        );
        await tippeWeiter(tester);
        expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);

        await wechsleReiter(tester, 'Stickerbuch');
        expect(find.byType(StickerbuchScreen).hitTestable(), findsOneWidget);
        expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
        expect(
          tester
              .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
              .properties
              .label,
          '0 von 15 Stickern',
          reason:
              'Nach einem gelösten Puzzle darf noch kein Sticker komplett sein',
        );
        expect(
          find.descendant(
            of: find.byKey(StickerbuchKeys.raster),
            matching: find.byIcon(Icons.lock_rounded),
          ),
          findsNWidgets(15),
        );
      },
    );
  });
}

/// Liest die Prüfsummenliste (Annahme A1) als Zielpfad → SHA-256 (hex).
/// Akzeptiert `{ "<pfad>": "<sha256>" }` (auch unter einem Schlüssel wie
/// `dateien`) sowie Listen von Objekten mit `pfad`/`datei`/`path`/`ziel` und
/// `sha256`/`hash`/`pruefsumme`.
Map<String, String> _lesePruefwerte(String inhalt) {
  final hex = RegExp(r'^[0-9a-fA-F]{64}$');
  final ergebnis = <String, String>{};
  void trageEin(Object? pfad, Object? hash) {
    if (pfad is String && hash is String && hex.hasMatch(hash)) {
      ergebnis[pfad] = hash.toLowerCase();
    }
  }

  void verarbeite(Object? knoten) {
    if (knoten is Map) {
      for (final eintrag in knoten.entries) {
        if (eintrag.value is String) {
          trageEin(eintrag.key, eintrag.value);
        } else {
          verarbeite(eintrag.value);
        }
      }
    } else if (knoten is List) {
      for (final element in knoten) {
        verarbeite(element);
      }
    }
  }

  verarbeite(jsonDecode(inhalt));
  return ergebnis;
}

(int, int, int, int) _pixel(Uint8List bytes, int px, int x, int y) {
  final i = (y * px + x) * 4;
  return (bytes[i], bytes[i + 1], bytes[i + 2], bytes[i + 3]);
}

int _alpha(Uint8List bytes, int px, int x, int y) =>
    bytes[(y * px + x) * 4 + 3];

/// Mittelwert der RGB-Kanäle (deckende Pixel).
(int, int, int) _mittelwert(Uint8List bytes) {
  var r = 0, g = 0, b = 0, n = 0;
  for (var i = 0; i + 3 < bytes.length; i += 4) {
    if (bytes[i + 3] < 128) continue;
    r += bytes[i];
    g += bytes[i + 1];
    b += bytes[i + 2];
    n++;
  }
  expect(n, greaterThan(0), reason: 'Bild ohne deckende Pixel');
  return (r ~/ n, g ~/ n, b ~/ n);
}

/// Dekodiert eine PNG-Datei zu RGBA (Dateisystem, nicht Bundle).
Future<Uint8List> _leseRgba(String pfad, int px) async {
  final codec = await ui.instantiateImageCodec(lies(pfad));
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  frame.image.dispose();
  final bytes = data!.buffer.asUint8List();
  expect(bytes.length, px * px * 4, reason: '$pfad: unerwartete Pixelgröße');
  return bytes;
}

Uint8List lies(String pfad) {
  final datei = File(pfad);
  expect(datei.existsSync(), isTrue, reason: '$pfad fehlt');
  return datei.readAsBytesSync();
}

/// Prüft PNG-Signatur und IHDR-Kantenlänge.
void _erwartePngGroesse(File file, int kante) {
  expect(file.existsSync(), isTrue, reason: '${file.path} fehlt');
  final bytes = file.readAsBytesSync();
  const magic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  expect(bytes.length, greaterThan(24), reason: '${file.path} ist zu kurz');
  for (var i = 0; i < magic.length; i++) {
    expect(bytes[i], magic[i], reason: '${file.path} ist kein PNG (Byte $i)');
  }
  expect(
    String.fromCharCodes(bytes.sublist(12, 16)),
    'IHDR',
    reason: file.path,
  );
  final view = ByteData.sublistView(bytes, 16, 24);
  expect(view.getUint32(0), kante, reason: '${file.path}: IHDR-Breite');
  expect(view.getUint32(4), kante, reason: '${file.path}: IHDR-Höhe');
}

// ===========================================================================
// Launcher-Vorschau (Kriterium 3, manuell): malt das Adaptive Icon so, wie der
// Launcher es zusammensetzt – 108-dp-Layer, Hintergrundfarbe, Vordergrund per
// inset verkleinert, Maske (Kreis/Squircle) – und markiert die sichere Zone.
// ===========================================================================

/// inset des Vordergrunds im Drawable (dp je Seite), gelesen aus dem XML –
/// oder 0, wenn das Drawable kein inset nutzt.
Future<double> _leseInsetDp() async {
  final xml = File('$resDir/mipmap-anydpi-v26/ic_launcher.xml')
      .readAsStringSync();
  final werte = RegExp(
    r'android:inset(?:Left|Top|Right|Bottom)="(\d+(?:\.\d+)?)dp"',
  ).allMatches(xml).map((m) => double.parse(m.group(1)!)).toSet();
  if (werte.isEmpty) return 0;
  expect(
    werte,
    hasLength(1),
    reason: 'inset muss auf allen Seiten gleich sein:\n$xml',
  );
  return werte.single;
}

class _SymbolVorschau extends StatefulWidget {
  const _SymbolVorschau({
    required this.vordergrund,
    required this.quadrat,
    required this.rund,
    required this.insetDp,
  });

  final ui.Image vordergrund;
  final ui.Image quadrat;
  final ui.Image rund;
  final double insetDp;

  static Future<_SymbolVorschau> lade(WidgetTester tester) async {
    Future<ui.Image> dekode(String pfad) async {
      final codec = await ui.instantiateImageCodec(lies(pfad));
      final frame = await codec.getNextFrame();
      return frame.image;
    }

    return tester
        .runAsync(() async {
          final vordergrund = await dekode(
            '$resDir/mipmap-xxxhdpi/ic_launcher_foreground.png',
          );
          final quadrat = await dekode(
            '$resDir/mipmap-xxxhdpi/ic_launcher.png',
          );
          final rund = await dekode(
            '$resDir/mipmap-xxxhdpi/ic_launcher_round.png',
          );
          return _SymbolVorschau(
            vordergrund: vordergrund,
            quadrat: quadrat,
            rund: rund,
            insetDp: await _leseInsetDp(),
          );
        })
        .then((v) => v!);
  }

  @override
  State<_SymbolVorschau> createState() => _SymbolVorschauState();
}

class _SymbolVorschauState extends State<_SymbolVorschau> {
  @override
  void dispose() {
    widget.vordergrund.dispose();
    widget.quadrat.dispose();
    widget.rund.dispose();
    super.dispose();
  }

  static const _lila = Color(0xFF3A2490);

  Widget beschriftung(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: 'Fredoka',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: Color(0xFF2A1E5C),
      ),
    ),
  );

  /// Eine Zelle der Vorschau: Symbol (quadratisch, [kante] breit) darunter
  /// die Beschriftung – Breite flexibel, damit nichts überläuft.
  Widget zelle(Widget symbol, String text) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [symbol, beschriftung(text)],
    ),
  );

  @override
  Widget build(BuildContext context) {
    const kante = 220.0;
    Widget quadrat(CustomPainter maler) => SizedBox(
      width: kante,
      height: kante,
      child: CustomPaint(painter: maler),
    );
    return ColoredBox(
      color: const Color(0xFFF3F1FA),
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Launcher-Symbol – Vorschau (Issue #44, AP1)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: _lila,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Adaptives Symbol: Hintergrund #3A2490, Wizzy-Bild per inset '
              '$_insetText dp je Seite eingebunden; die Launcher-Maske wendet der '
              'Launcher an.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF6B6394),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                zelle(
                  quadrat(
                    _AdaptiveIconMalerei(
                      widget.vordergrund,
                      widget.insetDp,
                      maske: _Maske.kreis,
                    ),
                  ),
                  'Kreis-Maske',
                ),
                zelle(
                  quadrat(
                    _AdaptiveIconMalerei(
                      widget.vordergrund,
                      widget.insetDp,
                      maske: _Maske.squircle,
                    ),
                  ),
                  'Squircle-Maske (annähernd)',
                ),
                zelle(
                  quadrat(
                    _AdaptiveIconMalerei(
                      widget.vordergrund,
                      widget.insetDp,
                      maske: _Maske.kreis,
                      sichereZoneMarkieren: true,
                    ),
                  ),
                  'Sichere Zone Ø 66 dp (gelber Kreis): Wizzy muss vollständig '
                  'darin liegen',
                ),
              ],
            ),
            const SizedBox(height: 36),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                zelle(
                  quadrat(_BildMalerei(widget.quadrat)),
                  'Klassisches Symbol ic_launcher.png',
                ),
                zelle(
                  quadrat(_BildMalerei(widget.rund)),
                  'Klassisches Symbol ic_launcher_round.png',
                ),
                zelle(
                  const SizedBox(width: kante, height: kante),
                  'Die klassischen Symbole zeigen Launcher ohne adaptive '
                  'Symbole (z. B. Fire OS). Homescreen und App-Übersicht '
                  'nutzen dieselbe Icon-Familie.',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get _insetText => widget.insetDp == widget.insetDp.roundToDouble()
      ? widget.insetDp.round().toString()
      : widget.insetDp.toString();
}

enum _Maske { kreis, squircle }

/// Malt das Adaptive Icon wie der Launcher: 108-dp-Layer mit Hintergrundfarbe,
/// Vordergrund-Bild um [insetDp] je Seite verkleinert, dann die Maske über der
/// sichtbaren Fläche von 72 dp.
class _AdaptiveIconMalerei extends CustomPainter {
  const _AdaptiveIconMalerei(
    this.vordergrund,
    this.insetDp, {
    required this.maske,
    this.sichereZoneMarkieren = false,
  });

  final ui.Image vordergrund;
  final double insetDp;
  final _Maske maske;
  final bool sichereZoneMarkieren;

  @override
  void paint(Canvas canvas, Size size) {
    final mitte = size.center(Offset.zero);
    final pxJeDp = size.width / 72; // die sichtbaren 72 dp füllen das Widget
    Rect dpQuadrat(double kanteDp) => Rect.fromCenter(
      center: mitte,
      width: kanteDp * pxJeDp,
      height: kanteDp * pxJeDp,
    );

    final maskenPfad = Path();
    switch (maske) {
      case _Maske.kreis:
        maskenPfad.addOval(dpQuadrat(72));
      case _Maske.squircle:
        maskenPfad.addRRect(
          RRect.fromRectAndRadius(
            dpQuadrat(72),
            Radius.circular(72 * pxJeDp * 0.32),
          ),
        );
    }

    canvas.save();
    canvas.clipPath(maskenPfad);
    canvas.drawRect(
      dpQuadrat(108),
      Paint()..color = _SymbolVorschauState._lila,
    );
    final bild = dpQuadrat(108 - 2 * insetDp);
    canvas.drawImageRect(
      vordergrund,
      Rect.fromLTWH(
        0,
        0,
        vordergrund.width.toDouble(),
        vordergrund.height.toDouble(),
      ),
      bild,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();

    if (sichereZoneMarkieren) {
      final r = 33 * pxJeDp;
      canvas.drawCircle(
        mitte,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * pxJeDp
          ..color = const Color(0xCCFFFFFF),
      );
      canvas.drawCircle(
        mitte,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * pxJeDp
          ..color = const Color(0xFFFFC93C),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AdaptiveIconMalerei old) =>
      old.vordergrund != vordergrund ||
      old.insetDp != insetDp ||
      old.maske != maske ||
      old.sichereZoneMarkieren != sichereZoneMarkieren;
}

/// Malt ein klassisches Symbol unverzerrt in das Widget.
class _BildMalerei extends CustomPainter {
  const _BildMalerei(this.bild);

  final ui.Image bild;

  @override
  void paint(Canvas canvas, Size size) {
    final ziel = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width,
      height: size.height,
    );
    canvas.drawImageRect(
      bild,
      Rect.fromLTWH(0, 0, bild.width.toDouble(), bild.height.toDouble()),
      ziel,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _BildMalerei old) => old.bild != bild;
}
