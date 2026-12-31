import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;

import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';

import '../golden/golden_helfer.dart';
import '../progress/fortschritt_helfer.dart';
import 'abnahme_helfer.dart' show oeffnePuzzle;
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue „Puzzle löscht Fortschritt“) – Übrige
/// ProgressState-Übergänge absichern. Akzeptanzkriterium der Spezifikation:
///
/// 3. „Kein ProgressState-Übergang verwirft fremde Fortschrittswerte: Nach
///    jedem Übergang (z. B. Belohnung kassieren, Sticker kaufen oder
///    erhalten, Klasse wählen) bleibt der zuvor gesammelte Fortschritt
///    anderer Bereiche vollständig; je Übergang belegt ein Test den Erhalt.“
///
/// Die Übergänge des Fortschritts, wie ein Kind sie auslöst:
/// - **Klasse wählen** – eine richtige oder falsche Antwort in einem
///   Mathe-Spiel (`erfasseMatheAntwort`, ggf. Klassen-Aufstieg),
/// - **Sticker erhalten / Belohnung kassieren** – eine abgeschlossene
///   Schatzsuche-Runde (`belohneSchatzRunde`: XP, Schatz-Sticker),
/// - **Sticker und Münzen erhalten** – eine abgeschlossene Mathe-Markt-Runde
///   (`belohneMarktRunde`: XP, Münzen, Markt-Sticker),
/// - **Belohnung kassieren / Liga-Aufstieg** – ein gewonnenes Duell
///   (`belohneDuellRunde`: XP, Siege, Liga, Urkunde).
///
/// Einen Übergang „Sticker kaufen“ gibt es in der App nicht (Sticker gibt es
/// nur als Belohnung; der Markt zahlt in den Beutel) – gemeint sind die
/// Sticker-vergebenden Übergänge oben. Das Lösen eines Puzzles prüft die
/// AP1-Abnahme (`puzzle_fortschrittserhalt_abnahme_test.dart`); `reset`
/// („Nochmal von vorn“) ist die benannte Ausnahme.
///
/// Gespielt wie ein Kind es erlebt – die echte App-Wurzel aus `main.dart`,
/// alles über den Bildschirm. Zwei Arten von Ablauf:
///
/// - **Der lange Ablauf vom leeren Start**: erst in allen Bereichen
///   Fortschritt sammeln (Puzzle-Teil, Duell gewonnen, Schatzsuche- und
///   Markt-Runde; die Klasse steigt dabei), dann je einen Übergang spielen
///   – Schatzsuche-Runde, Markt-Runde, Duell gewonnen, Duell mit Aufstieg –
///   und nach jedem nachsehen, ob alles andere noch da ist.
/// - **Je Übergang ein Ablauf aus einem voll vorbelegten Stand** (jedes Feld
///   auf einem Nicht-Startwert, mit Luft nach oben in jedem Bereich): nur
///   dieser eine Übergang feuert, der Rest muss unverändert bleiben – ein
///   Verlust jedes einzelnen Feldes würde auffallen. Die Klasse-Übergänge
///   spielen genau eine Frage und verlassen das Duell vor dem Rundenende
///   (keine Rundenbelohnung), damit nur der Lernstand betroffen ist.
///
/// Geprüft wird am Sichtbaren – nach jedem Übergang wird der ganze Fortschritt
/// gelesen: Home (Stufe, Sterne, Münzen, vier Karten), Stickerbuch (vier
/// Reiter), Duell (Liga-Band) – und am gespeicherten Fortschritt (Controller
/// der App, Feld für Feld über `expectErhalten`).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Vorbelegter „gesammelter“ Fortschritt: jedes Feld auf einem
  /// Nicht-Startwert, mit Luft nach oben in jedem Bereich (Sticker-Zähler
  /// und Siege noch nicht am Maximum, Klasse noch nicht 4).
  const ProgressState gesammelterStand = ProgressState(
    solvedPuzzles: 4, // Sticker 2, Teil 1
    xp: 37,
    schatzSticker: 1,
    marktSticker: 2,
    muenzen: 41,
    duellSiege: 1,
    duellLiga: 2, // Silber-Liga
    duellUrkunden: 2,
    lernstand: Lernstand(klasse: 3),
  );

  /// Prüft, dass der gespeicherte Stand [nach] gegenüber [vor] nur die in
  /// [geaendert] genannten Felder verändert hat – und dass die Klasse
  /// (im geteilten Lernstand) nie gefallen ist.
  void erwarteUebergang(
    ProgressState vor,
    ProgressState nach, {
    required Set<String> geaendert,
    required String wo,
  }) {
    expectErhalten(vor, nach, geaendert: geaendert);
    expect(
      nach.klasse,
      greaterThanOrEqualTo(vor.klasse),
      reason:
          '$wo: Die Klasse steigt höchstens, fällt aber nie zurück '
          '(vorher ${vor.klasse}, nachher ${nach.klasse})',
    );
    if (!geaendert.contains('xp')) return;
    expect(
      nach.xp,
      greaterThan(vor.xp),
      reason: '$wo: XP kommen dazu, statt zu verschwinden',
    );
  }

  /// Der Weggang aus dem Duell vor dem Rundenende darf nichts belohnen.
  Future<void> erwarteNurLernstandGeaendert(
    WidgetTester tester,
    ProgressController controller, {
    required ProgressState vor,
    required String wo,
  }) async {
    final nach = controller.state;
    erwarteUebergang(vor, nach, geaendert: {'lernstand'}, wo: wo);
    expect(
      nach.xp,
      vor.xp,
      reason: '$wo: Eine Antwort allein gibt keine XP (kein Rundenende)',
    );
    expect(
      nach.duellSiege,
      vor.duellSiege,
      reason: '$wo: Ohne Rundenende gibt es keinen Sieg',
    );
    // Alles steht noch da: Home, Stickerbuch, Liga-Band.
    await erwarteGanzenFortschritt(
      tester,
      wo: wo,
      erwartet: FortschrittsAnzeige.vonStand(nach),
    );
    expect(tester.takeException(), isNull, reason: '$wo: Kein Überlauf');
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Der lange Ablauf: sammeln, dann je Übergang --------------------------

  testWidgets(
    'AP2-3 Ablauf (800×1280 dp): Erst in allen Bereichen Fortschritt sammeln '
    '(Puzzle-Teil, Duell gewonnen, Schatzsuche- und Markt-Runde; Klasse 2), '
    'dann je einen Übergang spielen – Schatzsuche-Runde, Markt-Runde, Duell '
    'gewonnen, Duell mit Aufstieg – nach jedem bleibt alles andere erhalten '
    '(sichtbar und gespeichert)',
    (tester) async {
      final controller = ProgressController();
      addTearDown(controller.dispose);
      await starteAppMitStand(tester, grossGeraet, controller);

      // Frischer Start: alles auf Anfang.
      erwarteKopfleiste(
        tester,
        wo: 'Home (Start)',
        stufe: '1',
        sterne: 0,
        muenzen: ProgressState.startMuenzen,
      );
      erwarteHomeKarten(
        tester,
        wo: 'Home (Start)',
        puzzle: 0,
        schaetze: 0,
        markt: 0,
        urkunden: 0,
      );
      expect(controller.state, equals(const ProgressState()));

      // --- Sammeln: ein Puzzle-Teil --------------------------------------
      await oeffnePuzzle(tester);
      await loesePuzzleUndWeiter(tester, erwartetesTeil: 1);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
      await zurueckZumHome(tester);
      erwarteHomeKarten(
        tester,
        wo: 'Home nach dem Puzzle',
        puzzle: 1,
        schaetze: 0,
        markt: 0,
        urkunden: 0,
      );

      // --- Sammeln: Duell gewonnen (Liga Holz, ein Sieg, 3 XP) -----------
      await oeffneDuell(tester);
      await gewinneDuell(tester);
      expect(
        find.byKey(DuellKeys.aufstieg),
        findsNothing,
        reason: 'Der erste Sieg führt nicht zum Aufstieg',
      );
      await duellFertig(tester);
      erwarteHomeKarten(
        tester,
        wo: 'Home nach dem ersten Duell',
        puzzle: 1,
        schaetze: 0,
        markt: 0,
        urkunden: 0,
      );

      // --- Sammeln: Schatzsuche-Runde (Schatz-Sticker) --------------------
      await oeffneSchatzsuche(tester);
      final ersterSchatzXp = await spieleSchatzrunde(tester);
      erwarteHomeKarten(
        tester,
        wo: 'Home nach der ersten Schatzsuche',
        puzzle: 1,
        schaetze: 1,
        markt: 0,
        urkunden: 0,
      );

      // --- Sammeln: Markt-Runde (Markt-Sticker, Münzen) -------------------
      await oeffneMarkt(tester);
      final (ersterMarktXp, ersteMarktMuenzen) = await spieleMarktrunde(tester);
      erwarteHomeKarten(
        tester,
        wo: 'Home nach dem ersten Markt',
        puzzle: 1,
        schaetze: 1,
        markt: 1,
        urkunden: 0,
      );

      // --- Der gesammelte Stand – auf dem Bildschirm und gespeichert ------
      var gesammelt = controller.state;
      expect(
        gesammelt.solvedPuzzles,
        1,
        reason: 'Ein Puzzle-Teil ist gesammelt',
      );
      expect(gesammelt.duellLigaWert, DuellLiga.holz, reason: 'Holz-Liga');
      expect(gesammelt.duellSiege, 1, reason: 'Ein Sieg in der Holz-Liga');
      expect(gesammelt.duellUrkunden, 0, reason: 'Noch keine Urkunde');
      expect(gesammelt.schatzSticker, 1, reason: 'Ein Schatz-Sticker');
      expect(gesammelt.marktSticker, 1, reason: 'Ein Markt-Sticker');
      // 16 richtige Antworten (5 im Duell, 6 Truhen, 5 Aufträge): mit der
      // 16. richtigen steigt die Klasse (Issue 8: 16 von 20).
      expect(
        gesammelt.klasse,
        greaterThanOrEqualTo(2),
        reason: 'Die Klasse ist beim Sammeln gestiegen (Stufe 2 oder höher)',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap2-uebergaenge-gesammelt-800x1280');
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Gesammelter Stand',
        erwartet: FortschrittsAnzeige.vonStand(gesammelt),
      );

      // --- Übergang „Sticker erhalten“: zweite Schatzsuche-Runde ----------
      await oeffneSchatzsuche(tester);
      final schatzXp = await spieleSchatzrunde(tester);
      var nach = controller.state;
      erwarteUebergang(
        gesammelt,
        nach,
        geaendert: {'xp', 'schatzSticker', 'lernstand'},
        wo: 'Nach der zweiten Schatzsuche-Runde',
      );
      expect(nach.schatzSticker, gesammelt.schatzSticker + 1);
      expect(
        nach.xp,
        gesammelt.xp + schatzXp,
        reason: 'XP wie gezeigt: +$schatzXp',
      );
      expect(nach.marktSticker, gesammelt.marktSticker);
      expect(nach.solvedPuzzles, 1, reason: 'Das Puzzle-Teil bleibt');
      expect(nach.duellSiege, 1, reason: 'Der Duell-Sieg bleibt');
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach der zweiten Schatzsuche-Runde',
        erwartet: FortschrittsAnzeige.vonStand(nach),
      );
      gesammelt = nach;

      // --- Übergang „Sticker und Münzen erhalten“: zweite Markt-Runde ------
      await oeffneMarkt(tester);
      final (marktXp, marktMuenzen) = await spieleMarktrunde(tester);
      nach = controller.state;
      erwarteUebergang(
        gesammelt,
        nach,
        geaendert: {'xp', 'muenzen', 'marktSticker', 'lernstand'},
        wo: 'Nach der zweiten Markt-Runde',
      );
      expect(nach.marktSticker, gesammelt.marktSticker + 1);
      expect(
        nach.muenzen,
        gesammelt.muenzen + marktMuenzen,
        reason: 'Münzen wie gezeigt: +$marktMuenzen',
      );
      expect(nach.xp, gesammelt.xp + marktXp);
      expect(
        nach.schatzSticker,
        gesammelt.schatzSticker,
        reason: 'Der Schatz-Sticker bleibt',
      );
      expect(nach.solvedPuzzles, 1);
      expect(nach.duellLigaWert, DuellLiga.holz);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach der zweiten Markt-Runde',
        erwartet: FortschrittsAnzeige.vonStand(nach),
      );
      gesammelt = nach;

      // --- Übergang „Belohnung kassieren“: zweites Duell gewonnen ----------
      await oeffneDuell(tester);
      await gewinneDuell(tester);
      expect(
        find.text('+3 XP'),
        findsOneWidget,
        reason: 'Das Rundenende zeigt die Belohnung des Siegs',
      );
      expect(
        find.byKey(DuellKeys.aufstieg),
        findsNothing,
        reason: 'Der zweite Sieg führt nicht zum Aufstieg',
      );
      await duellFertig(tester);
      nach = controller.state;
      erwarteUebergang(
        gesammelt,
        nach,
        geaendert: {'xp', 'duellSiege', 'lernstand'},
        wo: 'Nach dem zweiten Duell (Sieg ohne Aufstieg)',
      );
      expect(nach.duellSiege, gesammelt.duellSiege + 1);
      expect(nach.xp, gesammelt.xp + 3);
      expect(nach.duellLigaWert, DuellLiga.holz);
      expect(nach.duellUrkunden, gesammelt.duellUrkunden);
      expect(nach.schatzSticker, gesammelt.schatzSticker);
      expect(nach.marktSticker, gesammelt.marktSticker);
      expect(nach.muenzen, gesammelt.muenzen, reason: 'Der Münz-Beutel bleibt');
      expect(nach.solvedPuzzles, 1);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem zweiten Duell',
        erwartet: FortschrittsAnzeige.vonStand(nach),
      );
      gesammelt = nach;

      // --- Übergang „Liga-Aufstieg“: drittes Duell gewonnen ----------------
      await oeffneDuell(tester);
      await gewinneDuell(tester);
      expect(
        find.byKey(DuellKeys.aufstieg),
        findsOneWidget,
        reason: 'Nach drei Siegen steigt das Kind auf (Aufstiegs-Feier)',
      );
      expect(
        find.text('Aufstieg zur Bronze-Liga!'),
        findsOneWidget,
        reason: 'Text der Aufstiegs-Feier',
      );
      expect(
        find.byKey(DuellKeys.urkunde),
        findsOneWidget,
        reason: 'Die Urkunde der geschafften Liga ist sichtbar',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap2-uebergaenge-aufstieg-800x1280');
      // Die Belohnung ist mit dem Rundenende geschrieben – noch vor „Fertig“.
      nach = controller.state;
      erwarteUebergang(
        gesammelt,
        nach,
        geaendert: {
          'xp',
          'duellSiege',
          'duellLiga',
          'duellUrkunden',
          'lernstand',
        },
        wo: 'Nach dem dritten Duell (Aufstieg)',
      );
      expect(
        nach.duellLigaWert,
        DuellLiga.bronze,
        reason: 'Aufstieg in die Bronze-Liga',
      );
      expect(
        nach.duellSiege,
        0,
        reason: 'Nach dem Aufstieg wird von vorn gezählt',
      );
      expect(nach.duellUrkunden, gesammelt.duellUrkunden + 1);
      expect(nach.xp, gesammelt.xp + 3);
      expect(nach.muenzen, gesammelt.muenzen);
      expect(nach.solvedPuzzles, 1);
      expect(nach.schatzSticker, gesammelt.schatzSticker);
      expect(nach.marktSticker, gesammelt.marktSticker);
      await duellFertig(tester);
      expectErhalten(
        gesammelt,
        controller.state,
        geaendert: {
          'xp',
          'duellSiege',
          'duellLiga',
          'duellUrkunden',
          'lernstand',
        },
      );
      gesammelt = controller.state;

      // --- Am Ende: alles Gesammelte steht noch da ------------------------
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap2-uebergaenge-home-ende-800x1280');
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Am Ende des Ablaufs',
        erwartet: FortschrittsAnzeige(
          stufe: '${gesammelt.klasse}',
          sterne: gesammelt.xp,
          muenzen: gesammelt.muenzen,
          puzzle: 1,
          schaetze: 2,
          markt: 2,
          urkunden: 1,
          buchSticker: 0, // ein Teil von drei: noch kein Sticker komplett
          liga: 'Bronze-Liga',
        ),
      );
      expect(gesammelt.solvedPuzzles, 1);
      expect(gesammelt.schatzSticker, 2);
      expect(gesammelt.marktSticker, 2);
      expect(gesammelt.duellUrkunden, 1);
      expect(gesammelt.duellLigaWert, DuellLiga.bronze);
      expect(
        gesammelt.xp,
        // 1 Stern fürs Puzzle (Issue 5: „+1“ der Belohnung), drei Duell-Siege
        // × 3, zwei Schatzsuche- und zwei Markt-Runden – jede Belohnung so,
        // wie sie das Rundenende gezeigt hat.
        1 + 3 * 3 + ersterSchatzXp + ersterMarktXp + schatzXp + marktXp,
        reason: 'XP: alle Belohnungen summiert, nichts verloren',
      );
      expect(
        gesammelt.muenzen,
        ProgressState.startMuenzen + ersteMarktMuenzen + marktMuenzen,
        reason: 'Münzen: Startbestand plus beide Markt-Boni',
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );

  // ---- Je Übergang ein Ablauf aus dem voll vorbelegten Stand ---------------

  for (final (name, groesse) in geraete) {
    final suffix = ' ($name dp, echte App)';

    testWidgets(
      'AP2-3 Sticker erhalten: Mit gesammeltem Fortschritt (37 Sterne, '
      '41 Münzen, Silber-Liga mit einem Sieg, zwei Urkunden, ein Schatz- und '
      'zwei Markt-Sticker, vier Puzzle-Teile, Klasse 3) eine Schatzsuche-Runde '
      'spielen und „Fertig“ drücken → nur XP und Schatz-Sticker rücken, alles '
      'andere bleibt$suffix',
      (tester) async {
        final controller = ProgressController(initialState: gesammelterStand);
        addTearDown(controller.dispose);
        await starteAppMitStand(tester, groesse, controller);
        const vor = gesammelterStand;
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Vor der Schatzsuche-Runde',
          erwartet: FortschrittsAnzeige.vonStand(vor),
        );

        await oeffneSchatzsuche(tester);
        final xp = await spieleSchatzrunde(tester);

        final nach = controller.state;
        erwarteUebergang(
          vor,
          nach,
          geaendert: {'xp', 'schatzSticker', 'lernstand'},
          wo: 'Nach der Schatzsuche-Runde',
        );
        expect(nach.schatzSticker, 2, reason: 'Der zweite Schatz-Sticker');
        expect(nach.xp, vor.xp + xp);
        expect(
          nach.klasse,
          3,
          reason: 'Sieben Antworten heben die Klasse nicht',
        );
        // Explizit jedes fremde Feld.
        expect(nach.solvedPuzzles, 4);
        expect(nach.marktSticker, 2);
        expect(nach.muenzen, 41);
        expect(nach.duellSiege, 1);
        expect(nach.duellLigaWert, DuellLiga.silber);
        expect(nach.duellUrkunden, 2);
        if (name == '800x1280') {
          await ladeBilder(tester);
          await bildschirmfoto(tester, 'ap2-uebergaenge-schatzsticker-$name');
        }
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Nach der Schatzsuche-Runde',
          erwartet: FortschrittsAnzeige.vonStand(vor)
              .kopie(sterne: vor.xp + xp, schaetze: 2),
        );
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
      },
    );

    testWidgets(
      'AP2-3 Sticker und Münzen erhalten: Mit gesammeltem Fortschritt (37 '
      'Sterne, 41 Münzen, Silber-Liga mit einem Sieg, zwei Urkunden, ein '
      'Schatz- und zwei Markt-Sticker, vier Puzzle-Teile, Klasse 3) eine '
      'Mathe-Markt-Runde spielen und „Fertig“ drücken → nur XP, Münzen und '
      'Markt-Sticker rücken, alles andere bleibt$suffix',
      (tester) async {
        final controller = ProgressController(initialState: gesammelterStand);
        addTearDown(controller.dispose);
        await starteAppMitStand(tester, groesse, controller);
        const vor = gesammelterStand;
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Vor der Markt-Runde',
          erwartet: FortschrittsAnzeige.vonStand(vor),
        );

        await oeffneMarkt(tester);
        final (xp, muenzen) = await spieleMarktrunde(tester);

        final nach = controller.state;
        erwarteUebergang(
          vor,
          nach,
          geaendert: {'xp', 'muenzen', 'marktSticker', 'lernstand'},
          wo: 'Nach der Markt-Runde',
        );
        expect(nach.marktSticker, 3, reason: 'Der dritte Markt-Sticker');
        expect(
          nach.muenzen,
          vor.muenzen + muenzen,
          reason: 'Bonus in den Beutel',
        );
        expect(nach.xp, vor.xp + xp);
        expect(nach.klasse, 3, reason: 'Fünf Aufträge heben die Klasse nicht');
        expect(nach.solvedPuzzles, 4);
        expect(nach.schatzSticker, 1);
        expect(nach.duellSiege, 1);
        expect(nach.duellLigaWert, DuellLiga.silber);
        expect(nach.duellUrkunden, 2);
        if (name == '800x1280') {
          await ladeBilder(tester);
          await bildschirmfoto(tester, 'ap2-uebergaenge-marktsticker-$name');
        }
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Nach der Markt-Runde',
          erwartet: FortschrittsAnzeige.vonStand(vor).kopie(
            sterne: vor.xp + xp,
            muenzen: vor.muenzen + muenzen,
            markt: 3,
          ),
        );
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
      },
    );

    testWidgets(
      'AP2-3 Belohnung kassieren und Liga-Aufstieg: Mit gesammeltem Fortschritt '
      '(37 Sterne, 41 Münzen, Silber-Liga mit einem Sieg, zwei Urkunden, ein '
      'Schatz- und zwei Markt-Sticker, vier Puzzle-Teile, Klasse 3) zwei '
      'Duelle gewinnen → erst nur Sieg und XP, dann Aufstieg zur Gold-Liga mit '
      'dritter Urkunde; Sticker, Münzen und Puzzle bleiben$suffix',
      (tester) async {
        final controller = ProgressController(initialState: gesammelterStand);
        addTearDown(controller.dispose);
        await starteAppMitStand(tester, groesse, controller);
        const vor = gesammelterStand;
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Vor den Duellen',
          erwartet: FortschrittsAnzeige.vonStand(vor),
        );

        // Erstes Duell: Sieg ohne Aufstieg.
        await oeffneDuell(tester);
        await gewinneDuell(tester);
        expect(find.byKey(DuellKeys.aufstieg), findsNothing);
        expect(
          find.text('+3 XP'),
          findsOneWidget,
          reason: 'Belohnung des Siegs auf dem Rundenende',
        );
        await duellFertig(tester);
        var nach = controller.state;
        erwarteUebergang(
          vor,
          nach,
          geaendert: {'xp', 'duellSiege', 'lernstand'},
          wo: 'Nach dem ersten Duell',
        );
        expect(nach.duellSiege, 2, reason: 'Zweiter Sieg in der Silber-Liga');
        expect(nach.duellLigaWert, DuellLiga.silber);
        expect(nach.duellUrkunden, 2);
        expect(nach.xp, vor.xp + 3);
        expect(nach.klasse, 3, reason: 'Fünf Antworten heben die Klasse nicht');
        expect(nach.solvedPuzzles, 4);
        expect(nach.schatzSticker, 1);
        expect(nach.marktSticker, 2);
        expect(nach.muenzen, 41);
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Nach dem ersten Duell',
          erwartet: FortschrittsAnzeige.vonStand(vor).kopie(sterne: vor.xp + 3),
        );

        // Zweites Duell: dritter Sieg → Aufstieg mit Urkunde.
        final vorZweites = nach;
        await oeffneDuell(tester);
        await gewinneDuell(tester);
        expect(
          find.text('Aufstieg zur Gold-Liga!'),
          findsOneWidget,
          reason: 'Aufstiegs-Feier nach dem dritten Sieg',
        );
        expect(
          find.byKey(DuellKeys.urkunde),
          findsOneWidget,
          reason: 'Die Gold-Urkunde ist sichtbar',
        );
        if (name == '800x1280') {
          await ladeBilder(tester);
          await bildschirmfoto(tester, 'ap2-uebergaenge-aufstieg-gold-$name');
        }
        await duellFertig(tester);
        nach = controller.state;
        erwarteUebergang(
          vorZweites,
          nach,
          geaendert: {
            'xp',
            'duellSiege',
            'duellLiga',
            'duellUrkunden',
            'lernstand',
          },
          wo: 'Nach dem zweiten Duell (Aufstieg)',
        );
        expect(
          nach.duellLigaWert,
          DuellLiga.gold,
          reason: 'Aufstieg in die Gold-Liga',
        );
        expect(
          nach.duellSiege,
          0,
          reason: 'Nach dem Aufstieg wird von vorn gezählt',
        );
        expect(nach.duellUrkunden, 3, reason: 'Die dritte Urkunde');
        expect(nach.xp, vor.xp + 6, reason: 'Zwei Siege × 3 XP');
        // Zehn richtige Antworten (zwei Duelle) heben die Klasse nicht: Seit
        // Issue 8 steigt sie erst nach 16 richtigen der letzten 20 – der
        // gemeinsame Lernstand bleibt bei 3, kein Verlust.
        expect(
          nach.klasse,
          3,
          reason: 'Zehn richtige (zwei Duelle) heben die Klasse nicht (16 von 20 '
              'nötig, Issue 8)',
        );
        expect(
          nach.lernstand.richtigeImFenster,
          10,
          reason: 'Die zehn richtigen Antworten stehen im Fenster',
        );
        expect(nach.solvedPuzzles, 4);
        expect(nach.schatzSticker, 1);
        expect(nach.marktSticker, 2);
        expect(nach.muenzen, 41);
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Nach dem zweiten Duell (Aufstieg)',
          erwartet: FortschrittsAnzeige.vonStand(vor).kopie(
            stufe: '3',
            sterne: vor.xp + 6,
            urkunden: 3,
            liga: 'Gold-Liga',
          ),
        );
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
      },
    );

    testWidgets(
      'AP2-3 Klasse wählen (Aufstieg): Mit gesammeltem Fortschritt (Klasse 3, '
      'fünfzehn von zwanzig richtigen Antworten) im Duell eine Frage richtig '
      'beantworten und zurück gehen → Stufe 4, alles andere bleibt'
      '$suffix',
      (tester) async {
        // 15 richtige im Fenster (Issue 8: Aufstieg erst nach 16 von 20) –
        // die eine richtige Antwort im Duell ist die 16.
        final vor = gesammelterStand.copyWith(
          lernstand: const Lernstand(
            klasse: 3,
            fenster: <bool>[
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
              true,
            ],
          ),
        );
        final controller = ProgressController(initialState: vor);
        addTearDown(controller.dispose);
        await starteAppMitStand(tester, groesse, controller);
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Vor der Antwort',
          erwartet: FortschrittsAnzeige.vonStand(vor),
        );

        await oeffneDuell(tester);
        await loeseDuellFrage(tester);
        await duellZurueckLaufend(tester);

        final nach = controller.state;
        erwarteUebergang(
          vor,
          nach,
          geaendert: {'lernstand'},
          wo: 'Nach der Antwort',
        );
        expect(
          nach.klasse,
          4,
          reason: 'Sechzehn von zwanzig richtig (Issue 8) → Klasse 4',
        );
        expect(
          nach.lernstand.fenster,
          isEmpty,
          reason: 'Fenster nach dem Aufstieg leer',
        );
        await erwarteNurLernstandGeaendert(
          tester,
          controller,
          vor: vor,
          wo: 'Nach der Antwort',
        );
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap2-uebergaenge-klasse-4-$name');
      },
    );

    testWidgets(
      'AP2-3 Klasse wählen (falsche Antwort): Mit gesammeltem Fortschritt '
      '(Klasse 3, fünf von neun richtigen Antworten) im Duell daneben tippen '
      'und zurück gehen → Stufe 3 bleibt, kein Abstieg, alles andere bleibt'
      '$suffix',
      (tester) async {
        final vor = gesammelterStand.copyWith(
          lernstand: const Lernstand(
            klasse: 3,
            fenster: <bool>[
              true,
              false,
              true,
              false,
              true,
              false,
              true,
              false,
              true,
            ],
          ),
        );
        final controller = ProgressController(initialState: vor);
        addTearDown(controller.dispose);
        await starteAppMitStand(tester, groesse, controller);
        await erwarteGanzenFortschritt(
          tester,
          wo: 'Vor der Antwort',
          erwartet: FortschrittsAnzeige.vonStand(vor),
        );

        await oeffneDuell(tester);
        await tippeDuellFalsch(tester);
        await duellZurueckLaufend(tester);

        final nach = controller.state;
        erwarteUebergang(
          vor,
          nach,
          geaendert: {'lernstand'},
          wo: 'Nach der falschen Antwort',
        );
        expect(
          nach.klasse,
          3,
          reason: 'Fünf von zehn richtig: kein Abstieg, kein Aufstieg',
        );
        expect(
          nach.lernstand.fenster,
          hasLength(10),
          reason: 'Das Fenster gleitet',
        );
        await erwarteNurLernstandGeaendert(
          tester,
          controller,
          vor: vor,
          wo: 'Nach der falschen Antwort',
        );
      },
    );
  }
}
