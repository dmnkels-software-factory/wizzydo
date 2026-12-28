import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/sperre/sperre_logik.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';

import '../golden/golden_helfer.dart' hide assetVon;
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #85 – „Nochmal von vorn“ hinter Erwachsenen-Sperre).
///
/// Akzeptanzkriterien der Spezifikation (AP1):
///
/// 1. Ein Tipp auf „Nochmal von vorn“ (Stickerbuch voll, Feier sichtbar)
///    lässt Sticker, XP, Münzen, Liga, Urkunden und Lernstand unverändert –
///    stattdessen erscheint der Sperren-Dialog mit Rechenaufgabe.
/// 2. Erst nach bestandener Erwachsenen-Sperre setzt „Nochmal von vorn“ den
///    Fortschritt zurück.
/// 3. Eine falsche Antwort oder das Schließen des Sperren-Dialogs lässt
///    Sticker, XP, Münzen, Liga, Urkunden und Lernstand unverändert; nach drei
///    falschen Antworten schließt der Dialog ohne Aktion.
///
/// Gespielt wie ein Erwachsener es erlebt: die echte App-Wurzel aus
/// `main.dart`, den Fortschritt genau wie auf dem Gerät vor `runApp` aus der
/// lokalen SQLite-Datei geladen (`ProgressController.ladenAusStore`), nur der
/// Ablageort ist ein Testverzeichnis. Das Kind hat 14 der 15 Puzzles gelöst;
/// das 15. Puzzle wird per Touch gelöst → Belohnung → „Weiter“ → „Buch voll!“.
/// Die Faktoren der Rechenaufgabe sind zufällig – der Test liest sie vom
/// Bildschirm (Text mit Key `sperre_aufgabe`, Format „a × b“) und tippt das
/// Produkt über den Ziffernblock ein, wie ein Erwachsener es rechnet.
///
/// „Unverändert“ wird doppelt geprüft: am gespeicherten Stand (eine frische
/// Verbindung liest die Datei) und am Sichtbaren (Home mit Stufe, Sternen und
/// Münzen, vier Spielkarten, Stickerbuch mit 15 Slots, Duell mit Liga-Band).
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  late Directory tempOrdner;
  final sitzungen = <Sitzung>[];
  var warnungVorher = false;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap85_ap1_');
    // Frische Verbindungen lesen die Datei neben der noch offenen der App –
    // drift warnt vor zwei Verbindungen auf dieselbe Datei (nur Ausgabe).
    warnungVorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  tearDown(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = warnungVorher;
    for (final sitzung in sitzungen) {
      await sitzung.schliessen();
    }
    sitzungen.clear();
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  File dbDatei() =>
      File('${tempOrdner.path}/${DriftProgressStore.dateiName}');

  /// Der Stand, den frühere Sitzungen gespeichert haben: 14 gelöste Puzzles
  /// (Slots 0–3 frei, Sticker 5 mit zwei Teilen), vier Schatz- und vier
  /// Markt-Sticker (Slots 5–12), Silber-Liga mit zwei Siegen und zwei Urkunden
  /// (Slots 13–14) – 14 von 15 Slots; 88 Sterne, 64 Münzen, Klasse 3.
  const stand = ProgressState(
    solvedPuzzles: 14,
    xp: 88,
    schatzSticker: 4,
    marktSticker: 4,
    muenzen: 64,
    duellSiege: 2,
    duellLiga: 2,
    duellUrkunden: 2,
    lernstand: Lernstand(klasse: 3, fenster: <bool>[true, true]),
  );

  /// Ein frischer Start ohne gespeicherten Stand – so sieht die App am ersten
  /// Tag und nach „Nochmal von vorn“ aus.
  const FortschrittsAnzeige leereAnzeige = FortschrittsAnzeige(
    stufe: '1',
    sterne: 0,
    muenzen: ProgressState.startMuenzen,
    puzzle: 0,
    schaetze: 0,
    markt: 0,
    urkunden: 0,
    buchSticker: 0,
    liga: 'Holz-Liga',
  );

  /// Startet die App wie auf dem Gerät (siehe Dateikopf) auf dem Tablet-Format
  /// (800 × 1280 dp) und registriert die Sitzung für den Aufräumer.
  Future<Sitzung> starteAppWieAufDemGeraet(WidgetTester tester) async {
    final store = DriftProgressStore.datei(dbDatei());
    final controller = await ProgressController.ladenAusStore(store);
    final sitzung = Sitzung(store: store, controller: controller);
    sitzungen.add(sitzung);
    await starteAppMitStand(tester, grossGeraet, controller);
    return sitzung;
  }

  /// Liest den gespeicherten Stand mit einer frischen Verbindung aus der
  /// Datei – so, wie ihn der nächste App-Start vorfindet.
  Future<ProgressState?> liesStandAusDatei() async {
    final store = DriftProgressStore.datei(dbDatei());
    try {
      return await store.laden();
    } finally {
      await store.schliessen();
    }
  }

  /// Legt den Stand [stand] in der Datei ab („frühere Sitzungen“).
  Future<void> speichereVorab() async {
    final vorab = DriftProgressStore.datei(dbDatei());
    await vorab.speichern(stand);
    await vorab.schliessen();
  }

  /// Spielt das 15. Puzzle wie ein Kind: Karte „Puzzeln“ → alle neun Teile
  /// per Touch → Belohnung → „Weiter“ → Vollbild-Feier „Buch voll!“ mit allen
  /// 15 Stickern. Danach ist der Stand gespeichert; die Feier ist sichtbar.
  Future<void> spieleZurFeier(WidgetTester tester, Sitzung sitzung) async {
    await oeffnePuzzle(tester);
    expect(find.text('Sticker 5 · Teil 2 von 3'), findsOneWidget);
    await lostPuzzleDurchTouch(tester, spielVon(tester));
    await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
    expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
    expect(find.byType(CelebrationScreen), findsNothing);
    await tippeWeiter(tester);

    // Vollbild-Feier über allem (10_buch_voll), das Konfetti ist gefallen.
    expect(find.byType(CelebrationScreen), findsOneWidget);
    expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
    expect(find.text(BuchVollTexte.titel), findsOneWidget);
    expect(find.text('Du hast alle 15 Sticker gesammelt.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await sitzung.controller.ausstehendeSpeicherungen;
  }

  /// Öffnet die Sperre wie ein Erwachsener, der „Nochmal von vorn“ tippt, und
  /// prüft, dass der Sperren-Dialog mit einer Rechenaufgabe „a × b“
  /// (Faktoren 12–19, verschieden) über der Feier erscheint.
  Future<({int a, int b, int produkt})> tippeNochmalVonVorn(
    WidgetTester tester,
  ) async {
    expect(
      find.text(BuchVollTexte.nochmalVonVorn).hitTestable(),
      findsOneWidget,
      reason: 'Die Feier zeigt den Knopf „Nochmal von vorn“',
    );
    await tester.tap(find.text(BuchVollTexte.nochmalVonVorn).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(SperreKeys.dialog).hitTestable(), findsOneWidget,
        reason: 'Ein Tipp auf „Nochmal von vorn“ öffnet den Sperren-Dialog');
    expect(find.text(SperreTexte.titel), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text(SperreTexte.hinweisNochmalVonVorn), findsOneWidget);
    for (final key in <Key>[
      SperreKeys.aufgabe,
      SperreKeys.antwort,
      SperreKeys.zurueck,
      SperreKeys.bestatigen,
      SperreKeys.schliessen,
      for (var z = 0; z <= 9; z++) SperreKeys.ziffer(z),
    ]) {
      expect(find.byKey(key).hitTestable(), findsOneWidget,
          reason: 'Bedienelement $key des Sperren-Dialogs fehlt');
    }

    // Die Rechenaufgabe steht als lesbarer Text „a × b“ im Dialog.
    final aufgabe = liesSperreAufgabe(tester);
    expect(find.text('${aufgabe.a} \u00D7 ${aufgabe.b}'), findsOneWidget,
        reason: 'Die Aufgabe steht als „a × b“ (U+00D7) im Dialog');
    for (final faktor in <int>[aufgabe.a, aufgabe.b]) {
      expect(faktor, greaterThanOrEqualTo(12),
          reason: 'Faktoren liegen zwischen 12 und 19');
      expect(faktor, lessThanOrEqualTo(19),
          reason: 'Faktoren liegen zwischen 12 und 19');
    }
    expect(aufgabe.a, isNot(aufgabe.b), reason: 'Die Faktoren sind verschieden');
    expect(sperreAntwort(tester), SperreLogik.platzhalter,
        reason: 'Das Antwortfeld ist leer („—“)');
    final bestatigen = tester.widget<FilledButton>(
      find.byKey(SperreKeys.bestatigen),
    );
    expect(bestatigen.onPressed, isNull,
        reason: '„Bestätigen“ ist ohne Eingabe ausgegraut');
    return aufgabe;
  }

  /// Prüft, dass der Fortschritt unverändert ist: gespeichert (Datei) und im
  /// Controller der App (einzige Zustandsquelle der UI).
  Future<void> erwarteUnverandert(
    WidgetTester tester,
    Sitzung sitzung,
    ProgressState vorher,
    String wo,
  ) async {
    expect(sitzung.controller.state, vorher, reason: '$wo: Stand der App');
    expect(
      await liesStandAusDatei(),
      vorher,
      reason: '$wo: gespeicherter Stand in der SQLite-Datei',
    );
  }

  testWidgets(
    'AP1-1 (Issue 85) Ein Tipp auf „Nochmal von vorn“ (Buch voll, Feier '
    'sichtbar) löscht nichts – Sticker, XP, Münzen, Liga, Urkunden und '
    'Lernstand bleiben gespeichert; stattdessen erscheint der Sperren-Dialog '
    'mit Rechenaufgabe',
    (tester) async {
      await speichereVorab();
      final sitzung = await starteAppWieAufDemGeraet(tester);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Start mit gespeichertem Stand',
        erwartet: FortschrittsAnzeige.vonStand(stand),
      );
      await spieleZurFeier(tester, sitzung);
      final vorher = sitzung.controller.state;
      expect(vorher.solvedPuzzles, 15);
      expect(vorher.weltBuchVoll, isTrue);
      expect(await liesStandAusDatei(), vorher,
          reason: 'Der volle Stand (15/15) liegt in der Datei');
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap1-01-buch-voll-feier');

      // Ein Tipp auf „Nochmal von vorn“ – löscht nichts, öffnet die Sperre.
      await tippeNochmalVonVorn(tester);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap1-02-sperre-dialog');

      // Die Feier steht unverändert hinter dem modalen Dialog.
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.text(BuchVollTexte.titel), findsOneWidget);
      await erwarteUnverandert(tester, sitzung, vorher, 'Nach dem Tipp');

      // Modal: Ein Tipp daneben (auf die Abdunklung) schließt nichts.
      await tester.tapAt(const Offset(20, 20));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(SperreKeys.dialog).hitTestable(), findsOneWidget,
          reason: 'Der Dialog ist modal – ein Tipp daneben schließt ihn nicht');
      await erwarteUnverandert(tester, sitzung, vorher, 'Tipp daneben');

      // Schließen (X): Der Dialog verschwindet, die Feier steht weiter.
      await tester.tap(find.byKey(SperreKeys.schliessen).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.text(BuchVollTexte.titel).hitTestable(), findsOneWidget);
      await erwarteUnverandert(tester, sitzung, vorher, 'Nach Schließen (X)');

      // Sichtbar: Das volle Buch ist noch da – „Stickerbuch ansehen“.
      await tester.tap(find.text(BuchVollTexte.stickerbuchAnsehen).hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '15 von 15 Stickern',
        reason: 'Alle 15 Sticker sind noch gesammelt',
      );
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap1-03-buch-nach-abbruch-voll');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );

  testWidgets(
    'AP1-2 (Issue 85) Erst nach bestandener Erwachsenen-Sperre setzt '
    '„Nochmal von vorn“ den Fortschritt zurück – sichtbar überall (Home, '
    'Stickerbuch, Duell), in der Datei gelöscht und nach einem Neustart noch '
    'leer',
    (tester) async {
      await speichereVorab();
      final sitzung1 = await starteAppWieAufDemGeraet(tester);
      await spieleZurFeier(tester, sitzung1);
      final vorher = sitzung1.controller.state;

      // Sperre öffnen – noch ist alles da.
      await tippeNochmalVonVorn(tester);
      await erwarteUnverandert(tester, sitzung1, vorher, 'Sperre offen');

      // Ein Erwachsener rechnet: Produkt über den Ziffernblock eintippen.
      final aufgabe = liesSperreAufgabe(tester);
      await tippeSperreZahl(tester, aufgabe.produkt);
      expect(sperreAntwort(tester), '${aufgabe.produkt}',
          reason: 'Das Antwortfeld zeigt die getippte Zahl');
      await erwarteUnverandert(tester, sitzung1, vorher, 'Eingabe getippt');

      // Bestätigen → Dialog und Feier schließen, der Fortschritt ist zurückgesetzt.
      await tester.tap(find.byKey(SperreKeys.bestatigen).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.byType(CelebrationScreen), findsNothing);
      await sitzung1.controller.ausstehendeSpeicherungen;

      // Sichtbar: Das Puzzle steht wieder am Anfang, Home, Buch und Duell leer.
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget,
          reason: 'Das Puzzle beginnt wieder vorn');
      await zurueckZumHome(tester);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap1-04-nach-reset-home');
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach „Nochmal von vorn“ (Sperre bestanden)',
        erwartet: leereAnzeige,
      );

      // Gespeichert: kein Stand mehr.
      expect(
        await liesStandAusDatei(),
        isNull,
        reason: '„Nochmal von vorn“ löscht den gespeicherten Stand',
      );

      // Neustart auf derselben Datei: immer noch leer.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await sitzung1.schliessen();
      final sitzung2 = await starteAppWieAufDemGeraet(tester);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach „Nochmal von vorn“ und Neustart',
        erwartet: leereAnzeige,
      );
      expect(sitzung2.controller.weltBuchVoll, isFalse);
      expect(await liesStandAusDatei(), isNull);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );

  testWidgets(
    'AP1-3 (Issue 85) Eine falsche Antwort oder Schließen des Sperren-Dialogs '
    'lässt Sticker, XP, Münzen, Liga, Urkunden und Lernstand unverändert; '
    'nach drei falschen Antworten schließt der Dialog ohne Aktion – die Feier '
    'bleibt, das volle Buch ist noch da',
    (tester) async {
      await speichereVorab();
      final sitzung = await starteAppWieAufDemGeraet(tester);
      await spieleZurFeier(tester, sitzung);
      final vorher = sitzung.controller.state;

      // (a) Falsche Antwort: Feedback, neue Aufgabe, nichts gelöscht.
      await tippeNochmalVonVorn(tester);
      await tippeFalscheSperreAntwort(tester);
      expect(find.byKey(SperreKeys.dialog).hitTestable(), findsOneWidget,
          reason: 'Nach einer falschen Antwort bleibt die Sperre offen');
      expect(find.text(SperreTexte.feedback(2)), findsOneWidget,
          reason: 'Feedback „noch 2 Versuche“');
      expect(sperreAntwort(tester), SperreLogik.platzhalter,
          reason: 'Die Eingabe ist geleert');
      // Nach dem Fehler steht eine neue Aufgabe – wieder „a × b“ mit einem
      // dreistelligen Produkt.
      final neueAufgabe = liesSperreAufgabe(tester);
      expect(find.text('${neueAufgabe.a} \u00D7 ${neueAufgabe.b}'),
          findsOneWidget);
      expect(neueAufgabe.produkt, greaterThanOrEqualTo(12 * 13));
      expect(neueAufgabe.produkt, lessThanOrEqualTo(18 * 19));
      await erwarteUnverandert(tester, sitzung, vorher, 'Nach falscher Antwort');
      expect(find.byType(CelebrationScreen), findsOneWidget);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap1-05-sperre-falsche-antwort');

      // (b) Schließen (X): Dialog weg, Feier und Fortschritt stehen weiter.
      await tester.tap(find.byKey(SperreKeys.schliessen).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.text(BuchVollTexte.titel).hitTestable(), findsOneWidget);
      await erwarteUnverandert(tester, sitzung, vorher, 'Nach Schließen (X)');

      // (c) Erneut tippen und dreimal falsch antworten: nach dem dritten
      //     Fehler schließt der Dialog ohne Aktion.
      await tippeNochmalVonVorn(tester);
      await tippeFalscheSperreAntwort(tester);
      expect(find.byKey(SperreKeys.dialog).hitTestable(), findsOneWidget);
      expect(find.text(SperreTexte.feedback(2)), findsOneWidget);
      await erwarteUnverandert(tester, sitzung, vorher, '1. falsche Antwort');
      await tippeFalscheSperreAntwort(tester);
      expect(find.byKey(SperreKeys.dialog).hitTestable(), findsOneWidget);
      expect(find.text(SperreTexte.feedback(1)), findsOneWidget,
          reason: 'Feedback „noch 1 Versuch“');
      await erwarteUnverandert(tester, sitzung, vorher, '2. falsche Antwort');
      await tippeFalscheSperreAntwort(tester);
      expect(find.byKey(SperreKeys.dialog), findsNothing,
          reason: 'Nach drei falschen Antworten schließt der Dialog');
      expect(find.byType(CelebrationScreen), findsOneWidget,
          reason: 'Die Feier bleibt – keine Aktion');
      expect(find.text(BuchVollTexte.titel).hitTestable(), findsOneWidget);
      await erwarteUnverandert(
          tester, sitzung, vorher, 'Nach drei falschen Antworten');

      // Sichtbar: Das volle Buch und der ganze Fortschritt sind noch da.
      await tester.tap(find.text(BuchVollTexte.stickerbuchAnsehen).hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '15 von 15 Stickern',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap1-06-nach-drei-fehlern-buch-voll');
      await zurueckZumHome(tester);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach Abbruch der Sperre',
        erwartet: FortschrittsAnzeige.vonStand(vorher),
      );
      expect(await liesStandAusDatei(), vorher);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}

/// Eine App-Sitzung wie auf dem Gerät: der Fortschritt wurde vor `runApp` aus
/// der SQLite-Datei geladen (`ProgressController.ladenAusStore`), die Wurzel
/// ist `LernolinoApp(progressController: …)`.
class Sitzung {
  Sitzung({required this.store, required this.controller});

  /// Die Ablage der Sitzung (eine SQLite-Datei im Testverzeichnis).
  final DriftProgressStore store;

  /// Der Controller der App (einzige Zustandsquelle der UI).
  final ProgressController controller;

  bool _geschlossen = false;

  /// Schließt die Sitzung (Controller und Datenbank) – beliebig oft aufrufbar.
  Future<void> schliessen() async {
    if (_geschlossen) return;
    _geschlossen = true;
    controller.dispose();
    await store.schliessen();
  }
}
