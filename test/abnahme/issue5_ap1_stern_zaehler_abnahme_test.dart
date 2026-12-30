import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3_lib;

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/widgets/badge.dart';
import 'package:lernolino/ui/widgets/bonbon_knopf.dart';
import 'package:lernolino/ui/widgets/karte.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue 5 „Puzzle-Belohnung verspricht ‚+1 Stern, +10 Punkte’,
/// die Zähler bleiben gleich“): Was die Belohnung nennt, erscheint im
/// Stern-Zähler oben – und die Belohnung verspricht nur, was es gibt.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// - A1 „Löscht ein Kind ein Puzzle, ist der Stern-Zähler oben danach genau
///   um 1 höher als vorher.“
/// - A2 „Nach Neuladen der App zeigt der Stern-Zähler weiterhin den erhöhten
///   Stand.“
/// - A3 „Das Belohnungsfenster zeigt nur „+1“ mit Stern; „+10 Punkte“ kommt
///   nirgends mehr vor.“ (A5 – die optische Sauberkeit – prüft der Owner
///   selbst an den Bildschirmfotos des ruhenden Belohnungsfensters; dieser
///   Test misst zusätzlich die Abstände, damit eine Lücke des entfernten
///   Badges nicht unbemerkt bliebe.)
///
/// Gespielt wie ein Kind es erlebt – die echte App-Wurzel aus `main.dart`,
/// alles über den Bildschirm: App öffnen, Karte „Puzzeln“ antippen, alle
/// neun Teile per Touch einlegen, die Belohnung sehen, „Weiter“ drücken,
/// über den Reiter „Spielen“ zurück auf den Home. Die App startet genau wie
/// auf dem Gerät: `main()` lädt den Fortschritt vor `runApp` aus der lokalen
/// SQLite-Datei (`ProgressController.ladenAusStore(DriftProgressStore…)`) und
/// übergibt ihn an `LernolinoApp`; nur der Ablageort ist ein
/// Testverzeichnis.
///
/// - **Neuladen (A2):** App schließen (Widget-Baum weg, Datenbank zu), mit
///   einer frischen Store- und Controller-Instanz auf derselben Datei neu
///   starten – und einmal als Taskkill (nichts wird geschlossen).
/// - Gelesen wird nur, was das Kind sieht: die Zahl der Stern-Pille der
///   Kopfleiste, die Fortschritts-Karte, das Belohnungsfenster. Dazu der
///   gespeicherte Stand – direkt aus der SQLite-Datei (`kinder.xp`,
///   `sticker.anzahl` für `puzzle`), ohne App-Code.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  late Directory tempOrdner;
  final sitzungen = <_Sitzung>[];
  var warnungVorher = false;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_issue5_ap1_');
    // Nach einem Taskkill liest die neue Instanz die Datei neben der noch
    // offenen alten Verbindung – drift warnt nur (kein Fehler).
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

  /// Startet die App wie auf dem Gerät (siehe Dateikopf) in der Zielgröße
  /// [groesse]; der Home-Screen ist sichtbar.
  Future<_Sitzung> starteAppWieAufDemGeraet(
    WidgetTester tester,
    Size groesse,
  ) async {
    final store = DriftProgressStore.datei(dbDatei());
    final controller = await ProgressController.ladenAusStore(store);
    final sitzung = _Sitzung(store: store, controller: controller);
    sitzungen.add(sitzung);
    await starteAppMitStand(tester, groesse, controller);
    return sitzung;
  }

  /// Die Zahl einer Zähler-Pille der Kopfleiste ([asset] = ihre Grafik) –
  /// genau der Text, den das Kind liest.
  int zaehlerOben(WidgetTester tester, String asset, String name) {
    final pille = find.descendant(
      of: find.byType(Kopfleiste),
      matching: find.byWidgetPredicate(
        (w) => w is ZaehlerPille && w.bild == asset,
      ),
    );
    expect(pille, findsOneWidget, reason: '$name-Pille der Kopfleiste');
    return int.parse(tester.widget<ZaehlerPille>(pille).text);
  }

  /// Der Stern-Zähler oben: die Zahl der Stern-Pille der Kopfleiste.
  int sterneOben(WidgetTester tester) =>
      zaehlerOben(tester, BilderbuchAssets.stern, 'Stern');

  int muenzenOben(WidgetTester tester) =>
      zaehlerOben(tester, BilderbuchAssets.muenze, 'Münz');

  /// Der gespeicherte Stand, direkt aus der SQLite-Datei gelesen (ohne
  /// App-Code): (Stern-Zähler `kinder.xp`, gelöste Puzzles
  /// `sticker.anzahl` im Bereich „puzzle“). Ohne Datei: (0, 0).
  (int, int) gespeicherterStand() {
    final datei = dbDatei();
    if (!datei.existsSync()) return (0, 0);
    final db = sqlite3_lib.sqlite3.open(datei.path);
    try {
      final kinder = db.select('SELECT xp FROM kinder');
      final puzzle = db.select(
        "SELECT anzahl FROM sticker WHERE bereich = 'puzzle'",
      );
      return (
        kinder.isEmpty ? 0 : kinder.first['xp'] as int,
        puzzle.isEmpty ? 0 : puzzle.first['anzahl'] as int,
      );
    } finally {
      db.close();
    }
  }

  /// Legt [n] noch fehlende Teile der Reihe nach per Touch in ihr Feld.
  Future<void> legeTeile(WidgetTester tester, PuzzleGame game, int n) async {
    for (var i = 0; i < n; i++) {
      final piece = game.pieces.firstWhere((p) => !p.placed);
      await zieheTeilZuSlot(tester, game, piece.pieceId, piece.pieceId);
    }
  }

  /// Wartet, bis nach „Weiter“ die nächste Runde geladen ist.
  Future<void> warteAufNaechsteRunde(WidgetTester tester) async {
    for (var i = 0; i < 30 && spielVon(tester).session == null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      spielVon(tester).session,
      isNotNull,
      reason: 'Nach „Weiter“ ist das nächste Puzzle geladen',
    );
  }

  /// Wartet den Erfolgsmoment ab (600 ms, dann erscheint das Fenster) und
  /// lässt das Belohnungsfenster zur Ruhe kommen: Konfetti (1,2 s) und
  /// Einblend-Animation der Karte (220 ms, mit Überschwingen) sind ausgelaufen.
  Future<void> warteBisBelohnungRuhig(
    WidgetTester tester,
    PuzzleGame game, {
    required int erwartetesTeil,
  }) async {
    await erwarteBelohnungsOverlay(tester, erwartetesTeil: erwartetesTeil);
    for (var i = 0; i < 80 && game.confetti.activeParticleCount > 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      game.confetti.activeParticleCount,
      0,
      reason: 'Konfetti ist nach spätestens 8 s verklungen',
    );
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// Löst das laufende Puzzle wie ein Kind (neun Teile per Touch) und lässt
  /// das Belohnungsfenster zur Ruhe kommen.
  Future<void> loesePuzzle(
    WidgetTester tester, {
    required int erwartetesTeil,
  }) async {
    final game = spielVon(tester);
    expect(game.session, isNotNull, reason: 'Runde ist geladen');
    await lostPuzzleDurchTouch(tester, game);
    expect(game.placedCount, 9, reason: 'Alle neun Teile sind eingelegt');
    await warteBisBelohnungRuhig(tester, game, erwartetesTeil: erwartetesTeil);
  }

  /// Prüft das Belohnungsfenster (A3, mit Abständen für A5): nur „+1“ mit
  /// Stern, „+10 Punkte“ nirgends – nicht im Fenster, nicht auf dem
  /// Bildschirm, nicht im Vorlese-Satz –, und das Badge steht mittig zwischen
  /// der Zeile und „Weiter“ mit den Abständen aus `app_theme.dart` (keine
  /// Lücke, nichts verschoben).
  Future<void> pruefeBelohnungsfenster(
    WidgetTester tester, {
    required Size groesse,
    required int sterneNach,
  }) async {
    final mass = '${groesse.width.toInt()}×${groesse.height.toInt()} dp';
    final fenster = find.byType(PuzzleBelohnung);
    expect(fenster, findsOneWidget, reason: 'Belohnungsfenster sichtbar');
    expect(
      find.text(PuzzleBelohnungTexte.titel),
      findsOneWidget,
      reason: 'Titel „Super gemacht!“',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: '$mass: Im Belohnungsfenster überläuft nichts',
    );

    // Nur „+1“ mit Stern: genau ein Badge im Fenster, Text „+1“, den Stern
    // aus assets/ui/ sichtbar im Badge.
    final badges = find.descendant(
      of: fenster,
      matching: find.byType(BilderbuchBadge),
    );
    expect(badges, findsOneWidget, reason: 'Genau ein Badge im Fenster');
    final badge = tester.widget<BilderbuchBadge>(badges);
    expect(badge.text, '+1', reason: 'Das Badge heißt „+1“');
    expect(badge.bild, BilderbuchAssets.stern, reason: 'Das Badge zeigt den Stern');
    expect(
      find.descendant(of: fenster, matching: find.text('+1')),
      findsOneWidget,
      reason: '„+1“ steht im Fenster',
    );
    expect(
      find.descendant(
        of: badges,
        matching: bildMitAsset(BilderbuchAssets.stern),
      ),
      findsOneWidget,
      reason: 'Der Stern ist im Badge „+1“ sichtbar',
    );

    // „+10 Punkte“ kommt nirgends mehr vor: nicht im Fenster, nicht auf dem
    // Bildschirm, nicht im Satz, den die App vorliest.
    expect(
      find.text('+10 Punkte'),
      findsNothing,
      reason: '$mass: „+10 Punkte“ steht nicht mehr auf dem Bildschirm',
    );
    expect(
      find.textContaining('+10'),
      findsNothing,
      reason: '$mass: Kein „+10“ irgendeiner Art auf dem Bildschirm',
    );
    expect(
      find.descendant(
        of: fenster,
        matching: find.textContaining('Punkte'),
      ),
      findsNothing,
      reason: '$mass: Das Belohnungsfenster nennt keine Punkte',
    );
    expect(
      tester.widget<PuzzleBelohnung>(fenster).vorleseText,
      isNot(contains('Punkte')),
      reason: 'Auch der Vorlese-Satz der Belohnung nennt keine Punkte',
    );

    // Was die Belohnung nennt, steht im Zähler oben.
    expect(
      sterneOben(tester),
      sterneNach,
      reason: '$mass: Die Stern-Pille zeigt $sterneNach – das „+1“ der '
          'Belohnung ist im Zähler oben angekommen',
    );

    // Keine Lücke, nichts verschoben: Das Badge „+1“ steht allein und mittig
    // zwischen der Zeile („Noch N Puzzles …“/„Sticker komplett!“) und dem
    // Knopf „Weiter“, mit den Abständen aus app_theme (belohnungBadgeOben /
    // belohnungBadgeUnten); die Karte behält ihre Entwurfsbreite.
    final skala = tester
        .widget<BilderbuchSkala>(find.byType(BilderbuchSkala).first)
        .faktor;
    final karte = find.descendant(
      of: fenster,
      matching: find.byType(BilderbuchKarte),
    );
    expect(karte, findsOneWidget, reason: 'Weiße Karte der Belohnung');
    final karteRect = tester.getRect(karte);
    final badgeRect = tester.getRect(badges);
    final belohnung = tester.widget<PuzzleBelohnung>(fenster);
    final zeile = find.descendant(
      of: fenster,
      matching: find.text(
        PuzzleBelohnungTexte.zeile(
          belohnung.teile,
          von: belohnung.von,
          buchVoll: belohnung.buchVoll,
        ),
      ),
    );
    expect(zeile, findsOneWidget, reason: 'Zeile unter den Teile-Balken');
    final zeileRect = tester.getRect(zeile);
    final weiter = find.descendant(
      of: fenster,
      matching: find.byType(BonbonKnopf),
    );
    expect(weiter, findsOneWidget, reason: 'Knopf „Weiter“');
    final weiterRect = tester.getRect(weiter);

    expect(
      karteRect.width,
      closeTo(groesse.width - 2 * BilderbuchMasse.belohnungSeiten * skala, 1),
      reason: '$mass: Die Karte hat ihre Entwurfsbreite (nicht '
          'zusammengeschrumpft)',
    );
    expect(
      (badgeRect.center.dx - karteRect.center.dx).abs(),
      lessThanOrEqualTo(1),
      reason: '$mass: „+1“ mit Stern steht mittig in der Karte',
    );
    expect(
      badgeRect.top - zeileRect.bottom,
      closeTo(BilderbuchMasse.belohnungBadgeOben * skala, 1),
      reason: '$mass: Abstand Zeile → „+1“ ist belohnungBadgeOben – keine '
          'Lücke, wo das „+10 Punkte“-Badge war',
    );
    expect(
      weiterRect.top - badgeRect.bottom,
      closeTo(BilderbuchMasse.belohnungBadgeUnten * skala, 1),
      reason: '$mass: Abstand „+1“ → „Weiter“ ist belohnungBadgeUnten',
    );
    expect(
      badgeRect.height,
      closeTo(BilderbuchMasse.badgeHoehe * skala, 1),
      reason: '$mass: Das Badge hat die Badge-Höhe aus app_theme',
    );
    expect(karteRect.left, greaterThanOrEqualTo(0));
    expect(karteRect.right, lessThanOrEqualTo(groesse.width));
    expect(karteRect.top, greaterThanOrEqualTo(0));
    expect(
      karteRect.bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(UntereNavigation)).top),
      reason: '$mass: Die Karte endet über der unteren Navigation',
    );
  }

  // ---- A1: Stern-Zähler nach dem Lösen genau um 1 höher ---------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP1-A1 ($name dp, frischer Start, echte App): Puzzle per Touch lösen → '
      'Stern-Zähler oben genau um 1 höher (0 → 1) – schon im Erfolgsmoment, in '
      'der Belohnung und nach „Weiter“; zweites Puzzle → 2; am Home steht 2, '
      'Münzen unverändert, gespeichert ist 2',
      (tester) async {
        final sitzung = await starteAppWieAufDemGeraet(tester, groesse);
        expect(sterneOben(tester), 0, reason: 'Frischer Start: 0 Sterne');
        final muenzenVorher = muenzenOben(tester);
        expect(
          muenzenVorher,
          ProgressState.startMuenzen,
          reason: 'Frischer Start: gefüllter Münz-Beutel',
        );

        await oeffnePuzzle(tester);
        expect(sterneOben(tester), 0, reason: 'Im Puzzle vor dem Lösen: 0');
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

        // Acht Teile: noch kein Stern.
        final game = spielVon(tester);
        await legeTeile(tester, game, 8);
        expect(game.placedCount, 8);
        expect(
          sterneOben(tester),
          0,
          reason: 'Mit acht eingelegten Teilen gibt es noch keinen Stern',
        );

        // Das neunte Teil löst das Puzzle: Erfolgsmoment (Konfetti), 600 ms
        // später die Belohnung.
        final rest = game.pieces.firstWhere((p) => !p.placed);
        await zieheTeilZuSlot(tester, game, rest.pieceId, rest.pieceId);
        expect(game.phase.value, RoundPhase.celebrating);
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          sterneOben(tester),
          1,
          reason: 'Direkt nach dem Lösen (Erfolgsmoment) steht 1 oben',
        );

        await warteBisBelohnungRuhig(tester, game, erwartetesTeil: 1);
        await ladeBilder(tester);
        await pruefeBelohnungsfenster(tester, groesse: groesse, sterneNach: 1);
        expect(
          muenzenOben(tester),
          muenzenVorher,
          reason: 'Die Münzen bleiben – die Belohnung nennt nur den Stern',
        );

        // „Weiter“ lädt das nächste Puzzle – der Stern bleibt oben.
        await tippeWeiter(tester);
        await warteAufNaechsteRunde(tester);
        expect(
          find.text('Super gemacht!'),
          findsNothing,
          reason: 'Belohnung ist nach „Weiter“ weg',
        );
        expect(
          find.text('Sticker 1 · Teil 1 von 3'),
          findsOneWidget,
          reason: 'Fortschritts-Karte zeigt das erste Teil',
        );
        expect(sterneOben(tester), 1, reason: 'Nach „Weiter“: weiterhin 1');

        // Zweites Puzzle: wieder genau +1 → 2 (und die Belohnung sagt
        // wieder nur „+1“).
        await loesePuzzle(tester, erwartetesTeil: 2);
        await pruefeBelohnungsfenster(tester, groesse: groesse, sterneNach: 2);
        await tippeWeiter(tester);
        await warteAufNaechsteRunde(tester);
        expect(sterneOben(tester), 2, reason: 'Nach dem zweiten „Weiter“: 2');

        // Reiter „Spielen“ → Home: der Stern-Zähler zeigt 2.
        await zurueckZumHome(tester);
        erwarteKopfleiste(
          tester,
          wo: 'Home nach zwei Puzzles',
          sterne: 2,
          muenzen: muenzenVorher,
        );
        expect(
          find.descendant(
            of: find.byKey(homePuzzle),
            matching: find.text('2 / ${ProgressState.totalPuzzles}'),
          ),
          findsOneWidget,
          reason: 'Karte „Puzzeln“ zählt 2 / 15',
        );
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap1-00-home-zwei-puzzle-$name');

        // Gespeichert (direkt aus der SQLite-Datei): 2 Sterne, 2 Puzzles.
        await sitzung.controller.ausstehendeSpeicherungen;
        expect(
          gespeicherterStand(),
          (2, 2),
          reason: 'In der Fortschrittsdatei stehen 2 Sterne und 2 Puzzles',
        );
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }

  // ---- A3: Belohnungsfenster zeigt nur „+1“ mit Stern ----------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP1-A3 ($name dp, echte App): Belohnungsfenster zeigt nur „+1“ mit Stern '
      '– „+10 Punkte“ steht nirgends (Fenster, Bildschirm, Vorlese-Satz); '
      '„+1“ steht mittig ohne Lücke zwischen Zeile und „Weiter“',
      (tester) async {
        await starteAppWieAufDemGeraet(tester, groesse);
        await oeffnePuzzle(tester);
        await loesePuzzle(tester, erwartetesTeil: 1);

        // Bildschirmfoto des ruhenden Belohnungsfensters für den Owner
        // (A5, kein Kriterium) – vor den Prüfungen, damit es auch bei einem
        // abweichenden Stand entsteht.
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap1-00a-puzzle-geschafft-$name');

        await pruefeBelohnungsfenster(tester, groesse: groesse, sterneNach: 1);
        expect(find.text('Noch 2 Puzzles bis zum Sticker!'), findsOneWidget);

        // Auch beim dritten Teil („Sticker komplett!“) bleibt es bei „+1“.
        await tippeWeiter(tester);
        await warteAufNaechsteRunde(tester);
        await loesePuzzle(tester, erwartetesTeil: 2);
        await pruefeBelohnungsfenster(tester, groesse: groesse, sterneNach: 2);
        await tippeWeiter(tester);
        await warteAufNaechsteRunde(tester);
        await loesePuzzle(tester, erwartetesTeil: 3);
        await pruefeBelohnungsfenster(tester, groesse: groesse, sterneNach: 3);
        expect(find.text('Sticker komplett!'), findsOneWidget);
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }

  test(
    'AP1-A3 (Wachtest): In keiner Dart-Datei der App steht „10 Punkte“ als '
    'Text – kein Badge und keine Ansage verspricht Punkte',
    () {
      final treffer = <String>[];
      for (final datei in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>()) {
        if (!datei.path.endsWith('.dart')) continue;
        final code = _ohneKommentare(datei.readAsStringSync());
        // Zeichenketten-Literale (einfach, doppelt, roh), die „10 Punkte“
        // enthalten – Kommentare zählen nicht.
        if (RegExp(
          r'''['"][^'"\n]*\+?10 Punkte[^'"\n]*['"]''',
        ).hasMatch(code)) {
          treffer.add(datei.path);
        }
      }
      expect(
        treffer,
        isEmpty,
        reason: '„+10 Punkte“ darf nirgends mehr als Text vorkommen: $treffer',
      );
    },
  );

  // ---- A2: Der erhöhte Stand überlebt das Neuladen der App -----------------

  testWidgets(
    'AP1-A2 (800x1280 dp, echte App): Zwei Puzzles gelöst (Stern-Zähler 2) → '
    'App schließen und neu laden → Stern-Zähler zeigt weiter 2 (Home, Puzzle, '
    'Fortschritts-Karte), gespeichert ist 2; drittes Puzzle → 3; Taskkill und '
    'Neuladen → 3',
    (tester) async {
      // ---- Sitzung 1: zwei Puzzles -----------------------------------
      final sitzung1 = await starteAppWieAufDemGeraet(tester, grossGeraet);
      expect(sterneOben(tester), 0, reason: 'Frischer Start: 0 Sterne');
      await oeffnePuzzle(tester);
      await loesePuzzle(tester, erwartetesTeil: 1);
      expect(sterneOben(tester), 1);
      await tippeWeiter(tester);
      await warteAufNaechsteRunde(tester);
      await loesePuzzle(tester, erwartetesTeil: 2);
      expect(sterneOben(tester), 2, reason: 'Zweites Puzzle: 2 Sterne');
      await tippeWeiter(tester);
      await warteAufNaechsteRunde(tester);
      await zurueckZumHome(tester);
      erwarteKopfleiste(
        tester,
        wo: 'Vor dem Neuladen – Home',
        sterne: 2,
        muenzen: ProgressState.startMuenzen,
      );
      await sitzung1.controller.ausstehendeSpeicherungen;
      expect(
        gespeicherterStand(),
        (2, 2),
        reason: 'Vor dem Schließen sind 2 Sterne gespeichert',
      );

      // ---- App schließen (Datenbank zu) und neu laden ------------------
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await sitzung1.schliessen();

      final sitzung2 = await starteAppWieAufDemGeraet(tester, grossGeraet);
      erwarteKopfleiste(
        tester,
        wo: 'Nach dem Neuladen – Home',
        sterne: 2,
        muenzen: ProgressState.startMuenzen,
      );
      expect(
        gespeicherterStand(),
        (2, 2),
        reason: 'Das Neuladen hat den Stand nicht verändert',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap1-00-puzzle-neuladen-home-800x1280');
      await oeffnePuzzle(tester);
      expect(
        sterneOben(tester),
        2,
        reason: 'Nach dem Neuladen zeigt das Puzzle weiter 2 Sterne',
      );
      expect(
        find.text('Sticker 1 · Teil 2 von 3'),
        findsOneWidget,
        reason: 'Die Fortschritts-Karte kennt die zwei Teile weiter',
      );

      // ---- Drittes Puzzle: 2 → 3 ----------------------------------------
      await loesePuzzle(tester, erwartetesTeil: 3);
      expect(sterneOben(tester), 3, reason: 'Drittes Puzzle nach dem '
          'Neuladen: genau +1 → 3');
      await pruefeBelohnungsfenster(
        tester,
        groesse: grossGeraet,
        sterneNach: 3,
      );
      await tippeWeiter(tester);
      await warteAufNaechsteRunde(tester);
      expect(
        find.text('Sticker 2 · Teil 0 von 3'),
        findsOneWidget,
        reason: 'Nach dem dritten Teil beginnt Sticker 2',
      );
      await zurueckZumHome(tester);
      erwarteKopfleiste(
        tester,
        wo: 'Vor dem Taskkill – Home',
        sterne: 3,
        muenzen: ProgressState.startMuenzen,
      );
      await sitzung2.controller.ausstehendeSpeicherungen;
      expect(gespeicherterStand(), (3, 3));

      // ---- Taskkill: nichts wird geschlossen; neuer Prozess auf derselben
      // Datei.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      await starteAppWieAufDemGeraet(tester, grossGeraet);
      erwarteKopfleiste(
        tester,
        wo: 'Nach Taskkill und Neuladen – Home',
        sterne: 3,
        muenzen: ProgressState.startMuenzen,
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap1-00-puzzle-taskkill-home-800x1280');
      await oeffnePuzzle(tester);
      expect(
        sterneOben(tester),
        3,
        reason: 'Auch nach dem Taskkill zeigt das Puzzle weiter 3 Sterne',
      );
      expect(find.text('Sticker 2 · Teil 0 von 3'), findsOneWidget);
      expect(gespeicherterStand(), (3, 3));
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}

/// Eine App-Sitzung wie auf dem Gerät: Fortschritt vor `runApp` aus der
/// SQLite-Datei geladen (`ProgressController.ladenAusStore`), Wurzel
/// `LernolinoApp(progressController: …)`.
class _Sitzung {
  _Sitzung({required this.store, required this.controller});

  final DriftProgressStore store;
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

/// Quelltext ohne Zeilen- und Blockkommentare.
String _ohneKommentare(String quelle) {
  final ohneBlock = quelle.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  final zeilen = <String>[];
  for (final zeile in ohneBlock.split('\n')) {
    final pos = zeile.indexOf('//');
    zeilen.add(pos == -1 ? zeile : zeile.substring(0, pos));
  }
  return zeilen.join('\n');
}
