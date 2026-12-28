import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/feier/buch_voll_feier.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/stickerbuch/stickerbuch_design.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/screens/puzzle/puzzle_fortschritts_karte.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/sticker/spiel_sticker_bild.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart' as ui_katalog;
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/vorlesen/vorleser.dart';
import 'package:lernolino/welten/sticker_katalog.dart';
import 'package:material_ui/material_ui.dart';

/// Tests für Issue #38, AP3 – Fahrzeug-Welt mit Stickerbuch und
/// Buch-voll-Feier:
/// - Kriterium 11: Alle 15 Fahrzeug-Motive im Stickerbuch (als geladene
///   Bilder) und bei der Sticker-Vergabe nach einem Spiel.
/// - Kriterium 12: Die 10 neuen Fahrzeug-Sticker liegen 1:1 unter `assets/ui/`
///   (PNG-Signatur + feste Prüfsumme + `rootBundle.load`), und
///   `design/sticker-welten/` ist aus dem Repo entfernt.
/// - Kriterium 13: Fahrzeug-Design unterscheidet sich in Hintergrund
///   (#BEE3FA → #E8F4FF), Rahmen (#1F4E79 + gelbe Diagonalstreifen #FFC72C),
///   Deko (Zielfahnen-Karo an den Ecken) und Feier klar vom bisherigen
///   Einheitsdesign UND von der Prinzessinnen-Welt.
/// - Kriterium 14: Bei 15/15 gesammelten Stickern erscheint die eigene
///   Fahrzeug-Feier (`Key('feier_fahrzeuge')`, blau/gelbes Konfetti + wehende
///   Zielfahne).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is ResizeImage) {
      final inner = provider.imageProvider;
      return inner is AssetImage ? inner.assetName : null;
    }
    return provider is AssetImage ? provider.assetName : null;
  }

  int? cacheBreiteVon(Image image) {
    final provider = image.image;
    return provider is ResizeImage ? provider.width : null;
  }

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  int crc32(List<int> bytes) {
    var crc = 0xFFFFFFFF;
    for (final b in bytes) {
      crc ^= b;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 1) != 0 ? (crc >>> 1) ^ 0xEDB88320 : crc >>> 1;
      }
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  // Berechnet den exakten 40-stelligen Git-Blob-SHA-1 (`sha1("blob <len>\0" + bytes)`),
  // damit jede Datei kryptographisch gegen den Owner-Commit ffa19b9 (PR #45)
  // und den Basis-Commit 5be84bf geprüft wird.
  String gitBlobSha1(List<int> bytes) {
    final header = utf8.encode('blob ${bytes.length}\u0000');
    final msgLen = header.length + bytes.length;
    final paddedLen = ((msgLen + 9 + 63) ~/ 64) * 64;
    final padded = Uint8List(paddedLen);
    padded.setRange(0, header.length, header);
    padded.setRange(header.length, msgLen, bytes);
    padded[msgLen] = 0x80;
    final bd = ByteData.sublistView(padded);
    final bitLength = msgLen * 8;
    bd.setUint32(paddedLen - 8, bitLength >>> 32, Endian.big);
    bd.setUint32(paddedLen - 4, bitLength & 0xFFFFFFFF, Endian.big);

    int rotl32(int x, int n) => ((x << n) | (x >>> (32 - n))) & 0xFFFFFFFF;

    var h0 = 0x67452301;
    var h1 = 0xEFCDAB89;
    var h2 = 0x98BADCFE;
    var h3 = 0x10325476;
    var h4 = 0xC3D2E1F0;
    final w = Uint32List(80);

    for (var offset = 0; offset < paddedLen; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = bd.getUint32(offset + i * 4, Endian.big);
      }
      for (var i = 16; i < 80; i++) {
        w[i] = rotl32(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
      }
      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      for (var i = 0; i < 80; i++) {
        int f;
        int k;
        if (i < 20) {
          f = (b & c) | ((~b & 0xFFFFFFFF) & d);
          k = 0x5A827999;
        } else if (i < 40) {
          f = b ^ c ^ d;
          k = 0x6ED9EBA1;
        } else if (i < 60) {
          f = (b & c) | (b & d) | (c & d);
          k = 0x8F1BBCDC;
        } else {
          f = b ^ c ^ d;
          k = 0xCA62C1D6;
        }
        final temp = (rotl32(a, 5) + f + e + k + w[i]) & 0xFFFFFFFF;
        e = d;
        d = c;
        c = rotl32(b, 30);
        b = a;
        a = temp;
      }
      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
    }

    String hex32(int v) => v.toRadixString(16).padLeft(8, '0');
    return '${hex32(h0)}${hex32(h1)}${hex32(h2)}${hex32(h3)}${hex32(h4)}';
  }

  // ---- Kriterium 12: 10 neue Fahrzeug-Sticker & Vorlagenordner entfernt ----

  group('Kriterium 12 – Fahrzeug-Assets unter assets/ui/ und Vorlagen entfernt', () {
    const pngMagic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

    // Feste (Länge, CRC32, Git-Blob-SHA-1)-Prüfsummen aller zehn 1:1 aus den
    // Owner-Vorlagen in Commit ffa19b9ccf3b1f27744d23f9d7f23b99a1918044 (PR #45,
    // `design/sticker-welten/fahrzeuge/sticker_*.png`, unverändert im PR-#70-Basis-
    // Commit 5be84bf) übernommenen Fahrzeug-Sticker:
    // - `sticker_polizei.png` wurde bereits in AP1 (9e13f72) 1:1 kopiert und in
    //   AP3 unter `design/sticker-welten/fahrzeuge/` gelöscht (`D`).
    // - Die übrigen 9 Dateien wurden in AP3 (3acd4e3) 1:1 verschoben und
    //   erscheinen im Git-Diff mit Umbenennungserkennung (`-M`) als `R100`
    //   (`similarity index 100%`) von `design/sticker-welten/fahrzeuge/` nach
    //   `assets/ui/` mit identischen Git-Blob-Hashes.
    const zehnFahrzeugPruefsummen = <String, (int, int, String)>{
      'assets/ui/sticker_polizei.png': (
        45650,
        0xbf110038,
        'f50de9fd122e7bf65ea26a100cff3c85612bbcfd',
      ),
      'assets/ui/sticker_krankenwagen.png': (
        40915,
        0x3bfded30,
        'c1af9610be6846d2992c2d620604c2d613c17989',
      ),
      'assets/ui/sticker_traktor.png': (
        51977,
        0x72fb2a81,
        'c79d8da95e62b9dda15b1ea0db578b546538b5c9',
      ),
      'assets/ui/sticker_muellauto.png': (
        44643,
        0x951235a0,
        '68d518a92ce98775378b783b5ae8434a8e19e73b',
      ),
      'assets/ui/sticker_flugzeug.png': (
        50723,
        0x1000e96e,
        'a2d838eee95b4a7c2ae0762828e55836efc5efc1',
      ),
      'assets/ui/sticker_hubschrauber.png': (
        46066,
        0x2cfddfc5,
        '9772d8e9d549448f36d2de971ea334843a0fb353',
      ),
      'assets/ui/sticker_schiff.png': (
        35604,
        0xe32e4c82,
        '5d3bb5924c7d7e4a257c9155b31824d4e761d9f1',
      ),
      'assets/ui/sticker_motorrad.png': (
        49309,
        0xd310a3bd,
        'dc467d3a32253122e7f8503ed66f843a086171f6',
      ),
      'assets/ui/sticker_kran.png': (
        53919,
        0xaaa1ea74,
        '8c9692310cfb0208f3f35594f696fce529f9e08f',
      ),
      'assets/ui/sticker_lastwagen.png': (
        43953,
        0xb3bb0fd8,
        'ef2d8c241cd7fd9ecec9f89110ffe4f7de8edb05',
      ),
    };

    test('alle 10 neuen Fahrzeug-Sticker sind gültige, unveränderte PNGs unter '
        'assets/ui/ (identische Git-Blob-SHA-1 zu Owner-Commit ffa19b9), alle '
        '15 Fahrzeug-Motive sind ladbar und design/sticker-welten/ ist entfernt',
        () async {
      // Selbsttest der Git-Blob-SHA-1-Berechnung am bekannten Leer-Blob-Vektor.
      expect(
        gitBlobSha1(const <int>[]),
        'e69de29bb2d1d6434b8b29ae775ad8c2e48c5391',
      );

      for (final eintrag in zehnFahrzeugPruefsummen.entries) {
        final ziel = eintrag.key;
        final (erwarteteLaenge, erwarteterCrc, erwarteterGitBlob) =
            eintrag.value;
        final datei = File(ziel);
        expect(datei.existsSync(), isTrue, reason: '$ziel fehlt');
        final bytes = datei.readAsBytesSync();
        expect(bytes.length, erwarteteLaenge, reason: '$ziel Dateigröße');
        expect(
          bytes.sublist(0, pngMagic.length),
          pngMagic,
          reason: '$ziel ist kein gültiges PNG',
        );
        expect(
          crc32(bytes),
          erwarteterCrc,
          reason: '$ziel muss 1:1 bytegleich zur Vorlage sein',
        );
        expect(
          gitBlobSha1(bytes),
          erwarteterGitBlob,
          reason: '$ziel muss 1:1 dem Owner-Git-Blob aus Commit ffa19b9 '
              '(PR #45, design/sticker-welten/fahrzeuge/) entsprechen',
        );
        final bundle = await rootBundle.load(ziel);
        expect(bundle.lengthInBytes, bytes.length);
      }

      // Alle 15 Fahrzeug-Motive (10 neue + 5 vorhandene) sind über rootBundle ladbar.
      expect(StickerKatalog.fahrzeugeMotive, hasLength(15));
      for (final motiv in StickerKatalog.fahrzeugeMotive) {
        final bundle = await rootBundle.load(motiv.assetPfad);
        expect(bundle.lengthInBytes, greaterThan(0), reason: motiv.assetPfad);
      }

      // Vorlagenordner ist aus dem Repo entfernt (Kriterium 12).
      expect(
        Directory('design/sticker-welten').existsSync(),
        isFalse,
        reason: 'design/sticker-welten/ muss in AP3 entfernt sein.',
      );
    });
  });

  // ---- Kriterium 13: Eigenes Fahrzeug-Design ≠ Einheit & ≠ Prinzessinnen --

  group('Kriterium 13 – StickerBuchDesign Fahrzeuge vs. Einheit & Prinzessinnen', () {
    test('Fahrzeug-Design unterscheidet sich in Hintergrund, Rahmen, Deko und '
        'Feier klar vom Einheitsdesign und von der Prinzessinnen-Welt', () {
      final f = designsFuer(StickerWelt.fahrzeuge);
      final p = designsFuer(StickerWelt.prinzessinnen);
      const alt = StickerBuchDesign.einheitsDesign;

      expect(f, equals(StickerBuchDesign.fahrzeuge));
      expect(f, isNot(equals(alt)));
      expect(f, isNot(equals(p)));

      // Entwurf Abschnitt 5: Verlauf #BEE3FA → #E8F4FF.
      expect(f.hintergrundVerlauf.colors, const <Color>[
        Color(0xFFBEE3FA),
        Color(0xFFE8F4FF),
      ]);
      expect(f.hintergrundVerlauf, isNot(equals(alt.hintergrundVerlauf)));
      expect(f.hintergrundVerlauf, isNot(equals(p.hintergrundVerlauf)));

      // Entwurf Abschnitt 5: Rahmen #1F4E79 mit gelben Diagonalstreifen #FFC72C.
      expect(f.rahmenFarbe, const Color(0xFF1F4E79));
      expect(f.rahmenSekundaerFarbe, const Color(0xFFFFC72C));
      expect(f.rahmenStil, StickerBuchRahmenStil.diagonalStreifen);
      expect(f.rahmenFarbe, isNot(equals(alt.rahmenFarbe)));
      expect(f.rahmenFarbe, isNot(equals(p.rahmenFarbe)));
      expect(f.rahmenStil, isNot(equals(alt.rahmenStil)));
      expect(f.rahmenStil, isNot(equals(p.rahmenStil)));

      // Entwurf Abschnitt 5: Deko Zielfahnen-Karo an den Ecken (15–20 %).
      expect(f.dekoStil, StickerBuchDekoStil.zielfahnenKaro);
      expect(f.dekoStil, isNot(equals(alt.dekoStil)));
      expect(f.dekoStil, isNot(equals(p.dekoStil)));
      expect(f.dekoDeckkraft, inInclusiveRange(0.15, 0.20));

      // Eigene Fahrzeug-Feier.
      expect(f.feierKey, const ValueKey<String>('feier_fahrzeuge'));
      expect(f.feierKey, isNot(equals(alt.feierKey)));
      expect(f.feierKey, isNot(equals(p.feierKey)));
      expect(f.feierStil, StickerBuchFeierStil.fahrzeuge);
      expect(f.feierStil, isNot(equals(alt.feierStil)));
      expect(f.feierStil, isNot(equals(p.feierStil)));
      expect(f.feierHintergrund, isNot(equals(alt.feierHintergrund)));
      expect(f.feierHintergrund, isNot(equals(p.feierHintergrund)));
      expect(f.feierHauptMotiv, BilderbuchAssets.stickerPolizei);
      expect(f.feierHauptMotiv, isNot(equals(p.feierHauptMotiv)));
    });
  });

  // ---- Kriterium 11: 15 Fahrzeug-Motive im Stickerbuch & nach Spiel -------

  group('Kriterium 11 – Fahrzeug-Stickerbuch und Sticker-Vergabe', () {
    const geraete = <(String, Size)>[
      ('600x960', Size(600, 960)),
      ('800x1280', Size(800, 1280)),
      ('960x600', Size(960, 600)),
      ('1280x800', Size(1280, 800)),
    ];

    for (final (name, groesse) in geraete) {
      testWidgets(
        'Stickerbuch zeigt alle 15 Fahrzeug-Motive in $name ohne Überlauf '
        'mit Touch-Zielen ≥ 72 dp, Zielfahnen-Karo-Deko und Streifenrahmen',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          final vollStand = ProgressState.mitFreigeschaltetenSlots(
            List<int>.generate(15, (i) => i),
            xp: 90,
          );

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: StickerbuchScreen(
                welt: StickerWelt.fahrzeuge,
                stand: vollStand,
                onZurueck: () {},
                onFeier: () {},
                onTon: () {},
                onReiter: (_) {},
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          // Alle 15 Slots im Raster zeigen genau die 15 Fahrzeug-Assets.
          final raster = find.byKey(StickerbuchKeys.raster);
          expect(raster, findsOneWidget);
          final bilder = tester
              .widgetList<Image>(
                find.descendant(of: raster, matching: find.byType(Image)),
              )
              .toList();
          expect(bilder, hasLength(15));
          expect(
            bilder.map(assetVon).toList(),
            StickerKatalog.fahrzeugeMotive.map((m) => m.assetPfad).toList(),
          );
          for (final img in bilder) {
            expect(img.fit, BoxFit.contain);
            expect(cacheBreiteVon(img), lessThanOrEqualTo(512));
          }

          // Diagonalstreifen-Rahmen und Zielfahnen-Karo-Deko aktiv.
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is CustomPaint &&
                  w.foregroundPainter is DiagonalStreifenRahmenMalerei,
            ),
            findsOneWidget,
          );
          expect(find.byKey(StickerbuchKeys.deko), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is ZielfahnenKaroDekoMalerei,
            ),
            findsOneWidget,
          );

          // 15-Sterne-Fortschritt vorhanden, kein Lesetext auf der Buchseite.
          expect(find.byKey(StickerbuchKeys.fortschrittSterne), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(StickerbuchKeys.seite),
              matching: find.byType(Text),
            ),
            findsNothing,
          );

          // Touch-Ziele ≥ 72 dp.
          for (final key in <Key>[
            touchKey('zurueck'),
            touchKey('ton'),
            StickerbuchKeys.feierKnopf,
            touchKey('nav-spielen'),
            touchKey('nav-buch'),
          ]) {
            final rect = tester.getRect(find.byKey(key));
            expect(rect.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
            expect(rect.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
          }
        },
      );
    }

    testWidgets('bei 7 von 15 Slots zeigt das Fahrzeugbuch 7 Sticker und 8 '
        'Schlösser', (tester) async {
      stelleGroesseEin(tester, const Size(800, 1280));
      final teilStand = ProgressState.mitFreigeschaltetenSlots(
        const <int>[0, 1, 2, 3, 4, 5, 6],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: StickerbuchScreen(
            welt: StickerWelt.fahrzeuge,
            stand: teilStand,
            onZurueck: () {},
            onTon: () {},
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final raster = find.byKey(StickerbuchKeys.raster);
      final bilder = tester
          .widgetList<Image>(
            find.descendant(of: raster, matching: find.byType(Image)),
          )
          .toList();
      expect(bilder, hasLength(7));
      expect(
        bilder.map(assetVon).toList(),
        StickerKatalog.fahrzeugeMotive
            .take(7)
            .map((m) => m.assetPfad)
            .toList(),
      );
      expect(
        find.descendant(
          of: raster,
          matching: find.byIcon(Icons.lock_rounded),
        ),
        findsNWidgets(8),
      );
      expect(find.byKey(StickerbuchKeys.feierKnopf), findsNothing);
    });

    testWidgets('Sticker-Vergabe nach Puzzle, Schatzsuche, Markt und Duell '
        'deckt alle 15 Fahrzeug-Motive ab', (tester) async {
      final weltController = StickerWeltController(
        store: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
      );
      addTearDown(weltController.dispose);
      await weltController.lade();

      final geseheneAssets = <String>{};

      // Puzzle Slots 0..4 (stickerId 1..5) in PuzzleBelohnung & Fortschritts-Karte.
      for (var stickerId = 1; stickerId <= 5; stickerId++) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.bilderbuch,
            home: StickerWeltScope(
              controller: weltController,
              child: BilderbuchSkala(
                faktor: 1,
                child: Column(
                  children: [
                    PuzzleFortschrittsKarte(stickerId: stickerId, teile: 1),
                    Expanded(
                      child: PuzzleBelohnung(
                        stickerId: stickerId,
                        teile: 3,
                        animate: false,
                        onWeiter: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final erwartet = StickerKatalog.motivFuerSlot(
          StickerWelt.fahrzeuge,
          stickerId - 1,
        ).assetPfad;
        final belohnungBilder = tester
            .widgetList<Image>(
              find.descendant(
                of: find.byType(PuzzleBelohnung),
                matching: find.byType(Image),
              ),
            )
            .map(assetVon)
            .whereType<String>()
            .toList();
        expect(belohnungBilder, contains(erwartet));

        final fortschrittBilder = tester
            .widgetList<Image>(
              find.descendant(
                of: find.byType(PuzzleFortschrittsKarte),
                matching: find.byType(Image),
              ),
            )
            .map(assetVon)
            .whereType<String>()
            .toList();
        expect(fortschrittBilder, contains(erwartet));
        geseheneAssets.add(erwartet);
      }

      // Schatzsuche (Slots 5..8), Mathe-Markt (Slots 9..12), Duell (Slots 13..14).
      for (final (art, anzahl) in const <(RundenEndeStickerArt, int)>[
        (RundenEndeStickerArt.schatz, 4),
        (RundenEndeStickerArt.markt, 4),
        (RundenEndeStickerArt.urkunde, 2),
      ]) {
        for (var i = 0; i < anzahl; i++) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: StickerWeltScope(
                controller: weltController,
                child: Center(
                  child: SpielStickerBild(art: art, index: i, size: 110),
                ),
              ),
            ),
          );
          await tester.pump();
          final asset = assetVon(tester.widget<Image>(find.byType(Image)));
          final slot = ui_katalog.StickerKatalog.slotFuer(art, i);
          expect(
            asset,
            StickerKatalog.motivFuerSlot(
              StickerWelt.fahrzeuge,
              slot,
            ).assetPfad,
          );
          geseheneAssets.add(asset!);
        }
      }

      // Zusammen ergeben alle Spiele exakt alle 15 Fahrzeug-Motive!
      expect(
        geseheneAssets,
        StickerKatalog.fahrzeugeMotive.map((m) => m.assetPfad).toSet(),
      );
    });
  });

  // ---- Kriterium 14: Eigene „Buch voll“-Feier der Fahrzeug-Welt -----------

  group('Kriterium 14 – Fahrzeug-„Buch voll“-Feier', () {
    test('FahrzeugeFeierMalerei bleibt im Leistungsbudget (≤ 40 Partikel) '
        'und hält die Zielfahne auf allen Tablet-Größen vollständig im Bild', () {
      expect(FahrzeugeFeierMalerei.partikelAnzahl, lessThanOrEqualTo(40));
      expect(FahrzeugeFeierMalerei.partikelAnzahl, greaterThanOrEqualTo(20));

      for (final groesse in const <Size>[
        Size(600, 960),
        Size(800, 1280),
        Size(960, 600),
        Size(1280, 800),
      ]) {
        final grenzen = FahrzeugeFeierMalerei.fahnenGrenzen(groesse);
        expect(grenzen.left, greaterThanOrEqualTo(16));
        expect(grenzen.top, greaterThanOrEqualTo(16));
        expect(grenzen.right, lessThanOrEqualTo(groesse.width - 16));
        expect(grenzen.bottom, lessThanOrEqualTo(groesse.height - 16));
        expect(grenzen.width, greaterThanOrEqualTo(100));
        expect(grenzen.height, greaterThanOrEqualTo(80));
      }
    });

    testWidgets(
      '14 → 15 freigeschaltete Slots in der echten App öffnen automatisch die '
      'Fahrzeug-Feier (Key feier_fahrzeuge) mit Sprachausgabe',
      (tester) async {
        stelleGroesseEin(tester, const Size(800, 1280));
        final vorleser = _AufzeichnenderVorleser();
        final progressController = ProgressController(
          initialState: ProgressState.mitFreigeschaltetenSlots(
            List<int>.generate(14, (i) => i),
          ),
        );
        addTearDown(progressController.dispose);

        await tester.pumpWidget(
          LernolinoApp(
            progressController: progressController,
            stickerWeltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.fahrzeuge,
            ),
            vorleser: vorleser,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsNothing);

        // Den 15. Sticker (Slot 14) freischalten → Fahrzeug-Feier startet!
        progressController.schalteWeltSlotFrei(14);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          find.byKey(CelebrationScreen.fahrzeugeKey).hitTestable(),
          findsOneWidget,
        );
        expect(find.byKey(CelebrationScreen.prinzessinnenKey), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is FahrzeugeFeierMalerei,
          ),
          findsOneWidget,
        );
        expect(
          vorleser.gesprochen.any((s) => s.contains('Dein Buch ist voll')),
          isTrue,
        );

        // Alle 15 Fahrzeug-Sticker sind in der Feier-Reihe sichtbar.
        final reihe = find.byKey(CelebrationScreen.reiheKey);
        final reihenBilder = tester
            .widgetList<Image>(
              find.descendant(of: reihe, matching: find.byType(Image)),
            )
            .map(assetVon)
            .toList();
        expect(
          reihenBilder,
          StickerKatalog.fahrzeugeMotive.map((m) => m.assetPfad).toList(),
        );

        // „Stickerbuch ansehen“ schließt die Feier und öffnet das volle Buch.
        await tester.tap(find.byKey(touchKey(feierKnopfBuch)).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsNothing);
        expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);

        // Über den Feier-Knopf im vollen Buch lässt sich die Feier erneut öffnen.
        await tester.tap(find.byKey(StickerbuchKeys.feierKnopf).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byKey(CelebrationScreen.fahrzeugeKey).hitTestable(),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Fahrzeug-Feier passt im Hoch- und Querformat ohne Überlauf und '
      'schließt mit autoSchliessen nach 6 s automatisch',
      (tester) async {
        for (final groesse in const <Size>[
          Size(600, 960),
          Size(800, 1280),
          Size(960, 600),
          Size(1280, 800),
        ]) {
          stelleGroesseEin(tester, groesse);
          var buchGeoeffnet = false;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: CelebrationScreen(
                key: UniqueKey(),
                welt: StickerWelt.fahrzeuge,
                animate: false,
                autoSchliessen: true,
                onViewBook: () => buchGeoeffnet = true,
                onRestart: () {},
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Größe $groesse');
          expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);

          for (final id in const <String>[feierKnopfBuch, feierKnopfNochmal]) {
            final rect = tester.getRect(find.byKey(touchKey(id)));
            expect(rect.height, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
            expect(rect.width, greaterThanOrEqualTo(BilderbuchMasse.touchMin));
          }

          await tester.pump(const Duration(seconds: 6));
          expect(buchGeoeffnet, isTrue);
        }
      },
    );

    testWidgets(
      'Fahrzeug-Feier im Querformat (1280x800 & 960x600): 5x3-Raster nutzt die '
      'Breite ausgewogen und Zielfahne kollidiert nicht mit dem Raster',
      (tester) async {
        for (final (groesse, minBreite) in const <(Size, double)>[
          (Size(1280, 800), 550),
          (Size(960, 600), 420),
        ]) {
          stelleGroesseEin(tester, groesse);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.bilderbuch,
              home: CelebrationScreen(
                key: UniqueKey(),
                welt: StickerWelt.fahrzeuge,
                animate: false,
                onViewBook: () {},
                onRestart: () {},
              ),
            ),
          );
          await tester.pump();

          final reiheRect = tester.getRect(
            find.byKey(CelebrationScreen.reiheKey),
          );
          expect(reiheRect.width, greaterThan(minBreite));
          expect(reiheRect.right, lessThanOrEqualTo(groesse.width));
          expect(reiheRect.bottom, lessThanOrEqualTo(groesse.height));

          final fahneRect = FahrzeugeFeierMalerei.fahnenGrenzen(groesse);
          expect(
            fahneRect.overlaps(reiheRect),
            isFalse,
            reason:
                'Zielfahne ($fahneRect) darf das 5×3-Raster ($reiheRect) '
                'bei $groesse nicht überdecken.',
          );
        }
      },
    );

    testWidgets(
      'Wird das Buch im Mathe-Spiel voll, erscheint die Fahrzeug-Feier '
      'erst nach der Rückkehr zur Shell – nicht ungesehen unter dem Spiel',
      (tester) async {
        stelleGroesseEin(tester, const Size(800, 1280));
        final progressController = ProgressController(
          initialState: ProgressState.mitFreigeschaltetenSlots(
            List<int>.generate(14, (i) => i),
          ),
        );
        addTearDown(progressController.dispose);

        await tester.pumpWidget(
          LernolinoApp(
            progressController: progressController,
            stickerWeltStore: InMemoryStickerWeltStore(
              initial: StickerWelt.fahrzeuge,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        await tester.tap(
          find
              .byKey(const ValueKey<String>('home-schatzsuche'))
              .hitTestable(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(SchatzsucheScreen), findsOneWidget);

        progressController.schalteWeltSlotFrei(14);
        await tester.pump();
        await tester.pump(const Duration(seconds: 7));
        expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsNothing);

        Navigator.of(tester.element(find.byType(SchatzsucheScreen))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        for (var i = 0;
            i < 10 &&
                find
                    .byKey(CelebrationScreen.fahrzeugeKey)
                    .evaluate()
                    .isEmpty;
            i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.byKey(CelebrationScreen.fahrzeugeKey).hitTestable(),
          findsOneWidget,
        );
      },
    );
  });
}

class _AufzeichnenderVorleser implements Vorleser {
  final List<String> gesprochen = <String>[];

  @override
  bool get verfuegbar => true;

  @override
  Future<void> sprechen(String text) async {
    gesprochen.add(text);
  }

  @override
  Future<void> stoppen() async {}
}
