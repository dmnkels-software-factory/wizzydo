import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/home_shell.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/widgets/hinweis_banner.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';

/// Widget-Tests des Mathe-Markts (N11, seit AP6b im Bilderbuch-Stil nach
/// Entwurf 06_mathe_markt): Erreichbarkeit über den Home-Screen, Waren mit
/// Preisschildern, Wizzys Auftrag in der Sprechblase, Bezahlen über den
/// Geld-Schlitten mit Spielgeld (Münzen und Scheine), falscher Betrag ohne
/// Abzug, Rundenende mit XP/Sternen/Münzen und Markt-Sticker sowie die
/// Anbindung an lib/progress.
///
/// Der Bilderbuch-Screen ist auf die Portrait-Zielgrößen ausgelegt (die App
/// ist hochkant fixiert); die Abläufe laufen im kleinsten Zielgerät
/// (600 × 960 dp, Fire HD 10), die Layout-Checks in beiden Zielgrößen. Wie
/// die Abnahme lädt die Suite die Schriften der App (Fredoka, Nunito): Die
/// Ersatzschrift des Test-Laufs ist rund doppelt so breit, Wizzys Sätze
/// brächen damit in vier Zeilen und die Zeile liefe über.
void main() {
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Zielgröße Fire HD 10 (600 × 960 dp).
  const Size zielGroesse = Size(600, 960);

  ProgressController controller = ProgressController();

  /// Setzt die logische Zielgröße [groesse] (2 Bildpunkte je dp) und die
  /// Schriftskala 1,0 – wie die Abnahme in den Zielgrößen.
  void setzeGroesse(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Der sichtbare Satz auf dem Tisch („5 €“): das `Text` der Summe unter
  /// dem Key `markt-summe` – nur die Tisch-Karte (Preisschilder tragen
  /// dieselbe Schreibweise).
  Finder summe(String text) => find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        widget.key == const ValueKey<String>('markt-summe') &&
        widget.data == text,
  );

  /// Text [text] unter dem Key [schluessel] (z. B. die Anzahl auf dem
  /// Preisschild eines Stapels).
  Finder textUnter(Key schluessel, String text) =>
      find.descendant(of: find.byKey(schluessel), matching: find.text(text));

  /// Tippt den Geldschlitten so, wie ein Kind bezahlt: Stücke antippen, bis
  /// die sichtbare Summe den Zielbetrag trifft, dann die Kasse drücken.
  Future<void> bezahleRichtig(WidgetTester tester, MarktRunde runde) async {
    final ziel = runde.auftrag!.zielBetrag;
    final werte =
        runde.kasse.geldStuecke.map((s) => (s.wert, s.istSchein)).toList()
          ..sort((a, b) => b.$1.compareTo(a.$1));
    var rest = ziel;
    while (rest > 0) {
      final (wert, schein) = werte.firstWhere((w) => w.$1 <= rest);
      await tester.tap(
        find.byKey(
          ValueKey<String>(
            schein ? 'markt-schein-$wert' : 'markt-muenze-$wert',
          ),
        ),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 30));
      rest -= wert;
    }
    await tester.tap(find.byKey(const ValueKey<String>('markt-bezahlen')));
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Tippt die richtige Antwort-Blase des Stapel-Vergleichs oder des Teilens.
  Future<void> tippeRichtigeBlase(WidgetTester tester, MarktRunde runde) async {
    final frage = runde.auftrag!.aufgabe;
    final index = frage.optionen.indexOf(frage.antwort);
    await tester.tap(find.byKey(ValueKey<String>('markt-antwort-$index')));
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Tap-Fläche eines Stapels (0 = A, 1 = B) des Stapel-Vergleichs – der
  /// `GestureDetector` um die Stapel-Karte (Issue #7).
  Finder stapelFlaeche(int stapel) =>
      find.byKey(touchKey('stapel-markt-${stapel == 0 ? 'a' : 'b'}'));

  /// Wählt wie ein Kind den größeren Stapel (Issue #7, Schritt 1): ein Tipp
  /// auf die Stapel-Karte – wie die Abnahme über `hitTestable()`, also auch
  /// dort, wo unter der Karten-Mitte kein Apfel liegt –, der Rebuild zeigt
  /// Schritt 2.
  Future<void> waehleGroesserenStapel(WidgetTester tester, MarktRunde runde) async {
    final auftrag = runde.auftrag!;
    final groesser = auftrag.istGroessererStapel(0) ? 0 : 1;
    final karte = find.byKey(groesser == 0 ? MarktKeys.stapelA : MarktKeys.stapelB);
    expect(karte.hitTestable(), findsOneWidget, reason: 'Der Stapel ist antreffbar');
    await tester.tap(karte.hitTestable());
    await tester.pump(const Duration(milliseconds: 120));
  }

  /// Löst den aktuellen Auftrag (Kasse oder Blase) und lässt das Lob
  /// verstreichen; beim Stapel-Vergleich erst den größeren Stapel wählen.
  Future<void> loeseAuftrag(WidgetTester tester, MarktRunde runde) async {
    if (runde.auftrag!.istKassenAuftrag) {
      await bezahleRichtig(tester, runde);
    } else {
      if (runde.stapelwahlOffen) await waehleGroesserenStapel(tester, runde);
      await tippeRichtigeBlase(tester, runde);
    }
    await tester.pump(const Duration(seconds: 2));
  }

  Future<MarktRunde> pumpe(
    WidgetTester tester, {
    MarktRunde? runde,
    int klasse = 1,
    AudioService? audio,
  }) async {
    setzeGroesse(tester, zielGroesse);
    final eigene =
        runde ??
        MarktRunde(
          klasse: klasse,
          rng: math.Random(42),
          antwortMelder: controller.erfasseMatheAntwort,
        );
    Widget home = MaterialApp(
      // Das Theme der App-Wurzel (Bilderbuch-Stil): Texte ohne eigenen
      // Stil erben hieraus ihre Zeilenhöhe.
      theme: AppTheme.bilderbuch,
      home: MarktScreen(runde: eigene),
    );
    if (audio != null) home = AudioScope(service: audio, child: home);
    await tester.pumpWidget(ProgressScope(controller: controller, child: home));
    await tester.pump(const Duration(milliseconds: 300));
    return eigene;
  }

  setUp(() {
    controller = ProgressController();
    addTearDown(controller.dispose);
  });

  testWidgets('Start: Wizzys Auftrag, Waren mit Preisschildern, leere Kasse, '
      'Geld-Schlitten', (tester) async {
    final runde = await pumpe(tester);
    final auftrag = runde.auftrag!;

    // Der Screen selbst (die Kopfleiste trägt keinen Titel).
    expect(find.byType(MarktScreen), findsOneWidget);
    expect(find.text('Mathe-Markt'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('markt-zurueck')),
      findsOneWidget,
      reason: 'Der runde Zurück-Knopf der Kopfleiste ist da',
    );
    expect(find.byKey(MarktKeys.spruch), findsOneWidget);
    expect(
      find.text(MarktSatz.fuer(auftrag).text),
      findsOneWidget,
      reason: 'Wizzy spricht den Auftrag in der Sprechblase',
    );
    // Zwei Waren mit Preisschildern „p €“ (N11-1: Preisschilder).
    expect(auftrag.waren, hasLength(2));
    expect(
      find.byKey(MarktKeys.ware(0, auftrag.waren[0].motiv)),
      findsOneWidget,
    );
    expect(
      find.byKey(MarktKeys.ware(1, auftrag.waren[1].motiv)),
      findsOneWidget,
    );
    expect(
      textUnter(
        MarktKeys.ware(0, auftrag.waren[0].motiv),
        '${auftrag.waren[0].preis} €',
      ),
      findsOneWidget,
    );
    expect(
      textUnter(
        MarktKeys.ware(1, auftrag.waren[1].motiv),
        '${auftrag.waren[1].preis} €',
      ),
      findsOneWidget,
    );
    // Kein Geldbeutel-Titel mehr (Entwurf 06: Kopfleiste ohne Zähler).
    expect(
      find.byKey(const ValueKey<String>('markt-geldbeutel')),
      findsNothing,
    );
    // Kasse startet bei 0 €, Schlitten bietet Münzen und Scheine.
    expect(summe('0 €'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('markt-muenze-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('markt-schein-20')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('markt-bezahlen')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('markt-zuruecklegen')),
      findsOneWidget,
    );
  });

  testWidgets(
    'Jeder Tipp legt Geld auf den Tisch – die Summe wächst sichtbar',
    (tester) async {
      await pumpe(tester);

      await tester.tap(find.byKey(const ValueKey<String>('markt-muenze-5')));
      await tester.pump(const Duration(milliseconds: 60));
      expect(summe('5 €'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('markt-muenze-2')));
      await tester.pump(const Duration(milliseconds: 60));
      expect(summe('7 €'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('markt-schein-20')));
      await tester.pump(const Duration(milliseconds: 60));
      expect(summe('27 €'), findsOneWidget);

      // Zurücklegen räumt den Tisch ab, ohne irgendetwas abzuziehen.
      await tester.tap(
        find.byKey(const ValueKey<String>('markt-zuruecklegen')),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(summe('0 €'), findsOneWidget);
    },
  );

  testWidgets(
    'Falscher Betrag: freundlicher Anreiz, kein Abzug, neuer Versuch',
    (tester) async {
      final runde = await pumpe(tester);
      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.kunde);

      // Falsch: 1 € liegt, Ziel ist größer (Klasse 1: Summe ≥ 2 €).
      await tester.tap(find.byKey(const ValueKey<String>('markt-muenze-1')));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byKey(const ValueKey<String>('markt-bezahlen')));
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        find.text(MarktTexte.hinweis),
        findsOneWidget,
        reason: 'Falscher Betrag erzeugt einen freundlichen Anreiz',
      );
      expect(runde.erledigteAuftraege, 0);
      expect(
        runde.auftrag,
        same(auftrag),
        reason: 'Dieselbe Aufgabe bleibt gestellt (neuer Versuch)',
      );
      expect(find.text(MarktTexte.lob), findsNothing);
      expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
      expect(find.byKey(MarktKeys.tisch), findsOneWidget);

      // Neuer Versuch: zurücklegen, richtig bezahlen – klappt trotzdem.
      await tester.tap(
        find.byKey(const ValueKey<String>('markt-zuruecklegen')),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await bezahleRichtig(tester, runde);
      expect(runde.erledigteAuftraege, 1);
      expect(find.text(MarktTexte.lob), findsOneWidget);
      expect(find.byKey(MarktKeys.lob), findsOneWidget);
      expect(find.byKey(MarktKeys.hinweis), findsNothing);
    },
  );

  testWidgets(
    'Stapel-Vergleich: Antwort-Blasen statt Kasse, falsch ohne Strafe',
    (tester) async {
      final runde = await pumpe(tester);
      // Auftrag 1 (Kunde) lösen, Auftrag 2 (Verkäufer) lösen → Vergleich.
      await loeseAuftrag(tester, runde);
      await loeseAuftrag(tester, runde);

      expect(runde.auftragIndex, 2);
      expect(runde.auftrag!.art, MarktAuftragArt.vergleich);
      expect(
        find.byKey(const ValueKey<String>('markt-bezahlen')),
        findsNothing,
        reason: 'Der Vergleich wird getippt, nicht bezahlt',
      );
      expect(
        find.byKey(const ValueKey<String>('markt-zuruecklegen')),
        findsNothing,
      );
      expect(find.byKey(MarktKeys.tisch), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('markt-stapel-a')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('markt-stapel-b')),
        findsOneWidget,
      );
      expect(
        textUnter(MarktKeys.stapelA, '${runde.auftrag!.stapelA}'),
        findsOneWidget,
      );
      expect(
        textUnter(MarktKeys.stapelB, '${runde.auftrag!.stapelB}'),
        findsOneWidget,
      );
      expect(
        find.text(runde.auftrag!.frageStapelwahl),
        findsOneWidget,
        reason: 'Wizzy stellt in Schritt 1 nur die Frage nach dem Stapel '
            '(Issue #7)',
      );
      expect(
        find.text(runde.auftrag!.frageZahlenwahl),
        findsNothing,
        reason: 'Die Zahl-Frage kommt erst nach der Stapelwahl',
      );
      for (var i = 0; i < runde.auftrag!.aufgabe.optionen.length; i++) {
        expect(
          find.byKey(ValueKey<String>('markt-antwort-$i')),
          findsNothing,
          reason: 'In Schritt 1 gibt es keine Antwort-Blase $i',
        );
      }

      // Größerer Stapel: Schritt 2 mit der Zahl-Frage und den Blasen.
      await waehleGroesserenStapel(tester, runde);
      expect(
        find.text(runde.auftrag!.frageZahlenwahl),
        findsOneWidget,
        reason: 'Schritt 2 fragt nach der Zahl',
      );
      for (var i = 0; i < runde.auftrag!.aufgabe.optionen.length; i++) {
        expect(
          find.byKey(ValueKey<String>('markt-antwort-$i')),
          findsOneWidget,
        );
      }

      // Falsche Blase: freundlich, kein Abzug.
      final frage = runde.auftrag!.aufgabe;
      final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);
      final falscherIndex = frage.optionen.indexOf(falsch);
      await tester.tap(
        find.byKey(ValueKey<String>('markt-antwort-$falscherIndex')),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        runde.erledigteAuftraege,
        2,
        reason: 'Kein Abzug, kein Fortschritt',
      );

      await tippeRichtigeBlase(tester, runde);
      expect(runde.erledigteAuftraege, 3);
      expect(find.text(MarktTexte.lob), findsOneWidget);
    },
  );

  testWidgets('Runde durchspielen: Ende mit XP, Münzen, Sternen und Sticker', (
    tester,
  ) async {
    final runde = await pumpe(tester);

    for (var auftrag = 0; auftrag < 5; auftrag++) {
      await loeseAuftrag(tester, runde);
    }
    await tester.pump(const Duration(milliseconds: 200));

    expect(runde.phase, MarktRundenPhase.abgeschlossen);
    // AP9: gemeinsames Rundenende im Bilderbuch-Stil (09_rundenende).
    expect(find.text('Runde geschafft!'), findsOneWidget);
    expect(find.text('Markt geschlossen!'), findsNothing);
    expect(find.byType(RundenEndeScreen), findsOneWidget);
    // Drei Sterne als Grafiken (keine Icons.star). `BilderbuchBild` packt
    // den Asset-Provider in ein ResizeImage (auflösungsgerecht dekodiert).
    expect(find.byIcon(Icons.star), findsNothing);
    String assetVon(Image image) {
      final provider = image.image;
      if (provider is AssetImage) return provider.assetName;
      if (provider is ResizeImage) {
        return (provider.imageProvider as AssetImage).assetName;
      }
      return provider.toString();
    }

    final sterne = find.descendant(
      of: find.byType(RundenEndeScreen),
      matching: find.byWidgetPredicate(
        (w) => w is Image && assetVon(w) == BilderbuchAssets.stern,
      ),
    );
    expect(
      sterne,
      findsNWidgets(3),
      reason: 'Perfekte Runde: drei gefüllte Sterne',
    );
    expect(
      find.text('+5 XP'),
      findsOneWidget,
      reason: '1 XP je Kundenauftrag (perfekte Runde)',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey<String>('markt-xp'))).data,
      '+5 XP',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey<String>('markt-muenzen')))
          .data,
      '+7',
      reason: 'Münz-Badge mit Münz-Grafik (Entwurf 09: „🪙 +5“)',
    );
    expect(find.text('Neuer Sticker'), findsOneWidget);
    expect(
      find.text('Glücks-Apfel'),
      findsOneWidget,
      reason: 'Die erste Runde schaltet das erste Waren-Motiv frei',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('markt-sticker-name')),
          )
          .data,
      'Glücks-Apfel',
    );

    // Fortschritt wurde geschrieben (N11-4 über lib/progress).
    expect(controller.xp, 5);
    expect(controller.marktSticker, 1);
    expect(controller.muenzen, 27, reason: '20 Start-Münzen + 7 Rundenbonus');
    expect(
      controller.klasse,
      Lernstand.startStufe,
      reason:
          'Der frische Start beginnt in Klasse 1 (bisherige '
          'Startstufe); 5 richtige Antworten steigen noch nicht auf',
    );
  });

  testWidgets('„Nochmal“ startet eine neue Runde, „Fertig“ beendet das Spiel', (
    tester,
  ) async {
    final runde = await pumpe(tester);
    for (var auftrag = 0; auftrag < 5; auftrag++) {
      await loeseAuftrag(tester, runde);
    }
    await tester.pump(const Duration(milliseconds: 200));

    // „Fertig“ beendet die Runde (Pop der Route) – hier zuerst „Nochmal“.
    await tester.tap(find.byKey(const ValueKey<String>('markt-nochmal')));
    // Die ersetzte Route blendet über mehrere Frames aus.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(
      find.byType(MarktScreen),
      findsOneWidget,
      reason: 'Genau eine neue Markt-Runde läuft',
    );
    expect(
      find.text('Runde geschafft!'),
      findsNothing,
      reason: 'Neue Runde läuft, kein Rundenende mehr',
    );
    expect(find.byKey(MarktKeys.spruch), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('markt-bezahlen')),
      findsOneWidget,
      reason: 'Die neue Runde beginnt mit einem Kundenauftrag',
    );
    expect(summe('0 €'), findsOneWidget);
  });

  testWidgets('Erreichbar über den Home-Screen und wieder zurück (N11-1)', (
    tester,
  ) async {
    setzeGroesse(tester, zielGroesse);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.bilderbuch, home: const HomeShell()),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final einstieg = find.byKey(const ValueKey<String>('home-markt'));
    expect(einstieg, findsOneWidget);
    expect(tester.getRect(einstieg).height, greaterThanOrEqualTo(72));

    await tester.tap(einstieg);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byType(MarktScreen),
      findsOneWidget,
      reason: 'Der Spiel-Screen ist offen',
    );
    expect(find.byKey(MarktKeys.spruch), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('markt-zurueck')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(const ValueKey<String>('home-markt')),
      findsOneWidget,
      reason: 'Zurück am Home-Screen',
    );
    expect(find.byType(MarktScreen), findsNothing);
  });

  testWidgets(
    'Teilen ab Klasse 3: Äpfel-Haufen und Tüten, Antwort-Blasen statt Kasse, '
    'falsch ohne Strafe (N11-2)',
    (tester) async {
      final runde = await pumpe(tester, klasse: 3);
      // Vier Aufträge lösen (Kunde, Verkäufer, Vergleich, Vielfach-Kauf) –
      // der fünfte ist das Teilen.
      for (var i = 0; i < 4; i++) {
        await loeseAuftrag(tester, runde);
      }

      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.teilen);
      expect(auftrag.aufgabe.zauberspruch, contains('÷'));
      // Äpfel-Haufen und Tüten sind als Stapel-Karten mit Preisschild sichtbar.
      expect(find.byKey(MarktKeys.teilenAepfel), findsOneWidget);
      expect(find.byKey(MarktKeys.teilenTueten), findsOneWidget);
      expect(
        textUnter(MarktKeys.teilenAepfel, '${auftrag.teilenAepfel}'),
        findsOneWidget,
      );
      expect(
        textUnter(MarktKeys.teilenTueten, '${auftrag.teilenTueten}'),
        findsOneWidget,
      );
      expect(
        find.text(
          '${auftrag.teilenAepfel} Äpfel gerecht auf ${auftrag.teilenTueten} '
          'Tüten. Wie viele in jede Tüte?',
        ),
        findsOneWidget,
        reason: 'Wizzy bettet die Aufgabe in die Markt-Situation ein',
      );
      expect(find.text(MarktSatz.fuer(auftrag).text), findsOneWidget);
      // Teilen wird getippt, nicht bezahlt.
      expect(
        find.byKey(const ValueKey<String>('markt-bezahlen')),
        findsNothing,
      );
      expect(find.byKey(MarktKeys.tisch), findsNothing);
      for (var i = 0; i < auftrag.aufgabe.optionen.length; i++) {
        expect(
          find.byKey(ValueKey<String>('markt-antwort-$i')),
          findsOneWidget,
        );
      }

      // Falsche Blase: freundlicher Anreiz, kein Abzug, neuer Versuch.
      final frage = auftrag.aufgabe;
      final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);
      await tester.tap(
        find.byKey(
          ValueKey<String>('markt-antwort-${frage.optionen.indexOf(falsch)}'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        runde.erledigteAuftraege,
        4,
        reason: 'Kein Abzug, kein Fortschritt',
      );
      expect(
        runde.auftrag,
        same(auftrag),
        reason: 'Dieselbe Aufgabe bleibt gestellt',
      );

      // Richtige Blase löst den Auftrag – die Runde schließt ab.
      await tippeRichtigeBlase(tester, runde);
      expect(runde.erledigteAuftraege, 5);
      await tester.pump(const Duration(seconds: 2));
      expect(runde.phase, MarktRundenPhase.abgeschlossen);
      expect(find.text('Runde geschafft!'), findsOneWidget);
    },
  );

  testWidgets(
    'Einstiegsstufe (AP5): Nach dem Kunden-Auftrag kommt das Zählen – ein '
    'Apfel-Stapel ohne Zahl auf dem Schild, Antwort-Blasen statt Kasse',
    (tester) async {
      final runde = await pumpe(tester, klasse: Lernstand.einstiegsStufe);
      expect(runde.auftrag!.art, MarktAuftragArt.kunde);
      expect(runde.auftrag!.zielBetrag, lessThanOrEqualTo(10));
      await loeseAuftrag(tester, runde);

      final auftrag = runde.auftrag!;
      expect(auftrag.art, MarktAuftragArt.zaehlen);
      // Ein Stapel, so viele Apfel-Bilder wie die Antwort, kein zweiter
      // Stapel – und die Anzahl steht nicht auf dem Schild („?“).
      expect(find.byKey(MarktKeys.stapelA), findsOneWidget);
      expect(find.byKey(MarktKeys.stapelB), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(MarktKeys.stapelA),
          matching: find.byType(Image),
        ),
        findsNWidgets(auftrag.aufgabe.antwort),
        reason: 'Das Kind zählt die Äpfel auf dem Stapel',
      );
      expect(textUnter(MarktKeys.stapelA, '?'), findsOneWidget);
      expect(
        textUnter(MarktKeys.stapelA, '${auftrag.aufgabe.antwort}'),
        findsNothing,
        reason: 'Die Antwort steht nicht auf dem Schild',
      );
      expect(find.text(MarktSatz.fuer(auftrag).text), findsOneWidget);
      // Zählen wird getippt, nicht bezahlt.
      expect(find.byKey(MarktKeys.bezahlen), findsNothing);
      expect(find.byKey(MarktKeys.tisch), findsNothing);
      expect(
        find.byKey(
          ValueKey<String>(
            'markt-antwort-${auftrag.aufgabe.optionen.length - 1}',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Falsche Blase: freundlich, der Auftrag bleibt; richtige löst ihn.
      final frage = auftrag.aufgabe;
      final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);
      await tester.tap(
        find.byKey(
          ValueKey<String>('markt-antwort-${frage.optionen.indexOf(falsch)}'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(runde.erledigteAuftraege, 1);
      expect(runde.auftrag, same(auftrag));
      await tippeRichtigeBlase(tester, runde);
      expect(runde.erledigteAuftraege, 2);
      expect(runde.klasse, Lernstand.einstiegsStufe);
    },
  );

  // ---- Mehrfach-Tipps zählen nicht als Fehler (Issue 86, AP1) ------------

  /// Findet das Hinweis-Banner (Typ und Key sind in beiden Spielen gleich).
  final Finder banner = find.byType(HinweisBanner);
  final Finder bannerKey = find.byKey(const ValueKey<String>('hinweis_banner'));

  /// Legt [betrag] in 1-€-Münzen auf den Tisch und drückt „Bezahlen“ –
  /// wie ein Kind, das daneben liegt.
  Future<void> bezahleFalsch(WidgetTester tester, int betrag) async {
    await tester.tap(find.byKey(const ValueKey<String>('markt-zuruecklegen')));
    await tester.pump(const Duration(milliseconds: 60));
    for (var i = 0; i < betrag; i++) {
      await tester.tap(find.byKey(const ValueKey<String>('markt-muenze-1')));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(summe('$betrag €'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('markt-bezahlen')));
    await tester.pump(const Duration(milliseconds: 150));
  }

  /// Startet den Markt mit einem Kind in Stufe 2 (wie die Abstiegstests der
  /// Abnahme), damit ein Abstieg sichtbar wird.
  Future<MarktRunde> pumpeStufe2(WidgetTester tester) async {
    controller = ProgressController(
      initialState: const ProgressState(lernstand: Lernstand(klasse: 2)),
    );
    addTearDown(controller.dispose);
    return pumpe(tester);
  }

  testWidgets('Issue 86 K2: „Bezahlen“ bei leerem Tisch – Hinweis-Banner statt '
      'Fehlerreaktion, kein Versuch, Lernstand unverändert', (tester) async {
    final runde = await pumpeStufe2(tester);
    expect(summe('0 €'), findsOneWidget, reason: 'Der Tisch ist leer');

    await tester.tap(find.byKey(const ValueKey<String>('markt-bezahlen')));
    await tester.pump(const Duration(milliseconds: 100));

    expect(banner, findsOneWidget, reason: 'Das Hinweis-Banner erscheint');
    expect(bannerKey, findsOneWidget, reason: 'Mit dem Key hinweis_banner');
    expect(find.text(MarktTexte.hinweisLeererTisch), findsOneWidget);
    expect(
      find.byKey(MarktKeys.hinweis),
      findsNothing,
      reason: 'Keine Fehlerreaktion der Tisch-Karte',
    );
    expect(
      find.text(MarktTexte.tisch),
      findsOneWidget,
      reason: 'Die Zeile „Auf dem Tisch“ bleibt statt des Hinweises',
    );
    expect(
      find.byKey(MarktKeys.bezahlen).hitTestable(),
      findsOneWidget,
      reason: 'Der Knopf bleibt aktiv und tippt durch das Banner',
    );
    expect(runde.versuche, 0, reason: 'Kein Versuch');
    expect(controller.klasse, 2);
    expect(
      controller.state.lernstand.fehlerInFolge,
      0,
      reason: 'Nichts an den Lernstand gemeldet',
    );
    expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

    // Noch zweimal: weiterhin nichts gezählt, das Banner ersetzt sich.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const ValueKey<String>('markt-bezahlen')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(banner, findsOneWidget);
    }
    expect(runde.versuche, 0);
    expect(controller.state.lernstand.fehlerInFolge, 0);

    // Das Banner blendet nach 3 s von selbst aus.
    await tester.pump(const Duration(seconds: 4));
    expect(banner, findsNothing, reason: 'Automatisch ausgeblendet');

    // Danach zählt ein falscher Betrag normal (Kriterium 2, letzter Satz).
    final ziel = runde.auftrag!.zielBetrag;
    await bezahleFalsch(tester, ziel == 1 ? 2 : 1);
    expect(
      find.byKey(MarktKeys.hinweis),
      findsOneWidget,
      reason: 'Neuer Fehler: die bestehende Fehlerreaktion',
    );
    expect(banner, findsNothing);
    expect(runde.versuche, 1);
    expect(controller.state.lernstand.fehlerInFolge, 1);
  });

  testWidgets('Issue 86: Eine neue Eingabe beendet das Hinweis-Banner sofort', (
    tester,
  ) async {
    await pumpe(tester);
    await tester.tap(find.byKey(const ValueKey<String>('markt-bezahlen')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(banner, findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('markt-muenze-5')));
    await tester.pump(const Duration(milliseconds: 60));
    expect(banner, findsNothing, reason: 'Geld hinlegen beendet den Hinweis');
    expect(summe('5 €'), findsOneWidget);
  });

  testWidgets(
    'Issue 86 K1: Dreimal „Bezahlen“ mit derselben falschen Summe – genau ein '
    'Fehler, Stufe unverändert; Wiederholung zeigt das Hinweis-Banner',
    (tester) async {
      final runde = await pumpeStufe2(tester);
      final ziel = runde.auftrag!.zielBetrag;
      final falsch = ziel == 1 ? 2 : 1;

      // Erster Tipp: neuer Fehler – die bestehende Fehlerreaktion.
      await bezahleFalsch(tester, falsch);
      expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
      expect(banner, findsNothing, reason: 'Beim ersten Fehler kein Banner');
      expect(find.text(MarktTexte.hinweis), findsOneWidget);
      expect(runde.versuche, 1);
      expect(controller.state.lernstand.fehlerInFolge, 1);

      // Zweiter und dritter Tipp, unveränderte Summe: Hinweis-Banner statt
      // Fehlerreaktion, kein weiterer Versuch, kein weiterer Fehler.
      for (var wiederholung = 2; wiederholung <= 3; wiederholung++) {
        await tester.tap(find.byKey(const ValueKey<String>('markt-bezahlen')));
        await tester.pump(const Duration(milliseconds: 100));
        expect(banner, findsOneWidget, reason: 'Wiederholung $wiederholung');
        expect(find.text(MarktTexte.hinweisWiederholt), findsOneWidget);
        expect(
          find.byKey(MarktKeys.hinweis),
          findsNothing,
          reason: 'Wiederholung $wiederholung: keine Fehlerreaktion',
        );
        expect(
          find.text(MarktTexte.tisch),
          findsOneWidget,
          reason: 'Die Tisch-Karte zeigt wieder ihre Zeile',
        );
      }
      expect(runde.versuche, 1, reason: 'Wiederholungen zählen nicht');
      expect(
        controller.state.lernstand.fehlerInFolge,
        1,
        reason: 'Genau ein Fehler statt drei – kein Abstieg',
      );
      expect(controller.klasse, 2, reason: 'Stufe und Sterne sinken nicht');
      expect(tester.takeException(), isNull);

      // Richtig bezahlen klappt danach wie bisher (Quote 1/2 statt 1/4).
      await tester.tap(
        find.byKey(const ValueKey<String>('markt-zuruecklegen')),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(banner, findsNothing);
      await bezahleRichtig(tester, runde);
      expect(runde.erledigteAuftraege, 1);
      expect(runde.versuche, 2);
      expect(find.text(MarktTexte.lob), findsOneWidget);
    },
  );

  testWidgets(
    'Issue 86 K3: Geänderte falsche Summe ist ein neuer Fehler; Rückkehr zu '
    'einer gezählten Summe zählt nicht erneut',
    (tester) async {
      final runde = await pumpeStufe2(tester);
      final ziel = runde.auftrag!.zielBetrag;
      final falsch1 = ziel == 1 ? 2 : 1;
      final falsch2 = [3, 4, 5].firstWhere((s) => s != ziel);

      await bezahleFalsch(tester, falsch1);
      expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
      expect(controller.state.lernstand.fehlerInFolge, 1);

      await bezahleFalsch(tester, falsch2);
      expect(
        find.byKey(MarktKeys.hinweis),
        findsOneWidget,
        reason: 'Geänderte falsche Summe: die Fehlerreaktion',
      );
      expect(banner, findsNothing);
      expect(runde.versuche, 2);
      expect(controller.state.lernstand.fehlerInFolge, 2);

      await bezahleFalsch(tester, falsch1);
      expect(banner, findsOneWidget, reason: 'Rückkehr: Hinweis-Banner');
      expect(find.byKey(MarktKeys.hinweis), findsNothing);
      expect(runde.versuche, 2, reason: 'Kein neuer Versuch');
      expect(
        controller.state.lernstand.fehlerInFolge,
        2,
        reason: 'Weiterhin zwei Fehler – kein Abstieg',
      );
      expect(controller.klasse, 2);
    },
  );

  testWidgets(
    'Issue 86 K4: Drei echte Fehler mit verschiedenen falschen Summen senken '
    'die Stufe weiterhin; der Zähler steht danach auf 0',
    (tester) async {
      final runde = await pumpeStufe2(tester);
      final ziel = runde.auftrag!.zielBetrag;
      final falsche = [1, 2, 3, 4, 5].where((s) => s != ziel).take(3).toList();

      for (var i = 0; i < 3; i++) {
        await bezahleFalsch(tester, falsche[i]);
        expect(
          find.byKey(MarktKeys.hinweis),
          findsOneWidget,
          reason: 'Fehler ${i + 1}: die bestehende Fehlerreaktion',
        );
        expect(banner, findsNothing);
      }
      expect(runde.versuche, 3);
      expect(
        controller.klasse,
        1,
        reason:
            'Abstieg nach drei echten Fehlern '
            'wie bisher (Stufe 2 → Stufe 1)',
      );
      expect(controller.state.lernstand.fehlerInFolge, 0);
      expect(
        runde.phase,
        MarktRundenPhase.einkauf,
        reason: 'Der Auftrag bleibt gestellt',
      );

      // Ein vierter Tipp auf eine schon gezählte Summe meldet nichts – der
      // Fehlerzähler des Lernstands bleibt auf 0.
      await bezahleFalsch(tester, falsche.first);
      expect(banner, findsOneWidget);
      expect(find.byKey(MarktKeys.hinweis), findsNothing);
      expect(controller.state.lernstand.fehlerInFolge, 0);
      expect(runde.versuche, 3);
    },
  );

  testWidgets(
    'Issue 86: Antwort-Blase – wiederholter Tipp auf dieselbe falsche Option '
    'zeigt das Hinweis-Banner ohne weiteren Fehler',
    (tester) async {
      final runde = await pumpe(tester);
      // Auftrag 1 (Kunde) und 2 (Verkäufer) lösen → Auftrag 3 ist der
      // Stapel-Vergleich mit Antwort-Blasen.
      await loeseAuftrag(tester, runde);
      await loeseAuftrag(tester, runde);
      expect(runde.auftrag!.art, MarktAuftragArt.vergleich);
      // Issue #7: Erst den größeren Stapel wählen, dann stehen die Blasen.
      await waehleGroesserenStapel(tester, runde);

      final frage = runde.auftrag!.aufgabe;
      final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);
      final index = frage.optionen.indexOf(falsch);
      final blase = find.byKey(ValueKey<String>('markt-antwort-$index'));
      final fehlerVor = controller.state.lernstand.fehlerInFolge;

      await tester.tap(blase);
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        controller.state.lernstand.fehlerInFolge,
        fehlerVor + 1,
        reason: 'Erster Tipp: ein Fehler',
      );
      expect(banner, findsNothing);

      await tester.tap(blase);
      await tester.pump(const Duration(milliseconds: 100));
      expect(banner, findsOneWidget, reason: 'Wiederholung: Hinweis-Banner');
      expect(find.text(MarktTexte.hinweisWiederholtBlase), findsOneWidget);
      expect(
        controller.state.lernstand.fehlerInFolge,
        fehlerVor + 1,
        reason: 'Kein weiterer Fehler',
      );
      expect(runde.versuche, 3, reason: 'Zwei gelöste + ein gezählter Versuch');

      // Die Option bleibt bedienbar – die richtige Blase löst den Auftrag.
      await tippeRichtigeBlase(tester, runde);
      expect(runde.erledigteAuftraege, 3);
      expect(banner, findsNothing);
    },
  );

  // UI-Standard (beide Zielgerät-Auflösungen, Portrait; Akzeptanz des
  // UI-Upgrades): kein Überlauf/keine Überlappung, Touch-Ziele ≥ 72 dp.
  for (final groesse in <Size>[const Size(600, 960), const Size(800, 1280)]) {
    testWidgets(
      'UI-Standard ${groesse.width}×${groesse.height} dp: kein Überlauf, '
      'Touch-Ziele ≥ 72 dp',
      (tester) async {
        setzeGroesse(tester, groesse);

        await pumpe(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf/keine Überlappung',
        );

        final zurueck = tester.getRect(
          find.byKey(const ValueKey<String>('markt-zurueck')),
        );
        expect(zurueck.width, greaterThanOrEqualTo(72));
        expect(zurueck.height, greaterThanOrEqualTo(72));

        final blase = tester.getRect(find.byKey(MarktKeys.spruch));
        expect(blase.left, greaterThanOrEqualTo(0));
        expect(blase.right, lessThanOrEqualTo(groesse.width));

        final tisch = tester.getRect(find.byKey(MarktKeys.tisch));
        final bezahlen = tester.getRect(
          find.byKey(const ValueKey<String>('markt-bezahlen')),
        );
        final zuruecklegen = tester.getRect(
          find.byKey(const ValueKey<String>('markt-zuruecklegen')),
        );
        expect(bezahlen.height, greaterThanOrEqualTo(72));
        expect(bezahlen.width, greaterThanOrEqualTo(72));
        expect(zuruecklegen.height, greaterThanOrEqualTo(72));
        expect(
          tisch.overlaps(bezahlen),
          isFalse,
          reason: 'Tisch und Kasse überlappen nicht',
        );
        expect(bezahlen.bottom, lessThanOrEqualTo(groesse.height));
        // Der Tisch überlappt weder Blase noch Geld-Schlitten.
        expect(tisch.overlaps(blase), isFalse);
        for (final wert in <int>[1, 2, 5, 10, 20, 50]) {
          final schluessel = wert >= 20
              ? 'markt-schein-$wert'
              : 'markt-muenze-$wert';
          expect(
            tisch.overlaps(
              tester.getRect(find.byKey(ValueKey<String>(schluessel))),
            ),
            isFalse,
            reason: '$schluessel liegt unter dem Tisch',
          );
        }

        // Alle Münz-/Schein-Stücke sind große Touch-Ziele im Bildschirm.
        for (final wert in <int>[1, 2, 5, 10, 20, 50]) {
          final schluessel = wert >= 20
              ? 'markt-schein-$wert'
              : 'markt-muenze-$wert';
          final chip = tester.getRect(find.byKey(ValueKey<String>(schluessel)));
          expect(
            chip.width,
            greaterThanOrEqualTo(72),
            reason: '$schluessel Breite',
          );
          expect(
            chip.height,
            greaterThanOrEqualTo(72),
            reason: '$schluessel Höhe',
          );
          expect(chip.top, greaterThanOrEqualTo(0));
          expect(chip.bottom, lessThanOrEqualTo(groesse.height));
        }
        // Die Summe steht im Tisch.
        expect(
          tisch.contains(tester.getRect(find.byKey(MarktKeys.summe)).center),
          isTrue,
        );
      },
    );

    testWidgets(
      'UI-Standard ${groesse.width}×${groesse.height} dp im Stapel-Vergleich: '
      'Stapel-Tap-Flächen und Antwort-Blasen ≥ 72 dp, keine Überlappung',
      (tester) async {
        setzeGroesse(tester, groesse);

        final runde = await pumpe(tester);
        // Auftrag 1 (Kunde) und 2 (Verkäufer) lösen → Auftrag 3 ist der
        // Stapel-Vergleich: Schritt 1 mit den antippbaren Stapeln.
        await loeseAuftrag(tester, runde);
        await loeseAuftrag(tester, runde);
        expect(runde.auftrag!.art, MarktAuftragArt.vergleich);
        expect(runde.stapelwahlOffen, isTrue);
        expect(tester.takeException(), isNull);

        final blase = tester.getRect(find.byKey(MarktKeys.spruch));
        final stapelA = tester.getRect(find.byKey(MarktKeys.stapelA));
        final stapelB = tester.getRect(find.byKey(MarktKeys.stapelB));
        expect(
          stapelA.overlaps(stapelB),
          isFalse,
          reason: 'Die Stapel überlappen sich nicht',
        );
        expect(stapelA.overlaps(blase), isFalse);
        // Issue #7: Die Tap-Flächen um die Karten sind mindestens 72 × 72 dp
        // und überlappen einander nicht.
        final flaecheA = tester.getRect(stapelFlaeche(0));
        final flaecheB = tester.getRect(stapelFlaeche(1));
        for (final (name, flaeche) in [('A', flaecheA), ('B', flaecheB)]) {
          expect(flaeche.width, greaterThanOrEqualTo(72), reason: 'Stapel $name Breite');
          expect(flaeche.height, greaterThanOrEqualTo(72), reason: 'Stapel $name Höhe');
        }
        expect(flaecheA.contains(stapelA.center), isTrue, reason: 'Fläche A umschließt Stapel A');
        expect(flaecheB.contains(stapelB.center), isTrue, reason: 'Fläche B umschließt Stapel B');
        expect(flaecheA.overlaps(flaecheB), isFalse,
            reason: 'Die Tap-Flächen der Stapel überlappen nicht');

        // Schritt 2: Blasen erscheinen.
        await waehleGroesserenStapel(tester, runde);
        expect(runde.stapelwahlOffen, isFalse);
        for (var i = 0; i < 3; i++) {
          final antwort = tester.getRect(
            find.byKey(ValueKey<String>('markt-antwort-$i')),
          );
          expect(
            antwort.width,
            greaterThanOrEqualTo(72),
            reason: 'Blase $i Breite',
          );
          expect(
            antwort.height,
            greaterThanOrEqualTo(72),
            reason: 'Blase $i Höhe',
          );
          expect(antwort.bottom, lessThanOrEqualTo(groesse.height));
          expect(
            antwort.overlaps(blase),
            isFalse,
            reason: 'Blase $i überlappt die Sprechblase nicht',
          );
        }
      },
    );

    testWidgets(
      'UI-Standard ${groesse.width}×${groesse.height} dp im Teilen (ab Klasse '
      '3): Blasen und Stapel-Karten ≥ 72 dp, keine Überlappung',
      (tester) async {
        setzeGroesse(tester, groesse);

        final runde = await pumpe(tester, klasse: 3);
        // Vier Aufträge lösen → der fünfte ist das Teilen (Klasse 3).
        for (var i = 0; i < 4; i++) {
          await loeseAuftrag(tester, runde);
        }
        expect(runde.auftrag!.art, MarktAuftragArt.teilen);
        expect(tester.takeException(), isNull);

        final blase = tester.getRect(find.byKey(MarktKeys.spruch));
        final aepfel = tester.getRect(find.byKey(MarktKeys.teilenAepfel));
        final tueten = tester.getRect(find.byKey(MarktKeys.teilenTueten));
        expect(
          aepfel.overlaps(tueten),
          isFalse,
          reason: 'Haufen und Tüten überlappen nicht',
        );
        expect(aepfel.overlaps(blase), isFalse);
        expect(tueten.overlaps(blase), isFalse);
        for (final karte in [aepfel, tueten]) {
          expect(karte.width, greaterThanOrEqualTo(72));
          expect(karte.height, greaterThanOrEqualTo(72));
          expect(karte.top, greaterThanOrEqualTo(0));
        }

        // Klasse 3 zeigt 4 Antwort-Blasen (Klasse 3–4, Entwurf) – alle großen
        // Touch-Ziele im Bildschirm, ohne die Sprechblase zu überlappen.
        final anzahl = runde.auftrag!.aufgabe.optionen.length;
        expect(anzahl, 4);
        for (var i = 0; i < anzahl; i++) {
          final antwort = tester.getRect(
            find.byKey(ValueKey<String>('markt-antwort-$i')),
          );
          expect(
            antwort.width,
            greaterThanOrEqualTo(72),
            reason: 'Blase $i Breite',
          );
          expect(
            antwort.height,
            greaterThanOrEqualTo(72),
            reason: 'Blase $i Höhe',
          );
          expect(antwort.bottom, lessThanOrEqualTo(groesse.height));
          expect(
            antwort.overlaps(blase),
            isFalse,
            reason: 'Blase $i überlappt die Sprechblase nicht',
          );
        }
      },
    );
  }

  // Issue #7 „Mathe-Markt Vergleich: zwei Fragen, aber nur Antworten für
  // eine“: Der Vergleichs-Auftrag läuft zweistufig – erst Stapelwahl mit
  // Fehlerklang beim falschen Stapel, dann die bisherige Zahlenwahl – und
  // zählt in der Runde genau einmal. Der Audio-Dienst zeichnet über ein
  // aufzeichnendes Backend auf, sodass die Klänge ohne Ton prüfbar sind.
  group('Issue #7: Stapel-Vergleich – erst Stapel wählen, dann die Zahl', () {
    final banner = find.byType(HinweisBanner);

    /// Bringt den Screen im Zielmaß [groesse] in den Vergleichs-Auftrag
    /// (Auftrag 3) und liefert die Runde samt Backend – das Protokoll ist
    /// ab hier leer, nur die Klänge des Vergleichs stehen darin.
    Future<(MarktRunde, RecordingSoundBackend)> vergleichsScreen(
      WidgetTester tester, [
      Size groesse = zielGroesse,
    ]) async {
      setzeGroesse(tester, groesse);
      final backend = RecordingSoundBackend();
      final audio = AudioService(backend: backend);
      addTearDown(audio.dispose);
      final runde = await pumpe(tester, audio: audio);
      await loeseAuftrag(tester, runde);
      await loeseAuftrag(tester, runde);
      expect(runde.auftrag!.art, MarktAuftragArt.vergleich);
      expect(runde.stapelwahlOffen, isTrue);
      backend.calls.clear();
      return (runde, backend);
    }

    /// Assets der seit dem letzten Aufruf gespielten Effekte.
    List<String> gespielt(RecordingSoundBackend backend) =>
        backend.plays.map((call) => call.asset!).toList();

    /// Key des kleineren bzw. größeren Stapels (Karte, nicht Tap-Fläche).
    Key stapelKarte(MarktRunde runde, {required bool groesserer}) {
      final a = runde.auftrag!.istGroessererStapel(0);
      return (groesserer == a) ? MarktKeys.stapelA : MarktKeys.stapelB;
    }

    testWidgets(
      'AK1: Schritt 1 zeigt „Welcher Stapel hat mehr Äpfel?“, zwei Stapel '
      'und keine Antwort-Blasen; beide Stapel sind antippbar, jede Tap-Fläche '
      'mindestens 72 × 72 dp',
      (tester) async {
        for (final groesse in <Size>[
          const Size(600, 960),
          const Size(800, 1280),
        ]) {
          final (runde, _) = await vergleichsScreen(tester, groesse);
          final auftrag = runde.auftrag!;
          expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

          expect(find.text('Welcher Stapel hat mehr Äpfel?'), findsOneWidget);
          expect(find.text('Wie viele mehr?'), findsNothing);
          expect(find.text('Welcher Stapel hat mehr Äpfel? Wie viele mehr?'), findsNothing);
          for (var i = 0; i < auftrag.aufgabe.optionen.length; i++) {
            expect(
              find.byKey(MarktKeys.antwort(i)),
              findsNothing,
              reason: 'Keine Antwort-Blase $i in Schritt 1',
            );
          }
          expect(find.byType(AntwortBlase), findsNothing);
          expect(find.byKey(MarktKeys.bezahlen), findsNothing);
          expect(find.byKey(MarktKeys.stapelA), findsOneWidget);
          expect(find.byKey(MarktKeys.stapelB), findsOneWidget);
          expect(
            textUnter(MarktKeys.stapelA, '${auftrag.stapelA}'),
            findsOneWidget,
          );
          expect(
            textUnter(MarktKeys.stapelB, '${auftrag.stapelB}'),
            findsOneWidget,
          );

          // Die Tap-Fläche ist ein Vorfahre der Karte (ein Tipp auf die Karte
          // trifft sie) und mindestens 72 × 72 dp; beide überlappen nicht.
          final flaecheA = tester.getRect(stapelFlaeche(0));
          final flaecheB = tester.getRect(stapelFlaeche(1));
          for (final (name, flaeche) in [('A', flaecheA), ('B', flaecheB)]) {
            expect(
              flaeche.width,
              greaterThanOrEqualTo(72),
              reason: 'Tap-Fläche Stapel $name Breite bei $groesse',
            );
            expect(
              flaeche.height,
              greaterThanOrEqualTo(72),
              reason: 'Tap-Fläche Stapel $name Höhe bei $groesse',
            );
          }
          expect(
            flaecheA.overlaps(flaecheB),
            isFalse,
            reason: 'Die Tap-Flächen überlappen nicht',
          );
          for (final (karte, flaeche) in [
            (MarktKeys.stapelA, stapelFlaeche(0)),
            (MarktKeys.stapelB, stapelFlaeche(1)),
          ]) {
            // Der Karten-Key liegt auf der Tap-Fläche: Sie umschließt den
            // GestureDetector mit dem touch-Key und trifft überall, auch
            // zwischen den Äpfeln (die Karte allein träfe dort nichts).
            expect(
              find.descendant(of: find.byKey(karte), matching: flaeche),
              findsOneWidget,
              reason: 'Der touch-Key liegt unter dem Karten-Key',
            );
            expect(
              find.descendant(
                of: find.byKey(karte),
                matching: find.byType(GestureDetector),
              ),
              findsWidgets,
              reason: 'Ein Tipp auf die Karte trifft ihren GestureDetector',
            );
            expect(
              find.byKey(karte).hitTestable(),
              findsOneWidget,
              reason: 'Der Stapel ist an der Karten-Mitte antreffbar',
            );
            expect(
              find.descendant(
                of: find.byKey(karte),
                matching: find.byType(PreisSchild),
              ),
              findsOneWidget,
              reason: 'Preisschild (Anzahl) bleibt unter dem Karten-Key',
            );
          }
          expect(flaecheA.contains(tester.getRect(find.byKey(MarktKeys.stapelA)).center), isTrue);
          expect(flaecheB.contains(tester.getRect(find.byKey(MarktKeys.stapelB)).center), isTrue);

          await tester.pumpWidget(const SizedBox());
        }
      },
    );

    testWidgets(
      'AK2: Falscher Stapel spielt den Fehlerklang, bleibt in Schritt 1 '
      '(Text und Blasen unverändert) und verzeichnet keinen Fehlversuch',
      (tester) async {
        final (runde, backend) = await vergleichsScreen(tester);
        final fehlerVor = controller.state.lernstand.fehlerInFolge;
        final kleiner = stapelKarte(runde, groesserer: false);

        for (var i = 1; i <= 2; i++) {
          await tester.tap(find.byKey(kleiner));
          await tester.pump(const Duration(milliseconds: 100));

          expect(
            gespielt(backend),
            everyElement(AudioService.wrongAsset),
            reason: 'Tipp $i: nur der bestehende Fehlerklang',
          );
          expect(gespielt(backend), hasLength(i));
          expect(runde.stapelwahlOffen, isTrue, reason: 'Tipp $i: Schritt 1 bleibt');
          expect(find.text('Welcher Stapel hat mehr Äpfel?'), findsOneWidget);
          expect(find.text('Wie viele mehr?'), findsNothing);
          expect(find.byType(AntwortBlase), findsNothing);
          expect(banner, findsNothing, reason: 'kein Hinweis-Banner');
          expect(runde.versuche, 2, reason: 'Tipp $i: kein Versuch');
          expect(runde.erledigteAuftraege, 2);
          expect(
            controller.state.lernstand.fehlerInFolge,
            fehlerVor,
            reason: 'Tipp $i: kein Fehlversuch im Lernstand',
          );
        }
      },
    );

    testWidgets(
      'AK3: Größerer Stapel wechselt zu „Wie viele mehr?“ und zeigt die '
      'Blasen; falsche Zahl spielt den Fehlerklang, richtige Zahl löst wie '
      'bisher',
      (tester) async {
        final (runde, backend) = await vergleichsScreen(tester);
        final auftrag = runde.auftrag!;
        final groesser = stapelKarte(runde, groesserer: true);
        final kleiner = stapelKarte(runde, groesserer: false);

        await tester.tap(find.byKey(groesser));
        await tester.pump(const Duration(milliseconds: 120));

        expect(find.text('Wie viele mehr?'), findsOneWidget);
        expect(find.text('Welcher Stapel hat mehr Äpfel?'), findsNothing);
        expect(runde.stapelwahlOffen, isFalse);
        for (var i = 0; i < auftrag.aufgabe.optionen.length; i++) {
          expect(find.byKey(MarktKeys.antwort(i)), findsOneWidget);
        }
        expect(gespielt(backend), isEmpty, reason: 'kein Klang beim richtigen Stapel');
        expect(runde.versuche, 2, reason: 'Die Stapelwahl zählt nicht');
        expect(runde.erledigteAuftraege, 2, reason: 'der Auftrag ist noch offen');

        // Ab Schritt 2 reagieren die Stapel nicht mehr.
        await tester.tap(find.byKey(kleiner));
        await tester.pump(const Duration(milliseconds: 100));
        expect(gespielt(backend), isEmpty);
        expect(find.text('Wie viele mehr?'), findsOneWidget);
        expect(runde.stapelwahlOffen, isFalse);

        // Falsche Zahl: Fehlerklang wie bisher, ein Versuch.
        final frage = auftrag.aufgabe;
        final falsch = frage.optionen.firstWhere((o) => o != frage.antwort);
        final falscherIndex = frage.optionen.indexOf(falsch);
        await tester.tap(find.byKey(ValueKey<String>('markt-antwort-$falscherIndex')));
        await tester.pump(const Duration(milliseconds: 120));
        expect(gespielt(backend), [AudioService.wrongAsset]);
        expect(runde.versuche, 3);
        expect(runde.erledigteAuftraege, 2);
        expect(find.text('Wie viele mehr?'), findsOneWidget);

        // Richtige Zahl: Lob wie bisher.
        await tippeRichtigeBlase(tester, runde);
        expect(runde.erledigteAuftraege, 3);
        expect(runde.phase, MarktRundenPhase.lob);
        expect(find.text(MarktTexte.lob), findsOneWidget);
        expect(gespielt(backend).last, AudioService.solvedAsset);
      },
    );

    testWidgets(
      'AK4: Nach mehreren falschen Stapeln zählt die Runde den Auftrag genau '
      'einmal – die ganze Runde endet 5/5 mit drei Sternen',
      (tester) async {
        final (runde, backend) = await vergleichsScreen(tester);
        final fehlerVor = controller.state.lernstand.fehlerInFolge;
        final groesser = stapelKarte(runde, groesserer: true);
        final kleiner = stapelKarte(runde, groesserer: false);

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byKey(kleiner));
          await tester.pump(const Duration(milliseconds: 60));
        }
        await tester.tap(find.byKey(groesser));
        await tester.pump(const Duration(milliseconds: 120));
        await tippeRichtigeBlase(tester, runde);

        expect(gespielt(backend), [
          AudioService.wrongAsset,
          AudioService.wrongAsset,
          AudioService.wrongAsset,
          AudioService.solvedAsset,
        ]);
        expect(runde.erledigteAuftraege, 3, reason: 'der Auftrag zählt einmal');
        expect(runde.versuche, 3, reason: 'nur die richtige Zahl ist ein Versuch');
        expect(controller.state.lernstand.fehlerInFolge, fehlerVor);

        // Runde zu Ende: 5 von 5, drei Sterne, fünf Meldungen „richtig“.
        await tester.pump(const Duration(seconds: 2));
        await loeseAuftrag(tester, runde);
        await loeseAuftrag(tester, runde);
        await tester.pump(const Duration(milliseconds: 300));
        expect(runde.phase, MarktRundenPhase.abgeschlossen);
        expect(runde.ergebnis!.erledigteAuftraege, 5);
        expect(runde.ergebnis!.versuche, 5);
        expect(runde.ergebnis!.sterne, 3);
        expect(find.text('+5 XP'), findsOneWidget);
      },
    );
  });
}
