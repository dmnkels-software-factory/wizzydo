import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';

import '../golden/golden_helfer.dart' hide assetVon;
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #89 – „Duell-Urkunden zeigen denselben Sticker, den das
/// Kind bekommt“).
///
/// Geprüfte Akzeptanzkriterien des Arbeitspakets:
///
/// A1.1 „Spielt das Kind die Duell-Urkunde 2 oder 3 zu Ende, zeigt das
///      Rundenende denselben Sticker, den das Kind für diese Urkunde bekommt.“
///      – Duell-Urkunde 2 = Silber-Urkunde, Duell-Urkunde 3 = Gold-Urkunde
///      (0-basiert gezählt: 0 = Holz, 1 = Bronze, 2 = Silber, 3 = Gold).
///      Gespielt wie ein Kind: App öffnen (echte Wurzel, Welt gewählt,
///      Fortschritt „zwei Siege in der Silber-/Gold-Liga, die früheren
///      Urkunden bereits geschafft“ – die freien Slots folgen den Zählern,
///      wie die App sie selbst nach den Siegen gespeichert hätte), im
///      Stickerbuch nachsehen, Karte „Rechen-Duell“, fünf Aufgaben richtig,
///      Rundenende lesen – dann „Fertig“, im Stickerbuch nachsehen, welcher
///      Sticker neu dazugekommen ist. Beides muss dasselbe Motiv sein:
///      Silber mit nur Slot 13/14 → Slot 0; Gold mit Slot 0/13/14 → Slot 1
///      (der nächste fehlende, nie die festen Motive 13/14).
///
/// A1.2 „Urkunde 2 und Urkunde 3 haben je einen eigenen Slot im
///      Sticker-Katalog; die bisherigen Slots (auch 13 und 14) bleiben
///      unverändert, bereits vergebene Sticker bleiben erhalten.“ – Der Teil
///      „je ein eigener Slot“ ist durch die Entscheidung A des Owners im
///      Issue ersetzt („Das Buch bleibt bei 15. Urkunde 2 und 3 schalten wie
///      bisher den nächsten fehlenden Sticker frei, und das Rundenende zeigt
///      genau diesen Sticker.“). Geprüft wird, was danach gilt: das Buch
///      bleibt bei 15 Slots, Slot 13 und 14 tragen weiter dieselben Motive,
///      die Holz-Urkunde zeigt weiter Motiv 13, und bereits vergebene Sticker
///      bleiben nach dem Aufstieg im Buch.
///
/// A1.3 („Regressionstest nachgestellt und grün“) hat die Prüfart
/// `schritt:flutter test`; der Regressionstest der Entwicklung liegt in
/// `test/duell/duell_urkunden_sticker_test.dart`.
///
/// Fehlerfall vorher: Die Silber- und die Gold-Urkunde schalten – weil ihre
/// festen Slots 13 und 14 schon durch Holz und Bronze frei sind – den
/// nächsten fehlenden Slot frei; das Rundenende zeigte aber weiterhin das
/// feste Motiv 13 bzw. 14. Das Kind sah einen anderen Sticker, als es bekam.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
  ];
  const gross = '800x1280';

  /// Die 15 Motive je Welt in Slot-Reihenfolge 0–14 (Issue #38, Spezifikation
  /// AP2/AP3) – erwartet am Bildschirm, nicht aus dem Katalog gelesen.
  const slotAssets = <StickerWelt, List<String>>{
    StickerWelt.prinzessinnen: <String>[
      'assets/ui/sticker_prinzessin.png', // 0
      'assets/ui/sticker_kutsche.png', // 1
      'assets/ui/sticker_schuh.png', // 2
      'assets/ui/sticker_spiegel.png', // 3
      'assets/ui/sticker_fee.png', // 4
      'assets/ui/sticker_frosch.png', // 5
      'assets/ui/sticker_diadem.png', // 6
      'assets/ui/sticker_schmuckkasten.png', // 7
      'assets/ui/sticker_schwan.png', // 8
      'assets/ui/sticker_teeparty.png', // 9
      'assets/ui/sticker_einhorn.png', // 10
      'assets/ui/sticker_krone.png', // 11
      'assets/ui/sticker_schloss.png', // 12
      'assets/ui/sticker_zauberstab.png', // 13 – festes Motiv der Holz-Urkunde
      'assets/ui/sticker_herz.png', // 14 – festes Motiv der Bronze-Urkunde
    ],
    StickerWelt.fahrzeuge: <String>[
      'assets/ui/sticker_polizei.png', // 0
      'assets/ui/sticker_krankenwagen.png', // 1
      'assets/ui/sticker_traktor.png', // 2
      'assets/ui/sticker_muellauto.png', // 3
      'assets/ui/sticker_flugzeug.png', // 4
      'assets/ui/sticker_hubschrauber.png', // 5
      'assets/ui/sticker_schiff.png', // 6
      'assets/ui/sticker_motorrad.png', // 7
      'assets/ui/sticker_kran.png', // 8
      'assets/ui/sticker_lastwagen.png', // 9
      'assets/ui/sticker_bagger.png', // 10
      'assets/ui/sticker_feuerwehr.png', // 11
      'assets/ui/sticker_rennauto.png', // 12
      'assets/ui/sticker_zug.png', // 13 – festes Motiv der Holz-Urkunde
      'assets/ui/sticker_rakete.png', // 14 – festes Motiv der Bronze-Urkunde
    ],
  };

  String motivName(String asset) =>
      asset.split('/').last.replaceFirst(RegExp(r'^sticker_|\.png$'), '');

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße, mit
  /// gewählter Welt [welt] und dem Fortschritt [stand]; der Home-Screen ist
  /// sichtbar. Gibt den Fortschritt zurück (nur für den Abgleich „gespeichert
  /// = sichtbar“ am Ende).
  Future<ProgressController> starteApp(
    WidgetTester tester, {
    required Size groesse,
    required StickerWelt welt,
    required ProgressState stand,
  }) async {
    stelleGroesseEin(tester, groesse);
    final controller = ProgressController(initialState: stand);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      LernolinoApp(
        progressController: controller,
        stickerWeltStore: InMemoryStickerWeltStore(initial: welt),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    expect(
      find.byType(WeltwahlScreen),
      findsNothing,
      reason: 'Die Welt ist bereits gewählt – kein Auswahlbildschirm.',
    );
    await dekodiereBilder(tester);
    return controller;
  }

  /// Das Bild der Urkunden-Karte im Duell-Rundenende (`duell-urkunde`) – der
  /// Sticker, den das Kind dort sieht.
  String urkundenBild(WidgetTester tester) {
    final bild = find.descendant(
      of: find.byKey(DuellKeys.urkunde),
      matching: find.byType(Image),
    );
    expect(
      bild,
      findsOneWidget,
      reason: 'Urkunden-Karte zeigt ein Sticker-Bild',
    );
    return assetVon(tester.widget<Image>(bild));
  }

  /// Liest das Rundenende wie ein Kind: Titel, Aufstieg, Urkunde, Bild.
  void pruefeRundenEnde(
    WidgetTester tester, {
    required String wo,
    required String urkunde,
    required String aufstieg,
    required String erwartet,
    required String nichtErwartet,
  }) {
    expect(find.text('Duell gewonnen!'), findsOneWidget, reason: '$wo: Titel');
    expect(find.text(aufstieg), findsOneWidget, reason: '$wo: Aufstieg');
    expect(
      find.byKey(DuellKeys.urkundeName),
      findsOneWidget,
      reason: '$wo: Urkunden-Name',
    );
    expect(
      tester.widget<Text>(find.byKey(DuellKeys.urkundeName)).data,
      'Neue Urkunde: $urkunde',
      reason: '$wo: Urkunden-Zeile',
    );
    final bild = urkundenBild(tester);
    expect(
      bild,
      erwartet,
      reason:
          '$wo: Das Rundenende zeigt den Sticker „${motivName(erwartet)}“, '
          'den das Kind für die $urkunde bekommt (Issue #89 AP1).',
    );
    expect(
      bild,
      isNot(nichtErwartet),
      reason:
          '$wo: Motiv „${motivName(nichtErwartet)}“ hat das Kind für die '
          '$urkunde nicht bekommen – das Rundenende darf es nicht zeigen '
          '(Fehlerfall vorher).',
    );
  }

  /// Öffnet das Stickerbuch über die untere Navigation und liest alle 15
  /// Slots wie ein Kind: freigeschaltete Slots zeigen ihr Motiv, alle
  /// übrigen das Schloss; der Fortschritt steht in der Kopfzeile.
  Future<void> pruefeStickerbuch(
    WidgetTester tester, {
    required String wo,
    required Set<int> frei,
    required List<String> assets,
  }) async {
    expect(
      find.byKey(navBuch).hitTestable(),
      findsOneWidget,
      reason: '$wo: Reiter „Stickerbuch“ der unteren Navigation',
    );
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byType(StickerbuchScreen).hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Stickerbuch ist offen',
    );
    expect(
      find.byKey(StickerbuchKeys.raster),
      findsOneWidget,
      reason: '$wo: Sticker-Raster',
    );
    await dekodiereBilder(tester);
    expect(
      tester
          .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
          .properties
          .label,
      '${frei.length} von 15 Stickern',
      reason: '$wo: Fortschritt in der Kopfzeile des Stickerbuchs',
    );
    for (var i = 0; i < 15; i++) {
      final slot = find.byKey(StickerbuchKeys.slot(i));
      expect(slot, findsOneWidget, reason: '$wo: Slot $i steht im Raster');
      final bild = find.descendant(of: slot, matching: find.byType(Image));
      final schloss = find.descendant(
        of: slot,
        matching: find.byIcon(Icons.lock_rounded),
      );
      if (frei.contains(i)) {
        expect(bild, findsOneWidget, reason: '$wo: Slot $i ist freigeschaltet');
        expect(
          assetVon(tester.widget<Image>(bild)),
          assets[i],
          reason:
              '$wo: Slot $i zeigt Motiv ${i + 1} '
              '(„${motivName(assets[i])}“) wie im Katalog',
        );
        expect(schloss, findsNothing, reason: '$wo: Slot $i ohne Schloss');
      } else {
        expect(
          schloss,
          findsOneWidget,
          reason: '$wo: Slot $i ist noch gesperrt',
        );
        expect(bild, findsNothing, reason: '$wo: Slot $i zeigt kein Motiv');
      }
    }
  }

  /// Der Weg des Kindes bis zum Rundenende: App starten, Home lesen, (das
  /// Stickerbuch ansehen: [freiVor]), Duell öffnen, Liga-Band lesen, fünf
  /// Sterne holen, Rundenende zur Ruhe bringen.
  Future<void> spieleAufstieg(
    WidgetTester tester, {
    required Size groesse,
    required StickerWelt welt,
    required ProgressState stand,
    required String liga,
    Set<int>? freiVor,
  }) async {
    await starteApp(tester, groesse: groesse, welt: welt, stand: stand);
    // Der gespeicherte Stand steht auf dem Home, bevor das Kind spielt.
    erwarteHomeKarten(
      tester,
      wo: 'Home vor dem Duell',
      puzzle: stand.solvedPuzzles,
      schaetze: stand.schatzSticker,
      markt: stand.marktSticker,
      urkunden: stand.duellUrkunden,
    );
    if (freiVor != null) {
      await pruefeStickerbuch(
        tester,
        wo: 'Stickerbuch vor dem Duell',
        frei: freiVor,
        assets: slotAssets[welt]!,
      );
      await zurueckZumHome(tester);
    }
    await oeffneDuell(tester);
    expect(
      tester
          .widget<Text>(
            find.descendant(of: duellLigaBand(), matching: find.byType(Text)),
          )
          .data,
      liga,
      reason: 'Das Duell läuft in der $liga – die Urkunde dieser Liga winkt.',
    );
    expect(duellRundenEnde(), findsNothing, reason: 'Vor dem Duell kein Ende');
    await gewinneDuell(tester);
    await rundenEndeZurRuhe(tester);
  }

  /// „Fertig“ → Home mit [urkunden] Urkunden auf der Duell-Karte.
  Future<void> fertigZumHome(
    WidgetTester tester, {
    required int urkunden,
  }) async {
    await tester.tap(find.byKey(DuellKeys.fertig).hitTestable());
    await warteBisWeg(tester, duell());
    erwarteHomeScreen(tester);
    erwarteHomeKarten(
      tester,
      wo: 'Home nach dem Aufstieg',
      puzzle: 0,
      schaetze: 0,
      markt: 0,
      urkunden: urkunden,
    );
  }

  // ---- A1.1: Duell-Urkunde 2 (Silber) ------------------------------------

  for (final welt in StickerWelt.values) {
    final assets = slotAssets[welt]!;
    for (final (name, groesse) in geraete) {
      testWidgets(
        'A1.1 ${welt.titel} $name: Dritter Sieg in der Silber-Liga → '
        'Rundenende „Neue Urkunde: Silber-Urkunde“ zeigt den Sticker, den das '
        'Kind bekommt (nicht Motiv 13 Zauberstab/Zug) → „Fertig“ → '
        'Stickerbuch zeigt genau diesen Sticker neu (echte App)',
        (tester) async {
          // Holz und Bronze sind geschaffen (Slot 13 und 14 frei), sonst
          // nichts; zwei Siege in der Silber-Liga.
          await spieleAufstieg(
            tester,
            groesse: groesse,
            welt: welt,
            stand: const ProgressState(
              duellSiege: 2,
              duellLiga: 2,
              duellUrkunden: 2,
            ),
            liga: 'Silber-Liga',
            freiVor: const <int>{13, 14},
          );

          pruefeRundenEnde(
            tester,
            wo: '${welt.titel} $name – Rundenende Silber',
            urkunde: 'Silber-Urkunde',
            aufstieg: 'Aufstieg zur Gold-Liga!',
            erwartet: assets[0],
            nichtErwartet: assets[13],
          );
          if (name == gross) {
            await bildschirmfoto(
              tester,
              'ap89-ap1-rundenende-silber-${welt.schluessel}-$name',
            );
          }

          await fertigZumHome(tester, urkunden: 3);

          // Das Kind blättert im Stickerbuch: genau ein Sticker ist neu –
          // Slot 0, dasselbe Motiv wie auf dem Rundenende.
          await pruefeStickerbuch(
            tester,
            wo: '${welt.titel} $name – Stickerbuch nach Silber',
            frei: const <int>{0, 13, 14},
            assets: assets,
          );
          if (name == gross) {
            await bildschirmfoto(
              tester,
              'ap89-ap1-stickerbuch-nach-silber-${welt.schluessel}-$name',
            );
          }
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    }

    // ---- A1.1: Duell-Urkunde 3 (Gold) ------------------------------------

    testWidgets(
      'A1.1 ${welt.titel} $gross: Dritter Sieg in der Gold-Liga → '
      'Rundenende „Neue Urkunde: Gold-Urkunde“ zeigt den Sticker, den das '
      'Kind bekommt (nächster fehlender Slot 1, nicht Motiv 14 Herz/Rakete) → '
      '„Fertig“ → Stickerbuch zeigt genau diesen Sticker neu (echte App)',
      (tester) async {
        // Holz, Bronze und Silber sind geschaffen: Slot 13, 14 und (über die
        // Silber-Urkunde) Slot 0 sind frei, sonst nichts; zwei Siege in der
        // Gold-Liga. Die Gold-Urkunde schaltet den nächsten fehlenden Slot 1
        // frei – das Rundenende muss genau diesen zeigen.
        await spieleAufstieg(
          tester,
          groesse: geraete.last.$2,
          welt: welt,
          stand: const ProgressState(
            duellSiege: 2,
            duellLiga: 3,
            duellUrkunden: 3,
          ),
          liga: 'Gold-Liga',
          freiVor: const <int>{0, 13, 14},
        );

        pruefeRundenEnde(
          tester,
          wo: '${welt.titel} – Rundenende Gold',
          urkunde: 'Gold-Urkunde',
          aufstieg: 'Aufstieg zur Gold-Liga!',
          erwartet: assets[1],
          nichtErwartet: assets[14],
        );
        await bildschirmfoto(
          tester,
          'ap89-ap1-rundenende-gold-${welt.schluessel}-$gross',
        );

        await fertigZumHome(tester, urkunden: 4);

        await pruefeStickerbuch(
          tester,
          wo: '${welt.titel} – Stickerbuch nach Gold',
          frei: const <int>{0, 1, 13, 14},
          assets: assets,
        );
        if (welt == StickerWelt.fahrzeuge) {
          await bildschirmfoto(
            tester,
            'ap89-ap1-stickerbuch-nach-gold-${welt.schluessel}-$gross',
          );
        }
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    // ---- A1.2: Buch bleibt bei 15, alte Slots und vergebene Sticker bleiben

    testWidgets(
      'A1.2 ${welt.titel} $gross: Kind mit Stickern aus allen Spielen '
      '(Slot 0, 5, 9, 13, 14) gewinnt die Silber-Urkunde → Rundenende zeigt '
      'den nächsten fehlenden Sticker (Slot 1), „Fertig“ → Stickerbuch: 6 von '
      '15, alle alten Sticker unverändert, Slot 13/14 wie bisher (echte App)',
      (tester) async {
        // Drei Puzzles (Sticker 1 → Slot 0), ein Schatz (Slot 5), ein Markt-
        // Sticker (Slot 9), Holz und Bronze (Slot 13, 14); zwei Siege in der
        // Silber-Liga.
        await spieleAufstieg(
          tester,
          groesse: geraete.last.$2,
          welt: welt,
          stand: const ProgressState(
            solvedPuzzles: 3,
            schatzSticker: 1,
            marktSticker: 1,
            duellSiege: 2,
            duellLiga: 2,
            duellUrkunden: 2,
          ),
          liga: 'Silber-Liga',
          freiVor: const <int>{0, 5, 9, 13, 14},
        );

        // Nächster fehlender Slot ist 1 (Kutsche/Krankenwagen) – nicht 13.
        pruefeRundenEnde(
          tester,
          wo: '${welt.titel} – Rundenende Silber mit Sammelstand',
          urkunde: 'Silber-Urkunde',
          aufstieg: 'Aufstieg zur Gold-Liga!',
          erwartet: assets[1],
          nichtErwartet: assets[13],
        );

        await tester.tap(find.byKey(DuellKeys.fertig).hitTestable());
        await warteBisWeg(tester, duell());
        erwarteHomeScreen(tester);
        erwarteHomeKarten(
          tester,
          wo: 'Home nach dem Aufstieg (Sammelstand)',
          puzzle: 3,
          schaetze: 1,
          markt: 1,
          urkunden: 3,
        );

        // Alles Alte bleibt, genau ein neuer Sticker (Slot 1); Slot 13 und 14
        // tragen weiter Zauberstab/Zug und Herz/Rakete.
        await pruefeStickerbuch(
          tester,
          wo: '${welt.titel} – Stickerbuch nach Silber (Sammelstand)',
          frei: const <int>{0, 1, 5, 9, 13, 14},
          assets: assets,
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    // ---- A1.2: Holz-Urkunde (Urkunde 1) unverändert Motiv 13 ------------

    testWidgets(
      'A1.2 ${welt.titel} $gross: Dritter Sieg in der Holz-Liga (kein '
      'Sticker frei) → Rundenende „Neue Urkunde: Holz-Urkunde“ zeigt weiter '
      'Motiv 13 und das Stickerbuch genau diesen Sticker (unverändert, '
      'echte App)',
      (tester) async {
        await spieleAufstieg(
          tester,
          groesse: geraete.last.$2,
          welt: welt,
          stand: const ProgressState(duellSiege: 2),
          liga: 'Holz-Liga',
          freiVor: const <int>{},
        );

        pruefeRundenEnde(
          tester,
          wo: '${welt.titel} – Rundenende Holz',
          urkunde: 'Holz-Urkunde',
          aufstieg: 'Aufstieg zur Bronze-Liga!',
          erwartet: assets[13],
          nichtErwartet: assets[0],
        );

        await fertigZumHome(tester, urkunden: 1);

        await pruefeStickerbuch(
          tester,
          wo: '${welt.titel} – Stickerbuch nach Holz',
          frei: const <int>{13},
          assets: assets,
        );
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
