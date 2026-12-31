import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;

import '../golden/golden_helfer.dart';
import '../progress/fortschritt_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP1 (Issue „Puzzle löscht Fortschritt“) – Puzzle lösen ohne
/// Fortschrittsverlust. Akzeptanzkriterien der Spezifikation:
///
/// 1. „Löst ein Kind ein Puzzle, bleiben XP, Münzen, Liga, Urkunden, Schatz-
///    und Markt-Sticker sowie die Klasse unverändert; nur der Puzzle-
///    Fortschritt (und der direkt davon abhängige Sticker) ändert sich.“
/// 2. „Der Abnahmetest spielt den Ablauf durch: erst Mathe-Belohnungen (Liga,
///    Sticker, Klasse) sammeln, dann ein Puzzle lösen → alle bisherigen Werte
///    sind erhalten.“
///
/// Gespielt wie ein Kind es erlebt – die echte App-Wurzel aus `main.dart`,
/// alles über den Bildschirm: App öffnen, Karte „Rechen-Duell“ dreimal
/// gewinnen (Liga-Aufstieg mit Urkunde), eine Runde Schatzsuche (Schatz-
/// Sticker) und eine Runde Mathe-Markt (Markt-Sticker, Münzen) spielen –
/// zwischendurch steigt die Klasse (Stufe) –, dann auf dem Home den Stand
/// ablesen (Stufe, Sterne, Münzen, Karten-Zähler), im Stickerbuch die
/// Sticker ansehen, das Puzzle öffnen, alle neun Teile per Touch einlegen,
/// die Belohnung sehen, „Weiter“ drücken und wieder Home, Stickerbuch und
/// Duell ansehen: alles Unpuzzle-Fortschrittliche steht noch da.
///
/// Geprüft wird am Sichtbaren (Kopfleisten-Pillen, Karten-Zähler, Reiter-
/// Zähler des Stickerbuchs, Liga-Band des Duells, Fortschritts-Karte und
/// Belohnung des Puzzles) und am gespeicherten Fortschritt (Controller der
/// App, Feld für Feld über `expectErhalten`).
///
/// Seit Issue 5 (PR #22) gilt für die XP eine Präzisierung: Ein gelöstes
/// Puzzle gibt genau 1 Stern – so wie die Belohnung „+1“ mit Stern es sagt –
/// und der Stern-Zähler oben (`xp`) zählt damit um 1 hoch. „XP unverändert“
/// der alten Spezifikation heißt seitdem: XP steigen um genau 1, nichts
/// anderes an ihnen; alle übrigen Felder bleiben wie zuvor unverändert.
///
/// Kriterium 1 nutzt zusätzlich einen voll vorbelegten Stand (jedes Feld auf
/// einem Nicht-Default-Wert, auch `duellSiege`), damit ein Verlust jedes
/// einzelnen Feldes auffällt – der Sammel-Ablauf aus Kriterium 2 endet z. B.
/// mit null Duell-Siegen (nach dem Aufstieg wird von vorn gezählt), ein
/// Verlust dieses Feldes wäre dort unsichtbar.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Feste Startwerte der Test-Seams (Aufgaben der drei Mathe-Spiele stehen
  /// damit in jedem Lauf gleich; gerechnet wird vom Bildschirm).
  const seed = 42;

  Finder key(String id) => find.byKey(ValueKey<String>(id));

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (nur für die Bildschirmfotos).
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

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// dem Fortschritt [controller] – leerer Start oder vorbelegt – und festen
  /// Seeds; der Home-Screen ist sichtbar.
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse,
    ProgressController controller,
  ) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        progressController: controller,
        schatzSeed: seed,
        marktSeed: seed,
        duellSeed: seed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(LernolinoApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  /// Wartet, bis [verschwunden] nicht mehr im Baum steht (Routenwechsel).
  Future<void> warteBisWeg(WidgetTester tester, Finder verschwunden) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 400));
      if (verschwunden.evaluate().isEmpty) break;
    }
    expect(
      verschwunden,
      findsNothing,
      reason: 'Der Screen muss nach „Fertig“/„Zurück“ geschlossen sein.',
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  // ---- Sichtbarer Fortschritt ------------------------------------------------

  /// Die sichtbare Kopfleiste (nur der eingeblendete Bereich der App-Shell
  /// bzw. der offene Screen) mit ihren Pillen: „Stufe N“, Sterne (XP), Münzen.
  void erwarteKopfleiste(
    WidgetTester tester, {
    required String wo,
    String? stufe,
    int? sterne,
    int? muenzen,
    String? titel,
  }) {
    final kopf = find.byType(Kopfleiste);
    expect(kopf, findsOneWidget, reason: '$wo: Kopfleiste fehlt');
    if (titel != null) {
      expect(
        find.descendant(of: kopf, matching: find.text(titel)),
        findsOneWidget,
        reason: '$wo: Titel „$titel“ der Kopfleiste',
      );
    }
    if (stufe != null) {
      expect(
        find.descendant(of: kopf, matching: find.text('Stufe $stufe')),
        findsOneWidget,
        reason: '$wo: Die Stufen-Pille zeigt „Stufe $stufe“ (Klasse $stufe)',
      );
    }
    if (sterne != null) {
      expect(
        find.descendant(of: kopf, matching: find.text('$sterne')),
        findsOneWidget,
        reason: '$wo: Die Stern-Pille zeigt $sterne Sterne (XP)',
      );
    }
    if (muenzen != null) {
      expect(
        find.descendant(of: kopf, matching: find.text('$muenzen')),
        findsOneWidget,
        reason: '$wo: Die Münz-Pille zeigt $muenzen Münzen',
      );
    }
  }

  /// Die Zähler-Pillen der vier Spielkarten auf dem Home-Screen („N / M“).
  void erwarteHomeKarten(
    WidgetTester tester, {
    required String wo,
    required int puzzle,
    required int schaetze,
    required int markt,
    required int urkunden,
  }) {
    expect(find.byType(HomeScreen), findsOneWidget, reason: '$wo: Home');
    for (final (karte, text) in <(Key, String)>[
      (homePuzzle, '$puzzle / ${ProgressState.totalPuzzles}'),
      (homeSchatzsuche, '$schaetze / ${ProgressState.schatzStickerCount}'),
      (homeMarkt, '$markt / ${ProgressState.marktStickerCount}'),
      (homeDuell, '$urkunden / ${ProgressState.duellUrkundenCount}'),
    ]) {
      expect(
        find.descendant(of: find.byKey(karte), matching: find.text(text)),
        findsOneWidget,
        reason: '$wo: Zähler der Karte $karte muss „$text“ zeigen',
      );
    }
  }

  /// Öffnet das 15-Slot-Welt-Stickerbuch über die untere Navigation und prüft
  /// die freigeschalteten Slots (0..14) sowie den Fortschritts-Zähler.
  Future<void> oeffneBuchUndPruefeWeltSlots(
    WidgetTester tester, {
    required String wo,
    required int puzzle,
    required int schaetze,
    required int markt,
    required int urkunden,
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
      reason: '$wo: Das Stickerbuch ist geöffnet',
    );
    expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
    final erwartet = welten.StickerKatalog.abgeleiteteSlots(
      completedPuzzles: puzzle,
      schatzSticker: schaetze,
      marktSticker: markt,
      duellUrkunden: urkunden,
    ).toSet();
    expect(
      tester
          .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
          .properties
          .label,
      '${erwartet.length} von 15 Stickern',
      reason: '$wo: Fortschritt im 15-Slot-Stickerbuch',
    );
    for (var i = 0; i < 15; i++) {
      final slot = find.byKey(StickerbuchKeys.slot(i));
      if (erwartet.contains(i)) {
        expect(
          find.descendant(of: slot, matching: find.byType(Image)),
          findsOneWidget,
          reason: '$wo: Slot $i muss freigeschaltet sein',
        );
      } else {
        expect(
          find.descendant(of: slot, matching: find.byIcon(Icons.lock_rounded)),
          findsOneWidget,
          reason: '$wo: Slot $i muss gesperrt sein',
        );
      }
    }
  }

  /// Zurück zum Home über den Reiter „Spielen“ der unteren Navigation.
  Future<void> zurueckZumHome(WidgetTester tester) async {
    expect(
      find.byKey(navSpielen).hitTestable(),
      findsOneWidget,
      reason: 'Reiter „Spielen“ der unteren Navigation',
    );
    await tester.tap(find.byKey(navSpielen).hitTestable());
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  // ---- Rechen-Duell ----------------------------------------------------------

  Finder duell() => find.byType(DuellScreen);
  Finder imDuell(Finder matching) =>
      find.descendant(of: duell(), matching: matching);
  Finder duellSpruch() => imDuell(find.byKey(DuellKeys.spruch));
  Finder duellZauberspruch() => imDuell(find.byKey(DuellKeys.zauberspruch));
  Finder duellLigaBand() => imDuell(key('duell-liga'));
  Finder duellRundenEnde() => imDuell(key('duell-rundenende'));
  Finder blaseTouch(int i) => imDuell(key('touch-antwort-duell-$i'));
  Finder blase(int i) => imDuell(find.byKey(DuellKeys.antwort(i)));

  /// Öffnet das Duell wie ein Kind: Karte „Rechen-Duell“ auf dem Home.
  Future<void> oeffneDuell(WidgetTester tester) async {
    final einstieg = find.byKey(homeDuell).hitTestable();
    expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Rechen-Duell“');
    await tester.tap(einstieg);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(
      duell().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Rechen-Duell“ muss das Duell öffnen.',
    );
    expect(duellSpruch(), findsOneWidget, reason: 'Der erste Zauberspruch');
  }

  /// Löst den Spruch wie ein Kind: lesen und selbst ausrechnen (Klasse 1
  /// und 2 stellen „a + b“/„a − b“; die übrigen Formen für Klasse 3/4).
  int rechneDuell(String spruch) {
    final m = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$').firstMatch(spruch);
    if (m != null) {
      final a = int.parse(m.group(1)!);
      final b = int.parse(m.group(3)!);
      return switch (m.group(2)) {
        '+' => a + b,
        '−' => a - b,
        '×' => a * b,
        _ => a ~/ b,
      };
    }
    var t = RegExp(r'^Der Drache findet (\d+) Münzen zu seinen (\d+)\.$')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) + int.parse(t.group(2)!);
    t = RegExp(r'^Von (\d+) Sternen am Himmel verschwinden (\d+)\.$')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
    t = RegExp(r'^Anna hat (\d+) Tüten mit je (\d+) Äpfeln\.$')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
    t = RegExp(r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\.$')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
    t = RegExp(r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\.$')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
    fail('Unbekannter Spruch auf dem Band: „$spruch“');
  }

  String duellSpruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(of: duellZauberspruch(), matching: find.byType(Text)),
      )
      .data!;

  /// Antwort-Blasen mit ihrer Zahl: (Index, Zahl) in Reihenfolge.
  List<(int, int)> blasen(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final b = blase(i);
      if (b.evaluate().isEmpty) break;
      final text = tester
          .widgetList<Text>(find.descendant(of: b, matching: find.byType(Text)))
          .map((t) => t.data ?? '')
          .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
      if (text.isEmpty) break;
      liste.add((i, int.parse(text)));
    }
    return liste;
  }

  /// Löst die Aufgabe wie ein Kind und lässt das kurze Feiern verstreichen.
  Future<void> loeseDuellFrage(WidgetTester tester) async {
    final ergebnis = rechneDuell(duellSpruchVon(tester));
    final blaseMit = blasen(tester).where((b) => b.$2 == ergebnis).toList();
    expect(
      blaseMit,
      hasLength(1),
      reason:
          'Die Antwort $ergebnis muss als Blase wählbar sein – Blasen: '
          '${blasen(tester).map((b) => b.$2).toList()}',
    );
    await tester.tap(blaseTouch(blaseMit.single.$1).hitTestable());
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 1480));
  }

  /// Spielt das laufende Duell bis zum Rundenende (fünf Sterne fürs Kind).
  Future<void> gewinneDuell(WidgetTester tester) async {
    var schutz = 0;
    while (duellRundenEnde().evaluate().isEmpty) {
      await loeseDuellFrage(tester);
      if (++schutz > 12) fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.text('Duell gewonnen!'),
      findsOneWidget,
      reason: 'Das Kind gewinnt das Duell (fünf Sterne)',
    );
  }

  /// „Nochmal“: frisches Duell über den gleichnamigen Knopf des Rundenendes.
  Future<void> duellNochmal(WidgetTester tester) async {
    await tester.tap(find.byKey(DuellKeys.nochmal));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    for (var i = 0; i < 8; i++) {
      if (duell().evaluate().length == 1) break;
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(
      duell(),
      findsOneWidget,
      reason: 'Nach „Nochmal“ läuft genau ein Duell',
    );
    expect(duellSpruch(), findsOneWidget, reason: 'Die nächste Aufgabe steht');
    expect(duellRundenEnde(), findsNothing);
  }

  /// „Fertig“: zurück zum Home-Screen.
  Future<void> duellFertig(WidgetTester tester) async {
    expect(
      find.byKey(DuellKeys.fertig).hitTestable(),
      findsOneWidget,
      reason: 'Knopf „Fertig“ des Rundenendes',
    );
    await tester.tap(find.byKey(DuellKeys.fertig).hitTestable());
    await warteBisWeg(tester, duell());
    erwarteHomeScreen(tester);
  }

  /// Öffnet das Duell nur, um das Liga-Band zu lesen, und geht zurück.
  Future<String> liesLigaBand(WidgetTester tester) async {
    await oeffneDuell(tester);
    expect(duellLigaBand(), findsOneWidget, reason: 'Liga-Band des Duells');
    final text = tester
        .widget<Text>(
          find.descendant(of: duellLigaBand(), matching: find.byType(Text)),
        )
        .data!;
    expect(
      imDuell(key('touch-zurueck')).hitTestable(),
      findsOneWidget,
      reason: 'Zurück-Knopf des Duells',
    );
    await tester.tap(imDuell(key('touch-zurueck')).hitTestable());
    await warteBisWeg(tester, duell());
    erwarteHomeScreen(tester);
    return text;
  }

  // ---- Schatzsuche -----------------------------------------------------------

  Finder schatz() => find.byType(SchatzsucheScreen);
  Finder imSchatz(Finder matching) =>
      find.descendant(of: schatz(), matching: matching);
  Finder zauberspruch() => imSchatz(find.byKey(SchatzKeys.zauberspruch));
  Finder kristallTouch(int i) => imSchatz(key('touch-antwort-$i'));
  Finder schatzRundenEnde() => imSchatz(key('schatz-rundenende'));

  /// Die laufende Runde hinter dem GameWidget (nur zum Lenken: welcher
  /// Kristall richtig ist, wenn das Band keinen ±-Spruch zeigt).
  SchatzRunde schatzRundeVon(WidgetTester tester) =>
      (tester
                  .widget<GameWidget>(
                    imSchatz(find.byWidgetPredicate((w) => w is GameWidget)),
                  )
                  .game!
              as SchatzWelt)
          .runde;

  String zauberspruchVon(WidgetTester tester) => tester
      .widget<Text>(
        find.descendant(of: zauberspruch(), matching: find.byType(Text)),
      )
      .data!;

  /// Rechnet den Zauberspruch vom Band („7 + 8“, „13 − 5“).
  int rechneSchatz(WidgetTester tester) {
    final text = zauberspruchVon(tester);
    final m = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$').firstMatch(text);
    if (m == null) return schatzRundeVon(tester).aufgabe!.antwort;
    final a = int.parse(m.group(1)!);
    final b = int.parse(m.group(3)!);
    return m.group(2) == '+' ? a + b : a - b;
  }

  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    final einstieg = find.byKey(homeSchatzsuche).hitTestable();
    expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Schatzsuche“');
    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      schatz().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Schatzsuche“ muss die Schatzsuche öffnen.',
    );
    expect(zauberspruch(), findsOneWidget, reason: 'Der erste Zauberspruch');
    // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad): bis
    // der erste Antwort-Kristall greifbar ist.
    for (
      var i = 0;
      i < 30 && kristallTouch(0).hitTestable().evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      kristallTouch(0).hitTestable(),
      findsOneWidget,
      reason: 'Der erste Antwort-Kristall ist greifbar.',
    );
  }

  /// Spielt eine Station wie ein Kind: Aufgabe ausrechnen, den richtigen
  /// Kristall antippen, den Lauf zur nächsten Truhe verstreichen lassen.
  Future<void> loeseStation(WidgetTester tester) async {
    final antwort = rechneSchatz(tester);
    final optionen = schatzRundeVon(tester).aufgabe!.optionen;
    final index = optionen.indexOf(antwort);
    expect(
      index,
      greaterThanOrEqualTo(0),
      reason: 'Das Ergebnis $antwort muss auf einem Kristall stehen.',
    );
    expect(
      kristallTouch(index).hitTestable(),
      findsOneWidget,
      reason: 'Antwort-Kristall $index muss sichtbar sein.',
    );
    await tester.tap(kristallTouch(index));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// Spielt die Runde zu Ende (alle Truhen) und kehrt über „Fertig“ zum
  /// Home zurück – die Rundenbelohnung (XP, Schatz-Sticker) ist kassiert.
  Future<void> spieleSchatzrunde(WidgetTester tester) async {
    var truhen = 0;
    for (var i = 0; i < 14 && schatzRundenEnde().evaluate().isEmpty; i++) {
      // Das Band trägt den Key am Aufgabentext, über dem das gefärbte
      // Rechenzeichen liegt – daher ohne `hitTestable` geprüft.
      expect(
        zauberspruch(),
        findsOneWidget,
        reason:
            'Die nächste Aufgabe steht als Zauberspruch auf dem Band '
            '(Truhe ${truhen + 1}).',
      );
      expect(
        kristallTouch(0).hitTestable(),
        findsOneWidget,
        reason: 'Die Antwort-Kristalle sind greifbar.',
      );
      await loeseStation(tester);
      truhen++;
      await tester.pump(const Duration(milliseconds: 1600));
    }
    expect(truhen, greaterThanOrEqualTo(4), reason: 'Eine Runde mit Truhen');
    expect(
      schatzRundenEnde().hitTestable(),
      findsOneWidget,
      reason: 'Rundenende nach der letzten Truhe',
    );
    // Seit AP9 (Entwurf 09_rundenende) heißt das gemeinsame Rundenende
    // „Runde geschafft!“; der frühere Titel „Schatz gehoben!“ ist entfallen.
    expect(find.text('Runde geschafft!'), findsOneWidget);
    expect(find.text('Schatz gehoben!'), findsNothing);
    await tester.tap(key('schatz-fertig').hitTestable());
    await warteBisWeg(tester, schatz());
    erwarteHomeScreen(tester);
  }

  // ---- Mathe-Markt -----------------------------------------------------------

  Finder markt() => find.byType(MarktScreen);
  Finder imMarkt(Finder matching) =>
      find.descendant(of: markt(), matching: matching);
  Finder marktSpruch() => imMarkt(find.byKey(MarktKeys.spruch));
  Finder marktAntwort(int i) => imMarkt(find.byKey(MarktKeys.antwort(i)));
  Finder marktRundenEnde() => imMarkt(key('markt-rundenende'));

  final preisMuster = RegExp(r'^(\d+) €$');
  final zahlMuster = RegExp(r'^(\d+)$');
  final stueckMuster = RegExp(r'^markt-(muenze|schein)-(\d+)$');
  final wareKeyMuster = RegExp(r'^markt-ware-(\d+)-(.+)$');
  final kundenSatz = RegExp(
    r'^Ich nehme (\S+) (.+?) und (\S+) (.+?)\. Wie viel kostet das\?$',
  );
  final wechselSatz = RegExp(
    r'^Ich nehme (\S+) (.+?) und zahle mit (\d+) €\. Wie viel Wechselgeld bekomme ich\?$',
  );
  /// Schritt 2 des Stapel-Vergleichs (Issue #7): steht erst nach der Wahl
  /// des größeren Stapels.
  final vergleichSatz = RegExp(r'^Wie viele mehr\?$');
  /// Schritt 1 des Stapel-Vergleichs (Issue #7): nur die Stapel-Frage, keine
  /// Antwort-Blasen.
  final vergleichStapelwahlSatz = RegExp(
    r'^Welcher Stapel hat mehr Äpfel\?$',
  );
  final vielfachSatz = RegExp(
    r'^Ich nehme (\d+) (.+?) für je (\d+) €\. Wie viel kostet das\?$',
  );
  final teilSatz = RegExp(
    r'^(\d+) Äpfel gerecht auf (\d+) Tüten\. Wie viele in jede Tüte\?$',
  );

  /// Waren des Entwurfs: Grafik aus assets/ui/ ↔ Name in Wizzys Satz.
  const warenNamen = <String, String>{
    BilderbuchAssets.apfel: 'Apfel',
    BilderbuchAssets.ball: 'Ball',
    BilderbuchAssets.buch: 'Buch',
  };

  Future<void> oeffneMarkt(WidgetTester tester) async {
    final einstieg = find.byKey(homeMarkt).hitTestable();
    expect(einstieg, findsOneWidget, reason: 'Home mit Karte „Mathe-Markt“');
    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      markt().hitTestable(),
      findsOneWidget,
      reason: 'Die Karte „Mathe-Markt“ muss den Mathe-Markt öffnen.',
    );
    expect(
      marktSpruch(),
      findsOneWidget,
      reason: 'Wizzys Satz zum ersten Auftrag',
    );
  }

  /// Wizzys Satz, wie er dasteht.
  String marktSatzVon(WidgetTester tester) {
    final text = tester.widget<Text>(
      find.descendant(of: marktSpruch(), matching: find.byType(Text)),
    );
    return text.data ?? text.textSpan!.toPlainText();
  }

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. mit ResizeImage).
  String assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    fail('Kein Asset-Bild: $image');
  }

  /// Ware [index] der Waren-Reihe (Key `markt-ware-<index>-<motiv>`).
  Finder ware(int index) => imMarkt(
    find.byWidgetPredicate((w) {
      final k = w.key;
      if (k is! ValueKey<String>) return false;
      final m = wareKeyMuster.firstMatch(k.value);
      return m != null && int.parse(m.group(1)!) == index;
    }),
  );

  /// Die Waren der Waren-Reihe in Reihenfolge: (Index, Grafik-Pfad,
  /// Preisschild-Text) – gelesen wie ein Kind: Bild und Schild.
  List<(int, String, String)> waren(WidgetTester tester) {
    final liste = <(int, String, String)>[];
    for (final element in imMarkt(
      find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && wareKeyMuster.hasMatch(k.value);
      }),
    ).evaluate()) {
      final k = (element.widget.key as ValueKey<String>).value;
      final index = int.parse(wareKeyMuster.firstMatch(k)!.group(1)!);
      final grafik = find.descendant(
        of: ware(index),
        matching: find.byType(Image),
      );
      final schild = find.descendant(
        of: ware(index),
        matching: find.byType(PreisSchild),
      );
      liste.add((
        index,
        assetVon(tester.widget<Image>(grafik)),
        tester
            .widget<Text>(
              find.descendant(of: schild, matching: find.byType(Text)),
            )
            .data!,
      ));
    }
    liste.sort((a, b) => a.$1.compareTo(b.$1));
    return liste;
  }

  /// Summe der Preisschilder aller Regal-Waren mit Namen [name].
  int preisDerWare(WidgetTester tester, String name) {
    final schilder = waren(tester)
        .where((w) => warenNamen[w.$2] == name)
        .map((w) => int.parse(preisMuster.firstMatch(w.$3)!.group(1)!))
        .toList();
    expect(
      schilder,
      isNotEmpty,
      reason:
          'Die Ware „$name“ aus Wizzys Satz steht mit Preisschild im '
          'Regal – gefunden: ${waren(tester).map((w) => '${warenNamen[w.$2]} ${w.$3}').toList()}',
    );
    return schilder.fold(0, (summe, p) => summe + p);
  }

  /// Zahl auf dem Preisschild einer Stapel-Karte (Vergleich/Teilen).
  String schildZahl(WidgetTester tester, Key id) {
    final schild = find.descendant(
      of: find.byKey(id),
      matching: find.byType(PreisSchild),
    );
    expect(schild, findsOneWidget, reason: 'Preisschild mit der Zahl ($id)');
    return tester
        .widget<Text>(find.descendant(of: schild, matching: find.byType(Text)))
        .data!;
  }

  /// Alle Geldstücke des Geld-Schlittens mit ihrem Key, Wert absteigend.
  List<(int, Key)> geldStuecke(WidgetTester tester) {
    final stuecke = <(int, Key)>[];
    for (final widget in tester.widgetList<InkWell>(
      imMarkt(find.byType(InkWell)),
    )) {
      final k = widget.key;
      if (k is! ValueKey<String>) continue;
      final m = stueckMuster.firstMatch(k.value);
      if (m != null) stuecke.add((int.parse(m.group(2)!), k));
    }
    stuecke.sort((a, b) => b.$1.compareTo(a.$1));
    return stuecke;
  }

  /// Geldstück [wert] wie ein Kind antippen: es wandert auf den Tisch.
  Future<void> tippeStueck(WidgetTester tester, int wert) async {
    final stueck = find.byWidgetPredicate((w) {
      final k = w.key;
      if (k is! ValueKey<String>) return false;
      final m = stueckMuster.firstMatch(k.value);
      return m != null && int.parse(m.group(2)!) == wert;
    }).hitTestable();
    expect(
      stueck,
      findsOneWidget,
      reason: 'Geldstück $wert € muss im Geld-Schlitten sichtbar sein.',
    );
    await tester.tap(stueck);
    await tester.pump(const Duration(milliseconds: 80));
  }

  Future<void> tippeBezahlen(WidgetTester tester) async {
    expect(
      find.byKey(MarktKeys.bezahlen).hitTestable(),
      findsOneWidget,
      reason: 'Knopf „Bezahlen“ muss sichtbar sein.',
    );
    await tester.tap(find.byKey(MarktKeys.bezahlen).hitTestable());
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Legt den Betrag [ziel] hin: gierig mit dem größten Stück beginnen.
  Future<void> legeBetragHin(WidgetTester tester, int ziel) async {
    var rest = ziel;
    var schutz = 0;
    while (rest > 0) {
      final stuecke = geldStuecke(tester);
      final passt = stuecke.where((s) => s.$1 <= rest).toList();
      expect(
        passt,
        isNotEmpty,
        reason:
            'Der Betrag $ziel lässt sich nicht zusammenlegen (Rest $rest; '
            'Schlitten: ${stuecke.map((s) => s.$1).toList()}).',
      );
      await tippeStueck(tester, passt.first.$1);
      rest -= passt.first.$1;
      if (++schutz > 60) {
        fail('Betrag $ziel nicht zusammenlegbar (Rest $rest).');
      }
    }
  }

  /// Die Antwort-Blasen (Vergleich/Teilen) mit ihrer Zahl: (Index, Zahl).
  List<(int, int)> marktAntworten(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final blase = marktAntwort(i);
      if (blase.evaluate().isEmpty) break;
      final text = tester
          .widgetList<Text>(
            find.descendant(of: blase, matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .firstWhere(zahlMuster.hasMatch, orElse: () => '');
      if (text.isEmpty) break;
      liste.add((i, int.parse(text)));
    }
    return liste;
  }

  /// Löst den aktuellen Auftrag wie ein Kind und lässt das kurze Lob
  /// verstreichen: Danach steht der nächste Auftrag (oder die Runde endet).
  /// Beim Stapel-Vergleich erst den größeren Stapel wählen (Issue #7).
  Future<void> loeseMarktAuftrag(WidgetTester tester) async {
    var satz = marktSatzVon(tester);
    if (marktAntwort(0).evaluate().isEmpty &&
        vergleichStapelwahlSatz.hasMatch(satz)) {
      // Schritt 1 des Stapel-Vergleichs (Issue #7): Zahlen auf den Schildern
      // lesen, die Karte des größeren Stapels antippen – danach steht Schritt 2
      // („Wie viele mehr?“) mit den Antwort-Blasen.
      expect(
        marktAntwort(0),
        findsNothing,
        reason: 'Schritt 1 des Stapel-Vergleichs hat keine Antwort-Blasen',
      );
      final a = int.parse(schildZahl(tester, MarktKeys.stapelA));
      final b = int.parse(schildZahl(tester, MarktKeys.stapelB));
      await tester.tap(
        find.byKey(a >= b ? MarktKeys.stapelA : MarktKeys.stapelB).hitTestable(),
      );
      await tester.pump(const Duration(milliseconds: 120));
      satz = marktSatzVon(tester);
      expect(
        vergleichSatz.hasMatch(satz),
        isTrue,
        reason: 'Nach der Stapelwahl steht Schritt 2 – gelesen: „$satz“',
      );
    }
    if (marktAntwort(0).evaluate().isNotEmpty) {
      // Stapel-Vergleich (Schritt 2) / Teilen: Zahlen auf den Preisschildern
      // lesen.
      final vergleich = vergleichSatz.hasMatch(satz);
      expect(
        vergleich || teilSatz.hasMatch(satz),
        isTrue,
        reason:
            'Antwort-Blasen gibt es nur beim Stapel-Vergleich oder '
            'Teilen – gelesen: „$satz“',
      );
      final a = int.parse(
        schildZahl(
          tester,
          vergleich ? MarktKeys.stapelA : MarktKeys.teilenAepfel,
        ),
      );
      final b = int.parse(
        schildZahl(
          tester,
          vergleich ? MarktKeys.stapelB : MarktKeys.teilenTueten,
        ),
      );
      final ergebnis = vergleich ? a - b : a ~/ b;
      final blase = marktAntworten(tester).where((x) => x.$2 == ergebnis);
      expect(
        blase,
        hasLength(1),
        reason: 'Das Ergebnis $ergebnis steht auf einer Blase.',
      );
      await tester.tap(marktAntwort(blase.single.$1).hitTestable());
    } else if (wechselSatz.hasMatch(satz)) {
      // Verkäufer: Ware und Schein aus dem Satz, Wechselgeld herausgeben.
      final m = wechselSatz.firstMatch(satz)!;
      await legeBetragHin(
        tester,
        int.parse(m.group(3)!) - preisDerWare(tester, m.group(2)!),
      );
      await tippeBezahlen(tester);
    } else {
      // Kunde / Vielfach-Kauf: Preise der genannten Waren zusammenzählen.
      var ziel = 0;
      if (vielfachSatz.hasMatch(satz)) {
        final m = vielfachSatz.firstMatch(satz)!;
        ziel = int.parse(m.group(1)!) * int.parse(m.group(3)!);
      } else {
        final m = kundenSatz.firstMatch(satz);
        expect(
          m,
          isNotNull,
          reason: 'Wizzys Satz ist ein Kunden-Auftrag – gelesen: „$satz“',
        );
        ziel =
            preisDerWare(tester, m!.group(2)!) +
            preisDerWare(tester, m.group(4)!);
      }
      await legeBetragHin(tester, ziel);
      await tippeBezahlen(tester);
    }
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      find.text('Super! Die Kasse klingelt!').hitTestable(),
      findsOneWidget,
      reason: 'Der gelöste Auftrag wird gefeiert (Lob-Zeile)',
    );
    await tester.pump(const Duration(milliseconds: 1900));
  }

  /// Spielt die Markt-Runde zu Ende und kehrt über „Fertig“ zum Home –
  /// die Rundenbelohnung (XP, Münzen, Markt-Sticker) ist kassiert.
  Future<void> spieleMarktrunde(WidgetTester tester) async {
    var auftraege = 0;
    for (var i = 0; i < 12 && marktRundenEnde().evaluate().isEmpty; i++) {
      expect(marktSpruch(), findsOneWidget, reason: 'Der nächste Auftrag');
      await loeseMarktAuftrag(tester);
      auftraege++;
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      auftraege,
      greaterThanOrEqualTo(3),
      reason: 'Eine Runde mit Aufträgen',
    );
    expect(
      marktRundenEnde().hitTestable(),
      findsOneWidget,
      reason: 'Rundenende nach den Aufträgen',
    );
    await tester.tap(key('markt-fertig').hitTestable());
    await warteBisWeg(tester, markt());
    erwarteHomeScreen(tester);
  }

  // ---- Puzzle ----------------------------------------------------------------

  /// Öffnet das Puzzle über die Karte „Puzzeln“, prüft die Kopfleiste und
  /// die Fortschritts-Karte, löst alle neun Teile per Touch und wartet die
  /// Belohnung ab; danach stehen Kopfleiste und Fortschritts-Karte mit dem
  /// neuen Teil – der Stern-Zähler ist um genau 1 höher (Issue 5: „+1“), die
  /// Münzen und der Rest des Fortschritts stehen unverändert.
  Future<void> loesePuzzle(
    WidgetTester tester, {
    required String wo,
    required int sterne,
    required int muenzen,
    required int sticker,
    required int teilVorher,
  }) async {
    await oeffnePuzzle(tester);
    final fortschritt = 'Sticker $sticker · Teil $teilVorher von 3';
    expect(
      find.text(fortschritt),
      findsOneWidget,
      reason: '$wo: Fortschritts-Karte vor dem Lösen',
    );
    erwarteKopfleiste(
      tester,
      wo: '$wo (Puzzle vor dem Lösen)',
      sterne: sterne,
      muenzen: muenzen,
    );
    final game = spielVon(tester);
    expect(game.session, isNotNull, reason: 'Runde ist geladen');

    await lostPuzzleDurchTouch(tester, game);
    expect(game.placedCount, 9, reason: 'Alle neun Teile sind eingelegt');
    await erwarteBelohnungsOverlay(tester, erwartetesTeil: teilVorher + 1);

    // Sichtbar: der Puzzle-Fortschritt ist weiter und der Stern-Zähler hat
    // genau den einen Stern der Belohnung dazu; die Münzen stehen.
    expect(
      find.text('Sticker $sticker · Teil ${teilVorher + 1} von 3'),
      findsOneWidget,
      reason: '$wo: Fortschritts-Karte zeigt das neue Teil',
    );
    erwarteKopfleiste(
      tester,
      wo: '$wo (Puzzle gelöst, Belohnung)',
      sterne: sterne + 1,
      muenzen: muenzen,
    );
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 2: Mathe-Belohnungen sammeln → Puzzle lösen ---------------

  testWidgets('AP1-2: Erst Mathe-Belohnungen sammeln (dreimal Duell gewonnen → '
      'Bronze-Liga mit Urkunde, Schatzsuche- und Markt-Runde → Sticker und '
      'Münzen, Klasse 2), dann ein Puzzle lösen → alle bisherigen Werte sind '
      'erhalten (800×1280 dp, echte App)', (tester) async {
    final controller = ProgressController();
    addTearDown(controller.dispose);
    await starteApp(tester, grossGeraet, controller);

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

    // --- Liga und Urkunde: dreimal das Duell gewinnen ---------------------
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
      reason:
          'Nach ${DuellLiga.siegeBisAufstieg} Siegen steigt das Kind '
          'in die Bronze-Liga auf (Aufstiegs-Feier mit Urkunde)',
    );
    expect(
      key('duell-urkunde'),
      findsOneWidget,
      reason: 'Die Urkunde der geschafften Liga ist sichtbar',
    );
    await duellFertig(tester);
    // Sichtbar auf dem Home: 9 Sterne (3 × 3 XP), eine Urkunde.
    erwarteKopfleiste(
      tester,
      wo: 'Home nach drei Duellen',
      sterne: 9,
      muenzen: ProgressState.startMuenzen,
    );
    erwarteHomeKarten(
      tester,
      wo: 'Home nach drei Duellen',
      puzzle: 0,
      schaetze: 0,
      markt: 0,
      urkunden: 1,
    );

    // --- Schatz-Sticker: eine Runde Schatzsuche ---------------------------
    await oeffneSchatzsuche(tester);
    await spieleSchatzrunde(tester);
    erwarteHomeKarten(
      tester,
      wo: 'Home nach der Schatzsuche',
      puzzle: 0,
      schaetze: 1,
      markt: 0,
      urkunden: 1,
    );

    // --- Markt-Sticker und Münzen: eine Runde Mathe-Markt -----------------
    await oeffneMarkt(tester);
    await spieleMarktrunde(tester);
    erwarteHomeKarten(
      tester,
      wo: 'Home nach dem Mathe-Markt',
      puzzle: 0,
      schaetze: 1,
      markt: 1,
      urkunden: 1,
    );

    // --- Gesammelter Stand: Liga, Sticker, Klasse – und XP/Münzen ---------
    final gesammelt = controller.state;
    expect(
      gesammelt.solvedPuzzles,
      0,
      reason: 'Vor dem Puzzle ist noch nichts im Puzzle-Buch',
    );
    expect(gesammelt.duellLigaWert, DuellLiga.bronze, reason: 'Liga: Bronze');
    expect(gesammelt.duellUrkunden, 1, reason: 'Eine Urkunde');
    expect(gesammelt.schatzSticker, 1, reason: 'Ein Schatz-Sticker');
    expect(gesammelt.marktSticker, 1, reason: 'Ein Markt-Sticker');
    // 26 richtige Antworten (15 im Duell, 6 Truhen, 5 Aufträge): Mit der 16.
    // Antwort steigt die Klasse (Issue 8: 16 richtige der letzten 20); für den
    // zweiten Aufstieg fehlen danach 6 richtige – die Klasse steht bei 2.
    expect(
      gesammelt.klasse,
      2,
      reason: 'Klasse 2 nach einem Aufstieg (16 von 20 richtige Antworten, '
          'Issue 8); 26 richtige reichen nicht zum zweiten Aufstieg',
    );
    expect(
      gesammelt.xp,
      22,
      reason: 'XP: 3 × 3 (Duell) + 8 (Schatzsuche) + 5 (Markt)',
    );
    expect(
      gesammelt.muenzen,
      ProgressState.startMuenzen + 7,
      reason: 'Münzen: Startbestand + 7 Markt-Bonus',
    );
    expect(
      verloreneFelder(
        const ProgressState(),
        gesammelt,
        geaendert: fortschrittsFelder.keys.toSet()..remove('solvedPuzzles'),
      ),
      isEmpty,
      reason: 'Das Sammeln darf das Puzzle-Buch nicht anfassen',
    );
    // Sichtbar auf dem Home: Stufe 2, 22 Sterne, 27 Münzen.
    erwarteKopfleiste(
      tester,
      wo: 'Home (gesammelt)',
      stufe: '2',
      sterne: 22,
      muenzen: 27,
    );
    await ladeBilder(tester);
    await bildschirmfoto(tester, 'ap1-fortschritt-home-gesammelt-800x1280');
    // Sichtbar im 15-Slot-Stickerbuch: ein Schatz-Sticker, ein Markt-Sticker, eine Urkunde (Slots 5, 9, 13).
    await oeffneBuchUndPruefeWeltSlots(
      tester,
      wo: 'Stickerbuch (gesammelt)',
      puzzle: 0,
      schaetze: 1,
      markt: 1,
      urkunden: 1,
    );
    await ladeBilder(tester);
    await bildschirmfoto(
      tester,
      'ap1-fortschritt-stickerbuch-gesammelt-800x1280',
    );
    await zurueckZumHome(tester);
    final ligaVorPuzzle = await liesLigaBand(tester);
    expect(
      ligaVorPuzzle,
      'Bronze-Liga',
      reason: 'Liga-Band des Duells vor dem Puzzle',
    );

    // --- Puzzle lösen ------------------------------------------------------
    await loesePuzzle(
      tester,
      wo: 'Kriterium 2',
      sterne: 22,
      muenzen: 27,
      sticker: 1,
      teilVorher: 0,
    );
    final nachPuzzle = controller.state;
    expect(nachPuzzle.solvedPuzzles, 1, reason: 'Das Puzzle ist gelöst');
    // Issue 5: Das gelöste Puzzle gibt genau 1 Stern („+1“ der Belohnung);
    // sonst ändert sich nichts.
    expectErhalten(
      gesammelt,
      nachPuzzle,
      geaendert: {'solvedPuzzles', 'xp'},
    );
    expect(nachPuzzle.xp, gesammelt.xp + 1, reason: 'Genau 1 Stern dazu');
    await ladeBilder(tester);
    await bildschirmfoto(tester, 'ap1-fortschritt-puzzle-geloest-800x1280');

    // „Weiter“ lädt das nächste Motiv; die Zähler stehen weiter.
    await tippeWeiter(tester);
    expect(
      find.text('Super gemacht!'),
      findsNothing,
      reason: 'Belohnung ist nach „Weiter“ weg',
    );
    expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
    erwarteKopfleiste(
      tester,
      wo: 'Puzzle nach „Weiter“',
      sterne: 23,
      muenzen: 27,
    );
    expectErhalten(
      gesammelt,
      controller.state,
      geaendert: {'solvedPuzzles', 'xp'},
    );

    // --- Alles Unpuzzle-Fortschrittliche steht noch da --------------------
    await zurueckZumHome(tester);
    erwarteKopfleiste(
      tester,
      wo: 'Home nach dem Puzzle',
      stufe: '2',
      sterne: 23,
      muenzen: 27,
    );
    erwarteHomeKarten(
      tester,
      wo: 'Home nach dem Puzzle',
      puzzle: 1,
      schaetze: 1,
      markt: 1,
      urkunden: 1,
    );
    await ladeBilder(tester);
    await bildschirmfoto(tester, 'ap1-fortschritt-home-nach-puzzle-800x1280');

    await oeffneBuchUndPruefeWeltSlots(
      tester,
      wo: 'Stickerbuch nach dem Puzzle',
      puzzle: 0,
      schaetze: 1,
      markt: 1,
      urkunden: 1,
    );
    await zurueckZumHome(tester);
    final ligaNachPuzzle = await liesLigaBand(tester);
    expect(
      ligaNachPuzzle,
      'Bronze-Liga',
      reason: 'Liga-Band des Duells nach dem Puzzle',
    );
    expectErhalten(
      gesammelt,
      controller.state,
      geaendert: {'solvedPuzzles', 'xp'},
    );
    expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
  }, timeout: const Timeout(Duration(minutes: 12)));

  // ---- Kriterium 1: Puzzle lösen – nur der Puzzle-Fortschritt ändert sich --

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP1-1 ($name dp): Mit vollem Fortschritt (37 Sterne, 41 Münzen, '
      'Silber-Liga mit einem Sieg, zwei Urkunden, zwei Schatz- und drei '
      'Markt-Stickern, Klasse 3) ein Puzzle lösen → alles bleibt, nur das '
      'Puzzle rückt vom ersten zum zweiten Teil und der Stern-Zähler zählt '
      'um genau 1 hoch (38)',
      (tester) async {
        final controller = ProgressController(initialState: vollerStand);
        addTearDown(controller.dispose);
        await starteApp(tester, groesse, controller);
        const stand = vollerStand;
        // Jedes Feld auf einem Nicht-Default-Wert: ein Verlust fällt auf.

        // Sichtbar vor dem Lösen.
        erwarteKopfleiste(
          tester,
          wo: 'Home (voller Stand)',
          stufe: '3',
          sterne: 37,
          muenzen: 41,
        );
        erwarteHomeKarten(
          tester,
          wo: 'Home (voller Stand)',
          puzzle: 4,
          schaetze: 2,
          markt: 3,
          urkunden: 2,
        );
        await oeffneBuchUndPruefeWeltSlots(
          tester,
          wo: 'Stickerbuch (voller Stand)',
          puzzle: 1,
          schaetze: 2,
          markt: 3,
          urkunden: 2,
        );
        await zurueckZumHome(tester);
        expect(
          await liesLigaBand(tester),
          'Silber-Liga',
          reason: 'Liga-Band vor dem Puzzle',
        );

        // Puzzle lösen: Sichtprüfung in Kopfleiste, Fortschritts-Karte und
        // Belohnung.
        await loesePuzzle(
          tester,
          wo: 'Kriterium 1',
          sterne: 37,
          muenzen: 41,
          sticker: 2,
          teilVorher: 1,
        );
        await ladeBilder(tester);
        await bildschirmfoto(tester, 'ap1-fortschritt-voll-belohnung-$name');

        // Gespeicherter Fortschritt: alle neun Felder wie zuvor – nur das
        // Puzzle und der daraus abgeleitete Sticker-Fortschritt rücken, und
        // die XP steigen um genau 1 (Issue 5: der Stern der Belohnung).
        final nach = controller.state;
        expectErhalten(stand, nach, geaendert: {'solvedPuzzles', 'xp'});
        expect(nach.solvedPuzzles, 5);
        expect(nach.partsOfCurrent, 2, reason: 'Sticker 2: zweites Teil');
        expect(nach.currentStickerIndex, stand.currentStickerIndex);
        expect(nach.completedStickers, stand.completedStickers);
        expect(nach.bookComplete, isFalse);
        // Explizit jedes Feld (auch das im Sammel-Ablauf unsichtbare
        // `duellSiege`).
        expect(nach.xp, 38, reason: '37 Sterne + genau 1 Stern fürs Puzzle');
        expect(nach.muenzen, 41);
        expect(nach.duellLigaWert, DuellLiga.silber);
        expect(nach.duellSiege, 1);
        expect(nach.duellUrkunden, 2);
        expect(nach.schatzSticker, 2);
        expect(nach.marktSticker, 3);
        expect(nach.klasse, 3);
        expect(nach.lernstand, equals(stand.lernstand));

        // „Weiter“ → nächstes Puzzle → Home: alles Unpuzzle-Fortschrittliche
        // steht unverändert da, der Stern-Zähler bleibt beim neuen Stand.
        await tippeWeiter(tester);
        expect(find.text('Sticker 2 · Teil 2 von 3'), findsOneWidget);
        erwarteKopfleiste(
          tester,
          wo: 'Puzzle nach „Weiter“',
          sterne: 38,
          muenzen: 41,
        );
        await zurueckZumHome(tester);
        erwarteKopfleiste(
          tester,
          wo: 'Home nach dem Puzzle',
          stufe: '3',
          sterne: 38,
          muenzen: 41,
        );
        erwarteHomeKarten(
          tester,
          wo: 'Home nach dem Puzzle',
          puzzle: 5,
          schaetze: 2,
          markt: 3,
          urkunden: 2,
        );
        await oeffneBuchUndPruefeWeltSlots(
          tester,
          wo: 'Stickerbuch nach dem Puzzle',
          puzzle: 1,
          schaetze: 2,
          markt: 3,
          urkunden: 2,
        );
        await zurueckZumHome(tester);
        expect(
          await liesLigaBand(tester),
          'Silber-Liga',
          reason: 'Liga-Band nach dem Puzzle',
        );
        expectErhalten(
          stand,
          controller.state,
          geaendert: {'solvedPuzzles', 'xp'},
        );
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }
}
