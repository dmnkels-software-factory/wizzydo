import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/runde.dart' as duell;
import 'package:lernolino/games/markt/markt_sticker.dart';
import 'package:lernolino/games/markt/runde.dart' as markt;
import 'package:lernolino/games/schatzsuche/runde.dart' as schatz;
import 'package:lernolino/games/schatzsuche/schatz_sticker.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/vorlesen/vorlese_meldung.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';

/// Issue #4 – Rundenende: Sticker-Name, Vorlesetext und Bild zeigen dasselbe
/// Motiv (Entwickler-Test der Logik; die Abnahme schreibt die Rolle Test).
///
/// Beobachtet: „Neuer Sticker Glücks-Apfel“ neben einem Lastwagen – der Name
/// kam aus dem alten Spiel-Katalog, das Bild aus der gewählten Sticker-Welt.
/// Seit Issue #4 trägt jedes Motiv des Sticker-Katalogs seinen Namen je
/// Schlüssel, und `RundenEndeViewData.inWelt` nimmt Name und Vorlesetext aus
/// dem Motiv, dessen Grafik die Karte zeigt; ohne gewählte Welt bleibt alles
/// beim Spiel-Katalog-Namen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Paarung Schlüssel → Anzeigename der Prinzessinnen (Issue #4, Anforderung 2)
  /// – fest nach Schlüssel, nicht nach Listenposition.
  const prinzessinnenPaare = <String, String>{
    'prinzessin': 'Prinzessin',
    'kutsche': 'Kutsche',
    'schuh': 'Glasschuh',
    'spiegel': 'Zauberspiegel',
    'fee': 'Fee',
    'frosch': 'Froschkönig',
    'diadem': 'Diadem',
    'schmuckkasten': 'Schmuckkästchen',
    'schwan': 'Schwan',
    'teeparty': 'Teeparty',
    'einhorn': 'Einhorn',
    'krone': 'Krone',
    'schloss': 'Schloss',
    'zauberstab': 'Zauberstab',
    'herz': 'Herz',
  };

  /// Paarung Schlüssel → Anzeigename der Fahrzeuge.
  const fahrzeugePaare = <String, String>{
    'polizei': 'Polizeiauto',
    'krankenwagen': 'Krankenwagen',
    'traktor': 'Traktor',
    'muellauto': 'Müllauto',
    'flugzeug': 'Flugzeug',
    'hubschrauber': 'Hubschrauber',
    'schiff': 'Schiff',
    'motorrad': 'Motorrad',
    'kran': 'Kran',
    'lastwagen': 'Lastwagen',
    'bagger': 'Bagger',
    'feuerwehr': 'Feuerwehrauto',
    'rennauto': 'Rennauto',
    'zug': 'Zug',
    'rakete': 'Rakete',
  };

  Map<String, String> paareFuer(StickerWelt welt) => switch (welt) {
    StickerWelt.prinzessinnen => prinzessinnenPaare,
    StickerWelt.fahrzeuge => fahrzeugePaare,
  };

  const weltenListe = <StickerWelt>[
    StickerWelt.prinzessinnen,
    StickerWelt.fahrzeuge,
  ];
  const arten = <RundenEndeStickerArt>[
    RundenEndeStickerArt.schatz,
    RundenEndeStickerArt.markt,
  ];

  schatz.RundenErgebnis schatzErgebnis() => schatz.RundenErgebnis(
    klasse: 1,
    truhenZahl: 6,
    geoeffneteTruhen: 6,
    versuche: 6,
    xp: 8,
    sterne: 3,
    dauerSekunden: 30,
  );

  markt.MarktErgebnis marktErgebnis() => markt.MarktErgebnis(
    klasse: 1,
    auftraegeZahl: 5,
    erledigteAuftraege: 5,
    versuche: 6,
    xp: 5,
    muenzBonus: 7,
    sterne: 3,
  );

  duell.DuellErgebnis duellErgebnis() => duell.DuellErgebnis(
    klasse: 1,
    liga: DuellLiga.holz,
    sieg: true,
    kindSterne: 5,
    dracheSterne: 2,
    punkte: 90,
    richtige: 5,
    versuche: 5,
    level: 5,
    besteSerie: 5,
  );

  /// Rundenende von Schatzsuche oder Markt mit dem Sticker [index] (0-basiert).
  RundenEndeViewData datenFuer(RundenEndeStickerArt art, int index) =>
      switch (art) {
        RundenEndeStickerArt.schatz => RundenEndeViewData.schatzsuche(
          ergebnis: schatzErgebnis(),
          stickerIndex: index,
        ),
        RundenEndeStickerArt.markt => RundenEndeViewData.markt(
          ergebnis: marktErgebnis(),
          stickerIndex: index,
        ),
        RundenEndeStickerArt.urkunde => throw ArgumentError('nur Schatz/Markt'),
      };

  /// Name im alten Spiel-Katalog (der vor Issue #4 am Rundenende stand).
  String katalogName(RundenEndeStickerArt art, int index) => switch (art) {
    RundenEndeStickerArt.schatz => SchatzStickerKatalog.fuerIndex(index).name,
    RundenEndeStickerArt.markt => MarktStickerKatalog.fuerIndex(index).name,
    RundenEndeStickerArt.urkunde => throw ArgumentError('nur Schatz/Markt'),
  };

  /// Das Motiv der [welt], dessen Grafik `StickerKatalog.stickerFuer(art,
  /// index, welt)` liefert – über den Asset-Pfad aufgelöst, damit der Test
  /// dieselbe Quelle prüft, aus der `SpielStickerBild` zeichnet.
  welten.StickerMotiv motivDerGrafik(
    RundenEndeStickerArt art,
    int index,
    StickerWelt welt,
  ) {
    final asset = StickerKatalog.stickerFuer(art, index, welt);
    final treffer = welten.StickerKatalog.motiveFuer(
      welt,
    ).where((m) => m.assetPfad == asset);
    expect(treffer.length, 1, reason: 'Asset $asset genau einmal in $welt');
    return treffer.single;
  }

  /// Asset-Pfade aller Sticker-Grafiken (`assets/ui/sticker_*.png`) im
  /// Rundenende.
  List<String> stickerAssetsImRundenEnde(WidgetTester tester) => find
      .descendant(
        of: find.byType(RundenEndeScreen),
        matching: find.byType(Image),
      )
      .evaluate()
      .map((e) => assetVon(e.widget as Image))
      .whereType<String>()
      .where((a) => a.startsWith('assets/ui/sticker_'))
      .toList();

  Text nameText(WidgetTester tester, String id) =>
      tester.widget<Text>(find.byKey(ValueKey<String>('$id-sticker-name')));

  String vorleseText(WidgetTester tester) => tester
      .widget<VorleseMeldung>(
        find.descendant(
          of: find.byType(RundenEndeScreen),
          matching: find.byType(VorleseMeldung),
        ),
      )
      .text;

  /// Hängt das Rundenende [daten] bei [logisch] dp (physisch [logisch] ×
  /// [dpr]) auf. Mit [mitScope] liegt der [StickerWeltScope] darüber, wie in
  /// der App – mit der gewählten [welt] (oder dem [controller], etwa ohne
  /// Welt); ohne Scope steht das Rundenende allein (K3).
  Future<void> pumpe(
    WidgetTester tester, {
    required RundenEndeViewData daten,
    StickerWelt? welt,
    WeltZustand? controller,
    bool mitScope = true,
    Size logisch = const Size(800, 1280),
    double dpr = 1,
  }) async {
    tester.view.physicalSize = logisch * dpr;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final Widget screen = Scaffold(
      body: RundenEndeScreen(
        daten: daten,
        onNochmal: () {},
        onFertig: () {},
        animate: false,
      ),
    );
    final Widget home = mitScope
        ? StickerWeltScope(
            controller:
                controller ??
                WeltZustand(store: InMemoryStickerWeltStore(initial: welt)),
            child: screen,
          )
        : screen;
    if (mitScope) {
      final zustand = (home as StickerWeltScope).notifier!;
      addTearDown(zustand.dispose);
    }
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.bilderbuch, home: home),
    );
    await tester.pump();
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    await dekodiereBilder(tester);
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(RundenEndeScreen),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- K2: Namen je Schlüssel in beiden Welten -----------------------------

  group('K2: Jedes Motiv trägt den Namen seines Schlüssels', () {
    for (final welt in weltenListe) {
      final paare = paareFuer(welt);

      test('${welt.titel}: alle 15 Motive heißen wie ihr Schlüssel '
          '(Paarung, nicht Listenposition)', () {
        final motive = welten.StickerKatalog.motiveFuer(welt);
        expect(motive, hasLength(15));
        for (final motiv in motive) {
          expect(
            motiv.name,
            paare[motiv.schluessel],
            reason: '${welt.titel}: Schlüssel „${motiv.schluessel}“ '
                '(Slot ${motive.indexOf(motiv)})',
          );
        }
        expect(motive.map((m) => m.name).toSet(), paare.values.toSet());
        expect(motive.map((m) => m.name).toSet(), hasLength(15));
      });

      test('${welt.titel}: Anzeigename, nie der technische Schlüssel – kein '
          'Motiv ohne Namen', () {
        final motive = welten.StickerKatalog.motiveFuer(welt);
        expect(motive.every((m) => m.name.isNotEmpty), isTrue);
        expect(motive.where((m) => m.name == m.schluessel), isEmpty);
      });

      for (final art in arten) {
        test('${welt.titel}: ${art.name}-Sticker 1–4 tragen den Namen des '
            'Motivs ihrer Grafik', () {
          for (var index = 0; index < 4; index++) {
            final motiv = motivDerGrafik(art, index, welt);
            expect(
              motiv.name,
              paare[motiv.schluessel],
              reason: '${art.name} ${index + 1} in ${welt.titel}',
            );
          }
        });
      }
    }

    test('Die Namens-Maps des Katalogs enthalten genau die 15 Paare je Welt',
        () {
      expect(welten.StickerKatalog.prinzessinnenNamen, prinzessinnenPaare);
      expect(welten.StickerKatalog.fahrzeugeNamen, fahrzeugePaare);
    });
  });

  // ---- K1: Name, Bild und Vorlesetext aus einem Motiv ----------------------

  group('K1: Am Rundenende bezeichnen Name, Vorlesetext und Bild dasselbe '
      'Motiv', () {
    for (final welt in weltenListe) {
      for (final art in arten) {
        for (var index = 0; index < 4; index++) {
          testWidgets(
            '${welt.titel}, ${art.name}-Sticker ${index + 1}: Name = Motiv '
            'der Grafik, Bild = dieselbe Grafik, Vorlesetext enthält den Namen',
            (tester) async {
              final motiv = motivDerGrafik(art, index, welt);
              await pumpe(tester, daten: datenFuer(art, index), welt: welt);

              expect(
                nameText(tester, art.name).data,
                motiv.name,
                reason: 'Neben der Grafik steht der Name des Motivs',
              );
              expect(
                stickerAssetsImRundenEnde(tester),
                [motiv.assetPfad],
                reason: 'Genau die Grafik des Motivs, sonst keine',
              );
              final text = vorleseText(tester);
              expect(text, contains(motiv.name));
              expect(text, isNot(contains(katalogName(art, index))));
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }

    testWidgets('„Glücks-Apfel zeigt einen Lastwagen“ (die Beobachtung): '
        'Fahrzeuge, Markt-Sticker 1 heißt jetzt Lastwagen', (tester) async {
      await pumpe(
        tester,
        daten: datenFuer(RundenEndeStickerArt.markt, 0),
        welt: StickerWelt.fahrzeuge,
      );
      expect(nameText(tester, 'markt').data, 'Lastwagen');
      expect(stickerAssetsImRundenEnde(tester), [
        'assets/ui/sticker_lastwagen.png',
      ]);
      expect(vorleseText(tester), contains('Lastwagen'));
      expect(vorleseText(tester), isNot(contains('Glücks-Apfel')));
      await bildschirmfoto(tester, 'issue4-rundenende-markt-fahrzeuge-1');
    });

    testWidgets('Weltwechsel im selben Baum: Name und Bild wechseln zusammen',
        (tester) async {
      final controller = WeltZustand(
        store: InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge),
      );
      await pumpe(
        tester,
        daten: datenFuer(RundenEndeStickerArt.schatz, 0),
        controller: controller,
      );
      expect(nameText(tester, 'schatz').data, 'Hubschrauber');
      expect(stickerAssetsImRundenEnde(tester), [
        'assets/ui/sticker_hubschrauber.png',
      ]);

      controller.waehle(StickerWelt.prinzessinnen);
      await tester.pump();
      expect(nameText(tester, 'schatz').data, 'Froschkönig');
      expect(stickerAssetsImRundenEnde(tester), [
        'assets/ui/sticker_frosch.png',
      ]);
      expect(vorleseText(tester), contains('Froschkönig'));
      expect(tester.takeException(), isNull);
    });

    group('Modell: RundenEndeViewData.inWelt', () {
      for (final welt in weltenListe) {
        for (final art in arten) {
          for (var index = 0; index < 4; index++) {
            test('${welt.titel}, ${art.name} ${index + 1}: inWelt liefert '
                'Name und Vorlesetext des Motivs, Rest unverändert', () {
              final motiv = motivDerGrafik(art, index, welt);
              final original = datenFuer(art, index);
              final inWelt = original.inWelt(welt);
              expect(inWelt.sticker?.name, motiv.name);
              expect(
                inWelt.vorleseText,
                endsWith('Neuer Sticker: ${motiv.name}.'),
              );
              expect(inWelt.id, original.id);
              expect(inWelt.titel, original.titel);
              expect(inWelt.sterne, original.sterne);
              expect(inWelt.xp, original.xp);
              expect(inWelt.muenzen, original.muenzen);
              expect(inWelt.sticker?.art, original.sticker?.art);
              expect(inWelt.sticker?.index, original.sticker?.index);
            });
          }
        }
      }
    });
  });

  // ---- K3: Ohne Welt bleibt alles beim Spiel-Katalog -----------------------

  group('K3: Ohne gewählte Welt bleibt der Spiel-Katalog-Name', () {
    for (final art in arten) {
      for (final mitScope in [false, true]) {
        testWidgets(
          '${art.name}-Sticker 1 ${mitScope ? 'im Scope ohne Welt' : 'ohne Scope'}: '
          'Name und Vorlesetext aus dem Spiel-Katalog, kein Fehler',
          (tester) async {
            await pumpe(
              tester,
              daten: datenFuer(art, 0),
              mitScope: mitScope,
              controller: mitScope
                  ? WeltZustand(store: InMemoryStickerWeltStore())
                  : null,
            );
            expect(nameText(tester, art.name).data, katalogName(art, 0));
            expect(
              vorleseText(tester),
              endsWith('Neuer Sticker: ${katalogName(art, 0)}.'),
            );
            // Ohne Welt bleibt das bisherige gemalte Emblem (keine Welt-Grafik).
            expect(stickerAssetsImRundenEnde(tester), isEmpty);
            expect(
              find.byType(
                art == RundenEndeStickerArt.schatz
                    ? SchatzStickerBild
                    : MarktStickerBild,
              ),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    test('inWelt(null) liefert dasselbe Objekt unverändert', () {
      final daten = datenFuer(RundenEndeStickerArt.schatz, 0);
      expect(identical(daten.inWelt(null), daten), isTrue);
      expect(
        datenFuer(RundenEndeStickerArt.markt, 3).inWelt(null).sticker?.name,
        'Bonbon-Blume',
      );
    });

    test('Duell-Urkunden des Aufstiegs bleiben mit Welt unverändert '
        '(Issue #89 AP1, nicht doppelt geändert)', () {
      final daten = RundenEndeViewData.duell(
        ergebnis: duellErgebnis(),
        aufstieg: true,
        neueLiga: DuellLiga.bronze,
        urkundenIndex: 1,
      );
      for (final welt in weltenListe) {
        final inWelt = daten.inWelt(welt);
        expect(identical(inWelt, daten), isTrue, reason: welt.titel);
        expect(inWelt.sticker, isNull);
        expect(inWelt.aufstieg?.urkunde.name, 'Bronze-Urkunde');
        expect(inWelt.aufstieg?.urkundenText, 'Neue Urkunde: Bronze-Urkunde');
        expect(inWelt.aufstieg?.urkunde.slot, 14);
      }
    });
  });

  // ---- Layout: Die längsten Namen passen einzeilig -------------------------

  group('Layout: Die längsten Motiv-Namen stehen einzeilig neben dem Bild', () {
    /// Tablet-Größen logisch (physisch = logisch × dpr): 1280×800
    /// (1920×1200 @ 1,5), 800×1280, 600×960.
    const groessen = <(String, Size, double)>[
      ('1280x800', Size(1280, 800), 1.5),
      ('800x1280', Size(800, 1280), 1),
      ('600x960', Size(600, 960), 1),
    ];

    /// Die fünf längsten Namen (Entwurf) mit dem Slot, der sie in der Welt
    /// zeigt: Schatz-/Markt-Slots bringen die Grafik von selbst, die
    /// Puzzle-Slots (Zauberspiegel, Krankenwagen) kommen über
    /// `RundenEndeSticker.slot` – denselben Weg, den die Duell-Urkunden gehen.
    const langeNamen = <(StickerWelt, int, String)>[
      (StickerWelt.prinzessinnen, 7, 'Schmuckkästchen'),
      (StickerWelt.fahrzeuge, 11, 'Feuerwehrauto'),
      (StickerWelt.prinzessinnen, 3, 'Zauberspiegel'),
      (StickerWelt.fahrzeuge, 1, 'Krankenwagen'),
      (StickerWelt.prinzessinnen, 5, 'Froschkönig'),
    ];

    for (final (name, logisch, dpr) in groessen) {
      for (final (welt, slot, motivName) in langeNamen) {
        testWidgets(
          '$motivName bei $name dp: einzeilig, kein Überlauf, ganz lesbar',
          (tester) async {
            final art = slot >= 9
                ? RundenEndeStickerArt.markt
                : RundenEndeStickerArt.schatz;
            final daten = RundenEndeViewData(
              id: 'schatz',
              titel: RundenEndeTexte.rundeGeschafft,
              sterne: 3,
              xp: 8,
              sticker: RundenEndeSticker(
                art: art,
                index: 0,
                name: katalogName(art, 0),
                slot: slot,
              ),
            );
            await pumpe(
              tester,
              daten: daten,
              welt: welt,
              logisch: logisch,
              dpr: dpr,
            );

            expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
            expect(nameText(tester, 'schatz').data, motivName);
            // Einzeilig: Die Höhe des Namens ist die einer Zeile (Fredoka 28
            // × Zeilenhöhe 1,3 im Maßstab), nicht die von zwei.
            final zeile =
                BilderbuchSchrift.rundenEndeStickerName.fontSize! *
                BilderbuchSchrift.rundenEndeStickerName.height! *
                BilderbuchSkala.fuer(logisch);
            final render = tester.renderObject<RenderParagraph>(
              find.byKey(const ValueKey<String>('schatz-sticker-name')),
            );
            expect(
              render.size.height,
              lessThan(zeile * 1.5),
              reason: '„$motivName“ bricht nicht um '
                  '(${render.size.height} px bei $zeile px je Zeile)',
            );
            final text = nameText(tester, 'schatz');
            expect(text.maxLines, isNull);
            expect(text.overflow, isNot(TextOverflow.ellipsis));
            // Bildschirmfoto des längsten Namens je Welt für den Owner.
            if (slot == 7 || slot == 11) {
              await bildschirmfoto(tester, 'issue4-rundenende-$motivName');
            }
          },
        );
      }
    }
  });

  // ---- Bildschirmfotos für den Owner (kein Prüfkriterium) -----------------

  group('Bildschirmfotos: Rundenende mit Motiv-Name neben der Grafik', () {
    for (final welt in weltenListe) {
      for (final art in arten) {
        final asset = StickerKatalog.stickerFuer(art, 0, welt);
        final motivName = welten.StickerKatalog.motiveFuer(
          welt,
        ).firstWhere((m) => m.assetPfad == asset).name;
        testWidgets(
          'issue4-rundenende-${art.name}-${welt.schluessel}-1.png ($motivName)',
          (tester) async {
            await pumpe(tester, daten: datenFuer(art, 0), welt: welt);
            expect(nameText(tester, art.name).data, motivName);
            expect(
              stickerAssetsImRundenEnde(tester),
              [StickerKatalog.stickerFuer(art, 0, welt)],
            );
            await bildschirmfoto(
              tester,
              'issue4-rundenende-${art.name}-${welt.schluessel}-1',
            );
          },
        );
      }
    }
  });
}
