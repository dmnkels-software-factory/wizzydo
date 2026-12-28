import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/duell_sticker.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/sticker/spiel_sticker_bild.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/welten/sticker_katalog.dart';
import 'package:material_ui/material_ui.dart';

/// Issue #89 AP1 – Duell-Urkunden zeigen denselben Sticker, den das Kind
/// bekommt (Entscheidung A des Owners: Das Buch bleibt bei 15 Slots; Urkunde
/// 2 und 3 schalten wie bisher den nächsten fehlenden Sticker frei, und das
/// Rundenende zeigt genau diesen Sticker).
///
/// Fehlerfall vorher: Die Silber- und die Gold-Urkunde (0-basiert Index 2
/// und 3) schalten – weil ihre festen Slots 13 und 14 schon durch Holz und
/// Bronze frei sind – den nächsten fehlenden Slot frei, das Rundenende zeigte
/// aber weiterhin das feste Motiv 13 bzw. 14.
class _KonstanterRng implements math.Random {
  _KonstanterRng(this.doubleWert);

  final double doubleWert;

  @override
  double nextDouble() => doubleWert;

  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => doubleWert < 0.5;
}

/// Asset-Pfad eines Bild-Widgets (`Image.asset`, ggf. in einer `ResizeImage`).
String? _assetVon(Image image) {
  final provider = image.image;
  if (provider is AssetImage) return provider.assetName;
  if (provider is ResizeImage && provider.imageProvider is AssetImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  return null;
}

/// Das Bild der Urkunden-Karte im Duell-Rundenende (`duell-urkunde`).
String? _urkundenBild(WidgetTester tester) => _assetVon(
  tester.widget<Image>(
    find.descendant(
      of: find.byKey(const ValueKey<String>('duell-urkunde')),
      matching: find.byType(Image),
    ),
  ),
);

void main() {
  /// Stand vor dem dritten Sieg in der Liga [ligaIndex]: zwei Siege, die
  /// Urkunden 0..[urkunden]-1 sind frei – ihre festen Slots 13 und 14
  /// bereits freigeschaltet, sonst nichts.
  ProgressState vorDemAufstieg(int ligaIndex, int urkunden) =>
      ProgressState.mitFreigeschaltetenSlots(
        const <int>[13, 14],
        duellSiege: 2,
        duellLiga: ligaIndex,
        duellUrkunden: urkunden,
      );

  group('StickerKatalog.freigeschalteterSlotFuerDuellUrkunde', () {
    test('Urkunde 1 und 2: der feste Slot, solange er noch fehlt', () {
      expect(StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(0, {}), 13);
      expect(StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(1, {13}), 14);
    });

    test('Urkunde 3 und 4: nächster fehlender Slot in aufsteigender Reihenfolge', () {
      expect(
        StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(2, {13, 14}),
        0,
        reason: 'Silber-Urkunde ohne weitere Sticker: Slot 0',
      );
      expect(
        StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(2, {0, 13, 14}),
        1,
      );
      expect(
        StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(
          3,
          {0, 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14},
        ),
        4,
        reason: 'Gold-Urkunde: es fehlt nur Slot 4',
      );
    });

    test('Ist alles frei, bleibt es beim festen Slot (kein neuer Sticker)', () {
      final voll = List<int>.generate(StickerKatalog.anzahlSlots, (i) => i);
      expect(
        StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(2, voll.toSet()),
        13,
      );
      expect(
        StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(3, voll.toSet()),
        14,
      );
    });

    test('Der Katalog bleibt unverändert: 15 Slots, feste Slots 13/14', () {
      expect(StickerKatalog.anzahlSlots, 15);
      expect(StickerKatalog.prinzessinnenMotive, hasLength(15));
      expect(StickerKatalog.fahrzeugeMotive, hasLength(15));
      expect(StickerKatalog.slotFuerDuellUrkunde(0), 13);
      expect(StickerKatalog.slotFuerDuellUrkunde(1), 14);
      expect(StickerKatalog.slotFuerDuellUrkunde(2), 13);
      expect(StickerKatalog.slotFuerDuellUrkunde(3), 14);
      expect(
        StickerKatalog.motivFuerSlot(StickerWelt.prinzessinnen, 13).assetPfad,
        'assets/ui/sticker_zauberstab.png',
      );
      expect(
        StickerKatalog.motivFuerSlot(StickerWelt.prinzessinnen, 14).assetPfad,
        'assets/ui/sticker_herz.png',
      );
      expect(
        StickerKatalog.motivFuerSlot(StickerWelt.fahrzeuge, 13).assetPfad,
        'assets/ui/sticker_zug.png',
      );
      expect(
        StickerKatalog.motivFuerSlot(StickerWelt.fahrzeuge, 14).assetPfad,
        'assets/ui/sticker_rakete.png',
      );
    });
  });

  group('ProgressState.belohneDuellRunde: nächster fehlender Slot wie bisher', () {
    test('Silber-Urkunde schaltet den nächsten fehlenden Slot frei', () {
      final nach = vorDemAufstieg(2, 2).belohneDuellRunde(sieg: true);

      expect(nach.duellUrkunden, 3);
      expect(nach.duellLiga, 3, reason: 'Aufstieg Silber → Gold');
      expect(nach.freigeschalteteSlots, {0, 13, 14});
      expect(
        StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(2, {13, 14}),
        0,
        reason: ' Dieselbe Regel wie die Vergabe.',
      );
    });

    test('Gold-Urkunde schaltet den nächsten fehlenden Slot frei', () {
      final nach = vorDemAufstieg(3, 3).belohneDuellRunde(sieg: true);

      expect(nach.duellUrkunden, 4);
      expect(nach.duellLiga, 3, reason: 'Gold bleibt Gold');
      expect(nach.freigeschalteteSlots, {0, 13, 14});
    });

    test('Bereits vergebene Sticker bleiben erhalten', () {
      final ausgang = ProgressState.mitFreigeschaltetenSlots(
        <int>[0, 5, 9, 13, 14],
        solvedPuzzles: 3,
        schatzSticker: 1,
        marktSticker: 1,
        duellSiege: 2,
        duellLiga: 2,
        duellUrkunden: 2,
      );
      final nach = ausgang.belohneDuellRunde(sieg: true);

      expect(
        nach.freigeschalteteSlots,
        {0, 1, 5, 9, 13, 14},
        reason: 'Alt bleibt, dazu kommt genau der nächste fehlende Slot 1.',
      );
    });

    test('Ohne freien Slot (Buch voll) bleibt die Vergabe unverändert', () {
      final voll = ProgressState.mitFreigeschaltetenSlots(
        List<int>.generate(StickerKatalog.anzahlSlots, (i) => i),
        duellSiege: 2,
        duellLiga: 2,
        duellUrkunden: 2,
      );
      final nach = voll.belohneDuellRunde(sieg: true);

      expect(nach.freigeschalteteSlots, hasLength(15));
      expect(nach.duellUrkunden, 3);
    });
  });

  group('RundenEndeViewData.duell trägt den freigeschalteten Slot', () {
    DuellErgebnis sieg() => DuellErgebnis(
      klasse: 1,
      liga: DuellLiga.silber,
      sieg: true,
      kindSterne: 5,
      dracheSterne: 2,
      punkte: 90,
      richtige: 5,
      versuche: 5,
      level: 5,
      besteSerie: 5,
    );

    test('Silber-Urkunde: Slot 0 statt festem Motiv 13', () {
      final daten = RundenEndeViewData.duell(
        ergebnis: sieg(),
        aufstieg: true,
        neueLiga: DuellLiga.gold,
        urkundenIndex: 2,
        freigeschaltetVor: const <int>{13, 14},
      );

      expect(daten.aufstieg!.urkunde.index, 2);
      expect(daten.aufstieg!.urkunde.name, 'Silber-Urkunde');
      expect(daten.aufstieg!.urkunde.slot, 0);
    });

    test('Gold-Urkunde: Slot 0 statt festem Motiv 14', () {
      final daten = RundenEndeViewData.duell(
        ergebnis: sieg(),
        aufstieg: true,
        neueLiga: DuellLiga.gold,
        urkundenIndex: 3,
        freigeschaltetVor: const <int>{13, 14},
      );

      expect(daten.aufstieg!.urkunde.slot, 0);
    });

    test('Urkunde 1 und 2 zeigen weiterhin ihre festen Slots', () {
      final holz = RundenEndeViewData.duell(
        ergebnis: sieg(),
        aufstieg: true,
        urkundenIndex: 0,
        freigeschaltetVor: const <int>{},
      );
      final bronze = RundenEndeViewData.duell(
        ergebnis: sieg(),
        aufstieg: true,
        urkundenIndex: 1,
        freigeschaltetVor: const <int>{13},
      );

      expect(holz.aufstieg!.urkunde.slot, 13);
      expect(bronze.aufstieg!.urkunde.slot, 14);
    });

    test('Ohne Angabe bleibt es bei der festen Zuordnung (wie bisher)', () {
      final daten = RundenEndeViewData.duell(
        ergebnis: sieg(),
        aufstieg: true,
        urkundenIndex: 0,
      );

      expect(daten.aufstieg!.urkunde.slot, 13);
    });
  });

  group('SpielStickerBild und RundenEndeScreen zeigen den Slot', () {
    Future<WeltZustand> pumpe(
      WidgetTester tester, {
      required StickerWelt welt,
      required Widget child,
    }) async {
      final controller = WeltZustand(
        store: InMemoryStickerWeltStore(initial: welt),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: StickerWeltScope(controller: controller, child: child),
        ),
      );
      await tester.pump();
      return controller;
    }

    for (final welt in StickerWelt.values) {
      final slot0 = StickerKatalog.motivFuerSlot(welt, 0).assetPfad;
      final slot13 = StickerKatalog.motivFuerSlot(welt, 13).assetPfad;
      final slot14 = StickerKatalog.motivFuerSlot(welt, 14).assetPfad;

      testWidgets('${welt.titel}: SpielStickerBild mit Slot 0', (tester) async {
        await pumpe(
          tester,
          welt: welt,
          child: const Center(
            child: SpielStickerBild(
              art: RundenEndeStickerArt.urkunde,
              index: 2,
              slot: 0,
              size: 110,
            ),
          ),
        );

        final image = tester.widget<Image>(find.byType(Image));
        expect(_assetVon(image), slot0);
        expect(_assetVon(image), isNot(slot13));
      });

      testWidgets(
        '${welt.titel}: RundenEndeScreen zeigt bei Silber-Urkunde Slot 0, '
        'nicht Motiv 13',
        (tester) async {
          await pumpe(
            tester,
            welt: welt,
            child: RundenEndeScreen(
              daten: RundenEndeViewData.duell(
                ergebnis: DuellErgebnis(
                  klasse: 1,
                  liga: DuellLiga.silber,
                  sieg: true,
                  kindSterne: 5,
                  dracheSterne: 2,
                  punkte: 90,
                  richtige: 5,
                  versuche: 5,
                  level: 5,
                  besteSerie: 5,
                ),
                aufstieg: true,
                neueLiga: DuellLiga.gold,
                urkundenIndex: 2,
                freigeschaltetVor: const <int>{13, 14},
              ),
              onNochmal: () {},
              onFertig: () {},
            ),
          );

          expect(find.text('Neue Urkunde: Silber-Urkunde'), findsOneWidget);
          expect(_urkundenBild(tester), slot0);
          expect(_urkundenBild(tester), isNot(slot13));
        },
      );

      testWidgets(
        '${welt.titel}: RundenEndeScreen zeigt bei Gold-Urkunde Slot 0, '
        'nicht Motiv 14',
        (tester) async {
          await pumpe(
            tester,
            welt: welt,
            child: RundenEndeScreen(
              daten: RundenEndeViewData.duell(
                ergebnis: DuellErgebnis(
                  klasse: 1,
                  liga: DuellLiga.gold,
                  sieg: true,
                  kindSterne: 5,
                  dracheSterne: 2,
                  punkte: 90,
                  richtige: 5,
                  versuche: 5,
                  level: 5,
                  besteSerie: 5,
                ),
                aufstieg: true,
                neueLiga: DuellLiga.gold,
                urkundenIndex: 3,
                freigeschaltetVor: const <int>{13, 14},
              ),
              onNochmal: () {},
              onFertig: () {},
            ),
          );

          expect(find.text('Neue Urkunde: Gold-Urkunde'), findsOneWidget);
          expect(_urkundenBild(tester), slot0);
          expect(_urkundenBild(tester), isNot(slot14));
        },
      );
    }

    testWidgets('ohne Welt bleibt das gemalte Emblem der Urkunde', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: SpielStickerBild(
              art: RundenEndeStickerArt.urkunde,
              index: 2,
              slot: 0,
              size: 110,
            ),
          ),
        ),
      );

      expect(find.byType(DuellUrkundeBild), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });

  group('Regression: Duell-Rundenende zeigt denselben Sticker wie die Vergabe', () {
    /// Spielt das Duell [duell] als Sieg des Kindes zu Ende (fünf richtige
    /// Antworten in Folge) bis zum Rundenende-Overlay.
    Future<void> spieleSieg(WidgetTester tester, DuellRunde duell) async {
      while (duell.phase != DuellPhase.abgeschlossen) {
        duell.phase == DuellPhase.frage
            ? duell.debugAntworteRichtig()
            : duell.tick(DuellRunde.erfolgDauer);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 200));
    }

    /// Pumpt den Duell-Screen in der Welt [welt] mit dem Fortschritt [stand]
    /// (fremder Controller) und spielt die Runde als Sieg zu Ende.
    Future<ProgressController> spieleAufstieg(
      WidgetTester tester, {
      required StickerWelt welt,
      required ProgressState stand,
      required int ligaIndex,
    }) async {
      final weltZustand = WeltZustand(
        store: InMemoryStickerWeltStore(initial: welt),
      );
      addTearDown(weltZustand.dispose);
      final controller = ProgressController(initialState: stand);
      addTearDown(controller.dispose);
      final duell = DuellRunde(
        klasse: 1,
        ligaIndex: ligaIndex,
        rng: _KonstanterRng(0.99), // Funki murmelt immer daneben
        antwortMelder: controller.erfasseMatheAntwort,
      );
      await tester.pumpWidget(
        ProgressScope(
          controller: controller,
          child: MaterialApp(
            home: StickerWeltScope(
              controller: weltZustand,
              child: DuellScreen(runde: duell),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await spieleSieg(tester, duell);
      return controller;
    }

    for (final welt in StickerWelt.values) {
      final motiv13 = StickerKatalog.motivFuerSlot(welt, 13).assetPfad;
      final motiv14 = StickerKatalog.motivFuerSlot(welt, 14).assetPfad;

      testWidgets(
        '${welt.titel}: Silber-Urkunde – Rundenende zeigt den freigeschalteten '
        'Sticker, nicht Motiv 13',
        (tester) async {
          final controller = await spieleAufstieg(
            tester,
            welt: welt,
            stand: vorDemAufstieg(2, 2),
            ligaIndex: 2,
          );

          expect(find.text('Neue Urkunde: Silber-Urkunde'), findsOneWidget);
          final neu = controller.freigeschalteteSlots.difference({13, 14});
          expect(neu, {0}, reason: 'Das Kind hat Slot 0 bekommen');
          final erwartet = StickerKatalog.motivFuerSlot(welt, 0).assetPfad;
          expect(_urkundenBild(tester), erwartet);
          expect(
            _urkundenBild(tester),
            isNot(motiv13),
            reason: 'Motiv 13 hat das Kind für diese Urkunde nicht bekommen',
          );
        },
      );

      testWidgets(
        '${welt.titel}: Gold-Urkunde – Rundenende zeigt den freigeschalteten '
        'Sticker, nicht Motiv 14',
        (tester) async {
          final controller = await spieleAufstieg(
            tester,
            welt: welt,
            stand: vorDemAufstieg(3, 3),
            ligaIndex: 3,
          );

          expect(find.text('Neue Urkunde: Gold-Urkunde'), findsOneWidget);
          expect(controller.duellUrkunden, 4);
          final neu = controller.freigeschalteteSlots.difference({13, 14});
          expect(neu, {0}, reason: 'Das Kind hat Slot 0 bekommen');
          final erwartet = StickerKatalog.motivFuerSlot(welt, 0).assetPfad;
          expect(_urkundenBild(tester), erwartet);
          expect(
            _urkundenBild(tester),
            isNot(motiv14),
            reason: 'Motiv 14 hat das Kind für diese Urkunde nicht bekommen',
          );
        },
      );

      testWidgets(
        '${welt.titel}: Holz-Urkunde – Rundenende zeigt weiter Motiv 13 '
        '(unverändert)',
        (tester) async {
          final controller = await spieleAufstieg(
            tester,
            welt: welt,
            stand: const ProgressState(duellSiege: 2),
            ligaIndex: 0,
          );

          expect(find.text('Neue Urkunde: Holz-Urkunde'), findsOneWidget);
          expect(controller.freigeschalteteSlots, {13});
          expect(_urkundenBild(tester), motiv13);
        },
      );
    }
  });
}
