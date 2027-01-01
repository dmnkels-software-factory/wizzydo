import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';

import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #88 „Duell pausiert bei Eltern-Bereich, Bottom-Sheet
/// und Hintergrund“).
///
/// Akzeptanzkriterien der Spezifikation:
/// 1. „Ist während eines laufenden Duells der Eltern-Bereich offen, ändern
///    sich Funkis Fortschritt und die Duell-Uhr trotz beliebig langer
///    Wartezeit nicht; Funki gewinnt nicht.“
/// 2. „Ist während eines laufenden Duells ein Bottom-Sheet offen, ändert sich
///    der Duell-Zustand nicht; Funki gewinnt nicht.“
/// 3. „Wechselt die App während des Duells in den Hintergrund, steht das
///    Duell still; nach Rückkehr läuft es ohne Nachteil weiter.“
///
/// Alle Tests starten die echte App-Wurzel (`LernolinoApp` aus `main.dart`)
/// in den Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus:
/// 800×1280 dp), öffnen das Rechen-Duell über die Home-Karte und spielen den
/// Ablauf wie ein Nutzer: langer Druck auf den Lautsprecher, Erwachsenen-
/// Sperre am Ziffernblock bestehen, Eltern-Sheet offen lassen, Schließen durch
/// Tipp daneben bzw. die Zurück-Taste, Background-Wechsel über die
/// Lifecycle-Kette von Android. Geprüft wird nur am Sichtbaren: Funkis Grafik
/// und Blase, das Spruch-Band, die Sterne, das Rundenende.
///
/// Die „Duell-Uhr“ liest der Test wie ein Kind am Verhalten Funkis: Er
/// antwortet nach Ablauf seiner Restzeit. Ein Kontrolllauf misst zunächst,
/// wann Funki auf Aufgabe 1 antwortet (T). Der Hauptlauf spielt bis T minus
/// Restzeit, pausiert lange und misst nach dem Fortsetzen erneut: Steht die
/// Uhr wirklich still, antwortet Funki nach genau der Restzeit – nicht sofort
/// (Uhr heimlich weitergelaufen) und nicht nach der vollen Zeit (neu
/// gestartet). Interne Felder der Duell-Logik werden nicht gelesen.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den gespeicherten Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Feiner Frame-Schritt für lange Wartezeiten: 250 ms. Würde das Duell
  /// heimlich weiterlaufen, antwortete Funki nach 12 s (Klasse 1, Holz-Liga,
  /// `DuellRunde.drachenVerzoegerung`, Issue #9 AP1) – binnen jeder Wartezeit.
  const warteSchritt = Duration(milliseconds: 250);

  /// Setzt den App-Lifecycle nach dem Test zuverlässig zurück auf `resumed`,
  /// damit nachfolgende Tests nie in `paused` starten.
  void resetLifecycle(WidgetTester tester) {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  /// Matcht eine Dauer im geschlossenen Bereich [min, max].
  Matcher dauerZwischen(Duration min, Duration max) => predicate<Duration>(
    (dauer) => dauer >= min && dauer <= max,
    'liegt zwischen $min und $max',
  );

  /// Startet die echte App-Wurzel in der Zielgröße [groesse] mit festem
  /// Duell-Seed (deterministische Aufgaben und Drachen-Tipper); der
  /// Home-Screen ist sichtbar.
  Future<void> starteAppFuerDuell(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Dekodiert alle angezeigten Grafiken, ohne die Uhr vorzudrehen, und
  /// speichert ein Bildschirmfoto nach `build/abnahme-bilder/`.
  Future<void> foto(WidgetTester tester, String name) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump();
    await bildschirmfoto(tester, name);
  }

  /// Lässt [gesamtdauer] in feinen, realistischen Frame-Schritten verstreichen
  /// (kein künstlicher Zeitsprung).
  Future<void> lasseZeitVergehen(
    WidgetTester tester,
    Duration gesamtdauer, {
    Duration schritt = const Duration(milliseconds: 100),
  }) async {
    var restMs = gesamtdauer.inMilliseconds;
    final schrittMs = schritt.inMilliseconds;
    while (restMs > 0) {
      final jetzt = restMs < schrittMs ? restMs : schrittMs;
      await tester.pump(Duration(milliseconds: jetzt));
      restMs -= jetzt;
    }
  }

  /// Prüft am Sichtbaren, dass das Duell an gleicher Stelle steht: Funki
  /// überlegt weiter (Denk-Grafik, Denk-Blase, keine Wahl-Blase), dieselbe
  /// Aufgabe steht auf dem Spruch-Band, kein Lob-Band, die Punkte und Sterne
  /// unverändert, kein Rundenende – Funki hat nicht gewonnen.
  void erwarteDuellUnveraendert(
    WidgetTester tester, {
    required String zeitpunkt,
    required String aufgabe,
    int sterneKind = 0,
    int sterneFunki = 0,
    int punkte = 0,
  }) {
    expect(
      duell(),
      findsOneWidget,
      reason: '$zeitpunkt: Das Duell steht weiter im Bild.',
    );
    expect(
      imDuell(find.byKey(DuellKeys.dracheWahl)),
      findsNothing,
      reason: '$zeitpunkt: Funki darf nicht geantwortet haben.',
    );
    expect(
      imDuell(find.byKey(DuellKeys.dracheDenkt)),
      findsOneWidget,
      reason: '$zeitpunkt: Funki überlegt noch.',
    );
    expect(
      funkiGrafik(tester),
      BilderbuchAssets.dracheDenkt,
      reason: '$zeitpunkt: Funkis Grafik bleibt „drache_denkt“.',
    );
    expect(
      duellSpruch(),
      findsOneWidget,
      reason: '$zeitpunkt: Das Spruch-Band steht weiter.',
    );
    expect(
      duellSpruchVon(tester),
      aufgabe,
      reason: '$zeitpunkt: Es steht weiterhin dieselbe Aufgabe.',
    );
    expect(
      imDuell(find.byKey(DuellKeys.lob)),
      findsNothing,
      reason: '$zeitpunkt: Kein Lob-Band.',
    );
    expect(
      find.descendant(
        of: imDuell(find.byKey(DuellKeys.punkte)),
        matching: find.text(DuellTexte.punkte(punkte)),
      ),
      findsOneWidget,
      reason: '$zeitpunkt: Punkte-Badge unverändert.',
    );
    expect(
      duellSterne(tester, DuellKeys.kindSterne),
      sterneKind,
      reason: '$zeitpunkt: Sterne des Kindes unverändert.',
    );
    expect(
      duellSterne(tester, DuellKeys.dracheSterne),
      sterneFunki,
      reason: '$zeitpunkt: Funki hat keinen Stern geholt.',
    );
    expect(
      duellRundenEnde(),
      findsNothing,
      reason: '$zeitpunkt: Kein Rundenende – Funki hat nicht gewonnen.',
    );
    expect(find.text('Duell gewonnen!'), findsNothing);
    expect(find.text('Knapp!'), findsNothing);
  }

  /// Wartet in 100-ms-Schritten, bis Funki antwortet (`duell-drache-wahl`
  /// sichtbar), und gibt die verstrichene Dauer zurück.
  Future<Duration> missZeitBisFunkiAntwortet(
    WidgetTester tester, {
    Duration hoechstens = const Duration(seconds: 12),
  }) async {
    var verstrichenMs = 0;
    const schrittMs = 100;
    while (imDuell(find.byKey(DuellKeys.dracheWahl)).evaluate().isEmpty) {
      if (verstrichenMs >= hoechstens.inMilliseconds) {
        fail(
          'Funki hat auch nach ${hoechstens.inSeconds} s nicht geantwortet.',
        );
      }
      await tester.pump(const Duration(milliseconds: schrittMs));
      verstrichenMs += schrittMs;
    }
    return Duration(milliseconds: verstrichenMs);
  }

  /// Wartet nach einem Treffer die kurze Darstellung ab, bis die nächste
  /// Aufgabe auf dem Band steht.
  Future<void> warteAufNaechsteAufgabe(WidgetTester tester) async {
    for (var i = 0; i < 20 && duellSpruch().evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      duellSpruch(),
      findsOneWidget,
      reason: 'Nach der kurzen Darstellung steht die nächste Aufgabe',
    );
  }

  /// Schickt die App in der realistischen Android-Reihenfolge in den
  /// Hintergrund (`inactive` → `hidden` → `paused`), wartet [dauer] ohne
  /// einen einzigen Frame und kehrt über `hidden` → `inactive` → `resumed`
  /// in den Vordergrund zurück.
  Future<void> androidHintergrundUndZurueck(
    WidgetTester tester,
    Duration dauer, {
    void Function()? waehrendHintergrundPruefen,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.binding.delayed(dauer);
    waehrendHintergrundPruefen?.call();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  }

  /// Eltern-Bereich wie ein Elternteil öffnen: langer Druck auf den
  /// Lautsprecher-Knopf der Kopfleiste bringt die Erwachsenen-Sperre.
  Future<void> oeffneSperreImDuell(WidgetTester tester) async {
    final lautsprecher = imDuell(find.byKey(tonKnopf)).hitTestable();
    expect(
      lautsprecher,
      findsOneWidget,
      reason: 'Der Lautsprecher-Knopf des Duells ist sichtbar.',
    );
    await tester.longPress(lautsprecher);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(SperreKeys.dialog),
      findsOneWidget,
      reason: 'Langer Druck auf den Lautsprecher bringt die Erwachsenen-Sperre.',
    );
    expect(find.text(SperreTexte.hinweisElternBereich), findsOneWidget);
  }

  /// Erwachsenen-Sperre bestehen (Aufgabe vom Bildschirm lesen, Produkt
  /// tippen, bestätigen): das Eltern-Sheet fährt hoch.
  Future<void> sperreBestehen(WidgetTester tester) async {
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.byKey(SperreKeys.dialog),
      findsNothing,
      reason: 'Nach bestandener Sperre schließt der Dialog.',
    );
    expect(
      find.byType(ElternBereichSheet),
      findsOneWidget,
      reason: 'Das Eltern-Sheet ist über dem Duell offen.',
    );
    expect(find.text(ElternTexte.titel).hitTestable(), findsOneWidget);
    expect(find.text(ElternTexte.lautstaerke), findsOneWidget);
  }

  /// Eltern-Sheet schließen durch Tipp neben das Sheet (auf den abgedunkelten
  /// Rand). Das Duell läuft ab dem Tipp wieder (der Grund fällt mit dem
  /// Schließen weg, das Sheet fährt nur noch aus); deshalb werden die
  /// 500 ms des Ausfadens in feinen Schritten gepumpt – sie zählen als
  /// Duell-Zeit. Danach ist das Sheet weg.
  Future<void> schliesseElternSheetDurchTippNeben(WidgetTester tester) async {
    await tester.tapAt(const Offset(30, 40));
    await lasseZeitVergehen(tester, const Duration(milliseconds: 500));
    expect(
      find.byType(ElternBereichSheet),
      findsNothing,
      reason: 'Tipp neben das Sheet schließt den Eltern-Bereich.',
    );
    expect(find.text(ElternTexte.lautstaerke), findsNothing);
  }

  /// Eltern-Sheet über die Zurück-Taste des Geräts schließen (wie oben:
  /// 500 ms Ausblenden in feinen Schritten, das Duell läuft ab dem Tastendruck).
  Future<void> schliesseElternSheetDurchZurueckTaste(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await lasseZeitVergehen(tester, const Duration(milliseconds: 500));
    expect(
      find.byType(ElternBereichSheet),
      findsNothing,
      reason: 'Die Zurück-Taste schließt den Eltern-Bereich.',
    );
    expect(find.text(ElternTexte.lautstaerke), findsNothing);
  }

  /// Löst die Aufgabe wie ein Kind: die Blase mit dem Ergebnis antippen und
  /// das kurze Lob stehen sehen.
  Future<void> tippeRichtigeBlase(WidgetTester tester, String aufgabe) async {
    final antwort = rechneDuell(aufgabe);
    final blasenMit = blasen(tester).where((b) => b.$2 == antwort).toList();
    expect(
      blasenMit,
      hasLength(1),
      reason: 'Die Antwort $antwort steht genau einmal auf einer Blase – '
          'Blasen: ${blasen(tester).map((b) => b.$2).toList()}',
    );
    await tester.tap(blaseTouch(blasenMit.single.$1).hitTestable());
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      imDuell(find.byKey(DuellKeys.lob)),
      findsOneWidget,
      reason: 'Das Kind hat die Aufgabe „$aufgabe“ gelöst – Lob-Band.',
    );
  }

  group(
    'AP1-1 (Issue 88) Eltern-Bereich offen: Funkis Fortschritt und die '
    'Duell-Uhr ändern sich trotz beliebig langer Wartezeit nicht; Funki '
    'gewinnt nicht',
    () {
      for (final (name, groesse) in geraete) {
        final suffix = name == '800x1280' ? '' : '-$name';
        final grossesGeraet = name == '800x1280';
        testWidgets(
          'AP1-1a ($name dp): Duell starten → 5 s vor Funkis Antwort langer '
          'Druck → Sperre 30 s offen → Sperre bestehen → Eltern-Bereich 120 s '
          'offen → Funki überlegt weiter, niemand hat einen Stern → Tipp '
          'neben das Sheet → Funki antwortet erst nach den 5 s Restzeit → '
          'Kind löst die nächste Aufgabe → Stern → zurück zum Home',
          (tester) async {
            // 1) Kontrolllauf: Ohne Pause messen, wann Funki auf Aufgabe 1
            //    antwortet – rein über das Sichtbare.
            await starteAppFuerDuell(tester, groesse);
            await oeffneDuell(tester);
            final aufgabeKontrolle = duellSpruchVon(tester);
            final zeitOhnePause = await missZeitBisFunkiAntwortet(tester);
            expect(
              zeitOhnePause,
              greaterThanOrEqualTo(const Duration(seconds: 6)),
              reason:
                  'Kontrolle (Klasse 1, Holz-Liga): Funki antwortet regulär '
                  'erst nach mehreren Sekunden',
            );
            await duellZurueckLaufend(tester);

            // 2) Hauptlauf: bis 5 s vor Funkis Antwort spielen.
            await starteAppFuerDuell(tester, groesse);
            await oeffneDuell(tester);
            final aufgabe = duellSpruchVon(tester);
            expect(
              aufgabe,
              aufgabeKontrolle,
              reason: 'Gleicher Start-Seed stellt dieselbe erste Aufgabe',
            );
            const restzeit = Duration(seconds: 5);
            await lasseZeitVergehen(tester, zeitOhnePause - restzeit);
            erwarteDuellUnveraendert(
              tester,
              zeitpunkt: '5 s vor Funkis Antwort',
              aufgabe: aufgabe,
            );
            if (grossesGeraet) {
              await foto(tester, 'ap88-ap1-01-duell-laueft');
            }

            // 3) Eltern-Bereich öffnen: Langer Druck → Sperre 30 s offen.
            expect(kLongPressTimeout, const Duration(milliseconds: 500));
            await oeffneSperreImDuell(tester);
            await lasseZeitVergehen(
              tester,
              const Duration(seconds: 30),
              schritt: warteSchritt,
            );
            erwarteDuellUnveraendert(
              tester,
              zeitpunkt: '30 s Erwachsenen-Sperre offen',
              aufgabe: aufgabe,
            );
            if (grossesGeraet) {
              await foto(tester, 'ap88-ap1-02-sperre-offen');
            }

            // 4) Sperre bestehen → Eltern-Bereich 120 s offen („beliebig
            //    lange“): Funki überlegt weiter, Sternstand 0 : 0.
            await sperreBestehen(tester);
            await lasseZeitVergehen(
              tester,
              const Duration(seconds: 120),
              schritt: warteSchritt,
            );
            expect(
              find.byType(ElternBereichSheet).hitTestable(),
              findsOneWidget,
              reason: 'Der Eltern-Bereich ist nach 120 s noch offen',
            );
            erwarteDuellUnveraendert(
              tester,
              zeitpunkt: '120 s Eltern-Bereich offen',
              aufgabe: aufgabe,
            );
            await foto(tester, 'ap88-ap1-03-elternbereich-offen$suffix');

            // 5) Schließen durch Tipp neben das Sheet: Das Duell läuft ab dem
            //    Tipp an gleicher Stelle weiter – Funki hat noch seine 5 s.
            await schliesseElternSheetDurchTippNeben(tester);
            expect(
              duell().hitTestable(),
              findsOneWidget,
              reason: 'Das Duell ist wieder frei.',
            );
            erwarteDuellUnveraendert(
              tester,
              zeitpunkt: '0,5 s nach dem Schließen',
              aufgabe: aufgabe,
            );
            if (grossesGeraet) {
              await foto(tester, 'ap88-ap1-04-nach-schliessen');
            }

            // Insgesamt 4,3 s nach dem Schließen: Funki überlegt immer noch –
            // die Uhr ist nicht gelaufen, als der Bereich offen war (sonst
            // hätte er längst geantwortet), und sie wurde nicht neu gestartet.
            await lasseZeitVergehen(
              tester,
              const Duration(milliseconds: 3800),
            );
            erwarteDuellUnveraendert(
              tester,
              zeitpunkt: '4,3 s nach dem Schließen',
              aufgabe: aufgabe,
            );

            // Erst nach der vollen Restzeit antwortet Funki.
            final zeitBisAntwort = const Duration(milliseconds: 4300) +
                await missZeitBisFunkiAntwortet(
                  tester,
                  hoechstens: const Duration(seconds: 3),
                );
            expect(
              zeitBisAntwort,
              dauerZwischen(
                restzeit - const Duration(milliseconds: 500),
                restzeit + const Duration(milliseconds: 800),
              ),
              reason:
                  'Die Duell-Uhr stand still: Funki antwortet nach der '
                  'Restzeit von 5 s, die vor dem Eltern-Bereich übrig war '
                  '(sofort oder nach 2 s = Uhr weitergelaufen; volle '
                  'Antwortzeit = neu gestartet)',
            );
            expect(
              imDuell(find.byKey(DuellKeys.dracheWahl)),
              findsOneWidget,
              reason: 'Nach Ablauf seiner Restzeit zeigt Funki seine Antwort',
            );

            // 6) Das Duell läuft normal weiter: Das Kind löst die (ggf.
            //    nächste) Aufgabe selbst und bekommt den Stern; dann Home.
            await warteAufNaechsteAufgabe(tester);
            await tippeRichtigeBlase(tester, duellSpruchVon(tester));
            expect(
              duellSterne(tester, DuellKeys.kindSterne),
              1,
              reason: 'Nach dem Eltern-Bereich zählt das Duell weiter',
            );
            await warteAufNaechsteAufgabe(tester);
            await duellZurueckLaufend(tester);
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 5)),
        );
      }

      testWidgets(
        'AP1-1b (800x1280 dp): 0,7 s vor Funkis Antwort Eltern-Bereich öffnen '
        '(Sperre 30 s, Sheet 60 s) → Funki gewinnt trotzdem nicht → '
        'Zurück-Taste schließt den Eltern-Bereich → 1,4 s Schonfrist: Das '
        'Kind tippt richtig und holt den Stern → nächste Aufgabe → Home',
        (tester) async {
          // Kontrolllauf für den Antwortzeitpunkt ohne Eltern-Bereich.
          await starteAppFuerDuell(tester, grossGeraet);
          await oeffneDuell(tester);
          final aufgabeKontrolle = duellSpruchVon(tester);
          final zeitOhnePause = await missZeitBisFunkiAntwortet(tester);
          await duellZurueckLaufend(tester);

          // Hauptlauf: bis 0,7 s vor Funkis Antwort spielen.
          await starteAppFuerDuell(tester, grossGeraet);
          await oeffneDuell(tester);
          final aufgabe = duellSpruchVon(tester);
          expect(aufgabe, aufgabeKontrolle);
          await lasseZeitVergehen(
            tester,
            zeitOhnePause - const Duration(milliseconds: 700),
          );
          erwarteDuellUnveraendert(
            tester,
            zeitpunkt: '0,7 s vor Funkis Antwort',
            aufgabe: aufgabe,
          );

          await oeffneSperreImDuell(tester);
          await lasseZeitVergehen(
            tester,
            const Duration(seconds: 30),
            schritt: warteSchritt,
          );
          erwarteDuellUnveraendert(
            tester,
            zeitpunkt: '30 s Sperre offen bei knapper Restzeit',
            aufgabe: aufgabe,
          );

          await sperreBestehen(tester);
          await lasseZeitVergehen(
            tester,
            const Duration(seconds: 60),
            schritt: warteSchritt,
          );
          erwarteDuellUnveraendert(
            tester,
            zeitpunkt: '60 s Eltern-Bereich offen bei knapper Restzeit',
            aufgabe: aufgabe,
          );

          // Zurück-Taste: Eltern-Bereich zu, Duell an gleicher Stelle – dem
          // Kind bleiben nach der Pause mindestens 2 s (AP7).
          await schliesseElternSheetDurchZurueckTaste(tester);
          erwarteDuellUnveraendert(
            tester,
            zeitpunkt: '0,5 s nach dem Schließen (Zurück-Taste)',
            aufgabe: aufgabe,
          );
          // Insgesamt 1,4 s nach dem Tastendruck: innerhalb der Schonfrist –
          // ohne Stillstand (0,7 s Restzeit vor dem Bereich) hätte Funki
          // längst zugeschlagen.
          await lasseZeitVergehen(tester, const Duration(milliseconds: 900));
          erwarteDuellUnveraendert(
            tester,
            zeitpunkt: '1,4 s nach dem Schließen (innerhalb der Schonfrist)',
            aufgabe: aufgabe,
          );

          // Das Kind rechnet die Aufgabe und tippt die richtige Blase.
          await tippeRichtigeBlase(tester, aufgabe);
          expect(
            duellSterne(tester, DuellKeys.kindSterne),
            1,
            reason: 'Der Stern geht an das Kind',
          );
          expect(
            duellSterne(tester, DuellKeys.dracheSterne),
            0,
            reason: 'Funki bekommt keinen Stern – er hat nicht gewonnen',
          );
          expect(
            imDuell(find.byKey(DuellKeys.dracheWahl)),
            findsNothing,
            reason: 'Funki hat seine Antwort-Blase nie bekommen',
          );

          // Das Duell läuft normal weiter.
          await warteAufNaechsteAufgabe(tester);
          expect(duellSpruchVon(tester), isNot(aufgabe));
          await duellZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    },
  );

  testWidgets(
    'AP1-2 (800x1280 dp): Ein Bottom-Sheet über dem laufenden Duell 60 s '
    'offen (ohne Eltern-Bereich) → Duell-Zustand unverändert, Funki gewinnt '
    'nicht → Sheet herunterziehen → Funki antwortet erst nach den 4 s '
    'Restzeit → Kind löst die nächste Aufgabe → Stern → Home',
    (tester) async {
      // Kontrolllauf für den Antwortzeitpunkt ohne Sheet.
      await starteAppFuerDuell(tester, grossGeraet);
      await oeffneDuell(tester);
      final aufgabeKontrolle = duellSpruchVon(tester);
      final zeitOhnePause = await missZeitBisFunkiAntwortet(tester);
      await duellZurueckLaufend(tester);

      // Hauptlauf: bis 4 s vor Funkis Antwort spielen.
      await starteAppFuerDuell(tester, grossGeraet);
      await oeffneDuell(tester);
      final aufgabe = duellSpruchVon(tester);
      expect(aufgabe, aufgabeKontrolle);
      const restzeit = Duration(seconds: 4);
      await lasseZeitVergehen(tester, zeitOhnePause - restzeit);
      erwarteDuellUnveraendert(
        tester,
        zeitpunkt: '4 s vor Funkis Antwort',
        aufgabe: aufgabe,
      );

      // Ein modales Bottom-Sheet über dem Duell – über denselben Navigator
      // der App, auf dem jedes Sheet der App liegt (die Spezifikation zählt
      // jedes sichtbare Bottom-Sheet, nicht nur den Eltern-Bereich).
      final duellKontext = tester.element(find.byType(DuellScreen));
      final sheetSchliesst = showModalBottomSheet<void>(
        context: duellKontext,
        builder: (_) => const SizedBox(
          height: 320,
          child: Center(child: Text('Hinweis-Sheet')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('Hinweis-Sheet').hitTestable(),
        findsOneWidget,
        reason: 'Das Bottom-Sheet ist über dem Duell offen.',
      );

      // 60 s offenes Sheet: nichts am Duell verändert sich.
      await lasseZeitVergehen(
        tester,
        const Duration(seconds: 60),
        schritt: warteSchritt,
      );
      expect(find.text('Hinweis-Sheet').hitTestable(), findsOneWidget);
      erwarteDuellUnveraendert(
        tester,
        zeitpunkt: '60 s Bottom-Sheet offen',
        aufgabe: aufgabe,
      );
      await foto(tester, 'ap88-ap1-05-bottom-sheet-offen');

      // Schließen wie ein Nutzer: das Sheet herunterziehen. Das Duell läuft
      // ab dem Loslassen weiter (das Sheet fährt nur noch aus).
      await tester.drag(find.byType(BottomSheet), const Offset(0, 600));
      await lasseZeitVergehen(tester, const Duration(milliseconds: 500));
      expect(
        find.text('Hinweis-Sheet'),
        findsNothing,
        reason: 'Herunterziehen schließt das Sheet.',
      );
      await sheetSchliesst;
      expect(duell().hitTestable(), findsOneWidget);
      erwarteDuellUnveraendert(
        tester,
        zeitpunkt: '0,5 s nach dem Schließen',
        aufgabe: aufgabe,
      );

      // Insgesamt 3,5 s nach dem Schließen: Funki überlegt noch – die Uhr
      // stand unter dem Sheet still.
      await lasseZeitVergehen(tester, const Duration(milliseconds: 3000));
      erwarteDuellUnveraendert(
        tester,
        zeitpunkt: '3,5 s nach dem Schließen',
        aufgabe: aufgabe,
      );
      final zeitBisAntwort = const Duration(milliseconds: 3500) +
          await missZeitBisFunkiAntwortet(
            tester,
            hoechstens: const Duration(seconds: 3),
          );
      expect(
        zeitBisAntwort,
        dauerZwischen(
          restzeit - const Duration(milliseconds: 400),
          restzeit + const Duration(milliseconds: 800),
        ),
        reason:
            'Die Duell-Uhr stand unter dem Sheet still: Funki antwortet nach '
            'der Restzeit von 4 s (sofort oder nach 2 s = Uhr weitergelaufen; '
            'volle Antwortzeit = neu gestartet)',
      );
      expect(imDuell(find.byKey(DuellKeys.dracheWahl)), findsOneWidget);

      // Das Duell läuft normal weiter: Das Kind löst die Aufgabe und bekommt
      // den Stern; dann zurück zum Home.
      await warteAufNaechsteAufgabe(tester);
      await tippeRichtigeBlase(tester, duellSpruchVon(tester));
      expect(
        duellSterne(tester, DuellKeys.kindSterne),
        1,
        reason: 'Nach dem Sheet zählt das Duell weiter',
      );
      await warteAufNaechsteAufgabe(tester);
      await duellZurueckLaufend(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP1-3 (800x1280 dp): App wechselt 5 s vor Funkis Antwort in den '
    'Hintergrund (Android-Kette, 120 s ohne Frames) → Duell steht still, '
    'Funki antwortet nicht → Rückkehr: Funki antwortet erst nach den 5 s '
    'Restzeit → Kind löst die nächste Aufgabe → Stern → Home',
    (tester) async {
      resetLifecycle(tester);

      // Kontrolllauf für den Antwortzeitpunkt ohne Hintergrund.
      await starteAppFuerDuell(tester, grossGeraet);
      await oeffneDuell(tester);
      final aufgabeKontrolle = duellSpruchVon(tester);
      final zeitOhnePause = await missZeitBisFunkiAntwortet(tester);
      await duellZurueckLaufend(tester);

      // Hauptlauf: bis 5 s vor Funkis Antwort spielen, dann 120 s
      // Hintergrund in realistischer Android-Lifecycle-Kette.
      await starteAppFuerDuell(tester, grossGeraet);
      await oeffneDuell(tester);
      final aufgabe = duellSpruchVon(tester);
      expect(aufgabe, aufgabeKontrolle);
      const restzeit = Duration(seconds: 5);
      await lasseZeitVergehen(tester, zeitOhnePause - restzeit);
      erwarteDuellUnveraendert(
        tester,
        zeitpunkt: '5 s vor Funkis Antwort',
        aufgabe: aufgabe,
      );

      await androidHintergrundUndZurueck(
        tester,
        const Duration(seconds: 120),
        waehrendHintergrundPruefen: () => erwarteDuellUnveraendert(
          tester,
          zeitpunkt: 'Während 120 s im Hintergrund',
          aufgabe: aufgabe,
        ),
      );

      // Unmittelbar nach Rückkehr: Funki denkt weiter, Aufgabe offen,
      // Antwort-Blasen bedienbar.
      erwarteDuellUnveraendert(
        tester,
        zeitpunkt: 'Unmittelbar nach Rückkehr aus 120 s Hintergrund',
        aufgabe: aufgabe,
      );
      expect(
        blaseTouch(0).hitTestable(),
        findsOneWidget,
        reason: 'Die Antwort-Blasen sind nach der Rückkehr bedienbar.',
      );
      await foto(tester, 'ap88-ap1-06-nach-hintergrund');

      // 4,5 s nach Rückkehr in feinen 100-ms-Schritten: Funki schweigt
      // weiterhin – die pausierte Zeit zählt nicht (ohne Stillstand hätte
      // er längst geantwortet; ein Neustart der Uhr ließe ihn 12 s warten).
      await lasseZeitVergehen(tester, const Duration(milliseconds: 4500));
      erwarteDuellUnveraendert(
        tester,
        zeitpunkt: '4,5 s nach Rückkehr',
        aufgabe: aufgabe,
      );
      final zeitBisAntwort = const Duration(milliseconds: 4500) +
          await missZeitBisFunkiAntwortet(
            tester,
            hoechstens: const Duration(seconds: 3),
          );
      expect(
        zeitBisAntwort,
        dauerZwischen(
          restzeit - const Duration(milliseconds: 200),
          restzeit + const Duration(milliseconds: 800),
        ),
        reason:
            'Die Duell-Uhr stand im Hintergrund still: Funki antwortet nach '
            'der Restzeit von 5 s – ohne Nachteil, ohne Nachholjagd',
      );
      expect(
        imDuell(find.byKey(DuellKeys.dracheWahl)),
        findsOneWidget,
        reason: 'Nach Ablauf seiner Restzeit zeigt Funki seine Antwort',
      );

      // Das Duell läuft normal weiter: Das Kind löst die (ggf. nächste)
      // Aufgabe selbst und bekommt den Stern; dann zurück zum Home.
      await warteAufNaechsteAufgabe(tester);
      await tippeRichtigeBlase(tester, duellSpruchVon(tester));
      expect(
        duellSterne(tester, DuellKeys.kindSterne),
        1,
        reason: 'Nach der Rückkehr zählt das Duell weiter',
      );
      await foto(tester, 'ap88-ap1-07-kind-loest-nach-rueckkehr');
      await warteAufNaechsteAufgabe(tester);
      await duellZurueckLaufend(tester);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
