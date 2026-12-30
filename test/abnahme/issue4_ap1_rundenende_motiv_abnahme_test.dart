import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/markt_sticker.dart';
import 'package:lernolino/games/markt/runde.dart' as markt;
import 'package:lernolino/games/schatzsuche/runde.dart' as schatz;
import 'package:lernolino/games/schatzsuche/schatz_sticker.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/sticker/sticker_katalog.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/vorlesen/vorlese_meldung.dart';
import 'package:lernolino/vorlesen/vorleser.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;

import '../golden/golden_helfer.dart' hide assetVon;
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #4) – Rundenende: Sticker-Name, Vorlesetext und Bild
/// zeigen dasselbe Motiv.
///
/// Beobachtet (Issue): „Runde geschafft!“, darunter „Neuer Sticker Glücks-Apfel“
/// neben einem Lastwagen – der Name kam aus dem alten Spiel-Katalog, das Bild
/// aus der gewählten Sticker-Welt.
///
/// Geprüfte Akzeptanzkriterien des Arbeitspakets:
///
/// K1 „Für Schatz und Markt zeigt das Rundenende in beiden Welten dasselbe
///     Motiv: Der angezeigte Name ist `name` des Motivs aus
///     `StickerKatalog.stickerFuer(art, index, welt)`, der Bild-Asset-Pfad ist
///     der desselben Motivs, und der Vorlesetext enthält diesen Namen.“
/// K2 „In beiden Welten trägt jedes der 15 Motive den in Anforderung 2
///     genannten Namen, und zwar das Motiv mit dem passenden `schluessel` –
///     nicht nach Position in der Namensliste.“
/// K3 „Rundenende ohne gewählte Welt: Name und Vorlesetext kommen weiterhin
///     aus dem Spiel-Katalog, es gibt keinen Fehler.“
///
/// K1 wird wie ein Kind es erlebt gespielt: App öffnen (echte Wurzel aus
/// `main.dart`, Seeds 42 – die Aufgaben stehen fest), beim ersten Start auf
/// der Weltwahl die Bildkarte „Prinzessinnen“ bzw. „Fahrzeuge“ antippen, auf
/// dem Home die Karte „Schatzsuche“ öffnen, sechs Truhen lösen → Rundenende
/// lesen; „Fertig“ → Home → Karte „Mathe-Markt“ → fünf Aufträge → Rundenende
/// lesen; „Fertig“ → Home mit 1/4 und 1/4. Gelesen wird nur, was ein Nutzer
/// erlebt: der Name in der Sticker-Karte (Text neben dem Bild), die Grafik
/// der Karte (Asset-Pfad des PNG aus `assets/ui/`) und der Satz, den die
/// Sprachausgabe erhält (aufzeichnender Vorleser hinter der Seam
/// `LernolinoApp(vorleser:)`). Ein zweiter Ablauf startet mit drei von vier
/// Stickern (vorbelegter Fortschritt, Seam `progressController`) auf dem
/// kleineren Tablet, damit auch der vierte Sticker (Slot 8 bzw. 12) geprüft
/// wird – nicht nur der erste.
///
/// K2 ist am Katalog geprüft (die Namen aller 15 Motive sind nirgends am
/// Bildschirm ablesbar – das Stickerbuch zeigt nur Grafiken); dazu am echten
/// `RundenEndeScreen` die acht am Rundenende erreichbaren Schatz- und
/// Markt-Sticker je Welt.
///
/// K3: Die App sperrt den Home, solange keine Welt gewählt ist (Weltwahl beim
/// ersten Start) – ein Rundenende ohne Welt erreicht kein Nutzer; die
/// Rückfallebene wird deshalb am echten `RundenEndeScreen` geprüft, einmal
/// ohne Scope und einmal im Scope der App ohne gewählte Welt.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Symbole
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Paarung `schluessel` → Anzeigename (Anforderung 2 der Spezifikation):
  /// je Welt 15 Paare, fest nach Schlüssel – nicht nach Listenposition.
  const namenJeSchluessel = <StickerWelt, Map<String, String>>{
    StickerWelt.prinzessinnen: <String, String>{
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
    },
    StickerWelt.fahrzeuge: <String, String>{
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
    },
  };

  const weltenListe = <StickerWelt>[
    StickerWelt.prinzessinnen,
    StickerWelt.fahrzeuge,
  ];
  const arten = <RundenEndeStickerArt>[
    RundenEndeStickerArt.schatz,
    RundenEndeStickerArt.markt,
  ];

  /// Das Motiv der [welt], dessen Grafik `StickerKatalog.stickerFuer(art,
  /// index, welt)` liefert – über den Asset-Pfad aufgelöst: genau die Quelle,
  /// aus der `SpielStickerBild` die Sticker-Karte zeichnet. Ohne Prüfung
  /// (auch außerhalb eines Tests aufrufbar, etwa für Testnamen).
  welten.StickerMotiv? motivOhnePruefung(
    RundenEndeStickerArt art,
    int index,
    StickerWelt welt,
  ) {
    final asset = StickerKatalog.stickerFuer(art, index, welt);
    for (final motiv in welten.StickerKatalog.motiveFuer(welt)) {
      if (motiv.assetPfad == asset) return motiv;
    }
    return null;
  }

  /// Dasselbe mit Prüfung: Die Grafik gehört in der Welt zu genau einem Motiv.
  welten.StickerMotiv motivDerGrafik(
    RundenEndeStickerArt art,
    int index,
    StickerWelt welt,
  ) {
    final asset = StickerKatalog.stickerFuer(art, index, welt);
    final treffer = welten.StickerKatalog.motiveFuer(
      welt,
    ).where((m) => m.assetPfad == asset).toList();
    expect(
      treffer,
      hasLength(1),
      reason: 'Die Grafik $asset gehört in ${welt.titel} zu genau einem Motiv '
          '(gefunden: ${treffer.length}).',
    );
    return treffer.single;
  }

  /// Name im alten Spiel-Katalog (der vor Issue #4 am Rundenende stand).
  String katalogName(RundenEndeStickerArt art, int index) => switch (art) {
    RundenEndeStickerArt.schatz => SchatzStickerKatalog.fuerIndex(index).name,
    RundenEndeStickerArt.markt => MarktStickerKatalog.fuerIndex(index).name,
    RundenEndeStickerArt.urkunde => throw ArgumentError('nur Schatz/Markt'),
  };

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

  /// Rundenende von Schatzsuche oder Markt mit dem Sticker [index] (0-basiert)
  /// – so, wie die Spiele es nach einer Runde aufbauen.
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

  // ---- Lesen am Bildschirm ----------------------------------------------------

  Finder rundenEnde() => find.byType(RundenEndeScreen);
  Finder imRundenEnde(Finder matching) =>
      find.descendant(of: rundenEnde(), matching: matching);

  /// Asset-Pfade aller Sticker-Grafiken (`assets/ui/sticker_*.png`) im
  /// Rundenende – die Bilder, die ein Nutzer in der Sticker-Karte sieht.
  List<String> stickerAssetsImRundenEnde(WidgetTester tester) => tester
      .widgetList<Image>(imRundenEnde(find.byType(Image)))
      .map(assetVon)
      .where((a) => a.startsWith('assets/ui/sticker_'))
      .toList();

  /// Der Satz, den die Sprachausgabe seit [ab] erhalten hat und mit
  /// „Runde geschafft!“ beginnt – das, was das Kind am Rundenende hört.
  String gehoertesRundenEnde(AufzeichnenderVorleser vorleser, int ab) {
    final saetze = vorleser.gesprochen
        .skip(ab)
        .where((t) => t.startsWith('Runde geschafft!'))
        .toList();
    expect(
      saetze,
      isNotEmpty,
      reason: 'Das Rundenende wird vorgelesen (gesprochen seit $ab: '
          '${vorleser.gesprochen.skip(ab).toList()}).',
    );
    return saetze.last;
  }

  /// Liest das Rundenende wie ein Kind: Neben der Grafik der Welt steht der
  /// Name des Motivs, die Karte zeigt genau diese Grafik, und der vorgelesene
  /// Satz nennt denselben Namen – nicht mehr den alten Katalog-Namen.
  void pruefeMotivAmRundenEnde(
    WidgetTester tester, {
    required RundenEndeStickerArt art,
    required int index,
    required StickerWelt welt,
    required AufzeichnenderVorleser vorleser,
    required int gesprochenAb,
    required String wo,
  }) {
    final motiv = motivDerGrafik(art, index, welt);
    final id = art.name;
    final katalog = katalogName(art, index);
    expect(rundenEnde().hitTestable(), findsOneWidget, reason: '$wo: Rundenende');
    expect(find.text('Runde geschafft!'), findsOneWidget, reason: '$wo: Titel');
    expect(
      imRundenEnde(find.text('Neuer Sticker')),
      findsOneWidget,
      reason: '$wo: Sticker-Karte „Neuer Sticker“',
    );

    // Der angezeigte Name ist `name` des Motivs.
    final nameText = imRundenEnde(find.byKey(ValueKey<String>('$id-sticker-name')));
    expect(nameText, findsOneWidget, reason: '$wo: Name in der Sticker-Karte');
    expect(
      tester.widget<Text>(nameText).data,
      motiv.name,
      reason: '$wo: Neben der Grafik ${motiv.assetPfad} steht der Name des '
          'Motivs (Schlüssel „${motiv.schluessel}“)',
    );
    expect(
      nameText.hitTestable(),
      findsOneWidget,
      reason: '$wo: Der Name „${motiv.name}“ ist sichtbar',
    );
    expect(
      imRundenEnde(find.text(katalog)),
      findsNothing,
      reason: '$wo: Der alte Spiel-Katalog-Name „$katalog“ steht nicht mehr '
          'neben der Welt-Grafik',
    );

    // Der Bild-Asset-Pfad ist der desselben Motivs – in der Sticker-Karte
    // und sonst nirgends im Rundenende.
    final stickerKarte = find
        .ancestor(of: nameText, matching: find.byType(Container))
        .first;
    final gezeigt = tester
        .widgetList<Image>(
          find.descendant(of: stickerKarte, matching: find.byType(Image)),
        )
        .map(assetVon)
        .toList();
    expect(
      gezeigt,
      <String>[motiv.assetPfad],
      reason: '$wo: Die Sticker-Karte zeigt genau die Grafik von '
          '„${motiv.name}“ (${motiv.assetPfad})',
    );
    expect(
      tester.widget<Image>(
        find.descendant(of: stickerKarte, matching: find.byType(Image)).first,
      ).fit,
      BoxFit.contain,
      reason: '$wo: Sticker nie verzerren (Konvention)',
    );
    expect(
      stickerAssetsImRundenEnde(tester),
      <String>[motiv.assetPfad],
      reason: '$wo: Kein zweiter Sticker im Rundenende',
    );

    // Der Vorlesetext enthält diesen Namen.
    final satz = gehoertesRundenEnde(vorleser, gesprochenAb);
    expect(
      satz,
      contains('Neuer Sticker: ${motiv.name}'),
      reason: '$wo: Das Rundenende liest den Motiv-Namen vor (gesprochen: '
          '„$satz“)',
    );
    expect(
      satz,
      isNot(contains(katalog)),
      reason: '$wo: Der vorgelesene Satz nennt den alten Katalog-Namen '
          '„$katalog“ nicht mehr (gesprochen: „$satz“)',
    );
    final meldung = tester.widget<VorleseMeldung>(
      imRundenEnde(find.byType(VorleseMeldung)),
    );
    expect(
      meldung.text,
      satz,
      reason: '$wo: Der Lautsprecher-Knopf würde denselben Satz wiederholen',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: '$wo: kein Überlauf, kein Renderfehler',
    );
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await dekodiereBilder(tester);
    await bildschirmfoto(tester, name);
  }

  // ---- K2: Namen je Schlüssel in beiden Welten -------------------------------

  group('K2: Jedes der 15 Motive trägt den Namen seines Schlüssels', () {
    for (final welt in weltenListe) {
      final paare = namenJeSchluessel[welt]!;

      test('${welt.titel}: Alle 15 Motive heißen wie ihr Schlüssel – '
          'Paarung, nicht Listenposition', () {
        final motive = welten.StickerKatalog.motiveFuer(welt);
        expect(motive, hasLength(15), reason: '${welt.titel}: 15 Motive');
        expect(
          motive.map((m) => m.schluessel).toSet(),
          paare.keys.toSet(),
          reason: '${welt.titel}: genau die 15 Schlüssel des Katalogs',
        );
        // Jedes erwartete Paar (Schlüssel → Name) findet genau das Motiv mit
        // diesem Schlüssel – egal, an welcher Position es steht.
        for (final eintrag in paare.entries) {
          final motiv = motive.where(
            (m) => m.schluessel == eintrag.key,
          ).toList();
          expect(
            motiv,
            hasLength(1),
            reason: '${welt.titel}: Schlüssel „${eintrag.key}“ genau einmal',
          );
          expect(
            motiv.single.name,
            eintrag.value,
            reason: '${welt.titel}: Das Motiv mit Schlüssel „${eintrag.key}“ '
                '(Slot ${motive.indexOf(motiv.single)}) heißt '
                '„${eintrag.value}“',
          );
        }
        expect(
          motive.map((m) => m.name).toSet(),
          paare.values.toSet(),
          reason: '${welt.titel}: alle 15 Namen, keiner doppelt',
        );
        for (var slot = 0; slot < 15; slot++) {
          expect(
            welten.StickerKatalog.motivFuerSlot(welt, slot).name,
            paare[welten.StickerKatalog.motivFuerSlot(welt, slot).schluessel],
            reason: '${welt.titel}: Slot $slot',
          );
        }
        expect(
          motive.where((m) => m.name == m.schluessel || m.name.isEmpty),
          isEmpty,
          reason: '${welt.titel}: kein Motiv ohne Anzeigenamen',
        );
      });

      for (final art in arten) {
        test('${welt.titel}: ${art.name}-Sticker 1–4 tragen den Namen des '
            'Motivs ihrer Grafik', () {
          for (var index = 0; index < 4; index++) {
            final motiv = motivDerGrafik(art, index, welt);
            expect(
              motiv.name,
              paare[motiv.schluessel],
              reason: '${welt.titel}: ${art.name}-Sticker ${index + 1} '
                  '(Grafik ${motiv.assetPfad})',
            );
          }
        });
      }
    }

    test('Die Namen der beiden Welten sind verschieden – jede Welt hat ihre '
        'eigenen 15 Namen', () {
      final prinzessinnen = namenJeSchluessel[StickerWelt.prinzessinnen]!;
      final fahrzeuge = namenJeSchluessel[StickerWelt.fahrzeuge]!;
      expect(prinzessinnen.values.toSet(), hasLength(15));
      expect(fahrzeuge.values.toSet(), hasLength(15));
      expect(
        prinzessinnen.values.toSet().intersection(fahrzeuge.values.toSet()),
        isEmpty,
      );
    });
  });

  // ---- K1: Am Rundenende bezeichnen Name, Bild und Vorlesetext dasselbe Motiv

  group('K1: Am Rundenende zeigen Name, Bild und Vorlesetext dasselbe Motiv ', () {
    /// Startet die echte App-Wurzel wie `runApp` – beim ersten Start (frische
    /// Ablage, Weltwahl erscheint) oder mit gewählter Welt und Fortschritt.
    Future<void> starteApp(
      WidgetTester tester,
      Size groesse, {
      required AufzeichnenderVorleser vorleser,
      required StickerWeltStore store,
      ProgressState? stand,
    }) async {
      stelleGroesseEin(tester, groesse);
      final controller = ProgressController(initialState: stand ?? const ProgressState());
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        LernolinoApp(
          progressController: controller,
          vorleser: vorleser,
          stickerWeltStore: store,
          schatzSeed: spielSeed,
          marktSeed: spielSeed,
          duellSeed: spielSeed,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await dekodiereBilder(tester);
    }

    /// Wählt [welt] auf der Weltwahl des ersten Starts wie ein Kind: Tipp auf
    /// die Bildkarte, kurze Bestätigungs-Blende abwarten → Home ist frei.
    Future<void> waehleWelt(WidgetTester tester, StickerWelt welt) async {
      expect(
        find.byType(WeltwahlScreen).hitTestable(),
        findsOneWidget,
        reason: 'Erster Start: Die Weltwahl erscheint vor dem Home.',
      );
      await tester.tap(find.byKey(WeltwahlKeys.karteTouch(welt)).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();
      expect(
        find.byType(WeltwahlScreen),
        findsNothing,
        reason: 'Nach der Wahl verschwindet die Weltwahl.',
      );
      erwarteHomeScreen(tester);
    }

    /// Der erwartete Name des Motivs an [slot] der [welt] – aus der Paarung
    /// der Spezifikation (Anforderung 2) zum Schlüssel dieses Slots.
    String nameAmSlot(StickerWelt welt, int slot) => namenJeSchluessel[welt]![
        welten.StickerKatalog.motivFuerSlot(welt, slot).schluessel
    ]!;

    for (final welt in weltenListe) {
      // Schatz-Sticker 1 = Slot 5, Markt-Sticker 1 = Slot 9; die vierten
      // Sticker liegen auf Slot 8 bzw. 12.
      final schatzName = nameAmSlot(welt, 5);
      final marktName = nameAmSlot(welt, 9);

      testWidgets(
        'K1 ${welt.titel}: Erster Start → „${welt.titel}“ wählen → '
        'Schatzsuche spielen → Rundenende: „$schatzName“ neben der Grafik, '
        'vorgelesen → „Fertig“ → Mathe-Markt spielen → Rundenende: '
        '„$marktName“ neben der Grafik, vorgelesen → „Fertig“ → Home '
        '(800x1280 dp, echte App)',
        (tester) async {
          final vorleser = AufzeichnenderVorleser();
          await starteApp(
            tester,
            grossGeraet,
            vorleser: vorleser,
            store: InMemoryStickerWeltStore(),
          );
          await waehleWelt(tester, welt);

          // Schatzsuche: erster Sticker (Slot 5) der Welt.
          await oeffneSchatzsuche(tester);
          var gesprochenAb = vorleser.gesprochen.length;
          await spieleSchatzrundeBisEnde(tester);
          await tester.pump();
          await rundenEndeZurRuhe(tester);
          pruefeMotivAmRundenEnde(
            tester,
            art: RundenEndeStickerArt.schatz,
            index: 0,
            welt: welt,
            vorleser: vorleser,
            gesprochenAb: gesprochenAb,
            wo: '${welt.titel} – Rundenende der ersten Schatzsuche',
          );
          await foto(
            tester,
            'issue4-ap1-rundenende-schatz-${welt.schluessel}-800x1280',
          );
          await schatzFertig(tester);
          erwarteHomeKarten(
            tester,
            wo: '${welt.titel} – Home nach der Schatzsuche',
            puzzle: 0,
            schaetze: 1,
            markt: 0,
            urkunden: 0,
          );

          // Mathe-Markt: erster Markt-Sticker (Slot 9) der Welt.
          await oeffneMarkt(tester);
          gesprochenAb = vorleser.gesprochen.length;
          await spieleMarktrundeBisEnde(tester);
          await tester.pump();
          await rundenEndeZurRuhe(tester);
          pruefeMotivAmRundenEnde(
            tester,
            art: RundenEndeStickerArt.markt,
            index: 0,
            welt: welt,
            vorleser: vorleser,
            gesprochenAb: gesprochenAb,
            wo: '${welt.titel} – Rundenende der ersten Markt-Runde',
          );
          await foto(
            tester,
            'issue4-ap1-rundenende-markt-${welt.schluessel}-800x1280',
          );
          await marktFertig(tester);
          erwarteHomeKarten(
            tester,
            wo: '${welt.titel} – Home nach dem Mathe-Markt',
            puzzle: 0,
            schaetze: 1,
            markt: 1,
            urkunden: 0,
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );

      // Vierte Sticker (Slot 8 bzw. 12): Start mit drei von vier Stickern.
      final schatz4 = nameAmSlot(welt, 8);
      final markt4 = nameAmSlot(welt, 12);

      testWidgets(
        'K1 ${welt.titel}: Kind mit 3/4 Stickern → Schatzsuche: vierte Runde → '
        'Rundenende: „$schatz4“ neben der Grafik, vorgelesen → „Fertig“ → '
        'Mathe-Markt: vierte Runde → Rundenende: „$markt4“ neben der Grafik, '
        'vorgelesen → „Fertig“ → Home 4/4 und 4/4 (600x960 dp, echte App)',
        (tester) async {
          final vorleser = AufzeichnenderVorleser();
          const stand = ProgressState(schatzSticker: 3, marktSticker: 3);
          await starteApp(
            tester,
            kleinGeraet,
            vorleser: vorleser,
            store: InMemoryStickerWeltStore(initial: welt),
            stand: stand,
          );
          expect(
            find.byType(WeltwahlScreen),
            findsNothing,
            reason: 'Die Welt ist gewählt – kein Auswahlbildschirm.',
          );
          erwarteHomeScreen(tester);
          erwarteHomeKarten(
            tester,
            wo: '${welt.titel} – Home vor der vierten Runde',
            puzzle: 0,
            schaetze: 3,
            markt: 3,
            urkunden: 0,
          );

          await oeffneSchatzsuche(tester);
          var gesprochenAb = vorleser.gesprochen.length;
          await spieleSchatzrundeBisEnde(tester);
          await tester.pump();
          await rundenEndeZurRuhe(tester);
          pruefeMotivAmRundenEnde(
            tester,
            art: RundenEndeStickerArt.schatz,
            index: 3,
            welt: welt,
            vorleser: vorleser,
            gesprochenAb: gesprochenAb,
            wo: '${welt.titel} – Rundenende der vierten Schatzsuche',
          );
          if (welt == StickerWelt.fahrzeuge) {
            await foto(
              tester,
              'issue4-ap1-rundenende-schatz4-${welt.schluessel}-600x960',
            );
          }
          await schatzFertig(tester);
          erwarteHomeKarten(
            tester,
            wo: '${welt.titel} – Home nach der vierten Schatzsuche',
            puzzle: 0,
            schaetze: 4,
            markt: 3,
            urkunden: 0,
          );

          await oeffneMarkt(tester);
          gesprochenAb = vorleser.gesprochen.length;
          await spieleMarktrundeBisEnde(tester);
          await tester.pump();
          await rundenEndeZurRuhe(tester);
          pruefeMotivAmRundenEnde(
            tester,
            art: RundenEndeStickerArt.markt,
            index: 3,
            welt: welt,
            vorleser: vorleser,
            gesprochenAb: gesprochenAb,
            wo: '${welt.titel} – Rundenende der vierten Markt-Runde',
          );
          if (welt == StickerWelt.fahrzeuge) {
            await foto(
              tester,
              'issue4-ap1-rundenende-markt4-${welt.schluessel}-600x960',
            );
          }
          await marktFertig(tester);
          erwarteHomeKarten(
            tester,
            wo: '${welt.titel} – Home nach der vierten Markt-Runde',
            puzzle: 0,
            schaetze: 4,
            markt: 4,
            urkunden: 0,
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );
    }

    // Die acht am Rundenende erreichbaren Sticker je Welt am echten
    // Rundenende-Widget (Schatz-Sticker 1–4 = Slot 5–8, Markt-Sticker 1–4 =
    // Slot 9–12): Name und Bild für jeden Index aus demselben Motiv.
    group('Alle Schatz- und Markt-Sticker 1–4 am Rundenende-Widget', () {
      /// Hängt das Rundenende [daten] wie in der App auf: [StickerWeltScope]
      /// mit der gewählten [welt] darüber (ohne: kein Scope).
      Future<void> pumpe(
        WidgetTester tester, {
        required RundenEndeViewData daten,
        StickerWelt? welt,
        bool mitScope = true,
      }) async {
        stelleGroesseEin(tester, grossGeraet);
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
                controller: WeltZustand(
                  store: InMemoryStickerWeltStore(initial: welt),
                ),
                child: screen,
              )
            : screen;
        if (mitScope) {
          addTearDown((home as StickerWeltScope).notifier!.dispose);
        }
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.bilderbuch, home: home),
        );
        await dekodiereBilder(tester);
        await tester.pump(const Duration(milliseconds: 400));
      }

      String nameText(WidgetTester tester, String id) => tester
          .widget<Text>(find.byKey(ValueKey<String>('$id-sticker-name')))
          .data!;

      String vorleseText(WidgetTester tester) => tester
          .widget<VorleseMeldung>(
            find.descendant(
              of: rundenEnde(),
              matching: find.byType(VorleseMeldung),
            ),
          )
          .text;

      for (final welt in weltenListe) {
        for (final art in arten) {
          for (var index = 0; index < 4; index++) {
            final motiv = motivOhnePruefung(art, index, welt)!;
            testWidgets(
              'K1 ${welt.titel}, ${art.name}-Sticker ${index + 1}: „${motiv.name}“ '
              'neben ${motiv.assetPfad}, Vorlesetext mit dem Namen',
              (tester) async {
                // Im Test geprüft: Die Grafik gehört zu genau einem Motiv.
                final geprueft = motivDerGrafik(art, index, welt);
                expect(geprueft, motiv);
                await pumpe(
                  tester,
                  daten: datenFuer(art, index),
                  welt: welt,
                );
                expect(nameText(tester, art.name), motiv.name);
                expect(
                  stickerAssetsImRundenEnde(tester),
                  <String>[motiv.assetPfad],
                  reason: 'Die Karte zeigt genau die Grafik des Motivs',
                );
                expect(vorleseText(tester), contains('Neuer Sticker: ${motiv.name}'));
                expect(
                  vorleseText(tester),
                  isNot(contains(katalogName(art, index))),
                );
                expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
              },
            );
          }
        }
      }
    });
  });

  // ---- K3: Ohne Welt bleibt der Spiel-Katalog-Name ---------------------------

  group('K3: Rundenende ohne gewählte Welt bleibt beim Spiel-Katalog', () {
    /// Hängt das Rundenende [daten] auf – ohne Scope (keine Welt) oder im
    /// Scope der App ohne gewählte Welt.
    Future<void> pumpe(
      WidgetTester tester, {
      required RundenEndeViewData daten,
      required bool mitScopeOhneWelt,
    }) async {
      stelleGroesseEin(tester, grossGeraet);
      final Widget screen = Scaffold(
        body: RundenEndeScreen(
          daten: daten,
          onNochmal: () {},
          onFertig: () {},
          animate: false,
        ),
      );
      final Widget home = mitScopeOhneWelt
          ? StickerWeltScope(
              controller: WeltZustand(store: InMemoryStickerWeltStore()),
              child: screen,
            )
          : screen;
      if (mitScopeOhneWelt) {
        addTearDown((home as StickerWeltScope).notifier!.dispose);
      }
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.bilderbuch, home: home),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    String nameText(WidgetTester tester, String id) => tester
        .widget<Text>(find.byKey(ValueKey<String>('$id-sticker-name')))
        .data!;

    String vorleseText(WidgetTester tester) => tester
        .widget<VorleseMeldung>(
          find.descendant(
            of: rundenEnde(),
            matching: find.byType(VorleseMeldung),
          ),
        )
        .text;

    for (final art in arten) {
      for (final mitScope in <bool>[false, true]) {
        final katalog = katalogName(art, 0);
        testWidgets(
          'K3 ${art.name}-Sticker 1 ${mitScope ? 'im Scope ohne Welt' : 'ohne Scope'}: '
          '„$katalog“ aus dem Spiel-Katalog, Vorlesetext damit, kein Fehler',
          (tester) async {
            await pumpe(
              tester,
              daten: datenFuer(art, 0),
              mitScopeOhneWelt: mitScope,
            );
            expect(find.text('Runde geschafft!'), findsOneWidget);
            expect(nameText(tester, art.name), katalog);
            expect(
              vorleseText(tester),
              endsWith('Neuer Sticker: $katalog.'),
            );
            // Ohne Welt zeigt die Karte das bisherige gemalte Emblem, keine
            // Welt-Grafik.
            expect(stickerAssetsImRundenEnde(tester), isEmpty);
            expect(
              find.byType(
                art == RundenEndeStickerArt.schatz
                    ? SchatzStickerBild
                    : MarktStickerBild,
              ),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull, reason: 'Kein Fehler');
          },
        );
      }
    }
  });
}

/// Zeichnet auf, was die Sprachausgabe erhält (kein Plattformkanal, kein
/// Netz): jeden gesprochenen Text in Reihenfolge.
class AufzeichnenderVorleser implements Vorleser {
  @override
  bool verfuegbar = true;

  /// Alle Aufrufe von `sprechen` in Reihenfolge.
  final List<String> gesprochen = <String>[];

  @override
  Future<void> sprechen(String text) async => gesprochen.add(text);

  @override
  Future<void> stoppen() async {}
}
