import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/sound_backend.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/screens/puzzle/motive_cache.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_repository.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahmetests AP2 von Issue #44 – „Puzzle-Motive übernehmen und Goldens
/// erneuern“ (PR #76): Die 15 vom Owner freigegebenen Motive ersetzen die
/// bisherigen (aus der Malerei gerasterten) Bilder in `assets/motives/` –
/// bytegleich, unter denselben Namen, in derselben Pixelgröße – und das
/// Puzzle zeigt sie: auf dem Gerät (echte Dekodierung) genauso wie in den
/// Abnahme-Bildschirmfotos und Goldens der Testsuite.
///
/// Geprüfte Akzeptanzkriterien (AP2 der Spezifikation zu Issue #44):
///
/// 6. „`assets/motives/motive_01.png` … `motive_15.png` sind bytegleich mit
///    den neuen Bildern (gleiche Namen, gleiche Pixelgröße).“ – solange
///    `design/neue-bilder/` existiert, direkt gegen die Vorlagen; nach dem
///    Entfernen (AP4) gegen die Prüfsummenliste `test/bild_pruefwerte.json`
///    (Annahme A1, Muster von `icon_abnahme_test.dart`).
/// 7. „Die Abnahme-Bildschirmfotos der Puzzle-Screens zeigen die neuen
///    Motive; die betroffenen Goldens sind mit den neuen Bildern neu
///    erzeugt.“ – der Nutzer erlebt das Puzzle: App öffnen, Karte
///    „Puzzeln“ antippen, Teile in das Brett ziehen – und das Brett zeigt
///    das neue Motiv. Geprüft wird am gerenderten Bild, nicht an
///    Widget-Eigenschaften: Der Ausschnitt des Motivs, den ein eingelegtes
///    Teil zeigt (die Teile malen `drawImageRect` aus dem Motiv), wird im
///    Bildschirmfoto gegen denselben Ausschnitt der neuen PNG gemessen –
///    dieselbe Malerei (Ausschnitt, FilterQuality.medium, Zellgröße,
///    Subpixel-Phase) wie im Spiel. Die alte Test-Malerei (`MotiveArt`)
///    sieht im Pixel deutlich anders aus als die neue PNG. Dasselbe Maß
///    gilt für die Goldens der Puzzle-Screens (`goldens/ap2_puzzle_*.png`,
///    600×960 und 800×1280): Sie müssen die neuen Bilder zeigen. Die
///    Goldens `ap2_puzzle_geschafft_*.png` zeigen die Belohnung über
///    verdecktem Brett – kein Motiv ist dort zu sehen, sie können nur mit
///    neu erzeugt, nicht am Motiv geprüft werden.
///
/// Die Referenz-Pixel stammen bis AP4 aus `design/neue-bilder/assets/motives/`,
/// danach aus `assets/motives/` selbst (deren Bytegleichheit prüft Kriterium
/// 6) – so bleibt die Prüfung nach dem Entfernen des Lieferordners gültig.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const lieferOrdner = 'design/neue-bilder';
  const lieferMotive = '$lieferOrdner/assets/motives';
  const zielMotive = 'assets/motives';
  const pruefwertePfad = 'test/bild_pruefwerte.json';

  /// Die 15 Puzzle-Motive (Namen wie im Lieferordner und in der App,
  /// `PuzzleRepository`).
  final motiveNamen = List<String>.generate(
    15,
    (i) => 'motive_${(i + 1).toString().padLeft(2, '0')}.png',
  );

  /// Pixelgröße der Motive (IHDR der gelieferten Bilder; die App dekodiert
  /// auf `MotiveArt.size`).
  const motivKante = 1024;

  /// Mittlere Abweichung der Farbkanäle (0..255), ab der ein Brett-Feld als
  /// „zeigt das neue Motiv“ gilt. Dasselbe Bild durch dieselbe Malerei
  /// weicht nur durch Rasterung ab (gemessen: ≤ 1,8 im Bildschirmfoto, ≤ 3,5
  /// in den committeten Goldens), die alte Malerei des ersten Motivs – ein
  /// Regenbogen wie das neue Bild, nur flacher – um ein Vielfaches
  /// (gemessen: ≥ 24, meist 30–100). Die Grenze liegt zwischen beiden.
  const gleicheBildGrenze = 12.0;

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Entwurfs-Stand der Goldens `ap2_puzzle_*` (Sticker 2 · Teil 2 von 3,
  /// sechs Teile eingelegt: 0, 1, 3, 4, 6, 8 – es fehlen 2, 5, 7).
  const standDerEntwurfs = ProgressState(solvedPuzzles: 5, xp: 24, muenzen: 38);
  const goldenTeile = <int>[0, 1, 3, 4, 6, 8];

  /// Relative Breite des Randes, der bei dem Vergleich außer Acht bleibt
  /// (runde Ecken, weißer Innenrand des Felds).
  const zellenRand = 0.12;

  Uint8List lies(String pfad) {
    final datei = File(pfad);
    expect(datei.existsSync(), isTrue, reason: '$pfad fehlt');
    return datei.readAsBytesSync();
  }

  /// Referenz-Pixel des Motivs [name]: bis AP4 die Vorlage aus dem
  /// Lieferordner, danach die bytegleich übernommene Datei in assets/motives/.
  Uint8List referenzMotiv(String name) =>
      lies(File('$lieferMotive/$name').existsSync()
          ? '$lieferMotive/$name'
          : '$zielMotive/$name');

  /// PNG-Signatur und IHDR-Kantenlänge (Breite, Höhe).
  (int, int) pngGroesse(String pfad, Uint8List bytes) {
    const magic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    expect(bytes.length, greaterThan(24), reason: '$pfad ist zu kurz');
    for (var i = 0; i < magic.length; i++) {
      expect(bytes[i], magic[i], reason: '$pfad ist kein PNG (Byte $i)');
    }
    expect(
      String.fromCharCodes(bytes.sublist(12, 16)),
      'IHDR',
      reason: '$pfad: kein IHDR-Chunk',
    );
    final view = ByteData.sublistView(bytes, 16, 24);
    return (view.getUint32(0), view.getUint32(4));
  }

  /// Liest die Prüfsummenliste (Annahme A1) als Zielpfad → SHA-256 (hex) –
  /// dieselben Formate wie `icon_abnahme_test.dart`.
  Map<String, String> lesePruefwerte(String inhalt) {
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

  // =====================================================================
  // Bild-Messung: dekodieren, Zellen-Ausschnitt so malen wie das Spiel,
  // Farbkanäle vergleichen.
  // =====================================================================

  Future<_Bild> dekode(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final frame = await codec.getNextFrame();
    try {
      final data = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      return _Bild(frame.image.width, frame.image.height, data!.buffer.asUint8List());
    } finally {
      frame.image.dispose();
    }
  }

  Future<ui.Image> dekodeBild(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  /// Bildschirmfoto der Wurzel-Ebene (alles, was der Nutzer sieht) – Muster
  /// `captureImage`/`farbeAmPunkt`: Ebene der RenderView, Bild über
  /// `runAsync`. Voraussetzung: Bilder sind geladen ([ladeBilder]).
  Future<_Bild> fangeBildschirm(WidgetTester tester) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    return (await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        return _Bild(image.width, image.height, bytes!.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    }))!;
  }

  /// Malt den Ausschnitt des Felds [slot] aus [motiv] so, wie ein
  /// eingelegtes Puzzle-Teil ihn malt (`PuzzlePiece.render`: Ausschnitt
  /// `Zelle × Zelle` aus dem 3×3-Raster des Motivs, `drawImageRect` mit
  /// `FilterQuality.medium`) – in die Zelle [zelle] (Bildschirm-Koordinaten
  /// × [scale]), mit derselben Subpixel-Phase. Nur im `runAsync` aufrufen.
  Future<_Bild> maleZellenAusschnitt(
    ui.Image motiv,
    Rect zelle,
    int slot,
    double scale,
  ) async {
    final w = (zelle.width * scale).ceil();
    final h = (zelle.height * scale).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final ox = zelle.left * scale;
    final oy = zelle.top * scale;
    canvas.translate(-ox.floorToDouble(), -oy.floorToDouble());
    final cw = motiv.width / PuzzleRepository.boardColumns;
    final ch = motiv.height / PuzzleRepository.boardColumns;
    final src = Rect.fromLTWH(
      (slot % PuzzleRepository.boardColumns) * cw,
      (slot ~/ PuzzleRepository.boardColumns) * ch,
      cw,
      ch,
    );
    canvas.drawImageRect(
      motiv,
      src,
      Rect.fromLTWH(ox, oy, zelle.width * scale, zelle.height * scale),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final image = await recorder.endRecording().toImage(w, h);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return _Bild(w, h, bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  }

  /// Mittlere Abweichung der Farbkanäle (0..255) zwischen dem Zellen-Render
  /// [referenz] und dem Feld [zellePx] im Bildschirmfoto [bild] – ohne den
  /// äußeren [zellenRand] der Zelle (runde Ecken, weißer Innenrand).
  double abweichung(_Bild referenz, _Bild bild, Rect zellePx) {
    int x0 = (zellePx.left + zellenRand * zellePx.width).ceil();
    int y0 = (zellePx.top + zellenRand * zellePx.height).ceil();
    int x1 = (zellePx.left + (1 - zellenRand) * zellePx.width).floor();
    int y1 = (zellePx.top + (1 - zellenRand) * zellePx.height).floor();
    x0 = x0.clamp(0, bild.width - 1);
    y0 = y0.clamp(0, bild.height - 1);
    x1 = x1.clamp(x0 + 1, bild.width);
    y1 = y1.clamp(y0 + 1, bild.height);
    final ax0 = (zellenRand * referenz.width).ceil();
    final ay0 = (zellenRand * referenz.height).ceil();
    var summe = 0.0;
    var n = 0;
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        final i = (y * bild.width + x) * 4;
        final j = ((y - y0 + ay0) * referenz.width + (x - x0 + ax0)) * 4;
        if (j + 2 >= referenz.bytes.length || i + 2 >= bild.bytes.length) {
          continue;
        }
        summe +=
            ((referenz.bytes[j] - bild.bytes[i]).abs() +
                    (referenz.bytes[j + 1] - bild.bytes[i + 1]).abs() +
                    (referenz.bytes[j + 2] - bild.bytes[i + 2]).abs()) /
                3;
        n++;
      }
    }
    expect(n, greaterThan(0), reason: 'Vergleichsfläche $zellePx ist leer');
    return summe / n;
  }

  /// Prüft am Bildschirmfoto [bild], dass die eingelegten Felder [teile]
  /// das Motiv [motivName] zeigen: Jedes Feld gegen den gleich gemalten
  /// Ausschnitt der neuen PNG – Abweichung höchstens [gleicheBildGrenze].
  /// Die übrigen Felder müssen leer wirken (helle Fläche) – sonst wäre die
  /// Geometrie verschoben und der Vergleich bedeutungslos.
  Future<void> pruefeBrettZeigtMotiv(
    WidgetTester tester, {
    required _Bild bild,
    required PuzzleGame game,
    required Offset spielUrsprung,
    required List<int> teile,
    required String motivName,
    required double scale,
    required String wo,
  }) async {
    final motiv = await tester.runAsync(() => dekodeBild(referenzMotiv(motivName)));
    expect(motiv, isNotNull, reason: '$wo: Referenz $motivName nicht dekodierbar');
    try {
      final referenzen = <int, _Bild>{};
      for (final slot in teile) {
        final s = game.slots[slot];
        final zelle = Rect.fromLTWH(
          spielUrsprung.dx + s.position.x,
          spielUrsprung.dy + s.position.y,
          s.size.x,
          s.size.y,
        );
        referenzen[slot] = (await tester.runAsync(
          () => maleZellenAusschnitt(motiv!, zelle, slot, scale),
        ))!;
      }
      for (final entry in referenzen.entries) {
        final slot = entry.key;
        final s = game.slots[slot];
        final zellePx = Rect.fromLTWH(
          (spielUrsprung.dx + s.position.x) * scale,
          (spielUrsprung.dy + s.position.y) * scale,
          s.size.x * scale,
          s.size.y * scale,
        );
        final abweich = abweichung(entry.value, bild, zellePx);
        expect(
          abweich,
          lessThanOrEqualTo(gleicheBildGrenze),
          reason:
              '$wo: Feld $slot zeigt nicht den Ausschnitt des neuen Motivs '
              '$motivName (mittlere Kanal-Abweichung ${abweich.toStringAsFixed(1)} '
              '> $gleicheBildGrenze) – dort ist noch die alte Malerei oder '
              'ein anderes Bild zu sehen.',
        );
      }
      // Geometrie: ein leeres Feld ist die helle Fläche der Brettkarte.
      final leer = game.slots.where((s) => !teile.contains(s.slotIndex)).toList();
      expect(leer, isNotEmpty, reason: '$wo: kein leeres Feld für die Geometrie-Probe');
      for (final s in leer.take(2)) {
        final cx = ((spielUrsprung.dx + s.position.x + s.size.x / 2) * scale).floor();
        final cy = ((spielUrsprung.dy + s.position.y + s.size.y / 2) * scale).floor();
        final p = bild.pixel(cx, cy);
        expect(
          p.$1 >= 225 && p.$2 >= 225 && p.$3 >= 225,
          isTrue,
          reason:
              '$wo: Feld ${s.slotIndex} müsste leer (helle Fläche) sein, '
              'zeigt aber RGB ${p.$1},${p.$2},${p.$3} – Geometrie oder '
              'Belegung weicht ab.',
        );
      }
    } finally {
      motiv?.dispose();
    }
  }

  // =====================================================================
  // App-Steuerung wie ein Nutzer sie erlebt
  // =====================================================================

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lädt die Grafiken (Image.asset dekodiert asynchron – in Tests nur über
  /// runAsync + precacheImage), damit Sticker, Zähler und Hintergrund im
  /// Bildschirmfoto sichtbar sind.
  Future<void> ladeBilder(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Startet die echte App-Wurzel (`runApp`-Entrypunkt aus `main.dart`) in
  /// der Zielgröße – frisch, wie nach dem Öffnen der App.
  Future<void> starteApp(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(const LernolinoApp());
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  /// App-Struktur aus `main.dart` mit fest geseedeten Puzzle-Repository –
  /// nur darüber ist der Golden `ap2_puzzle_*` erzeugt worden (Muster
  /// `starteAppFuerGolden` in `ap2_puzzle_abnahme_test.dart`).
  Future<void> starteAppFuerGolden(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    final audio = AudioService(backend: NoopSoundBackend.instance);
    addTearDown(audio.dispose);
    final welt = StickerWeltController(
      store: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
    );
    addTearDown(welt.dispose);
    await welt.lade();
    final controller = ProgressController(initialState: standDerEntwurfs);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        title: 'Lernolino',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.bilderbuch,
        home: HomeShell(
          puzzleRepository: PuzzleRepository(random: math.Random(42)),
          stickerWelt: welt,
        ),
        builder: (context, child) => AudioScope(
          service: audio,
          child: ProgressScope(
            controller: controller,
            child: StickerWeltScope(
              controller: welt,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    await ladeBilder(tester);
  }

  /// Wartet, bis die erste Runde geladen ist (echte Dekodierung wie auf dem
  /// Gerät läuft asynchron über rootBundle/Codec; realer Zeitverlauf über
  /// `runAsync`).
  Future<void> warteAufErsteRunde(WidgetTester tester, PuzzleGame game) async {
    await tester.runAsync(() async {
      final deadline = DateTime.now().add(const Duration(seconds: 15));
      while (game.session == null && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      game.session,
      isNotNull,
      reason: 'Die erste Runde muss geladen sein (Motiv dekodiert).',
    );
    await ladeBilder(tester);
  }

  /// Lässt die Bewegungen auslaufen, die nicht pixel-stabil sind: die
  /// Sternchen des Einrast-Snap, den Erfolgs-Puls des Felds, den Snap-Bounce.
  Future<void> warteBisRuhig(WidgetTester tester, PuzzleGame game) async {
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (game.confetti.activeParticleCount == 0) break;
    }
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium, darf
  /// den Test nie scheitern lassen).
  Future<void> bildschirmfoto(
    WidgetTester tester,
    Finder wurzel,
    String name,
  ) async {
    try {
      Directory('build/abnahme-bilder').createSync(recursive: true);
      final vorher = autoUpdateGoldenFiles;
      autoUpdateGoldenFiles = true;
      try {
        await expectLater(
          wurzel,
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

  // ---- Kriterium 6: Motiv-Dateien bytegleich mit den neuen Bildern -------

  group(
    'AP2-6 (Issue #44): „assets/motives/motive_01.png … motive_15.png sind '
    'bytegleich mit den neuen Bildern (gleiche Namen, gleiche Pixelgröße)“',
    () {
      test(
        '„App-Update installiert“: Alle 15 Motiv-Dateien sind bytegleich mit '
        'den Vorlagen aus design/neue-bilder/ (bzw. der Prüfsummenliste) – '
        'nicht neu gezeichnet, skaliert oder neu kodiert',
        () {
          for (final name in motiveNamen) {
            expect(
              File('$zielMotive/$name').existsSync(),
              isTrue,
              reason: '$zielMotive/$name fehlt – die App lädt genau diese '
                  'Namen (PuzzleRepository).',
            );
          }

          // Referenz 1 (bis AP4): die Vorlagen im Lieferordner.
          if (Directory(lieferMotive).existsSync()) {
            final vorlagen =
                Directory(lieferMotive)
                    .listSync()
                    .map((e) => e.uri.pathSegments.last)
                    .toSet();
            expect(
              vorlagen,
              motiveNamen.toSet(),
              reason:
                  'Der Lieferordner $lieferMotive muss genau die 15 Motive '
                  'halten (gleiche Namen); gefunden: ${vorlagen.toList()..sort()}',
            );
            for (final name in motiveNamen) {
              final ziel = lies('$zielMotive/$name');
              final vorlage = lies('$lieferMotive/$name');
              expect(
                ziel,
                orderedEquals(vorlage),
                reason:
                    '$zielMotive/$name weicht von der Vorlage ab '
                    '(${ziel.length} vs. ${vorlage.length} Bytes, SHA-256 '
                    '${sha256.convert(ziel)} vs. ${sha256.convert(vorlage)}) – '
                    'die Bilder werden unverändert übernommen.',
              );
            }
            return;
          }

          // Referenz 2 (nach AP4): Prüfsummenliste Zielpfad → SHA-256.
          expect(
            Directory(lieferOrdner).existsSync(),
            isFalse,
            reason:
                '$lieferOrdner existiert, aber $lieferMotive fehlt – dann ist '
                'unklar, welche Dateien die Vorlagen sind.',
          );
          expect(
            File(pruefwertePfad).existsSync(),
            isTrue,
            reason:
                'Weder Vorlagen ($lieferMotive) noch Prüfsummenliste '
                '($pruefwertePfad) vorhanden – die Bytegleichheit ist nicht '
                'prüfbar. AP4 legt die Liste vor dem Entfernen des Ordners an '
                '(Annahme A1).',
          );
          final pruefwerte = lesePruefwerte(
            File(pruefwertePfad).readAsStringSync(),
          );
          for (final name in motiveNamen) {
            final pfad = '$zielMotive/$name';
            expect(
              pruefwerte,
              contains(pfad),
              reason: 'Prüfsummenliste $pruefwertePfad enthält $pfad nicht.',
            );
            expect(
              sha256.convert(lies(pfad)).toString(),
              pruefwerte[pfad],
              reason:
                  '$pfad weicht von der Prüfsumme der Vorlage ab – die Bilder '
                  'werden unverändert übernommen.',
            );
          }
        },
      );

      test(
        '„Scharf im Brett“: Jede Motiv-Datei ist ein PNG in derselben '
        'Pixelgröße wie ihre Vorlage (1024 × 1024) und dekodiert vollständig',
        () async {
          for (final name in motiveNamen) {
            final pfad = '$zielMotive/$name';
            final (breite, hoehe) = pngGroesse(pfad, lies(pfad));
            expect(breite, motivKante, reason: '$pfad: IHDR-Breite');
            expect(hoehe, motivKante, reason: '$pfad: IHDR-Höhe');
            final vorlage = File('$lieferMotive/$name');
            if (vorlage.existsSync()) {
              final (vb, vh) = pngGroesse(vorlage.path, vorlage.readAsBytesSync());
              expect(
                (breite, hoehe),
                (vb, vh),
                reason: '$pfad: andere Pixelgröße als die Vorlage',
              );
            }
            final codec = await ui.instantiateImageCodec(lies(pfad));
            final frame = await codec.getNextFrame();
            expect(
              (frame.image.width, frame.image.height),
              (motivKante, motivKante),
              reason: '$pfad dekodiert nicht zu $motivKante × $motivKante',
            );
            frame.image.dispose();
          }
        },
      );
    },
  );

  // ---- Kriterium 7: Puzzle-Screens und Goldens zeigen die neuen Motive ---

  group(
    'AP2-7 (Issue #44): „Die Abnahme-Bildschirmfotos der Puzzle-Screens '
    'zeigen die neuen Motive; die betroffenen Goldens sind mit den neuen '
    'Bildern neu erzeugt“',
    () {
      for (final (name, groesse) in geraete) {
        testWidgets(
          '„Puzzeln“ ($name dp): App starten → Karte „Puzzeln“ → Teile per '
          'Touch einlegen → das Brett zeigt das neue Motiv 1 (nicht die alte '
          'Malerei) – so wie in den Abnahme-Bildschirmfotos und Goldens der '
          'Testsuite',
          (tester) async {
            await starteApp(tester, groesse);
            await oeffnePuzzle(tester);
            final game = spielVon(tester);
            await warteAufErsteRunde(tester, game);
            expect(
              game.session!.spec.asset,
              'assets/motives/motive_01.png',
              reason: 'Die erste Runde ist Motiv 1',
            );

            // Vier Teile wie ein Kind sie einlegt: Ecken und Mitte.
            for (final id in const <int>[0, 4, 8, 2]) {
              await zieheTeilZuSlot(tester, game, id, id);
            }
            expect(game.placedCount, 4);
            await warteBisRuhig(tester, game);
            await ladeBilder(tester);
            expect(tester.takeException(), isNull);

            // Bildschirmfoto für den Owner (kein Kriterium) – vor den
            // Prüfungen, damit das Bild auch bei einem abweichenden Stand
            // entsteht.
            await bildschirmfoto(
              tester,
              find.byType(LernolinoApp),
              'ap2-motive-puzzle-$name',
            );

            final bild = await fangeBildschirm(tester);
            final scale = bild.width / groesse.width;
            await pruefeBrettZeigtMotiv(
              tester,
              bild: bild,
              game: game,
              spielUrsprung: tester.getTopLeft(spielFlaeche()),
              teile: const [0, 4, 8, 2],
              motivName: 'motive_01.png',
              scale: scale,
              wo: 'Puzzle-Screen $name dp',
            );
          },
        );
      }

      testWidgets(
        '„Auf dem Tablet“ (Geräte-Pfad, echte Dekodierung): App starten → '
        'Puzzeln → Runde lädt per echter PNG-Dekodierung → Teile einlegen → '
        'das Brett zeigt assets/motives/motive_01.png',
        (tester) async {
          // Geräte-Ablauf erzwingen: echtes Motiv-Asset dekodieren statt
          // der Test-Malerei (Muster `puzzle_echter_asset_pfad_abnahme_test`).
          MotiveAssets.debugUseRealDecode = true;
          addTearDown(() => MotiveAssets.debugUseRealDecode = false);

          const groesse = grossGeraet;
          await starteApp(tester, groesse);
          await oeffnePuzzle(tester);
          final game = spielVon(tester);
          await warteAufErsteRunde(tester, game);
          expect(
            MotiveAssets.debugCache.get('assets/motives/motive_01.png'),
            isNotNull,
            reason: 'Motiv 1 muss über die echte Dekodierung in den Cache '
                'kommen (Geräte-Pfad).',
          );

          for (final id in const <int>[0, 4, 8, 2]) {
            await zieheTeilZuSlot(tester, game, id, id);
          }
          expect(game.placedCount, 4);
          await warteBisRuhig(tester, game);
          await ladeBilder(tester);
          expect(tester.takeException(), isNull);

          await bildschirmfoto(
            tester,
            find.byType(LernolinoApp),
            'ap2-motive-puzzle-geraetepfad-800x1280',
          );

          final bild = await fangeBildschirm(tester);
          await pruefeBrettZeigtMotiv(
            tester,
            bild: bild,
            game: game,
            spielUrsprung: tester.getTopLeft(spielFlaeche()),
            teile: const [0, 4, 8, 2],
            motivName: 'motive_01.png',
            scale: bild.width / groesse.width,
            wo: 'Geräte-Pfad (echte Dekodierung)',
          );
        },
      );

      for (final (name, groesse) in geraete) {
        testWidgets(
          '„Referenzbilder“ ($name dp): Der Golden goldens/ap2_puzzle_$name.png '
          'zeigt in den sechs eingelegten Feldern das neue Motiv 1 – mit den '
          'neuen Bildern neu erzeugt, nicht mehr die alte Malerei',
          (tester) async {
            // Derselbe Aufbau wie bei der Erzeugung des Goldens (seeded
            // Repository, Entwurfs-Stand) – daraus die Feld-Geometrie.
            await starteAppFuerGolden(tester, groesse);
            await oeffnePuzzle(tester);
            final game = spielVon(tester);
            await warteAufErsteRunde(tester, game);
            final motivName = game.session!.spec.asset.split('/').last;
            expect(
              motivName,
              'motive_01.png',
              reason: 'Der Golden ap2_puzzle_$name zeigt die erste Runde '
                  '(Motiv 1).',
            );

            final pfad = 'test/abnahme/goldens/ap2_puzzle_$name.png';
            expect(
              File(pfad).existsSync(),
              isTrue,
              reason: '$pfad fehlt – der Golden des Puzzle-Screens muss '
                  'vorhanden sein.',
            );
            final golden = (await tester.runAsync(
              () => dekode(lies(pfad)),
            ))!;
            expect(
              (golden.width, golden.height),
              (groesse.width.toInt(), groesse.height.toInt()),
              reason:
                  '$pfad muss die Zielgröße $name haben (Goldens werden in '
                  'logischer Auflösung erzeugt), ist ${golden.width}×${golden.height}.',
            );

            // Goldens entstehen in logischer Auflösung (1 px je dp).
            const scale = 1.0;
            await pruefeBrettZeigtMotiv(
              tester,
              bild: golden,
              game: game,
              spielUrsprung: tester.getTopLeft(spielFlaeche()),
              teile: goldenTeile,
              motivName: motivName,
              scale: scale,
              wo: 'Golden ap2_puzzle_$name.png',
            );
          },
        );
      }
    },
  );
}

/// Dekodiertes RGBA-Bild mit Pixelzugriff.
class _Bild {
  _Bild(this.width, this.height, this.bytes);

  final int width;
  final int height;
  final Uint8List bytes;

  /// Pixel (r, g, b, a) an ([x], [y]).
  (int, int, int, int) pixel(int x, int y) {
    final i = (y * width + x) * 4;
    return (bytes[i], bytes[i + 1], bytes[i + 2], bytes[i + 3]);
  }
}
