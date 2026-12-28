import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/main.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';

import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue #88 „Schatzsuche pausiert, Truhen-Zeitfenster frieren
/// ein“).
///
/// Akzeptanzkriterien der Spezifikation:
/// 4. „Ist während der Schatzsuche der Eltern-Bereich oder ein Bottom-Sheet
///    offen, laufen die Truhen-Zeitfenster nicht ab.“
/// 5. „Wechselt die App während der Schatzsuche in den Hintergrund, stehen
///    Spielzeit und Truhen-Zeitfenster still.“
///
/// Alle Tests starten die echte App-Wurzel (`LernolinoApp` aus `main.dart`)
/// in den Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus:
/// 800×1280 dp), öffnen die Schatzsuche über die Home-Karte und spielen den
/// Ablauf wie ein Nutzer: langer Druck auf den Lautsprecher, Erwachsenen-
/// Sperre am Ziffernblock bestehen, Eltern-Sheet 60–120 s offen lassen,
/// Schließen durch Tipp daneben bzw. die Zurück-Taste, fremdes Sheet
/// herunterziehen, Hintergrundwechsel über die Android-Lifecycle-Kette
/// (120 s ohne Frames). Geprüft wird nur am Sichtbaren: der Zauberspruch auf
/// dem Band, die Badge-Zeile („Zauberspruch“; der Hinweis „Fast! Probier es
/// nochmal.“ steht seit Issue #2 nur noch nach einer falschen Antwort, die
/// Tests tippen nie falsch), das Lob-Band während des Laufs zur nächsten
/// Truhe, die Antwort-Kristalle und das Glühen der aktuellen Truhe (ihre
/// Deckkraft – das, was das Kind als herunterbrennendes Zeitfenster sieht).
///
/// Wie lange ein Zeitfenster offen ist, liest der Test wie ein Kind: Am
/// Bildschirm zeigt sich der Ablauf nur noch am Glühen der Truhe, das beim
/// Neustart des Fensters zurück auf voll springt (Issue #2: kein Hinweis,
/// kein Versuch). Ein Kontrolllauf misst zunächst, wann das erste Zeitfenster
/// (Truhe 1, Klasse 1) ohne Pause abläuft (T). Der Hauptlauf spielt bis kurz
/// vor T, pausiert lange und misst nach dem Fortsetzen erneut: Steht das
/// Fenster wirklich still, läuft es erst nach genau der Restzeit ab – nicht
/// sofort (Fenster heimlich weitergelaufen) und nicht nach der vollen Zeit
/// (neu gestartet). Interne Felder der Runde werden nicht gelesen.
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

  /// Feiner Frame-Schritt für lange Wartezeiten: 250 ms. Würde ein Fenster
  /// heimlich weiterlaufen, stünde der Hinweis nach 26 s – binnen jeder
  /// Wartezeit.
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

  /// Startet die echte App-Wurzel in der Zielgröße [groesse] mit festem Seed
  /// (deterministische Aufgaben); der Home-Screen ist sichtbar.
  Future<void> starteApp(WidgetTester tester, Size groesse) async {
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

  // ---- Sichtbarer Zustand der Schatzsuche ----------------------------------

  /// Das Glühen der aktuellen Truhe: die Deckkraft ihrer warmen Silhouette
  /// auf der Karte – was das Kind als „die Fackel brennt down“ sieht. Sie
  /// sinkt mit dem Zeitfenster und springt beim Ablauf (neues Fenster) zurück
  /// auf voll. Die anderen Truhen glühen nicht (0), deshalb das Maximum.
  /// Seit Issue #2 ist das Glühen das einzige sichtbare Zeichen des Ablaufs.
  double fackelGluehen(WidgetTester tester) => schatzGluehen(tester);

  /// Startet die App und öffnet die Schatzsuche wie ein Kind über die
  /// Home-Karte „Schatzsuche“; die erste Aufgabe steht, die Kristalle sind
  /// greifbar – und die Truhen stehen mit ihrem Glühen auf der Karte (die
  /// Welt trägt sie nach ihrem Laden ein, mit dem ersten Frame).
  Future<void> starteSchatzsuche(WidgetTester tester, Size groesse) async {
    await starteApp(tester, groesse);
    await oeffneSchatzsuche(tester);
    for (var i = 0; i < 30 && fackelGluehen(tester) == 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      fackelGluehen(tester),
      greaterThan(0.9),
      reason: 'Die aktuelle Truhe steht mit vollem Glühen auf der Karte '
          '(frisches Zeitfenster).',
    );
  }

  /// Truhen-Fortschritt der Fackel-Pille („Truhe 2 von 6“) – die Flammen der
  /// Kopfleiste, wie ein Screen-Reader sie vorliest.
  String truhenFortschritt(WidgetTester tester) => tester
      .widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const ValueKey<String>('schatz-fackeln')),
              matching: find.byType(Semantics),
            )
            .first,
      )
      .properties
      .label!;

  /// Die Zahlen auf den Antwort-Kristallen, wie ein Kind sie liest:
  /// (Index, Zahl) in Reihenfolge.
  List<(int, int)> kristallZahlen(WidgetTester tester) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final kristall = imSchatz(find.byKey(SchatzKeys.antwort(i)));
      if (kristall.evaluate().isEmpty) break;
      final text = tester
          .widgetList<Text>(
            find.descendant(of: kristall, matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
      if (text.isEmpty) break;
      liste.add((i, int.parse(text)));
    }
    return liste;
  }

  /// Prüft am Sichtbaren, dass das Zeitfenster der Truhe mit Aufgabe [aufgabe]
  /// noch offen ist: dieselbe Aufgabe auf dem Band, die Badge „Zauberspruch“,
  /// kein Hinweis „Fast! Probier es nochmal.“ (ohne falschen Tipp zeigt der
  /// Hinweis einen Ablauf an – seit Issue #2 zeigt er gar nichts mehr), kein
  /// Lob-Band, kein Rundenende – und das Glühen der Truhe bei Bedarf
  /// unverändert auf [gluehen].
  void erwarteFensterOffen(
    WidgetTester tester, {
    required String zeitpunkt,
    required String aufgabe,
    double? gluehen,
  }) {
    expect(
      schatz(),
      findsOneWidget,
      reason: '$zeitpunkt: Die Schatzsuche steht weiter im Bild.',
    );
    expect(
      imSchatz(find.byKey(SchatzKeys.hinweis)),
      findsNothing,
      reason: '$zeitpunkt: Kein „${SchatzTexte.hinweis}“ – die Tests tippen '
          'nicht falsch, und beim Ablauf erscheint er nicht mehr (Issue #2).',
    );
    expect(find.text(SchatzTexte.hinweis), findsNothing);
    expect(
      find.text(SchatzTexte.zauberspruch),
      findsOneWidget,
      reason: '$zeitpunkt: Die Badge-Zeile zeigt „Zauberspruch“.',
    );
    expect(
      zauberspruch(),
      findsOneWidget,
      reason: '$zeitpunkt: Das Spruch-Band steht weiter.',
    );
    expect(
      zauberspruchVon(tester),
      aufgabe,
      reason: '$zeitpunkt: Es steht weiterhin dieselbe Aufgabe.',
    );
    expect(
      imSchatz(find.byKey(SchatzKeys.lob)),
      findsNothing,
      reason: '$zeitpunkt: Kein Lob-Band.',
    );
    expect(
      schatzRundenEnde(),
      findsNothing,
      reason: '$zeitpunkt: Kein Rundenende.',
    );
    if (gluehen != null) {
      expect(
        fackelGluehen(tester),
        gluehen,
        reason: '$zeitpunkt: Das Glühen der Truhe zeigt unverändert die '
            'Restzeit des Fensters.',
      );
    }
  }

  /// Wartet in 100-ms-Schritten, bis das Zeitfenster abläuft und neu startet
  /// – erkennbar am Glühen der Truhe, das beim Neustart zurück auf voll
  /// springt (Issue #2: kein Hinweis „Fast! Probier es nochmal.“) – und gibt
  /// die verstrichene Dauer zurück.
  Future<Duration> missZeitBisFackelAus(
    WidgetTester tester, {
    Duration hoechstens = const Duration(seconds: 40),
  }) => warteBisZeitfensterNeu(
    tester,
    schritt: const Duration(milliseconds: 100),
    hoechstens: hoechstens,
  );

  /// Wartet in 100-ms-Schritten, bis der Lauf zur nächsten Truhe vorbei ist
  /// und die nächste Aufgabe auf dem Band steht; gibt die verstrichene Dauer
  /// zurück.
  Future<Duration> missZeitBisNaechsteAufgabe(
    WidgetTester tester, {
    Duration hoechstens = const Duration(seconds: 12),
  }) async {
    var verstrichenMs = 0;
    const schrittMs = 100;
    while (zauberspruch().evaluate().isEmpty) {
      if (verstrichenMs >= hoechstens.inMilliseconds) {
        fail(
          'Die nächste Aufgabe steht auch nach ${hoechstens.inSeconds} s '
          'nicht auf dem Band.',
        );
      }
      await tester.pump(const Duration(milliseconds: schrittMs));
      verstrichenMs += schrittMs;
    }
    return Duration(milliseconds: verstrichenMs);
  }

  /// Löst die Aufgabe wie ein Kind: Zauberspruch vom Band lesen („7 + 5“,
  /// „13 − 5“), selbst ausrechnen, den Kristall mit dem Ergebnis antippen –
  /// die Truhe springt auf, das Lob-Band steht.
  Future<void> loeseTruhe(WidgetTester tester, String aufgabe) async {
    final m = RegExp(r'^(\d+)\s*([+−])\s*(\d+)$').firstMatch(aufgabe);
    expect(
      m,
      isNotNull,
      reason: 'Der Zauberspruch „$aufgabe“ ist eine Klasse-1-Aufgabe '
          '(„a + b“ / „a − b“)',
    );
    final a = int.parse(m!.group(1)!);
    final b = int.parse(m.group(3)!);
    final ergebnis = m.group(2) == '+' ? a + b : a - b;
    final zahlen = kristallZahlen(tester);
    final passend = zahlen.where((z) => z.$2 == ergebnis).toList();
    expect(
      passend,
      hasLength(1),
      reason: 'Das Ergebnis $ergebnis steht genau einmal auf einem Kristall – '
          'Kristalle: $zahlen',
    );
    await tester.tap(kristallTouch(passend.single.$1).hitTestable());
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      imSchatz(find.byKey(SchatzKeys.lob)),
      findsOneWidget,
      reason: 'Das Kind hat „$aufgabe“ gelöst – die Truhe ist offen, '
          'Lob-Band.',
    );
    expect(find.text(SchatzTexte.lob), findsOneWidget);
  }

  /// Wartet, bis der Lauf zur nächsten Truhe vorbei ist und die Antwort-
  /// Kristalle der nächsten Aufgabe greifbar sind.
  Future<void> warteAufNaechsteAufgabe(WidgetTester tester) async {
    await missZeitBisNaechsteAufgabe(tester);
    expect(
      imSchatz(find.byKey(SchatzKeys.lob)),
      findsNothing,
      reason: 'Das Lob-Band ist weg, die nächste Aufgabe steht.',
    );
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
      reason: 'Die Antwort-Kristalle der nächsten Aufgabe sind greifbar.',
    );
  }

  /// Verlässt die laufende Schatzsuche über den Zurück-Knopf der Kopfleiste.
  Future<void> schatzZurueckLaufend(WidgetTester tester) async {
    expect(
      schatzRundenEnde(),
      findsNothing,
      reason: 'Die Runde läuft noch (kein Rundenende).',
    );
    expect(
      imSchatz(key('touch-zurueck')).hitTestable(),
      findsOneWidget,
      reason: 'Zurück-Knopf der laufenden Schatzsuche',
    );
    await tester.tap(imSchatz(key('touch-zurueck')).hitTestable());
    await warteBisWeg(tester, schatz());
    erwarteHomeScreen(tester);
  }

  // ---- Eltern-Bereich und Sheets ------------------------------------------

  /// Eltern-Bereich wie ein Elternteil öffnen: langer Druck auf den
  /// Lautsprecher-Knopf der Kopfleiste bringt die Erwachsenen-Sperre.
  Future<void> oeffneSperre(WidgetTester tester) async {
    final lautsprecher = imSchatz(find.byKey(tonKnopf)).hitTestable();
    expect(
      lautsprecher,
      findsOneWidget,
      reason: 'Der Lautsprecher-Knopf der Schatzsuche ist sichtbar.',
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
      reason: 'Das Eltern-Sheet ist über der Schatzsuche offen.',
    );
    expect(find.text(ElternTexte.titel).hitTestable(), findsOneWidget);
    expect(find.text(ElternTexte.lautstaerke), findsOneWidget);
  }

  /// Eltern-Sheet schließen durch Tipp neben das Sheet (auf den abgedunkelten
  /// Rand). Die Schatzsuche läuft ab dem Tipp wieder (der Grund fällt mit dem
  /// Schließen weg, das Sheet fährt nur noch aus); deshalb werden die 500 ms
  /// des Ausfadens in feinen Schritten gepumpt – sie zählen als Spielzeit.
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

  /// Eltern-Sheet über die Zurück-Taste des Geräts schließen (wie oben: 500 ms
  /// Ausblenden in feinen Schritten, das Spiel läuft ab dem Tastendruck).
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

  // ---- Kontrolllauf --------------------------------------------------------

  /// Kontrolllauf ohne Pause: Wie lange läuft das erste Zeitfenster (Truhe 1,
  /// Klasse 1), bis es abläuft und neu startet? Dabei ist zu sehen, dass das
  /// Glühen der Truhe mit dem Fenster herunterbrennt.
  /// Gibt (erste Aufgabe, Zeit bis zum Ablauf) zurück; endet auf dem Home.
  Future<(String, Duration)> kontrolllauf(WidgetTester tester, Size groesse) async {
    await starteSchatzsuche(tester, groesse);
    final aufgabe = zauberspruchVon(tester);
    expect(truhenFortschritt(tester), 'Truhe 1 von 6');
    final gluehenStart = fackelGluehen(tester);
    expect(
      gluehenStart,
      greaterThan(0.9),
      reason: 'Kontrolle: Ein frisches Zeitfenster glüht in voller Stärke',
    );
    await lasseZeitVergehen(tester, const Duration(seconds: 10));
    final gluehenNach10s = fackelGluehen(tester);
    expect(
      gluehenNach10s,
      lessThan(gluehenStart),
      reason: 'Kontrolle: Das Glühen brennt mit dem Zeitfenster ab',
    );
    erwarteFensterOffen(
      tester,
      zeitpunkt: 'Kontrolle nach 10 s',
      aufgabe: aufgabe,
    );
    final rest = await missZeitBisFackelAus(tester);
    final zeitOhnePause = const Duration(seconds: 10) + rest;
    expect(
      zeitOhnePause,
      greaterThanOrEqualTo(const Duration(seconds: 15)),
      reason: 'Kontrolle (Klasse 1, erste Truhe): Das Zeitfenster läuft regulär '
          'erst nach vielen Sekunden ab',
    );
    expect(zauberspruchVon(tester), aufgabe);
    expect(
      fackelGluehen(tester),
      greaterThan(gluehenNach10s),
      reason: 'Kontrolle: Nach dem Ablauf brennt das Fenster neu (Glühen '
          'zurück auf voll) – der einzige sichtbare Hinweis auf den Ablauf',
    );
    await schatzZurueckLaufend(tester);
    return (aufgabe, zeitOhnePause);
  }

  // ---- AP2-1: Eltern-Bereich / Bottom-Sheet offen --------------------------

  group(
    'AP2-1 (Issue 88) Eltern-Bereich oder Bottom-Sheet offen: Truhen-'
    'Zeitfenster laufen nicht ab',
    () {
      for (final (name, groesse) in geraete) {
        final grossesGeraet = name == '800x1280';
        testWidgets(
          'AP2-1a ($name dp): Schatzsuche starten → 5 s vor Ablauf des '
          'Zeitfensters langer Druck → Sperre 30 s offen → Sperre bestehen → '
          'Eltern-Bereich 120 s offen → kein „Fast!“, Glühen unverändert → '
          'Tipp neben das Sheet → Fenster läuft erst nach den 5 s Restzeit ab '
          '→ Kind löst die Aufgabe → Truhe offen → nächste Aufgabe → Home',
          (tester) async {
            // 1) Kontrolllauf: Ohne Pause messen, wann das erste Zeitfenster
            //    abläuft – rein über das Sichtbare.
            final (aufgabeKontrolle, zeitOhnePause) = await kontrolllauf(
              tester,
              groesse,
            );

            // 2) Hauptlauf: bis 5 s vor Ablauf des Zeitfensters spielen.
            await starteSchatzsuche(tester, groesse);
            final aufgabe = zauberspruchVon(tester);
            expect(
              aufgabe,
              aufgabeKontrolle,
              reason: 'Gleicher Start-Seed stellt dieselbe erste Aufgabe',
            );
            const restzeit = Duration(seconds: 5);
            await lasseZeitVergehen(tester, zeitOhnePause - restzeit);
            erwarteFensterOffen(
              tester,
              zeitpunkt: '5 s vor Ablauf des Zeitfensters',
              aufgabe: aufgabe,
            );
            final gluehenVorSperre = fackelGluehen(tester);
            expect(
              gluehenVorSperre,
              lessThan(1),
              reason: 'Das Zeitfenster ist sichtbar herabgebrannt',
            );

            // 3) Eltern-Bereich öffnen: Langer Druck → Sperre 30 s offen.
            expect(kLongPressTimeout, const Duration(milliseconds: 500));
            await oeffneSperre(tester);
            final gluehenSperre = fackelGluehen(tester);
            expect(
              gluehenSperre,
              lessThanOrEqualTo(gluehenVorSperre),
              reason: 'Während des langen Drucks ist das Fenster nicht neu '
                  'entzündet worden',
            );
            await lasseZeitVergehen(
              tester,
              const Duration(seconds: 30),
              schritt: warteSchritt,
            );
            expect(find.byKey(SperreKeys.dialog), findsOneWidget);
            erwarteFensterOffen(
              tester,
              zeitpunkt: '30 s Erwachsenen-Sperre offen',
              aufgabe: aufgabe,
              gluehen: gluehenSperre,
            );

            // 4) Sperre bestehen → Eltern-Bereich 120 s offen („beliebig
            //    lange“): kein Hinweis, Glühen unverändert.
            await sperreBestehen(tester);
            final gluehenSheet = fackelGluehen(tester);
            expect(
              gluehenSheet,
              gluehenSperre,
              reason: 'Auch während die Sperre gelöst wurde, stand das Fenster '
                  'still',
            );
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
            erwarteFensterOffen(
              tester,
              zeitpunkt: '120 s Eltern-Bereich offen',
              aufgabe: aufgabe,
              gluehen: gluehenSheet,
            );
            await foto(tester, 'ap88-ap2-01-elternbereich-offen-$name');

            // 5) Schließen durch Tipp neben das Sheet: Die Schatzsuche läuft
            //    ab dem Tipp an gleicher Stelle weiter – 5 s Restzeit.
            await schliesseElternSheetDurchTippNeben(tester);
            expect(
              schatz().hitTestable(),
              findsOneWidget,
              reason: 'Die Schatzsuche ist wieder frei.',
            );
            erwarteFensterOffen(
              tester,
              zeitpunkt: '0,5 s nach dem Schließen',
              aufgabe: aufgabe,
            );
            if (grossesGeraet) {
              await foto(tester, 'ap88-ap2-02-nach-schliessen-800x1280');
            }

            // Insgesamt 4,3 s nach dem Schließen: Das Fenster ist immer noch
            // offen – es lief nicht ab, als der Bereich offen war (sonst
            // stünde der Hinweis längst), und es wurde nicht neu gestartet.
            await lasseZeitVergehen(
              tester,
              const Duration(milliseconds: 3800),
            );
            erwarteFensterOffen(
              tester,
              zeitpunkt: '4,3 s nach dem Schließen',
              aufgabe: aufgabe,
            );

            // Erst nach der vollen Restzeit läuft das Fenster ab.
            final zeitBisAblauf = const Duration(milliseconds: 4300) +
                await missZeitBisFackelAus(
                  tester,
                  hoechstens: const Duration(seconds: 3),
                );
            expect(
              zeitBisAblauf,
              dauerZwischen(
                restzeit - const Duration(milliseconds: 500),
                restzeit + const Duration(milliseconds: 800),
              ),
              reason:
                  'Das Zeitfenster stand still: Es läuft nach der Restzeit '
                  'von 5 s ab, die vor dem Eltern-Bereich übrig war (sofort '
                  '= Fenster weitergelaufen; volle 26 s = neu gestartet)',
            );
            expect(
              imSchatz(find.byKey(SchatzKeys.hinweis)),
              findsNothing,
              reason: 'Issue #2: Nach dem Ablauf steht kein Hinweis „Fast! '
                  'Probier es nochmal.“ – Nachdenken ist kein Versuch',
            );
            expect(
              find.text(SchatzTexte.hinweis),
              findsNothing,
              reason: 'Der Hinweis steht nirgends im Bild',
            );
            expect(
              zauberspruchVon(tester),
              aufgabe,
              reason: 'Dieselbe Aufgabe kommt erneut',
            );
            expect(
              fackelGluehen(tester),
              greaterThan(gluehenSheet),
              reason: 'Das Zeitfenster brennt neu',
            );
            if (grossesGeraet) {
              await foto(tester, 'ap88-ap2-03-fenster-abgelaufen-800x1280');
            }

            // 6) Die Runde läuft normal weiter: Das Kind löst die Aufgabe,
            //    die Truhe geht auf, die nächste Aufgabe steht; dann Home.
            await loeseTruhe(tester, aufgabe);
            expect(truhenFortschritt(tester), 'Truhe 2 von 6');
            expect(schatzRundenEnde(), findsNothing);
            await warteAufNaechsteAufgabe(tester);
            expect(zauberspruchVon(tester), isNot(aufgabe));
            await schatzZurueckLaufend(tester);
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 5)),
        );
      }

      testWidgets(
        'AP2-1b (800x1280 dp): Ein Bottom-Sheet über der laufenden Schatzsuche '
        '60 s offen (ohne Eltern-Bereich) → Zeitfenster läuft nicht ab, '
        'Glühen unverändert → Sheet herunterziehen → Fenster läuft erst nach '
        'den 4 s Restzeit ab → Kind löst die Aufgabe → Truhe offen → nächste '
        'Aufgabe → Home',
        (tester) async {
          // Kontrolllauf für den Ablaufzeitpunkt ohne Sheet.
          final (aufgabeKontrolle, zeitOhnePause) = await kontrolllauf(
            tester,
            grossGeraet,
          );

          // Hauptlauf: bis 4 s vor Ablauf des Zeitfensters spielen.
          await starteSchatzsuche(tester, grossGeraet);
          final aufgabe = zauberspruchVon(tester);
          expect(aufgabe, aufgabeKontrolle);
          const restzeit = Duration(seconds: 4);
          await lasseZeitVergehen(tester, zeitOhnePause - restzeit);
          erwarteFensterOffen(
            tester,
            zeitpunkt: '4 s vor Ablauf des Zeitfensters',
            aufgabe: aufgabe,
          );

          // Ein modales Bottom-Sheet über der Schatzsuche – über denselben
          // Navigator der App, auf dem jedes Sheet der App liegt (die
          // Spezifikation zählt jedes sichtbare Bottom-Sheet, nicht nur den
          // Eltern-Bereich).
          final schatzKontext = tester.element(find.byType(SchatzsucheScreen));
          final sheetSchliesst = showModalBottomSheet<void>(
            context: schatzKontext,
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
            reason: 'Das Bottom-Sheet ist über der Schatzsuche offen.',
          );
          expect(
            find.byType(ElternBereichSheet),
            findsNothing,
            reason: 'Kein Eltern-Bereich – nur der Pausengrund Bottom-Sheet '
                'ist aktiv',
          );
          expect(find.byKey(SperreKeys.dialog), findsNothing);
          final gluehenSheet = fackelGluehen(tester);

          // 60 s offenes Sheet: nichts am Zeitfenster verändert sich.
          await lasseZeitVergehen(
            tester,
            const Duration(seconds: 60),
            schritt: warteSchritt,
          );
          expect(find.text('Hinweis-Sheet').hitTestable(), findsOneWidget);
          erwarteFensterOffen(
            tester,
            zeitpunkt: '60 s Bottom-Sheet offen',
            aufgabe: aufgabe,
            gluehen: gluehenSheet,
          );
          await foto(tester, 'ap88-ap2-04-bottom-sheet-offen-800x1280');

          // Schließen wie ein Nutzer: das Sheet herunterziehen. Die
          // Schatzsuche läuft ab dem Loslassen weiter (das Sheet fährt nur
          // noch aus).
          await tester.drag(find.byType(BottomSheet), const Offset(0, 600));
          await lasseZeitVergehen(tester, const Duration(milliseconds: 500));
          expect(
            find.text('Hinweis-Sheet'),
            findsNothing,
            reason: 'Herunterziehen schließt das Sheet.',
          );
          await sheetSchliesst;
          expect(schatz().hitTestable(), findsOneWidget);
          erwarteFensterOffen(
            tester,
            zeitpunkt: '0,5 s nach dem Schließen',
            aufgabe: aufgabe,
          );

          // Insgesamt 3,5 s nach dem Schließen: Das Fenster ist noch offen –
          // es stand unter dem Sheet still.
          await lasseZeitVergehen(tester, const Duration(milliseconds: 3000));
          erwarteFensterOffen(
            tester,
            zeitpunkt: '3,5 s nach dem Schließen',
            aufgabe: aufgabe,
          );
          final zeitBisAblauf = const Duration(milliseconds: 3500) +
              await missZeitBisFackelAus(
                tester,
                hoechstens: const Duration(seconds: 3),
              );
          expect(
            zeitBisAblauf,
            dauerZwischen(
              restzeit - const Duration(milliseconds: 400),
              restzeit + const Duration(milliseconds: 800),
            ),
            reason:
                'Das Zeitfenster stand unter dem Sheet still: Es läuft nach '
                'der Restzeit von 4 s ab (sofort = Fenster weitergelaufen; '
                'volle 26 s = neu gestartet)',
          );
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Issue #2: Nach dem Ablauf steht kein Hinweis „Fast! '
                'Probier es nochmal.“',
          );
          expect(zauberspruchVon(tester), aufgabe);
          expect(fackelGluehen(tester), greaterThan(gluehenSheet));

          // Die Runde läuft normal weiter: Das Kind löst die Aufgabe, die
          // Truhe geht auf, die nächste Aufgabe steht; dann Home.
          await loeseTruhe(tester, aufgabe);
          expect(truhenFortschritt(tester), 'Truhe 2 von 6');
          await warteAufNaechsteAufgabe(tester);
          expect(zauberspruchVon(tester), isNot(aufgabe));
          await schatzZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );

      testWidgets(
        'AP2-1c (800x1280 dp): 1,5 s vor Ablauf des Zeitfensters Eltern-Bereich '
        'öffnen (Sperre 30 s, Sheet 60 s) → kein „Fast!“ → Zurück-Taste '
        'schließt den Eltern-Bereich → das Fenster läuft nach der Restzeit ab '
        '→ Kind löst die Aufgabe → Truhe offen → nächste Aufgabe → Home',
        (tester) async {
          // Kontrolllauf für den Ablaufzeitpunkt ohne Eltern-Bereich.
          final (aufgabeKontrolle, zeitOhnePause) = await kontrolllauf(
            tester,
            grossGeraet,
          );

          // Hauptlauf: bis 1,5 s vor Ablauf des Zeitfensters spielen.
          await starteSchatzsuche(tester, grossGeraet);
          final aufgabe = zauberspruchVon(tester);
          expect(aufgabe, aufgabeKontrolle);
          const restzeit = Duration(milliseconds: 1500);
          await lasseZeitVergehen(tester, zeitOhnePause - restzeit);
          erwarteFensterOffen(
            tester,
            zeitpunkt: '1,5 s vor Ablauf des Zeitfensters',
            aufgabe: aufgabe,
          );

          await oeffneSperre(tester);
          final gluehenSperre = fackelGluehen(tester);
          await lasseZeitVergehen(
            tester,
            const Duration(seconds: 30),
            schritt: warteSchritt,
          );
          erwarteFensterOffen(
            tester,
            zeitpunkt: '30 s Sperre offen bei knapper Restzeit',
            aufgabe: aufgabe,
            gluehen: gluehenSperre,
          );

          await sperreBestehen(tester);
          await lasseZeitVergehen(
            tester,
            const Duration(seconds: 60),
            schritt: warteSchritt,
          );
          erwarteFensterOffen(
            tester,
            zeitpunkt: '60 s Eltern-Bereich offen bei knapper Restzeit',
            aufgabe: aufgabe,
            gluehen: gluehenSperre,
          );

          // Zurück-Taste: Eltern-Bereich zu (500 ms Ausblenden zählen als
          // Spielzeit), die Schatzsuche läuft an gleicher Stelle weiter – das
          // Fenster läuft nach der Restzeit ab, nicht sofort und nicht nach
          // 26 s.
          await schliesseElternSheetDurchZurueckTaste(tester);
          expect(schatz().hitTestable(), findsOneWidget);
          erwarteFensterOffen(
            tester,
            zeitpunkt: '0,5 s nach dem Schließen (Zurück-Taste)',
            aufgabe: aufgabe,
          );
          final zeitBisAblauf = const Duration(milliseconds: 500) +
              await missZeitBisFackelAus(
                tester,
                hoechstens: const Duration(seconds: 3),
              );
          expect(
            zeitBisAblauf,
            dauerZwischen(
              const Duration(milliseconds: 900),
              restzeit + const Duration(milliseconds: 800),
            ),
            reason:
                'Das Zeitfenster übersteht 90 s Eltern-Bereich unbeschadet: '
                'Nach dem Schließen bleiben ihm die 1,5 s, die vor dem langen '
                'Druck übrig waren, abzüglich des halben Drucks und des '
                'Ausblendens (0,5 s = weitergelaufen; volle 26 s = neu '
                'gestartet)',
          );
          expect(zauberspruchVon(tester), aufgabe);
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Issue #2: Nach dem Ablauf steht kein Hinweis „Fast! '
                'Probier es nochmal.“',
          );
          expect(fackelGluehen(tester), greaterThan(gluehenSperre),
              reason: 'Das Zeitfenster brennt neu');

          // Die Runde läuft normal weiter: Das Kind löst die Aufgabe, die
          // Truhe geht auf, die nächste Aufgabe steht; dann Home.
          await loeseTruhe(tester, aufgabe);
          expect(truhenFortschritt(tester), 'Truhe 2 von 6');
          await warteAufNaechsteAufgabe(tester);
          expect(zauberspruchVon(tester), isNot(aufgabe));
          await schatzZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    },
  );

  // ---- AP2-2: Hintergrundwechsel ------------------------------------------

  group(
    'AP2-2 (Issue 88) Hintergrundwechsel: Spielzeit und Truhen-Zeitfenster '
    'stehen still',
    () {
      testWidgets(
        'AP2-2a (800x1280 dp): App wechselt 5 s vor Ablauf des Zeitfensters in '
        'den Hintergrund (Android-Kette, 120 s ohne Frames) → Fenster und '
        'Glühen stehen still, kein „Fast!“ → Rückkehr: Fenster läuft erst '
        'nach den 5 s Restzeit ab → Kind löst die Aufgabe → Truhe offen → '
        'nächste Aufgabe → Home',
        (tester) async {
          resetLifecycle(tester);

          // Kontrolllauf für den Ablaufzeitpunkt ohne Hintergrund.
          final (aufgabeKontrolle, zeitOhnePause) = await kontrolllauf(
            tester,
            grossGeraet,
          );

          // Hauptlauf: bis 5 s vor Ablauf des Zeitfensters spielen, dann
          // 120 s Hintergrund in realistischer Android-Lifecycle-Kette.
          await starteSchatzsuche(tester, grossGeraet);
          final aufgabe = zauberspruchVon(tester);
          expect(aufgabe, aufgabeKontrolle);
          const restzeit = Duration(seconds: 5);
          await lasseZeitVergehen(tester, zeitOhnePause - restzeit);
          erwarteFensterOffen(
            tester,
            zeitpunkt: '5 s vor Ablauf des Zeitfensters',
            aufgabe: aufgabe,
          );
          final gluehenVorHintergrund = fackelGluehen(tester);
          expect(gluehenVorHintergrund, lessThan(1));

          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 120),
            waehrendHintergrundPruefen: () => erwarteFensterOffen(
              tester,
              zeitpunkt: 'Während 120 s im Hintergrund',
              aufgabe: aufgabe,
              gluehen: gluehenVorHintergrund,
            ),
          );

          // Unmittelbar nach Rückkehr: dasselbe Fenster, dieselbe Aufgabe,
          // Glühen unverändert, Kristalle bedienbar.
          erwarteFensterOffen(
            tester,
            zeitpunkt: 'Unmittelbar nach Rückkehr aus 120 s Hintergrund',
            aufgabe: aufgabe,
            gluehen: gluehenVorHintergrund,
          );
          expect(
            kristallTouch(0).hitTestable(),
            findsOneWidget,
            reason: 'Die Antwort-Kristalle sind nach der Rückkehr bedienbar.',
          );
          await foto(tester, 'ap88-ap2-05-nach-hintergrund-800x1280');

          // 4,5 s nach Rückkehr in feinen 100-ms-Schritten: das Fenster ist
          // weiterhin offen – die pausierte Zeit zählt nicht (ohne Stillstand
          // stünde der Hinweis längst; ein Neustart ließe es 26 s laufen).
          await lasseZeitVergehen(tester, const Duration(milliseconds: 4500));
          erwarteFensterOffen(
            tester,
            zeitpunkt: '4,5 s nach Rückkehr',
            aufgabe: aufgabe,
          );
          final zeitBisAblauf = const Duration(milliseconds: 4500) +
              await missZeitBisFackelAus(
                tester,
                hoechstens: const Duration(seconds: 3),
              );
          expect(
            zeitBisAblauf,
            dauerZwischen(
              restzeit - const Duration(milliseconds: 400),
              restzeit + const Duration(milliseconds: 800),
            ),
            reason:
                'Das Zeitfenster stand im Hintergrund still: Es läuft nach '
                'der Restzeit von 5 s ab – ohne Nachteil, ohne Nachholjagd',
          );
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Issue #2: Nach dem Ablauf steht kein Hinweis „Fast! '
                'Probier es nochmal.“ – Nachdenken ist kein Versuch',
          );
          expect(
            find.text(SchatzTexte.hinweis),
            findsNothing,
            reason: 'Der Hinweis steht nirgends im Bild',
          );
          expect(
            zauberspruchVon(tester),
            aufgabe,
            reason: 'Dieselbe Aufgabe kommt erneut',
          );
          expect(fackelGluehen(tester), greaterThan(gluehenVorHintergrund));

          // Die Runde läuft normal weiter: Das Kind löst die Aufgabe, die
          // Truhe geht auf, die nächste Aufgabe steht; dann Home.
          await loeseTruhe(tester, aufgabe);
          expect(truhenFortschritt(tester), 'Truhe 2 von 6');
          await warteAufNaechsteAufgabe(tester);
          expect(zauberspruchVon(tester), isNot(aufgabe));
          await schatzZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );

      testWidgets(
        'AP2-2b (800x1280 dp): Kind öffnet die erste Truhe → 1 s vor Ende des '
        'Laufs zur nächsten Truhe wechselt die App in den Hintergrund '
        '(Android-Kette, 60 s ohne Frames) → Lob-Band steht, keine neue '
        'Aufgabe → Rückkehr: der Lauf endet nach genau der Restsekunde, die '
        'nächste Aufgabe steht mit frischem Zeitfenster → Kind löst sie → '
        'Home',
        (tester) async {
          resetLifecycle(tester);
          await starteSchatzsuche(tester, grossGeraet);
          final aufgabe1 = zauberspruchVon(tester);
          expect(truhenFortschritt(tester), 'Truhe 1 von 6');

          // Truhe 1 öffnen: Lob-Band, Wizzy läuft zur nächsten Truhe (5 s).
          await loeseTruhe(tester, aufgabe1);
          expect(truhenFortschritt(tester), 'Truhe 2 von 6');
          // Insgesamt 4,0 s in den Lauf hinein (0,1 s aus loeseTruhe).
          await lasseZeitVergehen(tester, const Duration(milliseconds: 3900));
          expect(
            imSchatz(find.byKey(SchatzKeys.lob)),
            findsOneWidget,
            reason: 'Wizzy läuft noch zur nächsten Truhe (Lob-Band)',
          );
          expect(zauberspruch(), findsNothing);
          await foto(tester, 'ap88-ap2-06-lauf-zur-naechsten-truhe-800x1280');

          // Hintergrund: 60 s ohne einen einzigen Frame.
          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 60),
            waehrendHintergrundPruefen: () {
              expect(
                imSchatz(find.byKey(SchatzKeys.lob)),
                findsOneWidget,
                reason: 'Während 60 s im Hintergrund steht das Lob-Band '
                    'weiterhin',
              );
              expect(
                zauberspruch(),
                findsNothing,
                reason: 'Während 60 s im Hintergrund kam keine neue Aufgabe',
              );
            },
          );

          // Unmittelbar nach Rückkehr: der Lauf steht noch an gleicher Stelle.
          expect(
            imSchatz(find.byKey(SchatzKeys.lob)),
            findsOneWidget,
            reason: 'Unmittelbar nach Rückkehr aus 60 s Hintergrund: Der Lauf '
                'zur nächsten Truhe steht noch',
          );
          expect(zauberspruch(), findsNothing);
          await lasseZeitVergehen(tester, const Duration(milliseconds: 500));
          expect(
            imSchatz(find.byKey(SchatzKeys.lob)),
            findsOneWidget,
            reason: '0,5 s nach Rückkehr: Das Lob-Band steht noch (0 s Rest '
                '= Lauf im Hintergrund abgelaufen)',
          );

          // Zeit bis zur nächsten Aufgabe: die Restsekunde des Laufs – nicht
          // 5 s (neu gestartet) und nicht sofort (abgelaufen).
          final zeitBisNaechste =
              const Duration(milliseconds: 500) +
              await missZeitBisNaechsteAufgabe(tester);
          expect(
            zeitBisNaechste,
            dauerZwischen(
              const Duration(milliseconds: 700),
              const Duration(milliseconds: 1800),
            ),
            reason:
                'Der Lauf zur nächsten Truhe stand im Hintergrund still: Er '
                'endet nach der Restsekunde (sofort = weitergelaufen; 5 s = '
                'neu gestartet)',
          );
          expect(
            imSchatz(find.byKey(SchatzKeys.lob)),
            findsNothing,
            reason: 'Das Lob-Band ist weg, die nächste Aufgabe steht.',
          );
          expect(truhenFortschritt(tester), 'Truhe 2 von 6');
          expect(zauberspruchVon(tester), isNot(aufgabe1));
          expect(
            imSchatz(find.byKey(SchatzKeys.hinweis)),
            findsNothing,
            reason: 'Das Zeitfenster der zweiten Truhe beginnt frisch',
          );
          for (
            var i = 0;
            i < 30 && kristallTouch(0).hitTestable().evaluate().isEmpty;
            i++
          ) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(kristallTouch(0).hitTestable(), findsOneWidget);
          await foto(tester, 'ap88-ap2-07-naechste-truhe-nach-rueckkehr-800x1280');

          // Die Runde läuft normal weiter: Das Kind löst die zweite Aufgabe.
          final aufgabe2 = zauberspruchVon(tester);
          await loeseTruhe(tester, aufgabe2);
          expect(truhenFortschritt(tester), 'Truhe 3 von 6');
          await warteAufNaechsteAufgabe(tester);
          expect(zauberspruchVon(tester), isNot(aufgabe2));
          await schatzZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    },
  );
}
