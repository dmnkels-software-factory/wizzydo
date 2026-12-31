import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/main.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';

/// Abnahme N12 – „Blitz-Rechen-Duell“ (Kriterien N12-1 bis N12-3).
///
/// Alle Tests starten die **echte App-Wurzel** (`LernolinoApp` aus
/// `main.dart`) und spielen das Duell so, wie ein Kind es erlebt: Einstieg
/// über die Home-Karte, Spruch auf dem Band **lesen und selbst ausrechnen**,
/// die richtige Antwort-Blase antippen, den Drache gewähren lassen. Geprüft
/// wird am Sichtbaren (Bandtext, Funkis Sprechblase, Lob-Band, Sterne-Reihe,
/// Punkte-/Streak-Anzeige, Rundenende, Liga-Übersicht); interne Werte dienen
/// nur dem Lenken.
///
/// Stand seit AP3 (Issue 37, „Duell nicht durch Durchtippen gewinnbar“): Eine
/// falsche Antwort kostet die laufende Aufgabe – der Drache holt den Stern,
/// dargestellt wie sein Treffer nach Time-out (Blase „Ich hab’s! N“); der
/// frühere Hinweis „Fast! Tipp noch einmal.“ mit neuem Versuch auf dieselbe
/// Aufgabe ist entfallen.
/// Stand seit dem Bilderbuch-Upgrade (AP7, PR #33, Entwurf 07_rechen_duell):
/// Der Duell-Screen hat keinen Titel „Blitz-Rechen-Duell“ und kein Level-Badge
/// mehr, die Sterne sind Grafiken (`stern`/`stern_leer`), das Punkte-Badge
/// lautet „N Punkte“, das Serie-Badge „N richtig · ×M“, Funkis Antwort steht
/// als Text in seiner Sprechblase („Ich hab’s! N“ / „Hmm … vielleicht N?“),
/// und die Liga-Übersicht öffnet das Liga-Badge (`touch-liga-info`). Das
/// Frage-Level ist nur noch am Rundenende sichtbar („Level N“). Die
/// Spiellogik-Anforderungen N12-1 bis N12-3 gelten unverändert.
///
/// Stand seit AP8 (PR #35, Entwurf 08_ligen): Die Liga-Übersicht heißt
/// „Ligen“ (statt „Ligen & Urkunden“), zeigt die vier Liga-Karten von Gold
/// bis Holz mit Medaillen aus `assets/ui/`; geschaffte Ligen tragen
/// „Urkunde geschafft!“ (statt „Urkunde gesammelt“), gesperrte „Noch
/// gesperrt“, die aktuelle Liga die Sieg-Kreise (statt „N Siege bis zum
/// Aufstieg“) mit dem Knopf „Spielen“; Wizzy sagt „Noch N Siege bis zur
/// X-Urkunde!“. Die Keys `liga-karte-<i>` und `liga-urkunde-<i>` bleiben.
///
/// Zeit ist fake: Drachen-Timer und Feier laufen über den Ticker des Screens
/// und werden allein über `tester.pump(<Dauer>)` angetrieben – jede gepumpte
/// Sekunde ist eine erlebte Sekunde, ohne Echtzeit-Warten. Das Kind tippt
/// schneller als der Drache (mindestens 3 s Verzögerung), sodass der Sieg
/// deterministisch über die sichtbaren Blasen gespielt werden kann.
void main() {
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Zielgröße Fire HD 10 (600 × 960 dp).
  const Size zielGroesse = Size(600, 960);

  final dracheRichtigMuster = RegExp("^Ich hab’s! (\\d+)\$");
  final dracheMurmeltMuster = RegExp(r'^Hmm … vielleicht (\d+)\?$');

  /// Muster der Sprüche des gemeinsamen Generators (Minus ist das
  /// typografische Zeichen U+2212, Malnzeichen ×, Geteiltzeichen ÷):
  /// - „7 + 8“ / „13 − 5“ (Klasse 1–2, ab Klasse 3 größere Räume)
  /// - „6 × 7“ / „42 ÷ 6“ (ab Klasse 3)
  /// - Sachtexte (ab Klasse 3), z. B. „Der Drache findet 120 Münzen zu seinen
  ///   340. Wie viele hat er?“
  final rechenMuster = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$');
  final dracheFindetMuster = RegExp(
    r'^Der Drache findet (\d+) Münzen zu seinen (\d+)\.',
  );
  final sterneMuster = RegExp(
    r'^Von (\d+) Sternen am Himmel verschwinden (\d+)\.',
  );
  final annaMuster = RegExp(r'^Anna hat (\d+) Tüten mit je (\d+) Äpfeln\.');
  final burgMuster = RegExp(r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\.');
  final schiffMuster = RegExp(
    r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\.',
  );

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

  /// Der Weg eines Kindes: Home-Karte „Rechen-Duell“ antippen, bis der
  /// erste Spruch im Band steht und Funki in der Arena sitzt.
  Future<void> starteDuell(WidgetTester tester) async {
    await starteAppInZielgroesse(tester, zielGroesse);

    final einstieg = find.byKey(const ValueKey<String>('home-duell'));
    expect(
      einstieg,
      findsOneWidget,
      reason: 'N12-1: Das Duell muss vom Home-Screen aus startbar sein',
    );
    expect(
      tester.getRect(einstieg).height,
      greaterThanOrEqualTo(48),
      reason: 'Die Home-Karte ist ein Touch-Target ≥ 48 dp',
    );

    await tester.tap(einstieg);
    // Der Seitenwechsel (300 ms) muss abschließen, sonst steht der Screen
    // noch 0,2 dp außerhalb des Bildschirms.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(
      find.byType(DuellScreen),
      findsOneWidget,
      reason: 'Der Spiel-Screen ist offen',
    );
    expect(
      find.byKey(const ValueKey<String>('duell-spruch')),
      findsOneWidget,
      reason: 'Der erste Spruch steht auf dem Band',
    );
    expect(
      find.byKey(const ValueKey<String>('duell-drache')),
      findsOneWidget,
      reason: 'Der KI-Drache sitzt sichtbar in der Arena',
    );
  }

  /// Der sichtbare Text des Spruch-Bands.
  String spruchVon(WidgetTester tester) => (tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(const ValueKey<String>('duell-spruch')),
      matching: find.byType(Text),
    ),
  )).map((text) => text.data ?? '').first;

  /// Löst den Spruch wie ein Kind: lesen und selbst ausrechnen.
  int rechne(String spruch) {
    final rechen = rechenMuster.firstMatch(spruch);
    if (rechen != null) {
      final a = int.parse(rechen.group(1)!);
      final b = int.parse(rechen.group(3)!);
      switch (rechen.group(2)) {
        case '+':
          return a + b;
        case '−':
          return a - b;
        case '×':
          return a * b;
        case '÷':
          return a ~/ b;
      }
    }
    var match = dracheFindetMuster.firstMatch(spruch);
    if (match != null) {
      return int.parse(match.group(1)!) + int.parse(match.group(2)!);
    }
    match = sterneMuster.firstMatch(spruch);
    if (match != null) {
      return int.parse(match.group(1)!) - int.parse(match.group(2)!);
    }
    match = annaMuster.firstMatch(spruch);
    if (match != null) {
      return int.parse(match.group(1)!) * int.parse(match.group(2)!);
    }
    match = burgMuster.firstMatch(spruch);
    if (match != null) {
      return int.parse(match.group(1)!) - int.parse(match.group(2)!);
    }
    match = schiffMuster.firstMatch(spruch);
    if (match != null) {
      return int.parse(match.group(1)!) * int.parse(match.group(2)!);
    }
    fail('Unbekannter Spruch auf dem Band: „$spruch“');
  }

  /// Der Text unter [schluessel], der auf [muster] passt.
  String textUnter(
    WidgetTester tester,
    Key schluessel,
    RegExp muster,
    String name,
  ) {
    final texte = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(schluessel),
            matching: find.byType(Text),
          ),
        )
        .map((text) => text.data ?? '')
        .where(muster.hasMatch)
        .toList();
    expect(texte, hasLength(1), reason: 'Der $name ist sichtbar');
    return texte.single;
  }

  /// Die sichtbare Punkte-Anzeige („40 Punkte“ im Punkte-Badge).
  String punkteAnzeige(WidgetTester tester) => RegExp(r'^(\d+) Punkte$')
      .firstMatch(
        textUnter(
          tester,
          const ValueKey<String>('duell-punkte'),
          RegExp(r'^\d+ Punkte$'),
          'Punkte-Stand',
        ),
      )!
      .group(1)!;

  /// Der sichtbare Streak-Multiplikator („×1“/„×2“/„×3“ im Serie-Badge
  /// „N richtig · ×M“).
  String streakAnzeige(WidgetTester tester) =>
      '×${RegExp(r'^(\d+) richtig · ×([123])$').firstMatch(textUnter(tester, const ValueKey<String>('duell-streak'), RegExp(r'^\d+ richtig · ×[123]$'), 'Serie-Badge'))!.group(2)}';

  /// Anzahl sichtbarer Antwort-Blasen der aktuellen Aufgabe.
  int anzahlBlasen(WidgetTester tester) {
    var anzahl = 0;
    for (var i = 0; i < 4; i++) {
      if (find
          .byKey(ValueKey<String>('duell-antwort-$i'))
          .evaluate()
          .isNotEmpty) {
        anzahl++;
      }
    }
    return anzahl;
  }

  /// Gefüllte Sterne (Grafik `stern` aus assets/ui/) der Spielerkarten
  /// (Kind + Drache) im Duell-Screen – so sieht ein Kind den Punktestand.
  int gefuellteSterne(WidgetTester tester) => find
      .descendant(
        of: find.byType(DuellScreen),
        matching: find.byWidgetPredicate((w) {
          if (w is! Image) return false;
          final p = w.image;
          final String? asset = p is AssetImage
              ? p.assetName
              : p is ResizeImage && p.imageProvider is AssetImage
              ? (p.imageProvider as AssetImage).assetName
              : null;
          return asset == BilderbuchAssets.stern;
        }),
      )
      .evaluate()
      .length;

  /// Gefüllte Sterne (Grafik `stern`) einer Spielerkarte – [karte] ist
  /// `duell-kind-sterne` („Du“) oder `duell-drache-sterne` („Funki“).
  int gefuellteSterneIn(WidgetTester tester, Key karte) => find
      .descendant(
        of: find.byKey(karte),
        matching: find.byWidgetPredicate((w) {
          if (w is! Image) return false;
          final p = w.image;
          final String? asset = p is AssetImage
              ? p.assetName
              : p is ResizeImage && p.imageProvider is AssetImage
              ? (p.imageProvider as AssetImage).assetName
              : null;
          return asset == BilderbuchAssets.stern;
        }),
      )
      .evaluate()
      .length;

  /// Tippt die Antwort-Blase mit dem Wert [wert].
  Future<void> tippeBlase(WidgetTester tester, int wert) async {
    var getippt = false;
    for (var i = 0; i < 4 && !getippt; i++) {
      final blase = find.byKey(ValueKey<String>('duell-antwort-$i'));
      if (blase.evaluate().isEmpty) continue;
      final texte = tester
          .widgetList<Text>(
            find.descendant(of: blase, matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .toList();
      if (texte.contains('$wert')) {
        await tester.tap(blase);
        getippt = true;
      }
    }
    expect(
      getippt,
      isTrue,
      reason: 'Die Antwort $wert muss als Blase wählbar sein',
    );
  }

  /// Löst die aktuelle Aufgabe über die sichtbare Oberfläche: Spruch lesen,
  /// ausrechnen, richtige Blase tippen – dann das kurze Feiern verstreichen
  /// lassen, bis die nächste Aufgabe steht.
  Future<void> loeseFrage(WidgetTester tester) async {
    await tippeBlase(tester, rechne(spruchVon(tester)));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 1480));
  }

  /// Spielt die laufende Runde bis zum Rundenende (5 Sterne fürs Kind).
  Future<void> spieleBisRundenende(WidgetTester tester) async {
    var schutz = 0;
    while (find
        .byKey(const ValueKey<String>('duell-rundenende'))
        .evaluate()
        .isEmpty) {
      await loeseFrage(tester);
      if (++schutz > 12) {
        fail('Das Duell wird nach 12 Aufgaben nicht beendet.');
      }
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  /// „Nochmal“: frisches Duell über den gleichnamigen Knopf des Rundenendes.
  /// Die ersetzte Route blendet über mehrere Frames aus (kurz sind zwei
  /// Duell-Arenen im Baum); erst wenn der Ablauf Ruhe hat, spielt der Test
  /// weiter.
  Future<void> nochmal(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('duell-nochmal')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    for (var i = 0; i < 8; i++) {
      if (find.byType(DuellScreen).evaluate().length == 1) break;
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(
      find.byType(DuellScreen),
      findsOneWidget,
      reason:
          'Nach „Nochmal“ läuft genau ein Duell (die alte Route ist '
          'ausgeblendet)',
    );
    expect(
      find.byKey(const ValueKey<String>('duell-spruch')),
      findsOneWidget,
      reason: 'Die nächste Aufgabe ist gestellt',
    );
  }

  testWidgets(
    'N12-1: Vom Home-Screen ins Duell – Multiple-Choice-Bubbles, richtige '
    'Antwort gibt den Stern, der Drache antwortet verzögert eigenständig, '
    'falsche Antwort gibt dem Drachen den Stern der Aufgabe (seit AP3)',
    (tester) async {
      await starteDuell(tester);

      // Multiple-Choice: Klasse 1 zeigt 3 Antwort-Blasen mit der Spruch-
      // Aufgabe „a + b“/„a − b“ im Zahlenraum 20.
      expect(
        anzahlBlasen(tester),
        3,
        reason: 'Klasse 1 bietet drei Antwort-Blasen (Multiple-Choice)',
      );
      final spruch = spruchVon(tester);
      expect(
        RegExp(r'^(\d+)\s*([+−])\s*(\d+)$').hasMatch(spruch),
        isTrue,
        reason:
            'Start bei Klasse 1: kleine Plus-/Minus-Aufgabe als Spruch '
            '(gelesen: „$spruch“)',
      );
      final antwort = rechne(spruch);

      // Falsche Blase finden und tippen: Seit AP3 (Issue 37) kostet die
      // falsche Antwort die Aufgabe – der Drache holt den Stern, dargestellt
      // wie sein Treffer nach Time-out (Blase „Ich hab’s! N“). Kein Punktabzug,
      // kein rotes X.
      int? falsche;
      for (var i = 0; i < 3 && falsche == null; i++) {
        final texte = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byKey(ValueKey<String>('duell-antwort-$i')),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data ?? '')
            .toList();
        final wert = int.tryParse(texte.first);
        if (wert != null && wert != antwort) falsche = wert;
      }
      expect(falsche, isNotNull, reason: 'Es gibt eine falsche Option');
      await tippeBlase(tester, falsche!);
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        find.text('Fast! Tipp noch einmal.'),
        findsNothing,
        reason:
            'Seit AP3 gibt es keinen neuen Versuch auf dieselbe Aufgabe mehr',
      );
      expect(
        textUnter(
          tester,
          const ValueKey<String>('duell-drache-wahl'),
          RegExp(r'^Ich hab’s! \d+$'),
          'Funkis Sprechblase',
        ),
        'Ich hab’s! $antwort',
        reason: 'Funki sagt die richtige Antwort an – die Aufgabe ist seine',
      );
      expect(
        gefuellteSterneIn(
          tester,
          const ValueKey<String>('duell-drache-sterne'),
        ),
        1,
        reason: 'Der Stern der Aufgabe liegt beim Drachen',
      );
      expect(
        gefuellteSterneIn(tester, const ValueKey<String>('duell-kind-sterne')),
        0,
        reason: 'Kein Stern für das Kind',
      );
      expect(punkteAnzeige(tester), '0', reason: 'Punktabzug gibt es nicht');
      expect(
        find.byIcon(Icons.close),
        findsNothing,
        reason: 'Kein rotes X, keine Bestrafung',
      );

      // Nach der kurzen Darstellung kommt die nächste Aufgabe (wie nach dem
      // Time-out) – die verlorene Aufgabe kommt nicht wieder.
      await tester.pump(const Duration(milliseconds: 1600));
      final naechsterSpruch = spruchVon(tester);
      expect(
        naechsterSpruch,
        isNot(spruch),
        reason: 'Nach der falschen Antwort steht eine neue Aufgabe',
      );
      expect(
        find.byKey(const ValueKey<String>('duell-drache-denkt')),
        findsOneWidget,
        reason: 'Der Drache rechnet über der neuen Aufgabe',
      );

      // Der Drache antwortet eigenständig – aber verzögert: Zuerst passiert
      // mehrere Sekunden gar nichts, dann tippt er seine Blase an.
      expect(
        find.byKey(const ValueKey<String>('duell-drache-wahl')),
        findsNothing,
        reason: 'Der Drache hat noch nicht getippt',
      );
      var gewarteteHalbeSekunden = 0;
      while (find
          .byKey(const ValueKey<String>('duell-drache-wahl'))
          .evaluate()
          .isEmpty) {
        await tester.pump(const Duration(milliseconds: 500));
        if (++gewarteteHalbeSekunden > 26) {
          fail('Der Drache tippt auch nach 13 s nicht selbst an.');
        }
      }
      expect(
        gewarteteHalbeSekunden * 0.5,
        greaterThanOrEqualTo(3),
        reason:
            'Der Drache antwortet verzögert (frühestens nach 3 s, hier nach '
            '${gewarteteHalbeSekunden * 0.5} s)',
      );

      // Entweder lag der Drache richtig (Stern für ihn, nächste Aufgabe nach
      // dem kurzen Feiern) oder er murmelt daneben (Aufgabe bleibt gestellt) –
      // gelesen an seiner Sprechblase („Ich hab’s! N“ / „Hmm … vielleicht N?“).
      final drachenText = textUnter(
        tester,
        const ValueKey<String>('duell-drache-wahl'),
        RegExp(r'^(Ich hab’s! |Hmm … vielleicht )\d+\??$'),
        'Funkis Sprechblase',
      );
      final dracheRichtig = dracheRichtigMuster.hasMatch(drachenText);
      final sterneVorDrachenLoesung = gefuellteSterne(tester);
      if (dracheRichtig) {
        await tester.pump(const Duration(milliseconds: 1600));
        expect(
          gefuellteSterne(tester),
          sterneVorDrachenLoesung,
          reason: 'Nach dem Drachen-Treffer wartet die nächste Aufgabe',
        );
      } else {
        expect(
          dracheMurmeltMuster.hasMatch(drachenText),
          isTrue,
          reason:
              'Der Drache murmelt freundlich daneben – gelesen: „$drachenText“',
        );
        expect(
          spruchVon(tester),
          naechsterSpruch,
          reason: 'Bei daneben gemurmeltem Drachen bleibt die Aufgabe',
        );
      }

      // Richtige Antwort des Kindes gibt den Punkt (Stern + 10 Punkte).
      final sterneKindVor = gefuellteSterneIn(
        tester,
        const ValueKey<String>('duell-kind-sterne'),
      );
      await tippeBlase(tester, rechne(spruchVon(tester)));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        gefuellteSterneIn(tester, const ValueKey<String>('duell-kind-sterne')),
        sterneKindVor + 1,
        reason: 'Die richtige Antwort gibt den Punkt (Stern fürs Kind)',
      );
      expect(
        punkteAnzeige(tester),
        '10',
        reason: 'Erste richtige Antwort: 10 Basis-Punkte',
      );
      expect(
        find.text('Super! Weiter geht’s!'),
        findsOneWidget,
        reason: 'Der Treffer wird kurz gefeiert',
      );
      await tester.pump(const Duration(milliseconds: 1500));

      // Restliches Duell gewinnen: Ergebnis-Anzeige mit Sternen und XP.
      await spieleBisRundenende(tester);
      expect(
        find.text('Duell gewonnen!'),
        findsOneWidget,
        reason: 'N12-1: Das Duell endet mit der Ergebnis-Anzeige',
      );
      expect(
        find.textContaining(RegExp('^5 : \\d gegen den Drachen\$')),
        findsOneWidget,
        reason: 'Der Spielstand des Siegs ist sichtbar',
      );
      expect(
        (tester.widget<Text>(find.byKey(const ValueKey<String>('duell-xp'))))
            .data,
        '+3 XP',
        reason: 'Der Sieg schreibt XP über das Belohnungssystem',
      );
    },
  );

  testWidgets(
    'N12-2: Punkte und Streak-Multiplikator werden angezeigt, die Level '
    'steigen – Aufgaben kommen vom gemeinsamen Generator entlang der Geraden '
    'bis Klasse 4 (Zahlenraum 1.000.000, ×/÷, Sachaufgaben)',
    (tester) async {
      await starteDuell(tester);

      // ---- Punkte und Streak im Spielverlauf (das Frage-Level zeigt seit
      // AP7 nur noch das Rundenende, unten) ---------------------------------
      expect(streakAnzeige(tester), '×1', reason: 'Ohne Serie gibt es ×1');
      expect(punkteAnzeige(tester), '0');

      await loeseFrage(tester); // 1. richtig: 10 Punkte, Serie 1
      expect(punkteAnzeige(tester), '10');
      expect(
        streakAnzeige(tester),
        '×1',
        reason: 'Serie 2: noch kein Multiplikator',
      );

      await loeseFrage(tester); // 2. richtig: 10 Punkte, Serie 2
      expect(punkteAnzeige(tester), '20');
      expect(streakAnzeige(tester), '×1');

      await loeseFrage(tester); // 3. richtig: Serie 3 → ×2 → +20
      expect(
        punkteAnzeige(tester),
        '40',
        reason: 'Ab 3 richtigen in Folge zählt der Streak ×2 (20+20)',
      );
      expect(streakAnzeige(tester), '×2', reason: 'Die Flammen-Badge zeigt ×2');

      await loeseFrage(tester); // 4. richtig: Serie 4 → ×2 → +20
      expect(punkteAnzeige(tester), '60');
      expect(streakAnzeige(tester), '×2');

      // Letzte Aufgabe von Duell 1 (Klasse 1) festhalten: Nach dem Sieg zeigt
      // der Screen das Lob-Band statt des Spruch-Bands.
      final letzterSpruchDuell1 = spruchVon(tester);
      final letzteBlasenDuell1 = anzahlBlasen(tester);

      await loeseFrage(tester); // 5. richtig: Serie 5 → ×3 → +30 → Sieg
      expect(
        find.text('Duell gewonnen!'),
        findsOneWidget,
        reason: 'Wer zuerst 5 Sterne hat, gewinnt das Duell',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const ValueKey<String>('duell-punkte-endergebnis')),
        )).data,
        '90 Punkte',
        reason: '10 + 10 + 20 + 20 + 30 – der Streak multipliziert die Punkte',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const ValueKey<String>('duell-beste-serie')),
        )).data,
        'Beste Serie 5',
        reason: 'Die beste Serie des Duells ist sichtbar',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const ValueKey<String>('duell-level-endergebnis')),
        )).data,
        'Level 5',
        reason: 'Das erreichte Level ist sichtbar',
      );

      // ---- Schwierigkeitsgerade über den gemeinsamen Generator -------------
      // Aufstiegsregel (Issue 8): 16 richtige der letzten 20 Antworten →
      // nächste Klasse, app-weit über lib/progress; das Duell friert seine
      // Klasse beim Start ein. Dieses Kind beantwortet jede Frage richtig,
      // der Zähler zählt daher die richtigen Antworten seit dem letzten
      // Aufstieg (das Fenster). 5 richtige je Duell ⇒ Duell 4 bringt die 16.
      // richtige (Klasse 2 ab Duell 5), Duell 7 die 32. (Klasse 3 ab Duell 8),
      // Duell 10 die 48. (Klasse 4 ab Duell 11).
      final spruecheJeKlasse = <int, List<String>>{};
      final zahlenJeKlasse = <int, List<int>>{};
      final blasenJeKlasse = <int, Set<int>>{};
      void erfasse(int klasse, String spruch, int blasen) {
        spruecheJeKlasse.putIfAbsent(klasse, () => []).add(spruch);
        zahlenJeKlasse
            .putIfAbsent(klasse, () => [])
            .addAll(
              RegExp(r'\d+')
                  .allMatches(spruch)
                  .map((m) => int.parse(m.group(0)!)),
            );
        blasenJeKlasse.putIfAbsent(klasse, () => <int>{}).add(blasen);
      }

      var klasse = 1;
      var richtigeImFenster = 0;
      void registriereRichtig() {
        if (++richtigeImFenster >= 16 && klasse < 4) {
          klasse++;
          richtigeImFenster = 0;
        }
      }

      erfasse(
        1,
        letzterSpruchDuell1,
        letzteBlasenDuell1,
      ); // Duell 1 ist Klasse 1
      for (var i = 0; i < 5; i++) {
        registriereRichtig();
      } // Duell 1: 5 richtige

      // Duell 1 ist gespielt; Duells 2–14 folgen (Duells 8+ laufen auf
      // Klasse 3/4 – 35 Aufgaben der oberen Geraden, davon 20 in Klasse 4).
      for (var duellNr = 2; duellNr <= 14; duellNr++) {
        await nochmal(tester);
        // Die Klasse, in der dieses Duell gestartet ist (eingefroren).
        final klasseDerRunde = klasse;
        for (var aufgabe = 0; aufgabe < 5; aufgabe++) {
          erfasse(klasseDerRunde, spruchVon(tester), anzahlBlasen(tester));
          await loeseFrage(tester);
          registriereRichtig();
        }
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          find.text('Duell gewonnen!'),
          findsOneWidget,
          reason: 'Duell $duellNr endet mit der Ergebnis-Anzeige',
        );
      }

      // Klasse 1/2 (Duell 1–7): nur +/−, Zahlenräume 20/100, 3 Blasen.
      for (final klasse in [1, 2]) {
        final raum = klasse == 1 ? 20 : 100;
        expect(
          spruecheJeKlasse[klasse]!.every(
            (s) => RegExp(r'^(\d+)\s*([+−])\s*(\d+)$').hasMatch(s),
          ),
          isTrue,
          reason:
              'Klasse $klasse stellt nur Plus-/Minus-Aufgaben '
              '(${spruecheJeKlasse[klasse]})',
        );
        expect(
          zahlenJeKlasse[klasse]!.every((zahl) => zahl <= raum),
          isTrue,
          reason: 'Klasse $klasse bleibt im Zahlenraum $raum',
        );
        expect(
          blasenJeKlasse[klasse]!.single,
          3,
          reason: 'Klasse $klasse bietet 3 Antwort-Blasen',
        );
      }

      // Klassen 3/4 (Duell 8+): 4 Blasen, Malnehmen, Teilen und Sachaufgaben
      // kommen vor, Zahlen wachsen bis in den Raum 1.000.000.
      final obereSprueche = [...?spruecheJeKlasse[3], ...?spruecheJeKlasse[4]];
      expect(obereSprueche, isNotEmpty);
      expect(
        blasenJeKlasse[3]!.single,
        4,
        reason: 'Ab Klasse 3 gibt es 4 Antwort-Blasen',
      );
      expect(
        blasenJeKlasse[4]!.single,
        4,
        reason: 'Klasse 4 bietet 4 Antwort-Blasen',
      );
      expect(
        obereSprueche.any((s) => s.contains('×')),
        isTrue,
        reason:
            'Ab Klasse 3 kommt Malnehmen vor (z. B. „6 × 7“) – bleibt es aus, '
            'folgt das Duell nicht der Geraden des gemeinsamen Generators',
      );
      expect(
        obereSprueche.any((s) => s.contains('÷')),
        isTrue,
        reason: 'Ab Klasse 3 kommt Teilen vor (z. B. „42 ÷ 6“)',
      );
      expect(
        obereSprueche.any((s) => s.contains('Wie viele')),
        isTrue,
        reason: 'Ab Klasse 3 kommen Sachaufgaben als Text vor',
      );
      expect(
        zahlenJeKlasse[3]!.every((zahl) => zahl <= 1000),
        isTrue,
        reason: 'Klasse 3 bleibt im Zahlenraum 1.000',
      );
      expect(
        zahlenJeKlasse[4]!.any((zahl) => zahl >= 10000),
        isTrue,
        reason:
            'Klasse 4 rechnet im Zahlenraum bis 1.000.000 (glatte große '
            'Zahlen) – die Geraden-Endstufe ist erreicht',
      );
      expect(
        zahlenJeKlasse[4]!.every((zahl) => zahl <= 1000000),
        isTrue,
        reason: 'Keine Zahl verlässt den Zahlenraum 1.000.000',
      );
    },
  );

  testWidgets(
    'N12-3: Ligen Holz → Bronze → Silber → Gold – je 3 Siege Aufstieg mit '
    'Urkunden-Sticker, Progression über lib/progress (Liga-Übersicht)',
    (tester) async {
      await starteDuell(tester);

      const aufstiegsTexte = [
        'Aufstieg zur Bronze-Liga!',
        'Aufstieg zur Silber-Liga!',
        'Aufstieg zur Gold-Liga!',
      ];
      const urkundenNamen = [
        'Neue Urkunde: Holz-Urkunde',
        'Neue Urkunde: Bronze-Urkunde',
        'Neue Urkunde: Silber-Urkunde',
      ];

      // Neun Siege: nach je 3 Siegen steigt die Liga (Holz→Bronze→Silber→Gold)
      // und die Urkunde der geschafften Liga wird freigeschaltet.
      for (var sieg = 1; sieg <= 9; sieg++) {
        await spieleBisRundenende(tester);
        expect(
          find.text('Duell gewonnen!'),
          findsOneWidget,
          reason: 'Sieg $sieg ist entschieden',
        );
        expect(
          (tester.widget<Text>(find.byKey(const ValueKey<String>('duell-xp'))))
              .data,
          '+3 XP',
          reason: 'Jeder Sieg schreibt 3 XP über lib/progress',
        );

        final istAufstiegsSieg = sieg % 3 == 0;
        expect(
          find.byKey(const ValueKey<String>('duell-aufstieg')),
          istAufstiegsSieg ? findsOneWidget : findsNothing,
          reason: istAufstiegsSieg
              ? 'Sieg $sieg löst den Liga-Aufstieg aus'
              : 'Sieg $sieg lässt die Liga unverändert',
        );
        if (istAufstiegsSieg) {
          final stufe = sieg ~/ 3; // 1 = Bronze, 2 = Silber, 3 = Gold
          expect(find.text(aufstiegsTexte[stufe - 1]), findsOneWidget);
          expect(
            find.byKey(const ValueKey<String>('duell-urkunde')),
            findsOneWidget,
            reason: 'Der Aufstieg feiert die freigeschaltete Urkunde',
          );
          expect(find.text(urkundenNamen[stufe - 1]), findsOneWidget);
        }

        if (sieg < 9) {
          await nochmal(tester);
        }
      }

      // Zurück zum Home-Screen und das Duell neu betreten: Die Liga steht
      // dauerhaft auf Gold (Fortschritt in lib/progress, nicht im Screen).
      await tester.tap(find.byKey(const ValueKey<String>('duell-fertig')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
        if (find.byType(DuellScreen).evaluate().isEmpty) break;
      }
      expect(
        find.byKey(const ValueKey<String>('home-duell')),
        findsOneWidget,
        reason: 'Zurück am Home-Screen',
      );

      await tester.tap(find.byKey(const ValueKey<String>('home-duell')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        textUnter(
          tester,
          const ValueKey<String>('duell-liga'),
          RegExp(r'^\S+-Liga$'),
          'Liga-Badge',
        ),
        'Gold-Liga',
        reason:
            'Nach dem neunten Sieg läuft das nächste Duell in der Gold-Liga – '
            'die Progression ist über lib/progress angebunden',
      );

      // Liga-Übersicht (08_ligen, AP8): alle vier Ligen mit ihren Medaillen,
      // drei Urkunden geschafft, Gold ist aktuell mit frischem Sieg-Fortschritt
      // (0 von 3 Siegen – der neunte Sieg war der Aufstieg).
      // Das Liga-Badge der Kopfleiste ist der Zugang zur Liga-Übersicht.
      await tester.tap(find.byKey(const ValueKey<String>('touch-liga-info')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LigaScreen), findsOneWidget);
      expect(
        find.text('Ligen'),
        findsOneWidget,
        reason: 'Titel der Liga-Übersicht (Entwurf 08_ligen)',
      );
      expect(find.text('Ligen & Urkunden'), findsNothing);

      for (var i = 0; i < 4; i++) {
        expect(
          find.byKey(ValueKey<String>('liga-karte-$i')),
          findsOneWidget,
          reason: 'Liga-Karte $i ist sichtbar',
        );
        expect(
          find.byKey(ValueKey<String>('liga-urkunde-$i')),
          findsOneWidget,
          reason: 'Jede Liga zeigt ihre Medaille',
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('liga-karte-0')),
          matching: find.text('Holz-Liga'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('liga-karte-1')),
          matching: find.text('Bronze-Liga'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('liga-karte-2')),
          matching: find.text('Silber-Liga'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('liga-karte-3')),
          matching: find.text('Gold-Liga'),
        ),
        findsOneWidget,
        reason:
            'Die Ligen-Leiter Holz → Bronze → Silber → Gold ist vollständig',
      );
      // Die drei Aufstiege haben drei Urkunden-Sticker freigeschaltet: Holz,
      // Bronze und Silber zeigen „Urkunde geschafft!“; Gold ist die aktuelle
      // Liga – kein „Noch gesperrt“ mehr, dafür der Knopf „Spielen“ und die
      // Sieg-Kreise, nach dem Aufstieg noch keiner in Mint.
      expect(
        find.text('Urkunde geschafft!'),
        findsNWidgets(3),
        reason: 'Die drei Aufstiege haben drei Urkunden-Sticker freigeschaltet',
      );
      for (final i in [0, 1, 2]) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey<String>('liga-karte-$i')),
            matching: find.text('Urkunde geschafft!'),
          ),
          findsOneWidget,
          reason: 'Liga-Karte $i zeigt „Urkunde geschafft!“',
        );
      }
      expect(
        find.text('Noch gesperrt'),
        findsNothing,
        reason: 'In der Gold-Liga ist keine Liga mehr gesperrt',
      );
      final goldKarte = find.byKey(const ValueKey<String>('liga-karte-3'));
      expect(
        find.descendant(of: goldKarte, matching: find.text('Spielen')),
        findsOneWidget,
        reason: 'Die aktuelle Liga Gold hat den Knopf „Spielen“',
      );
      expect(
        find.descendant(of: goldKarte, matching: find.byIcon(Icons.check)),
        findsNothing,
        reason:
            'Gold-Liga zeigt noch keinen errungenen Sieg '
            '(frisch aufgestiegen)',
      );
      expect(
        find.descendant(
          of: goldKarte,
          matching: find.byWidgetPredicate((w) {
            if (w is! Container) return false;
            final d = w.decoration;
            return d is BoxDecoration &&
                d.shape == BoxShape.circle &&
                d.color == BilderbuchFarben.lilaHell;
          }),
        ),
        findsNWidgets(3),
        reason: 'Gold-Liga zeigt drei leere Sieg-Kreise',
      );
      expect(
        find.text('Noch 3 Siege bis zur Gold-Urkunde!'),
        findsOneWidget,
        reason:
            'Wizzy nennt den Sieg-Fortschritt der aktuellen Liga '
            '(Progression aus lib/progress)',
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'Liga-Übersicht ohne Überlauf',
      );

      // Wieder zurück ins Duell und zum Home-Screen.
      await tester.tap(find.byKey(const ValueKey<String>('liga-zurueck')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey<String>('duell-zurueck')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
        if (find.byType(DuellScreen).evaluate().isEmpty) break;
      }
      expect(
        find.byKey(const ValueKey<String>('home-duell')),
        findsOneWidget,
        reason: 'Das Duell lässt sich wieder verlassen',
      );
    },
  );
}
