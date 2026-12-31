import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3_lib;

import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';

import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue 37 „Fortschritt dauerhaft speichern“) – der Fortschritt
/// überlebt Neustart und Taskkill, ein abgebrochenes Speichern fällt auf den
/// letzten guten Stand zurück, „Nochmal von vorn“ setzt alles zurück.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// 1. „Stickerbuch, Ligen, Urkunden und Lernstand überleben Neustart und
///    Taskkill.“
/// 2. „Der Speicherstand ist versioniert; ein abgebrochenes Speichern fällt
///    auf den letzten guten Stand zurück.“
/// 3. „Nochmal von vorn“ setzt weiterhin alles zurück – seit Issue #85
///    (PR #91) erst nach bestandener Erwachsenen-Sperre: Ein Tipp auf den
///    Knopf öffnet den Sperren-Dialog (Key `sperre_dialog`) und löscht nichts;
///    die Rechenaufgabe (Text `sperre_aufgabe`, Produkt über `sperre_ziffer_*`
///    eintippen, `sperre_bestatigen`) bestanden, läuft der Reset unverändert.
///
/// Gespielt wie ein Kind es erlebt – die echte App-Wurzel aus `main.dart`,
/// alles über den Bildschirm. Die App startet dabei genau wie auf dem Gerät:
/// `main()` lädt den Fortschritt vor `runApp` aus der lokalen SQLite-Datei
/// (`ProgressController.ladenAusStore(DriftProgressStore…)`), die Wurzel ist
/// `LernolinoApp(progressController: …)`. Nur der Ablageort ist ein
/// Testverzeichnis statt des App-Support-Verzeichnisses.
///
/// - **Neustart:** App schließen (Widget-Baum weg, Datenbank zu), mit einer
///   frischen Store- und Controller-Instanz auf derselben Datei neu starten.
/// - **Taskkill:** Fire OS schießt die App ab – der Widget-Baum verschwindet,
///   nichts wird geschlossen; die neue Instanz liest die Datei neben der noch
///   offenen alten Verbindung (wie ein neuer Prozess nach dem Kill).
/// - **Abgebrochenes Speichern:** der nächste Schreibvorgang bricht mitten in
///   der Transaktion ab (Test-Seam `vorAbschlussDerTransaktion` des Stores –
///   an dieser Stelle waren die Kinder- und Sticker-Zeilen schon neu
///   geschrieben, Ligen, Urkunden, Lernstand und Meta noch nicht); danach
///   Taskkill und Neustart.
///
/// Geprüft wird am Sichtbaren – der ganze Fortschritt, wie ein Kind ihn liest:
/// Home (Stufe, Sterne, Münzen, vier Karten), Stickerbuch (vier Reiter,
/// Slot-Zustände), Duell (Liga-Band), Puzzle (Fortschritts-Karte) – und am
/// gespeicherten Stand (eine frische Verbindung liest die Datei; die Version
/// steht in der Datei selbst: SQLite-Pragma `user_version` und
/// `meta.schema_version`).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  late Directory tempOrdner;
  final sitzungen = <Sitzung>[];
  var warnungVorher = false;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap37_ap1_');
    // Nach einem Taskkill liest die neue Instanz die Datei neben der noch
    // offenen alten Verbindung – drift warnt vor zwei Verbindungen auf
    // dieselbe Datei (nur eine Ausgabe, kein Fehler).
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

  Finder key(String id) => find.byKey(ValueKey<String>(id));

  /// Ein frischer Start ohne gespeicherten Stand – so sieht ein Kind die App
  /// am ersten Tag und nach „Nochmal von vorn“.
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

  /// Der Stand nach drei gewonnenen Duellen (Aufstieg in die Bronze-Liga mit
  /// Urkunde, 3 XP je Sieg; 15 richtige Antworten heben die Klasse seit
  /// Issue #8 nicht mehr – erst 16 von 20) und einem gelösten Puzzle (1 Stern,
  /// Issue 5) – jede Zahl aus den Regeln, nichts aus dem Code.
  const FortschrittsAnzeige nachDuellenUndPuzzle = FortschrittsAnzeige(
    stufe: '1',
    sterne: 10,
    muenzen: ProgressState.startMuenzen,
    puzzle: 1,
    schaetze: 0,
    markt: 0,
    urkunden: 1,
    buchSticker: 0,
    liga: 'Bronze-Liga',
  );

  /// Startet die App wie auf dem Gerät (siehe Dateikopf) und registriert die
  /// Sitzung für den Aufräumer. Über [vorAbschlussDerTransaktion] lässt sich
  /// ein Speichervorgang mitten in der Transaktion abbrechen.
  Future<Sitzung> starteAppWieAufDemGeraet(
    WidgetTester tester,
    File datei, {
    void Function()? vorAbschlussDerTransaktion,
  }) async {
    final store = DriftProgressStore.datei(
      datei,
      vorAbschlussDerTransaktion: vorAbschlussDerTransaktion,
    );
    final controller = await ProgressController.ladenAusStore(store);
    final sitzung = Sitzung(store: store, controller: controller);
    sitzungen.add(sitzung);
    await starteAppMitStand(tester, grossGeraet, controller);
    return sitzung;
  }

  /// Die Stufe aus der Kopfleiste („Stufe N“), wie sie das Kind sieht.
  String liesStufe(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(
          of: find.byType(Kopfleiste),
          matching: find.textContaining(RegExp(r'^Stufe \d+$')),
        ),
      )
      .data!;

  /// Liest den gespeicherten Stand mit einer frischen Verbindung aus der
  /// Datei – so, wie ihn der nächste App-Start vorfindet.
  Future<ProgressState?> liesStandAusDatei(File datei) async {
    final store = DriftProgressStore.datei(datei);
    try {
      return await store.laden();
    } finally {
      await store.schliessen();
    }
  }

  /// Liest die Version des Speicherstands direkt aus der SQLite-Datei – ohne
  /// die App und ohne drift: das SQLite-Pragma `user_version` und die
  /// Schema-Version der `meta`-Tabelle (`null`, wenn kein Stand gespeichert
  /// ist).
  (int, int?) leseVersionAusDatei(File datei) {
    final db = sqlite3_lib.sqlite3.open(datei.path);
    try {
      final userVersion =
          db.select('PRAGMA user_version').first.values.first as int;
      final meta = db.select('SELECT schema_version FROM meta');
      return (
        userVersion,
        meta.isEmpty ? null : meta.first.values.first as int,
      );
    } finally {
      db.close();
    }
  }

  /// Sammelt Fortschritt wie ein Kind: drei gewonnene Duelle (Aufstieg in die
  /// Bronze-Liga mit Urkunde), dann [puzzles] Puzzles per Touch, optional je
  /// eine Runde Schatzsuche und Mathe-Markt. Danach ist der Home-Screen
  /// sichtbar. Gibt die Belohnungen der Rundenenden zurück, wie das Kind sie
  /// gelesen hat.
  Future<Gesammelt> sammleFortschritt(
    WidgetTester tester, {
    required int puzzles,
    bool mitSchatzUndMarkt = false,
  }) async {
    await oeffneDuell(tester);
    for (var sieg = 1; sieg <= DuellLiga.siegeBisAufstieg; sieg++) {
      await gewinneDuell(tester);
      if (sieg < DuellLiga.siegeBisAufstieg) {
        expect(
          key('duell-aufstieg'),
          findsNothing,
          reason: 'Vor dem dritten Sieg gibt es keinen Aufstieg',
        );
        await duellNochmal(tester);
      }
    }
    expect(
      key('duell-aufstieg'),
      findsOneWidget,
      reason: 'Nach drei Siegen steigt das Kind in die Bronze-Liga auf',
    );
    expect(
      key('duell-urkunde'),
      findsOneWidget,
      reason: 'Die Urkunde der geschafften Liga ist sichtbar',
    );
    await duellFertig(tester);

    await oeffnePuzzle(tester);
    for (var teil = 1; teil <= puzzles; teil++) {
      // Nach „Weiter“ lädt das nächste Motiv – bis die Runde bereit ist.
      for (var i = 0; i < 30 && spielVon(tester).session == null; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await loesePuzzleUndWeiter(tester, erwartetesTeil: teil);
    }
    await zurueckZumHome(tester);

    var schatzXp = 0;
    var marktXp = 0;
    var marktMuenzen = 0;
    if (mitSchatzUndMarkt) {
      await oeffneSchatzsuche(tester);
      schatzXp = await spieleSchatzrunde(tester);
      await oeffneMarkt(tester);
      (marktXp, marktMuenzen) = await spieleMarktrunde(tester);
    }
    return Gesammelt(
      schatzXp: schatzXp,
      marktXp: marktXp,
      marktMuenzen: marktMuenzen,
    );
  }

  /// Öffnet das 15-Slot-Welt-Stickerbuch und prüft den sichtbaren Stand
  /// ([erwarteteSlots] freigeschaltete Slots, Rest mit Schloss). Danach ist
  /// das Buch noch offen (für das Bildschirmfoto).
  Future<void> pruefeBuchSeite(
    WidgetTester tester, {
    required String wo,
    required Set<int> erwarteteSlots,
  }) async {
    expect(
      find.byKey(navBuch).hitTestable(),
      findsOneWidget,
      reason: '$wo: Reiter „Stickerbuch“ der unteren Navigation',
    );
    await tester.tap(find.byKey(navBuch).hitTestable());
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(StickerbuchKeys.raster),
      findsOneWidget,
      reason: '$wo: 15-Slot-Raster sichtbar',
    );
    expect(
      tester
          .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
          .properties
          .label,
      '${erwarteteSlots.length} von 15 Stickern',
      reason: '$wo: Fortschritts-Zähler im Buch',
    );
    for (var i = 0; i < 15; i++) {
      final slot = find.byKey(StickerbuchKeys.slot(i));
      if (erwarteteSlots.contains(i)) {
        expect(
          find.descendant(of: slot, matching: find.byType(Image)),
          findsOneWidget,
          reason: '$wo: Slot $i ist freigeschaltet',
        );
      } else {
        expect(
          find.descendant(of: slot, matching: find.byIcon(Icons.lock_rounded)),
          findsOneWidget,
          reason: '$wo: Slot $i ist gesperrt',
        );
      }
    }
  }

  // ---- Kriterium 1: Neustart --------------------------------------------------

  testWidgets(
    'AP1-1 (Issue 37) Neustart: Drei Duelle gewonnen (Bronze-Liga mit Urkunde), '
    'drei Puzzles (erster Sticker komplett), je eine Runde Schatzsuche und '
    'Mathe-Markt gespielt → App schließen und neu starten → Stickerbuch, Ligen, '
    'Urkunden und Lernstand stehen alle noch da (sichtbar und gespeichert); ein '
    'viertes Puzzle danach überlebt den nächsten Neustart ebenfalls',
    (tester) async {
      final datei = dbDatei();

      // ---- Sitzung 1: Fortschritt sammeln ------------------------------
      final sitzung1 = await starteAppWieAufDemGeraet(tester, datei);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Erster Start',
        erwartet: leereAnzeige,
      );
      // Noch nichts gespeichert: ein frischer Start hat keinen Stand.
      expect(await sitzung1.store.laden(), isNull);

      final gesammelt = await sammleFortschritt(
        tester,
        puzzles: 3,
        mitSchatzUndMarkt: true,
      );
      // Die Klasse ist beim Sammeln gestiegen (15 Duell-Antworten reichen seit
      // Issue #8 nicht; die 16. richtige – die erste Truhe der Schatzsuche –
      // löst den Aufstieg aus) – nicht mehr der Startwert 1.
      final stufe = int.parse(liesStufe(tester).substring('Stufe '.length));
      expect(stufe, greaterThanOrEqualTo(2), reason: 'Klasse ist gestiegen');
      final erwartet = FortschrittsAnzeige(
        stufe: '$stufe',
        // 3 × 3 XP (Duell) + 3 × 1 Stern für die drei Puzzles (Issue 5) +
        // die Belohnungen der Rundenenden, wie gezeigt.
        sterne: 9 + 3 + gesammelt.schatzXp + gesammelt.marktXp,
        muenzen: ProgressState.startMuenzen + gesammelt.marktMuenzen,
        puzzle: 3,
        schaetze: 1,
        markt: 1,
        urkunden: 1,
        buchSticker: 1,
        liga: 'Bronze-Liga',
      );
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Vor dem Neustart',
        erwartet: erwartet,
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap37-ap1-neustart-home-gesammelt');
      await pruefeBuchSeite(
        tester,
        wo: 'Stickerbuch vor dem Neustart',
        erwarteteSlots: const <int>{0, 5, 9, 13},
      );
      await zurueckZumHome(tester);

      // Alles ist gespeichert, bevor die App geschlossen wird.
      await sitzung1.controller.ausstehendeSpeicherungen;
      final gespeichertVorher = await sitzung1.store.laden();
      expect(
        gespeichertVorher,
        isNotNull,
        reason: 'Der Fortschritt liegt in der SQLite-Datei',
      );

      // ---- App schließen (Datenbank zu) und neu starten ---------------
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await sitzung1.schliessen();

      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);

      // ---- Nach dem Neustart: alles steht noch da ----------------------
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem Neustart',
        erwartet: erwartet,
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap37-ap1-neustart-home-geladen');
      await pruefeBuchSeite(
        tester,
        wo: 'Stickerbuch nach dem Neustart',
        erwarteteSlots: const <int>{0, 5, 9, 13},
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap37-ap1-neustart-stickerbuch-geladen');
      await zurueckZumHome(tester);
      // Gespeicherter Stand: Feld für Feld der von vor dem Neustart.
      expect(await sitzung2.store.laden(), equals(gespeichertVorher));

      // ---- Weiterspielen: das vierte Puzzle → nächster Neustart -------
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 2 · Teil 0 von 3'), findsOneWidget);
      await loesePuzzleUndWeiter(tester, erwartetesTeil: 1);
      expect(find.text('Sticker 2 · Teil 1 von 3'), findsOneWidget);
      await zurueckZumHome(tester);
      await sitzung2.controller.ausstehendeSpeicherungen;

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await sitzung2.schliessen();

      await starteAppWieAufDemGeraet(tester, datei);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem zweiten Neustart (viertes Puzzle)',
        // Das vierte Puzzle hat einen weiteren Stern gegeben (Issue 5).
        erwartet: erwartet.kopie(puzzle: 4, sterne: erwartet.sterne + 1),
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );

  // ---- Kriterium 1: Taskkill --------------------------------------------------

  testWidgets(
    'AP1-1 (Issue 37) Taskkill: Drei Duelle gewonnen (Bronze-Liga mit Urkunde) '
    'und ein Puzzle gelöst, dann mitten im Mathe-Markt von Fire OS abgeschossen '
    '→ App neu starten → Stickerbuch, Ligen, Urkunden und Lernstand stehen '
    'alle noch da (sichtbar und gespeichert)',
    (tester) async {
      final datei = dbDatei();

      // ---- Sitzung 1: Fortschritt sammeln ------------------------------
      final sitzung1 = await starteAppWieAufDemGeraet(tester, datei);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Erster Start',
        erwartet: leereAnzeige,
      );
      await sammleFortschritt(tester, puzzles: 1);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Vor dem Taskkill',
        erwartet: nachDuellenUndPuzzle,
      );
      await pruefeBuchSeite(
        tester,
        wo: 'Stickerbuch vor dem Taskkill',
        erwarteteSlots: const <int>{13},
      );
      await zurueckZumHome(tester);

      // Das Kind ist mitten im Mathe-Markt (einen Auftrag gelöst – auch das
      // ändert den Lernstand), als Fire OS die App abschießt. Das Speichern
      // selbst dauert Millisekunden – der Kill kommt danach.
      await oeffneMarkt(tester);
      await loeseMarktAuftrag(tester);
      await sitzung1.controller.ausstehendeSpeicherungen;

      // ---- Taskkill: nichts wird geschlossen ---------------------------
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // ---- Neustart: neuer Prozess auf derselben Datei ----------------
      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);
      // Der gelöste Markt-Auftrag war die 16. richtige Antwort (15 im Duell
      // + 1): Seit Issue #8 steigt die Klasse damit auf 2 – und genau dieser
      // Stand muss den Taskkill überleben.
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem Taskkill',
        erwartet: nachDuellenUndPuzzle.kopie(stufe: '2'),
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap37-ap1-taskkill-home-geladen');
      await pruefeBuchSeite(
        tester,
        wo: 'Stickerbuch nach dem Taskkill',
        erwarteteSlots: const <int>{13},
      );
      await zurueckZumHome(tester);
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 1 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Die Fortschritts-Karte zeigt das gelöste Puzzle',
      );
      await zurueckZumHome(tester);

      // Gespeicherter Stand, von der Verbindung des neuen Prozesses gelesen:
      // Stickerbuch, Liga, Urkunde und Lernstand – nichts davon ist Startwert.
      final gespeichert = await sitzung2.store.laden();
      expect(gespeichert, isNotNull);
      expect(gespeichert!.solvedPuzzles, 1);
      expect(
        gespeichert.xp,
        10,
        reason: '3 × 3 XP (Duell) + 1 Stern fürs Puzzle (Issue 5)',
      );
      expect(gespeichert.duellLigaWert, DuellLiga.bronze);
      expect(gespeichert.duellUrkunden, 1);
      expect(
        gespeichert.duellSiege,
        0,
        reason: 'Nach dem Aufstieg wird von vorn gezählt',
      );
      expect(gespeichert.klasse, 2);
      expect(gespeichert.schatzSticker, 0);
      expect(gespeichert.marktSticker, 0);
      expect(gespeichert.muenzen, ProgressState.startMuenzen);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );

  // ---- Kriterium 2: versioniert, Abbruch → letzter guter Stand ---------------

  testWidgets(
    'AP1-2 (Issue 37) Abgebrochenes Speichern: Nach drei Duellen und einem '
    'Puzzle (letzter guter Stand, versioniert) bricht das Speichern des zweiten '
    'Puzzles mitten in der Transaktion ab (Taskkill) → nach dem Neustart ist '
    'der letzte gute Stand aktiv, kein halb geschriebener Stand; die Version '
    'steht in der Datei',
    (tester) async {
      final datei = dbDatei();
      var abbruchScharf = false;

      final sitzung1 = await starteAppWieAufDemGeraet(
        tester,
        datei,
        vorAbschlussDerTransaktion: () {
          if (abbruchScharf) {
            throw StateError('Simulierter Taskkill mitten im Speichern');
          }
        },
      );
      await sammleFortschritt(tester, puzzles: 1);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Letzter guter Stand',
        erwartet: nachDuellenUndPuzzle,
      );
      await sitzung1.controller.ausstehendeSpeicherungen;
      final gespeichertGut = await liesStandAusDatei(datei);
      expect(gespeichertGut, isNotNull);

      // Versionierung: die Version steht in der Datei selbst.
      final (userVersion, metaVersion) = leseVersionAusDatei(datei);
      expect(
        userVersion,
        greaterThanOrEqualTo(1),
        reason: 'SQLite-Pragma user_version trägt die Schema-Version',
      );
      expect(
        userVersion,
        FortschrittDb.aktuellesSchema,
        reason: 'user_version = aktuelle Schema-Version der App',
      );
      expect(
        metaVersion,
        FortschrittDb.aktuellesSchema,
        reason: 'meta.schema_version = aktuelle Schema-Version der App',
      );

      // ---- Der nächste Schreibvorgang bricht mitten in der Transaktion ab.
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
      abbruchScharf = true;
      await loesePuzzleUndWeiter(tester, erwartetesTeil: 2);
      // Die laufende App hat den neuen Stand noch im Arbeitsspeicher …
      expect(
        find.text('Sticker 1 · Teil 2 von 3'),
        findsOneWidget,
        reason: 'Die App zeigt das zweite Teil (noch im Arbeitsspeicher)',
      );
      await sitzung1.controller.ausstehendeSpeicherungen;
      await zurueckZumHome(tester);
      // … aber in der Datei steht weiterhin der letzte gute Stand.
      expect(
        await liesStandAusDatei(datei),
        equals(gespeichertGut),
        reason: 'Kein halb geschriebener Stand in der Datei',
      );

      // ---- Taskkill und Neustart ---------------------------------------
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);
      // Die App hat beim Start genau den letzten guten Stand geladen.
      expect(sitzung2.controller.state, equals(gespeichertGut));
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach abgebrochenem Speichern und Neustart',
        erwartet: nachDuellenUndPuzzle,
      );
      await ladeBilder(tester);
      await bildschirmfoto(
        tester,
        'ap37-ap1-abbruch-home-letzter-guter-stand',
      );
      await pruefeBuchSeite(
        tester,
        wo: 'Stickerbuch nach abgebrochenem Speichern',
        erwarteteSlots: const <int>{13},
      );
      await zurueckZumHome(tester);
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 1 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Das zweite Teil ist weg – Rückfall auf den letzten guten Stand',
      );
      expect(find.text('Sticker 1 · Teil 2 von 3'), findsNothing);
      await zurueckZumHome(tester);

      // Gespeicherter Stand nach dem Neustart: der letzte gute, unverfälscht.
      expect(await liesStandAusDatei(datei), equals(gespeichertGut));
      // Die Version ist von dem Abbruch unberührt.
      final (userVersionNach, metaVersionNach) = leseVersionAusDatei(datei);
      expect(userVersionNach, userVersion);
      expect(metaVersionNach, metaVersion);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );

  // ---- Kriterium 3: „Nochmal von vorn“ ---------------------------------------

  testWidgets(
    'AP1-3 (Issue 37) „Nochmal von vorn“: Mit gespeichertem vollem Fortschritt '
    '(14 Puzzles, Silber-Liga mit zwei Siegen, zwei Urkunden, zwei Schatz- und '
    'drei Markt-Sticker, 88 Sterne, 64 Münzen, Klasse 3) das 15. Puzzle per '
    'Touch lösen → Belohnung → „Weiter“ → „Buch voll!“ → „Nochmal von vorn“ → '
    'Sperren-Dialog → Rechenaufgabe bestanden → alles ist zurückgesetzt '
    '(Home, Stickerbuch, Duell) und bleibt es nach einem Neustart',
    (tester) async {
      final datei = dbDatei();

      // Frühere Sitzungen: der Stand (14/15 Welt-Slots) liegt in der Datenbank.
      const stand = ProgressState(
        solvedPuzzles: 14,
        xp: 88,
        schatzSticker: 4,
        marktSticker: 4,
        muenzen: 64,
        duellSiege: 2,
        duellLiga: 2,
        duellUrkunden: 2,
        lernstand: Lernstand(klasse: 3),
      );
      final vorab = DriftProgressStore.datei(datei);
      await vorab.speichern(stand);
      await vorab.schliessen();

      final sitzung1 = await starteAppWieAufDemGeraet(tester, datei);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Start mit gespeichertem Stand',
        erwartet: FortschrittsAnzeige.vonStand(stand),
      );

      // ---- Das 15. Puzzle (15. Slot): Belohnung → „Weiter“ → Feier -----
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 5 · Teil 2 von 3'), findsOneWidget);
      await lostPuzzleDurchTouch(tester, spielVon(tester));
      await erwarteBelohnungsOverlay(tester, erwartetesTeil: 3);
      expect(find.text('Alle Sticker gesammelt!'), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsNothing);
      await tippeWeiter(tester);
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
      expect(find.text('Buch voll!'), findsOneWidget);
      expect(find.text('Du hast alle 15 Sticker gesammelt.'), findsOneWidget);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap37-ap1-reset-buch-voll');

      // ---- „Nochmal von vorn“ – hinter der Erwachsenen-Sperre (Issue 85)
      // Ein Tipp öffnet den Sperren-Dialog und löscht nichts; erst nach
      // bestandener Rechenaufgabe setzt der Knopf alles zurück.
      await sitzung1.controller.ausstehendeSpeicherungen;
      final standVorTipp = sitzung1.controller.state;
      await tester.tap(find.text(BuchVollTexte.nochmalVonVorn).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(SperreKeys.dialog), findsOneWidget);
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(await liesStandAusDatei(datei), standVorTipp,
          reason: 'Ein Tipp allein löscht den gespeicherten Stand nicht');
      await loeseSperre(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(SperreKeys.dialog), findsNothing);
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(
        find.text('Sticker 1 · Teil 0 von 3'),
        findsOneWidget,
        reason: 'Das Puzzle steht wieder am Anfang',
      );
      await sitzung1.controller.ausstehendeSpeicherungen;

      // Sichtbar überall: alles auf Anfang.
      await zurueckZumHome(tester);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach „Nochmal von vorn“',
        erwartet: leereAnzeige,
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap37-ap1-reset-home-leer');
      await pruefeBuchSeite(
        tester,
        wo: 'Stickerbuch nach „Nochmal von vorn“',
        erwarteteSlots: const <int>{},
      );
      await zurueckZumHome(tester);
      // Gespeichert: kein Stand mehr.
      expect(
        await liesStandAusDatei(datei),
        isNull,
        reason: '„Nochmal von vorn“ löscht den gespeicherten Stand',
      );

      // ---- Neustart: immer noch leer -----------------------------------
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await sitzung1.schliessen();

      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach „Nochmal von vorn“ und Neustart',
        erwartet: leereAnzeige,
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap37-ap1-reset-home-nach-neustart');
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 1 · Teil 0 von 3'),
        findsOneWidget,
        reason: 'Auch das Puzzle startet nach dem Neustart leer',
      );
      expect(spielVon(tester).placedCount, 0);
      await zurueckZumHome(tester);
      expect(await sitzung2.store.laden(), isNull);
      // Die Schema-Version der (leeren) Datei bleibt erhalten.
      final (userVersion, _) = leseVersionAusDatei(datei);
      expect(userVersion, greaterThanOrEqualTo(1));
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 10)),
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

/// Die Belohnungen der Rundenenden, wie das Kind sie gelesen hat.
class Gesammelt {
  const Gesammelt({
    required this.schatzXp,
    required this.marktXp,
    required this.marktMuenzen,
  });

  final int schatzXp;
  final int marktXp;
  final int marktMuenzen;
}
