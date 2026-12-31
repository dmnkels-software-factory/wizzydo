import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';
import 'spiel_ablauf_helfer.dart' show warteBisZeitfensterNeu;

/// Abnahme N10 – „Zahlen-Schatzsuche“ (Kriterien N10-1 bis N10-4).
///
/// Alle Tests starten die **echte App-Wurzel** (`LernolinoApp` aus
/// `main.dart`) und spielen das Spiel so, wie ein Kind es erlebt: Einstieg
/// über die Home-Karte, Aufgabe auf dem Zauberspruch-Band **lesen und
/// rechnen**, Antwort-Kristall antippen, Zeit verstreichen lassen. Geprüft
/// wird am Sichtbaren (Bandtexte, Lob-/Hinweis-Bänder, Rundenende-Anzeige);
/// interne Werte dienen nur dem Lenken (welcher Kristall die richtige
/// Antwort trägt – gleiches Muster wie die Puzzle-Abnahme, die die
/// Ablage-Positionen aus dem Spiel liest).
///
/// Zeit ist fake: Der Flame-Spiel-Loop der Schatzwelt wird allein über
/// `tester.pump(<Dauer>)` angetrieben – jede gepumpte Sekunde ist eine
/// erlebte Spielsekunde, ganz ohne Echtzeit-Warten.
///
/// Die Klasse-1-Aufgaben der ersten Runde werden wie von einem Kind gelöst:
/// Bandtext parsen („7 + 8“) und selbst ausrechnen.
///
/// STAND (Test-Lauf zu PR #39, AP9): Das Rundenende ist seit AP9 das
/// gemeinsame Rundenende im Bilderbuch-Stil (Entwurf 09_rundenende): Titel
/// „Runde geschafft!“ (statt „Schatz gehoben!“), Sterne als Grafiken
/// `stern`/`stern_leer` aus assets/ui/ (statt Icons.star/star_border), das
/// XP-Badge unter dem Key `schatz-xp`, die Sticker-Karte „Neuer Sticker“ mit
/// dem Motiv-Namen unter `schatz-sticker-name` (statt „Neuer Schatz-Sticker:
/// …“). Die Truhen-Zeile „6 von 6 Truhen geöffnet“ ist entfallen; die
/// Spiellogik (Sterne, XP, Sticker-Reihenfolge) ist unverändert.
///
/// STAND (Issue #2, AP1): Ein abgelaufenes Zeitfenster zählt nicht mehr als
/// Versuch und zeigt keinen Hinweis „Fast! Probier es nochmal.“ (der steht
/// nur noch nach einer falschen Antwort). Der Ablauf eines Fensters ist am
/// Bildschirm nur noch am Glühen der Truhe zu sehen, das beim Neustart des
/// Fensters zurück auf voll springt (`warteBisZeitfensterNeu`); eine Runde
/// mit nur richtigen Antworten endet deshalb mit 3 Sternen.
void main() {
  /// Logische Portrait-Zielgröße Fire HD 10 (600 × 960 dp).
  const Size zielGroesse = Size(600, 960);

  /// Muster einer ±-Rechenaufgabe: „7 + 8“, „13 − 5“
  /// (Minus ist das typografische Zeichen U+2212).
  final rechenMuster = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$');

  /// Startet die echte App-Wurzel in der logischen Zielgröße [groesse].
  Future<void> starteAppInZielgroesse(WidgetTester tester, Size groesse) async {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const LernolinoApp());
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Der Weg eines Kindes: Home-Karte „Schatzsuche“ antippen, bis der
  /// Zauberspruch der ersten Truhe steht.
  ///
  /// Seit dem Bilderbuch-Upgrade (AP5, Entwurf 05_schatzsuche) zeigt die
  /// Kopfleiste des Spiel-Screens keinen Titel mehr, sondern die Fackel-Pille
  /// (`schatz-fackeln`, eine Flamme je Truhe) zwischen Zurück-Knopf und
  /// Lautsprecher – offen ist der Screen deshalb als Typ [SchatzsucheScreen]
  /// mit Fackel-Pille; der frühere Titel „Zahlen-Schatzsuche“ darf nicht mehr
  /// stehen.
  Future<void> starteSchatzsuche(WidgetTester tester) async {
    await starteAppInZielgroesse(tester, zielGroesse);

    final einstieg = find.byKey(const ValueKey<String>('home-schatzsuche'));
    expect(
      einstieg,
      findsOneWidget,
      reason: 'N10-1: Die Schatzsuche muss vom Home-Screen aus startbar sein',
    );
    expect(
      tester.getRect(einstieg).height,
      greaterThanOrEqualTo(72),
      reason:
          'Die Home-Karte ist ein Touch-Ziel ≥ 72 dp (UI-Upgrade, '
          'Anforderung 5)',
    );

    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.byType(SchatzsucheScreen).hitTestable(),
      findsOneWidget,
      reason: 'Der Spiel-Screen ist offen',
    );
    expect(
      find.byKey(const ValueKey<String>('schatz-fackeln')),
      findsOneWidget,
      reason:
          'Die Kopfleiste zeigt die Fackel-Pille (Entwurf 05_schatzsuche) '
          'statt eines Titels',
    );
    expect(
      find.text('Zahlen-Schatzsuche'),
      findsNothing,
      reason: 'Im Bilderbuch-Stil gibt es keinen Screen-Titel (Entwurf 05)',
    );
    expect(
      find.byKey(const ValueKey<String>('schatz-zauberspruch')),
      findsOneWidget,
      reason: 'Die erste Aufgabe steht als Zauberspruch auf dem Band',
    );
  }

  /// Der sichtbare Text des Zauberspruch-Bands.
  String zauberspruchVon(WidgetTester tester) =>
      (tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('schatz-zauberspruch')),
          matching: find.byType(Text),
        ),
      )).data!;

  /// Die laufende Runde hinter dem GameWidget des Spiel-Screens (nur zum
  /// Lenken: welche Antwort gerade richtig ist).
  SchatzRunde rundeVon(WidgetTester tester) {
    final gameWidget = tester.widget<GameWidget>(
      find.descendant(
        of: find.byType(SchatzsucheScreen),
        matching: find.byWidgetPredicate((w) => w is GameWidget),
      ),
    );
    return (gameWidget.game! as SchatzWelt).runde;
  }

  /// Text auf dem Schatzsuche-Spiel-Screen (seit AP1 zeigt der Home-Screen
  /// hinter der Route dieselben Ziffern als Zähler – Stern-Pille „0“, Münz-
  /// Pille „20“ – daher wird der Finder auf den Spiel-Screen gescoped).
  Finder spielText(String text) => find.descendant(
    of: find.byType(SchatzsucheScreen),
    matching: find.text(text),
  );

  /// Tippt die richtige Antwort der aktuellen Aufgabe an.
  Future<void> tippeRichtigeAntwort(WidgetTester tester) async {
    final antwort = rundeVon(tester).aufgabe!.antwort;
    await tester.tap(spielText('$antwort'));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Spielt eine Station: richtige Antwort tippen und den 5-s-Lauf zur
  /// nächsten Truhe (plus 1 s Luft) verstreichen lassen.
  Future<void> loeseStation(WidgetTester tester) async {
    await tippeRichtigeAntwort(tester);
    await tester.pump(const Duration(seconds: 6));
  }

  /// Löst die Aufgabe wie ein Kind: Bandtext lesen und ausrechnen.
  int rechneAufgabe(String text) {
    final match = rechenMuster.firstMatch(text)!;
    final a = int.parse(match.group(1)!);
    final b = int.parse(match.group(3)!);
    return match.group(2) == '+' ? a + b : a - b;
  }

  /// Alle Zahlen im sichtbaren Aufgabentext (für Zahlenraum-Aussagen).
  List<int> zahlenIn(String text) =>
      RegExp(r'\d+')
          .allMatches(text)
          .map((match) => int.parse(match.group(0)!))
          .toList();

  /// Ob der Text Merkmale ab Klasse 3 trägt: Malnehmen, Teilen oder
  /// Sachaufgaben-Formulierung („Wie viele …?“).
  bool istKlasse3oder4Aufgabe(String text) =>
      text.contains('×') || text.contains('÷') || text.contains('Wie viele');

  /// Anzahl sichtbarer Antwort-Kristalle der aktuellen Aufgabe.
  int anzahlKristalle(WidgetTester tester) {
    var anzahl = 0;
    for (var i = 0; i < 4; i++) {
      if (find
          .byKey(ValueKey<String>('schatz-antwort-$i'))
          .evaluate()
          .isNotEmpty) {
        anzahl++;
      }
    }
    return anzahl;
  }

  testWidgets(
    'N10-2: Truhe öffnet nur mit richtigem Ergebnis – falsche Antwort führt '
    'zu freundlichem Anreiz und neuem Versuch, ohne Punktabzug',
    (tester) async {
      await starteSchatzsuche(tester);

      // Aufgabe vom Band lesen und selbst ausrechnen (Klasse 1: Zahlenraum
      // 20, nur +/− – der Start der Schwierigkeitsgeraden).
      final text = zauberspruchVon(tester);
      expect(
        rechenMuster.hasMatch(text),
        isTrue,
        reason:
            'Start bei Klasse 1: kleine Plus-/Minus-Aufgabe als '
            '„Zauberspruch“ (gelesen: „$text“)',
      );
      expect(
        zahlenIn(text).every((zahl) => zahl <= 20),
        isTrue,
        reason: 'Klasse 1 bleibt im Zahlenraum 20',
      );
      final antwort = rechneAufgabe(text);

      // Eine falsche Kristall-Antwort finden (sichtbare Zahl ≠ Ergebnis).
      int? falscheZahl;
      for (var i = 0; i <= 25 && falscheZahl == null; i++) {
        if (i != antwort && spielText('$i').evaluate().isNotEmpty) {
          falscheZahl = i;
        }
      }
      expect(falscheZahl, isNotNull, reason: 'Es gibt eine falsche Option');

      // Falsch tippen: freundlicher Anreiz, Truhe bleibt zu.
      await tester.tap(spielText('$falscheZahl'));
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        find.text('Fast! Probier es nochmal.'),
        findsOneWidget,
        reason: 'Falsche Antwort erzeugt einen freundlichen Anreiz',
      );
      expect(
        zauberspruchVon(tester),
        text,
        reason: 'Dieselbe Aufgabe bleibt gestellt (neuer Versuch)',
      );
      expect(
        find.text('Super! Die Truhe ist offen!'),
        findsNothing,
        reason: 'Nur das richtige Ergebnis öffnet die Truhe',
      );

      // Neuer Versuch mit dem richtigen Ergebnis öffnet die Truhe.
      await tester.tap(spielText('$antwort'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        find.text('Super! Die Truhe ist offen!'),
        findsOneWidget,
        reason: 'Die richtige Antwort öffnet die Truhe',
      );
    },
  );

  testWidgets(
    'N10-1: Eine Runde im Tempo eines nachdenklichen Kindes dauert etwa '
    '2–3 Minuten und endet mit der Ergebnis-/Belohnungsanzeige; der '
    'Zeitdruck steigt im Rundenverlauf',
    (tester) async {
      await starteSchatzsuche(tester);

      var erlebteSekunden = 0;
      final wartezeitBisWiederholung = <int>[];

      // 6 Truhen (Klasse 1): Das Kind nutzt jeweils das ganze Zeitfenster
      // (die Fackel brennt ab, das Fenster startet neu – seit Issue #2 ohne
      // Hinweis und ohne Versuch) und löst dann.
      for (var station = 0; station < 6; station++) {
        final aufgabe = zauberspruchVon(tester);
        final gewartet = await warteBisZeitfensterNeu(tester);
        wartezeitBisWiederholung.add(gewartet.inSeconds);
        erlebteSekunden += gewartet.inSeconds;
        expect(
          zauberspruchVon(tester),
          aufgabe,
          reason: 'Nach dem Ablauf steht dieselbe Aufgabe erneut',
        );
        expect(
          spielText('Super! Die Truhe ist offen!'),
          findsNothing,
          reason: 'Nach dem Ablauf ist keine Truhe geöffnet',
        );

        // Jetzt wird gelöst.
        await tippeRichtigeAntwort(tester);
        await tester.pump(const Duration(seconds: 6));
        erlebteSekunden += 6;
      }

      // Konfetti des Rundenendes ausblenden lassen.
      await tester.pump(const Duration(milliseconds: 1600));

      expect(
        find.text('Runde geschafft!'),
        findsOneWidget,
        reason: 'N10-1: Die Runde endet mit der Ergebnis-Anzeige',
      );
      expect(find.text('Schatz gehoben!'), findsNothing);
      expect(
        find.text('6 von 6 Truhen geöffnet'),
        findsNothing,
        reason: 'Die Truhen-Zeile ist dem gemeinsamen Rundenende gewichen',
      );
      // Sterne als Grafiken (Entwurf 09): alle drei gefüllt, keiner leer –
      // Nachdenken kostet keine Sterne (Issue #2), keine Icons.
      expect(bildMitAsset(BilderbuchAssets.stern), findsNWidgets(3),
          reason: 'Nur richtige Antworten → 100 % Erfolgsquote → 3 Sterne');
      expect(bildMitAsset(BilderbuchAssets.sternLeer), findsNothing);
      expect(find.byIcon(Icons.star), findsNothing);
      expect(find.byIcon(Icons.star_border), findsNothing);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('schatz-xp')))
            .data,
        '+8 XP',
        reason:
            '6 Truhen + 2 Rundenbonus – abgelaufene Zeitfenster ziehen '
            'keine Punkte ab',
      );

      expect(
        erlebteSekunden,
        inInclusiveRange(120, 180),
        reason:
            'N10-1: Eine Runde dauert etwa 2–3 Minuten, wenn das Kind die '
            'Zeitfenster nutzt ($erlebteSekunden s erlebt)',
      );

      // N10-3: Der Zeitdruck steigt im Rundenverlauf – dieselbe Frage kommt
      // an jeder weiteren Station früher wieder (kleineres Zeitfenster).
      for (var i = 1; i < wartezeitBisWiederholung.length; i++) {
        expect(
          wartezeitBisWiederholung[i],
          lessThan(wartezeitBisWiederholung[i - 1]),
          reason:
              'Die Zeitfenster müssen im Rundenverlauf schrumpfen '
              '($wartezeitBisWiederholung)',
        );
      }
    },
  );

  testWidgets(
    'N10-4: Perfekte Runde gibt 3 Sterne und +8 XP; die nächste Runde '
    'schaltet den nächsten Schatz-Sticker frei; „Fertig“ führt zurück',
    (tester) async {
      await starteSchatzsuche(tester);

      for (var station = 0; station < 6; station++) {
        await loeseStation(tester);
      }
      await tester.pump(const Duration(milliseconds: 1600));

      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(find.text('Schatz gehoben!'), findsNothing);
      expect(find.text('6 von 6 Truhen geöffnet'), findsNothing);
      expect(bildMitAsset(BilderbuchAssets.stern), findsNWidgets(3),
          reason: '100 % Erfolgsquote → 3 Sterne');
      expect(bildMitAsset(BilderbuchAssets.sternLeer), findsNothing);
      expect(find.byIcon(Icons.star), findsNothing);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('schatz-xp')))
            .data,
        '+8 XP',
      );
      expect(find.text('Neuer Sticker'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('schatz-sticker-name')),
            )
            .data,
        // Issue #4: Am Rundenende steht der Name des Motivs der gewählten
        // Welt (unter flutter test: Fahrzeuge, `main.dart`) – Schatz-Sticker 1
        // = Slot 5 „Hubschrauber“ – nicht mehr der Spiel-Katalog-Name
        // „Funkel-Juwel“.
        'Hubschrauber',
        reason: 'Die erste Runde schaltet das erste Motiv frei',
      );
      expect(
        find.text('Neuer Schatz-Sticker: Hubschrauber'),
        findsNothing,
        reason: 'Die alte Textform ist der Sticker-Karte gewichen (AP9)',
      );
      expect(
        find.text('Funkel-Juwel'),
        findsNothing,
        reason: 'Der alte Spiel-Katalog-Name steht nicht mehr am Rundenende',
      );

      // „Nochmal“: zweite Runde, nächstes Motiv über dasselbe System.
      await tester.tap(find.text('Nochmal'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey<String>('schatz-zauberspruch')),
        findsOneWidget,
        reason: 'Die zweite Runde läuft',
      );

      for (var station = 0; station < 6; station++) {
        await loeseStation(tester);
      }
      await tester.pump(const Duration(milliseconds: 1600));

      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('schatz-xp')))
            .data,
        '+8 XP',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('schatz-sticker-name')),
            )
            .data,
        // Issue #4: Schatz-Sticker 2 = Slot 6 „Schiff“ in der Welt Fahrzeuge
        // (unter flutter test die gewählte Welt) – nicht mehr der
        // Spiel-Katalog-Name „Sternen-Krone“.
        'Schiff',
        reason:
            'Die zweite Runde muss das NÄCHSTE Motiv freischalten. Zeigt die '
            'App wieder „Hubschrauber“, schreibt der Spiel-Screen seine '
            'Belohnung nicht in den gemeinsamen Fortschritt: Der über den '
            'Navigator aufgepushte Screen hängt nicht unter dem ProgressScope '
            'der App-Wurzel und fällt auf einen eigenen, leeren Controller '
            'zurück (lib/progress bleibt außen vor).',
      );
      expect(
        find.text('Hubschrauber'),
        findsNothing,
        reason:
            'Das Motiv der ersten Runde steht am zweiten Rundenende nicht '
            'mehr',
      );
      expect(
        find.text('Sternen-Krone'),
        findsNothing,
        reason: 'Der alte Spiel-Katalog-Name steht nicht mehr am Rundenende',
      );

      // „Fertig“ beendet das Spiel und führt zurück zum Home-Screen.
      await tester.tap(find.text('Fertig'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey<String>('home-schatzsuche')),
        findsOneWidget,
        reason: 'Zurück am Home-Screen',
      );
      expect(
        find.byKey(const ValueKey<String>('schatz-zauberspruch')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'N10-3: Start bei Klasse 1 (Zahlenraum 20, +/−); bei stabilen Erfolgen '
    'steigt die Klasse automatisch über lib/progress bis Klasse 4 '
    '(Zahlenraum 1.000.000, ×/÷, Sachaufgaben)',
    (tester) async {
      await starteSchatzsuche(tester);

      var rundenNr = 0;
      var klasse4Runden = 0;
      final klasse4GrosseZahlen = <int>[];

      // Aufstiegsregel (Issue 8): 16 richtige der letzten 20 Antworten →
      // nächste Klasse, app-weit über den Fortschritt in lib/progress; die
      // Runde friert ihre Klasse beim Start ein. Dieses Kind tippt nur richtig,
      // der Zähler zählt daher die richtigen Antworten seit dem letzten
      // Aufstieg (das Fenster). 6 Truhen in Klasse 1–2, 7 in Klasse 3, 8 in
      // Klasse 4: Runde 3 bringt die 16. richtige (Klasse 2 ab Runde 4),
      // Runde 6 die 32. (Klasse 3 ab Runde 7), Runde 8 die 48. (Klasse 4 ab
      // Runde 9).
      var klasse = 1;
      var richtigeImFenster = 0;
      void registriereRichtig() {
        if (++richtigeImFenster >= 16 && klasse < 4) {
          klasse++;
          richtigeImFenster = 0;
        }
      }

      while (klasse4Runden < 2 && rundenNr < 12) {
        rundenNr++;
        // Die Klasse, in der diese Runde gestartet ist (eingefroren).
        final klasseDerRunde = klasse;
        final aufgabenTexte = <String>[];
        final kristallZahlen = <int>[];
        var runde = rundeVon(tester);

        var schutz = 0;
        while (runde.phase != SchatzRundenPhase.abgeschlossen) {
          if (runde.phase == SchatzRundenPhase.frage) {
            aufgabenTexte.add(zauberspruchVon(tester));
            kristallZahlen.add(anzahlKristalle(tester));
            await tippeRichtigeAntwort(tester);
            registriereRichtig();
            await tester.pump(const Duration(seconds: 6));
            runde = rundeVon(tester);
          } else {
            await tester.pump(const Duration(seconds: 6));
            runde = rundeVon(tester);
          }
          if (++schutz > 30) {
            fail('Runde $rundenNr kommt nicht voran.');
          }
        }
        await tester.pump(const Duration(milliseconds: 1600));
        expect(
          find.text('Runde geschafft!'),
          findsOneWidget,
          reason: 'Runde $rundenNr endet mit der Ergebnis-Anzeige',
        );

        // Sichtbare Beweise je erwarteter Klassenstufe der Geraden.
        switch (klasseDerRunde) {
          case 1:
            for (final text in aufgabenTexte) {
              expect(
                rechenMuster.hasMatch(text),
                isTrue,
                reason: 'Klasse 1 zeigt nur ±-Aufgaben („$text“)',
              );
              expect(
                zahlenIn(text).every((zahl) => zahl <= 20),
                isTrue,
                reason: 'Klasse 1 bleibt im Zahlenraum 20 („$text“)',
              );
            }
            expect(
              kristallZahlen,
              everyElement(3),
              reason: 'Klasse 1–2 bietet 3 Antwort-Kristalle',
            );
          case 2:
            for (final text in aufgabenTexte) {
              expect(
                rechenMuster.hasMatch(text),
                isTrue,
                reason: 'Klasse 2 zeigt weiter nur ±-Aufgaben („$text“)',
              );
              expect(
                istKlasse3oder4Aufgabe(text),
                isFalse,
                reason: 'Klasse 2 hat noch kein ×/÷ und keine Sachaufgaben',
              );
            }
            expect(
              kristallZahlen,
              everyElement(3),
              reason: 'Klasse 1–2 bietet 3 Antwort-Kristalle',
            );
            expect(
              aufgabenTexte.expand(zahlenIn).any((zahl) => zahl > 20),
              isTrue,
              reason:
                  'Nach 16 richtigen Antworten in Folge (Issue 8) muss die '
                  'Klasse über lib/progress auf 2 gestiegen sein '
                  '(Zahlenraum 100). Bleiben die Aufgaben bei Zahlenraum 20, '
                  'verliert der über den Navigator aufgepushte Spiel-Screen '
                  'den ProgressScope der App-Wurzel und startet jede Runde '
                  'mit einem frischen, leeren Lernstand (Entscheidung A '
                  'wirkt dann im echten Nutzerablauf nicht).',
            );
          case 3:
            expect(
              kristallZahlen,
              everyElement(4),
              reason: 'Ab Klasse 3 gibt es 4 Antwort-Kristalle',
            );
            expect(
              aufgabenTexte.any(
                (text) =>
                    zahlenIn(text).any((zahl) => zahl >= 100) ||
                    istKlasse3oder4Aufgabe(text),
              ),
              isTrue,
              reason:
                  'Klasse 3 zeigt den Zahlenraum 1.000 und Malnehmen/Teilen/'
                  'Sachaufgaben',
            );
          default:
            klasse4Runden++;
            klasse4GrosseZahlen.addAll(
              aufgabenTexte.expand(zahlenIn).where((zahl) => zahl >= 1001),
            );
            expect(
              kristallZahlen,
              everyElement(4),
              reason: 'Ab Klasse 3 gibt es 4 Antwort-Kristalle',
            );
            for (final text in aufgabenTexte) {
              expect(
                zahlenIn(text).any((zahl) => zahl >= 1000) ||
                    istKlasse3oder4Aufgabe(text),
                isTrue,
                reason:
                    'Klasse 4: Zahlenraum bis 1.000.000 (glatte große '
                    'Zahlen), ×/÷ oder Sachaufgaben („$text“)',
              );
            }
        }

        if (klasse4Runden < 2) {
          await tester.tap(find.text('Nochmal'));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      // Mit 16 von 20 (Issue 8) sind es zehn Runden bis zu zwei Klasse-4-Runden.
      expect(rundenNr, lessThanOrEqualTo(11));
      expect(
        klasse4GrosseZahlen,
        isNotEmpty,
        reason:
            'In den Klasse-4-Runden tauchen Zahlen oberhalb des Klasse-3-'
            'Raums auf (Zahlenraum bis 1.000.000): $klasse4GrosseZahlen',
      );
    },
  );
}
