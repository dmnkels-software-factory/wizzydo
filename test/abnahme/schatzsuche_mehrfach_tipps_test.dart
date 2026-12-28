import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/widgets/hinweis_banner.dart';

import '../golden/golden_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue 86 „Mehrfach-Tipps zählen nicht als Fehler“): Schatzsuche.
///
/// Akzeptanzkriterien der Spezifikation (AP2):
///
/// 5. „Schatzsuche: Wiederholtes Tippen auf dieselbe falsche Option meldet
///    höchstens einen Fehler pro Aufgabe; Stufe und Sterne sinken durch die
///    Wiederholungen nicht.“
/// 6. „Schatzsuche: Ein Tipp auf eine andere, noch nicht gezählte falsche
///    Option meldet einen neuen Fehler.“
/// 7. „Schatzsuche: Eine falsche Option bleibt nach dem Tipp bedienbar; der
///    wiederholte Tipp zeigt das im Entwurf festgelegte Feedback ohne weiteren
///    Fehler.“
/// 8. „Schatzsuche: Einzelne echte Fehlversuche zählen weiterhin; drei echte
///    Fehler mit verschiedenen falschen Antworten senken weiterhin Stufe und
///    Sterne wie bisher.“
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (Home, Karte „Schatzsuche“), den Zauberspruch vom Band lesen und selbst
/// ausrechnen, die Zahlen auf den Kristallen lesen, daneben tippen – und dann
/// auf den Bildschirm sehen: Zeigt der getippte Kristall die Fehlerreaktion
/// (orangefarbenes Wackeln, Hinweis „Fast! Probier es nochmal.“ in der
/// Badge-Zeile), oder steht der Hinweis im gelben Banner über dem Spruch-Band
/// („Schon probiert! Such eine andere Zahl.“ mit Glühbirnen-Icon)? Danach die
/// Runde zu Ende spielen, die Sterne im Rundenende zählen, „Fertig“ und die
/// Stufen-Pille auf dem Home lesen („Stufe 2“ oder „Stufe 1“).
///
/// Was „ein Fehler“ heißt, liest der Test zusätzlich am Lernstand der App
/// (Hinweis der Spezifikation an die Rolle Test): `fehlerInFolge` ist der
/// Zähler, nach dessen drittem Fehler die Stufe sinkt. Er steht über den
/// Fortschritt der App (Seam `progressController`) fest – mehr wird nicht
/// ausgelesen. „Sterne“ sind die Sterne des Rundenendes (Quote geöffnete
/// Truhen / gezählte Versuche: 100 % → 3, ≥ 80 % → 2, ≥ 50 % → 1) – die Sterne
/// auf dem Home (XP) sinken nie. Eine Runde der Klasse 2 hat sechs Truhen:
/// 6/6 → 3 Sterne, 6/7 → 2 Sterne, 6/8 und 6/9 → 1 Stern. Würden die
/// Wiederholungen weiterhin zählen, läge die Quote bei 6/9 – sichtbar an
/// weniger Sternen und (nach drei Fehlern) am Abstieg auf dem Home.
///
/// K8 (drei echte Fehler mit verschiedenen falschen Antworten) braucht drei
/// falsche Optionen in einer Aufgabe – die gibt es ab Klasse 3 (vier Optionen;
/// Klasse 1–2 haben drei Optionen, also zwei falsche). Deshalb startet K8 in
/// „Stufe 3“ und liest den Abstieg als „Stufe 2“; die Runde hat sieben Truhen,
/// 7/10 → 1 Stern. Die Sachtexte und Mal/Teil-Aufgaben der Klasse 3 rechnet
/// der Test vom Band.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const Timeout dauer = Timeout(Duration(minutes: 8));

  /// Das Hinweis-Banner (Typ und Key sind in beiden Spielen gleich); es hängt
  /// in einem `IgnorePointer`, daher ohne `hitTestable()`.
  final Finder banner = find.byType(HinweisBanner);
  final Finder bannerKey = find.byKey(HinweisBanner.schluessel);

  /// Der orangene Fehler-Filter auf Kristall [index] – die bestehende
  /// Fehlerreaktion des ersten Tipps auf eine neue falsche Option (nur
  /// während des Fehler-Wackelns, 480 ms).
  Finder orangeAuf(int index) => find.descendant(
    of: find.byKey(SchatzKeys.antwort(index)),
    matching: find.byType(ColorFiltered),
  );

  /// Die Hinweis-Badge „Fast! Probier es nochmal.“ in der Badge-Zeile –
  /// Teil der bestehenden Fehlerreaktion; sie bleibt stehen, bis ein Treffer
  /// kommt, und zeigt allein also nicht, ob ein Tipp gezählt hat.
  Finder hinweisBadge() => imSchatz(find.byKey(SchatzKeys.hinweis));

  /// Die bestehende Fehlerreaktion auf den Kristall [index].
  void erwarteFehlerreaktion(WidgetTester tester, int index, String wo) {
    expect(
      orangeAuf(index),
      findsOneWidget,
      reason: '$wo: der getippte Kristall wackelt orange (Fehlerreaktion)',
    );
    expect(
      hinweisBadge(),
      findsOneWidget,
      reason: '$wo: der Hinweis „${SchatzTexte.hinweis}“ steht in der '
          'Badge-Zeile',
    );
    expect(find.text(SchatzTexte.hinweis), findsOneWidget);
  }

  /// Das Hinweis-Banner des Entwurfs: Typ, Key, Satz und Glühbirnen-Icon.
  void erwarteBanner(WidgetTester tester, String wo) {
    expect(banner, findsOneWidget, reason: '$wo: das Hinweis-Banner erscheint');
    expect(bannerKey, findsOneWidget, reason: '$wo: mit dem Key hinweis_banner');
    expect(
      find.text(SchatzTexte.hinweisWiederholt),
      findsOneWidget,
      reason: '$wo: „${SchatzTexte.hinweisWiederholt}“',
    );
    expect(
      find.descendant(of: banner, matching: find.byIcon(Icons.lightbulb)),
      findsOneWidget,
      reason: '$wo: das Glühbirnen-Icon für Nichtleser',
    );
  }

  /// Liest die Stufen-Pille der Kopfleiste auf dem Home wie ein Kind.
  void erwarteStufe(
    WidgetTester tester,
    String wo,
    String text, {
    List<String> nicht = const <String>[],
  }) {
    expect(find.byType(HomeScreen), findsOneWidget, reason: '$wo: Home');
    expect(
      find.byType(Kopfleiste),
      findsOneWidget,
      reason: '$wo: genau eine sichtbare Kopfleiste (die des Homes)',
    );
    expect(
      find.descendant(of: find.byType(Kopfleiste), matching: find.text(text)),
      findsOneWidget,
      reason: '$wo: Die Stufen-Pille zeigt „$text“',
    );
    for (final alt in nicht) {
      expect(
        find.descendant(of: find.byType(Kopfleiste), matching: find.text(alt)),
        findsNothing,
        reason: '$wo: Die Stufen-Pille zeigt nicht „$alt“',
      );
    }
  }

  /// Startet die App mit einem Kind in „Stufe [klasse]“ – nur von dort ist
  /// ein Abstieg auf dem Home sichtbar.
  Future<ProgressController> starteInStufe(WidgetTester tester, int klasse) async {
    final controller = ProgressController(
      initialState: ProgressState(lernstand: Lernstand(klasse: klasse)),
    );
    addTearDown(controller.dispose);
    await starteAppMitStand(tester, grossGeraet, controller);
    erwarteStufe(tester, 'Home vor dem Spielen', 'Stufe $klasse');
    return controller;
  }

  /// Der Fehlerzähler des Lernstands (0..2; nach dem Abstieg wieder 0).
  int fehlerInFolge(ProgressController controller) =>
      controller.state.lernstand.fehlerInFolge;

  /// Tippt den Antwort-Kristall [index] wie ein Kind und lässt die Reaktion
  /// anlaufen (das Fehler-Wackeln beginnt einen Frame nach dem Tipp).
  Future<void> tippeKristall(WidgetTester tester, int index) async {
    expect(
      kristallTouch(index).hitTestable(),
      findsOneWidget,
      reason: 'Antwort-Kristall $index ist greifbar',
    );
    await tester.tap(kristallTouch(index).hitTestable());
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Lässt das Fehler-Wackeln (480 ms) vollständig auslaufen.
  Future<void> wackelnAus(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 600));

  /// Die gefüllten Sterne des Rundenendes (Stern-Grafik statt leerer Stern).
  int sterne(WidgetTester tester) => find
      .descendant(
        of: find.byType(RundenEndeScreen),
        matching: bildMitAsset(BilderbuchAssets.stern),
      )
      .evaluate()
      .length;

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  // ---- K5 -------------------------------------------------------------------

  testWidgets(
    'AP2 K5: Dreimal Tippen auf denselben falschen Kristall – einmal die '
    'Fehlerreaktion, dann zweimal das Hinweis-Banner; die Runde endet mit '
    '2 Sternen, der Home zeigt weiter „Stufe 2“',
    (tester) async {
      final controller = await starteInStufe(tester, 2);
      await oeffneSchatzsuche(tester);
      final aufgabe = zauberspruchVon(tester);
      final falsche = falscheKristalle(tester);
      expect(falsche, hasLength(2), reason: 'Klasse 2 stellt drei Optionen');
      final kristall = falsche.first;

      // Erster Tipp: ein echter Fehler – die Fehlerreaktion wie bisher.
      await tippeKristall(tester, kristall.$1);
      erwarteFehlerreaktion(tester, kristall.$1, 'Erster Tipp');
      expect(banner, findsNothing, reason: 'Beim ersten Fehler kein Banner');
      expect(fehlerInFolge(controller), 1, reason: 'Ein Fehler gemeldet');
      expect(
        zauberspruchVon(tester),
        aufgabe,
        reason: 'Dieselbe Aufgabe bleibt gestellt',
      );
      await foto(tester, 'ap2-schatzsuche-erster-fehler');
      await wackelnAus(tester);
      expect(orangeAuf(kristall.$1), findsNothing);

      // Zweiter und dritter Tipp auf denselben Kristall: nur der Hinweis im
      // Banner, keine Fehlerreaktion, kein weiterer Fehler.
      for (var wiederholung = 2; wiederholung <= 3; wiederholung++) {
        await tippeKristall(tester, kristall.$1);
        erwarteBanner(tester, 'Wiederholung $wiederholung');
        expect(
          orangeAuf(kristall.$1),
          findsNothing,
          reason: 'Wiederholung $wiederholung: keine Fehlerreaktion',
        );
        expect(
          hinweisBadge(),
          findsOneWidget,
          reason: 'Wiederholung $wiederholung: der Zustands-Hinweis der '
              'Badge-Zeile bleibt',
        );
        expect(
          fehlerInFolge(controller),
          1,
          reason: 'Wiederholung $wiederholung: weiterhin ein Fehler',
        );
        expect(
          zauberspruchVon(tester),
          aufgabe,
          reason: 'Wiederholung $wiederholung: dieselbe Aufgabe bleibt gestellt',
        );
        expect(
          schatzRundenEnde(),
          findsNothing,
          reason: 'Wiederholung $wiederholung: die Runde läuft',
        );
        if (wiederholung == 2) {
          await foto(tester, 'ap2-schatzsuche-wiederholt-banner');
        }
      }
      expect(
        controller.klasse,
        2,
        reason: 'Kein Abstieg durch Wiederholungen (vorher wäre der dritte '
            'Fehler gefallen)',
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Das Banner blendet nach 3 s von selbst aus.
      await tester.pump(const Duration(seconds: 4));
      expect(banner, findsNothing, reason: 'Das Banner ist ausgeblendet');

      // Das Kind rechnet neu und tippt richtig; die Runde wird zu Ende
      // gespielt: ein gezählter Versuch → 6/7 → 2 Sterne.
      final (xp, truhen) = await spieleSchatzrundeBisEnde(tester);
      expect(truhen, 6, reason: 'Klasse 2: sechs Truhen');
      expect(xp, truhen + 2, reason: '1 XP je Truhe + 2 Rundenbonus');
      expect(
        sterne(tester),
        2,
        reason: '6 geöffnete Truhen, 1 gezählter Versuch (Quote 6/7) → '
            '2 Sterne; hätten die Wiederholungen gezählt (6/9), wäre es nur '
            '1 Stern – die Sterne sinken durch die Wiederholungen nicht',
      );
      expect(find.bySemanticsLabel('2 von 3 Sternen'), findsOneWidget);
      await foto(tester, 'ap2-schatzsuche-rundenende-zwei-sterne');

      await schatzFertig(tester);
      erwarteStufe(
        tester,
        'Home nach dreimal Tippen auf denselben falschen Kristall',
        'Stufe 2',
        nicht: ['Stufe 1'],
      );
      expect(
        fehlerInFolge(controller),
        0,
        reason: 'Die richtigen Antworten haben den Fehlerzähler zurückgesetzt',
      );
      await foto(tester, 'ap2-home-stufe-2-nach-wiederholungen');
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );

  // ---- K6 -------------------------------------------------------------------

  testWidgets(
    'AP2 K6: Ein anderer falscher Kristall ist ein neuer Fehler – wieder die '
    'Fehlerreaktion, zwei Fehler; die Rückkehr zum ersten zeigt nur das '
    'Hinweis-Banner – die Runde endet mit 1 Stern, der Home zeigt weiter '
    '„Stufe 2“',
    (tester) async {
      final controller = await starteInStufe(tester, 2);
      await oeffneSchatzsuche(tester);
      final aufgabe = zauberspruchVon(tester);
      final falsche = falscheKristalle(tester);
      expect(falsche, hasLength(2), reason: 'Klasse 2: zwei falsche Optionen');

      // Erster falscher Kristall: ein Fehler.
      await tippeKristall(tester, falsche[0].$1);
      erwarteFehlerreaktion(tester, falsche[0].$1, 'Erster falscher Kristall');
      expect(fehlerInFolge(controller), 1);
      await wackelnAus(tester);

      // Der andere falsche Kristall: ein neuer Fehler – wieder die
      // Fehlerreaktion auf diesem Kristall, kein Banner.
      await tippeKristall(tester, falsche[1].$1);
      erwarteFehlerreaktion(tester, falsche[1].$1, 'Anderer falscher Kristall');
      expect(
        orangeAuf(falsche[0].$1),
        findsNothing,
        reason: 'Nur der neu getippte Kristall reagiert',
      );
      expect(
        banner,
        findsNothing,
        reason: 'Bei einer neuen falschen Option kein Banner',
      );
      expect(
        fehlerInFolge(controller),
        2,
        reason: 'Zwei verschiedene falsche Optionen → zwei Fehler',
      );
      expect(zauberspruchVon(tester), aufgabe);
      await foto(tester, 'ap2-schatzsuche-anderer-falscher-kristall');
      await wackelnAus(tester);

      // Rückkehr zum ersten Kristall: bereits gezählt – nur das Banner.
      await tippeKristall(tester, falsche[0].$1);
      erwarteBanner(tester, 'Rückkehr zum ersten Kristall');
      expect(
        orangeAuf(falsche[0].$1),
        findsNothing,
        reason: 'Rückkehr: keine Fehlerreaktion',
      );
      expect(
        fehlerInFolge(controller),
        2,
        reason: 'Weiterhin zwei Fehler – jede falsche Option zählt höchstens '
            'einmal',
      );
      expect(controller.klasse, 2);
      expect(schatzRundenEnde(), findsNothing);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Runde zu Ende: zwei gezählte Versuche → 6/8 → 1 Stern (mit nur einem
      // Fehler wären es 2). Zwei Fehler senken die Stufe nicht.
      await tester.pump(const Duration(seconds: 4));
      final (_, truhen) = await spieleSchatzrundeBisEnde(tester);
      expect(truhen, 6);
      expect(
        sterne(tester),
        1,
        reason: '6 geöffnete Truhen, 2 gezählte Versuche (Quote 6/8) → 1 Stern '
            '– der neue Fehler zählt',
      );
      expect(find.bySemanticsLabel('1 von 3 Sternen'), findsOneWidget);
      await foto(tester, 'ap2-schatzsuche-rundenende-ein-stern');

      await schatzFertig(tester);
      erwarteStufe(
        tester,
        'Home nach zwei verschiedenen falschen Kristallen',
        'Stufe 2',
        nicht: ['Stufe 1'],
      );
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );

  // ---- K7 -------------------------------------------------------------------

  testWidgets(
    'AP2 K7: Der falsche Kristall bleibt bedienbar – der wiederholte Tipp '
    'kommt an und zeigt das Hinweis-Banner, der Kristall wackelt sanft; kein '
    'Orange, kein weiterer Fehler – die Runde endet mit 2 Sternen, der Home '
    'zeigt weiter „Stufe 2“',
    (tester) async {
      final controller = await starteInStufe(tester, 2);
      await oeffneSchatzsuche(tester);
      final aufgabe = zauberspruchVon(tester);
      final kristall = falscheKristalle(tester).first;

      await tippeKristall(tester, kristall.$1);
      erwarteFehlerreaktion(tester, kristall.$1, 'Erster Tipp');
      expect(fehlerInFolge(controller), 1);
      await wackelnAus(tester);
      expect(orangeAuf(kristall.$1), findsNothing);

      // Der Kristall ist nicht gesperrt, nicht ausgegraut: die Zahl steht
      // unverändert, er ist greifbar.
      expect(
        kristallZahlen(tester),
        contains(kristall),
        reason: 'Die falsche Option steht weiter auf dem Kristall',
      );
      expect(
        kristallTouch(kristall.$1).hitTestable(),
        findsOneWidget,
        reason: 'Der falsche Kristall bleibt nach dem Tipp bedienbar',
      );

      // Wiederholter Tipp: Der Tipp kommt an – Banner mit dem Satz des
      // Entwurfs, der Kristall wackelt kurz sanft (horizontal versetzt, ohne
      // orangenen Filter).
      final flaeche = imSchatz(key('touch-antwort-${kristall.$1}'));
      await tester.tap(kristallTouch(kristall.$1).hitTestable());
      final links = <double>[];
      for (var frame = 0; frame < 7; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        links.add(tester.getRect(flaeche).left);
        expect(
          orangeAuf(kristall.$1),
          findsNothing,
          reason: 'Wiederholter Tipp (Frame $frame): keine Fehlerreaktion',
        );
      }
      erwarteBanner(tester, 'Wiederholter Tipp');
      expect(
        links.reduce((a, b) => a > b ? a : b) -
            links.reduce((a, b) => a < b ? a : b),
        greaterThan(1),
        reason: 'Der wiederholte Tipp lässt den Kristall sichtbar sanft '
            'wackeln (x-Positionen je Frame: $links)',
      );
      expect(fehlerInFolge(controller), 1, reason: 'Kein weiterer Fehler');
      expect(zauberspruchVon(tester), aufgabe);
      expect(schatzRundenEnde(), findsNothing);
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Das Banner blendet nach 3 s von selbst aus.
      await tester.pump(const Duration(seconds: 4));
      expect(banner, findsNothing, reason: 'Das Banner ist ausgeblendet');

      // Runde zu Ende: ein gezählter Versuch → 6/7 → 2 Sterne.
      final (_, truhen) = await spieleSchatzrundeBisEnde(tester);
      expect(truhen, 6);
      expect(
        sterne(tester),
        2,
        reason: '6 geöffnete Truhen, 1 gezählter Versuch (Quote 6/7) → 2 Sterne',
      );
      expect(find.bySemanticsLabel('2 von 3 Sternen'), findsOneWidget);

      await schatzFertig(tester);
      erwarteStufe(
        tester,
        'Home nach dem wiederholten Tipp auf dieselbe falsche Option',
        'Stufe 2',
        nicht: ['Stufe 1'],
      );
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );

  // ---- K8 -------------------------------------------------------------------

  testWidgets(
    'AP2 K8: Drei echte Fehler mit drei verschiedenen falschen Kristallen '
    '(Klasse 3 hat vier Optionen) – dreimal die Fehlerreaktion, nie das '
    'Banner; der Abstieg auf „Stufe 2“ und das Rundenende mit 1 Stern bleiben '
    'wie bisher',
    (tester) async {
      final controller = await starteInStufe(tester, 3);
      await oeffneSchatzsuche(tester);
      final aufgabe = zauberspruchVon(tester);
      final falsche = falscheKristalle(tester);
      expect(falsche, hasLength(3), reason: 'Klasse 3 stellt vier Optionen');

      for (var i = 0; i < 3; i++) {
        await tippeKristall(tester, falsche[i].$1);
        erwarteFehlerreaktion(tester, falsche[i].$1, 'Fehler ${i + 1}');
        expect(
          banner,
          findsNothing,
          reason: 'Fehler ${i + 1}: ein echter neuer Fehler, kein Banner',
        );
        expect(
          fehlerInFolge(controller),
          i < 2 ? i + 1 : 0,
          reason: i < 2
              ? 'Fehler ${i + 1} von 3 gezählt'
              : 'Nach dem dritten Fehler ist der Zähler zurückgesetzt '
                  '(Abstieg)',
        );
        expect(
          zauberspruchVon(tester),
          aufgabe,
          reason: 'Fehler ${i + 1}: dieselbe Aufgabe bleibt gestellt',
        );
        if (i == 2) await foto(tester, 'ap2-schatzsuche-dritter-echter-fehler');
        await wackelnAus(tester);
      }
      expect(
        controller.klasse,
        2,
        reason: 'Abstieg nach drei echten Fehlern (Stufe 3 → Stufe 2) wie bisher',
      );
      expect(
        schatzRundenEnde(),
        findsNothing,
        reason: 'Die Aufgabe bleibt gestellt, die Runde läuft',
      );
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');

      // Die Runde wird zu Ende gespielt (Klasse 3: sieben Truhen): drei
      // gezählte Versuche → 7/10 → 1 Stern – die Sterne sinken wie bisher.
      final (xp, truhen) = await spieleSchatzrundeBisEnde(tester);
      expect(truhen, 7, reason: 'Klasse 3: sieben Truhen');
      expect(xp, truhen + 2);
      expect(
        sterne(tester),
        1,
        reason: '7 geöffnete Truhen, 3 gezählte Versuche (Quote 7/10) → 1 Stern '
            '– die Sterne sinken durch echte Fehler wie bisher',
      );
      expect(find.bySemanticsLabel('1 von 3 Sternen'), findsOneWidget);

      await schatzFertig(tester);
      erwarteStufe(
        tester,
        'Home nach drei echten Fehlern in der Schatzsuche',
        'Stufe 2',
        nicht: ['Stufe 3'],
      );
      await foto(tester, 'ap2-home-stufe-2-nach-abstieg');
      expect(tester.takeException(), isNull);
    },
    timeout: dauer,
  );
}

// ---- Lesen vom Bildschirm ----------------------------------------------------

/// Rechnet den Zauberspruch vom Band wie ein Kind: „a + b“ / „a − b“ (Klasse
/// 1–2), „a × b“ / „a ÷ b“ und die kurzen Sachtexte (Klasse 3–4: ein Satz mit
/// angehängter Frage).
int rechneVomBand(String spruch) {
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
  var t = RegExp(
    r'^Der Drache findet (\d+) Münzen zu seinen (\d+)\.',
  ).firstMatch(spruch);
  if (t != null) return int.parse(t.group(1)!) + int.parse(t.group(2)!);
  t = RegExp(r'^Von (\d+) Sternen am Himmel verschwinden (\d+)\.').firstMatch(
    spruch,
  );
  if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
  t = RegExp(r'^Anna hat (\d+) Tüten mit je (\d+) Äpfeln\.').firstMatch(spruch);
  if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
  t = RegExp(r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\.').firstMatch(
    spruch,
  );
  if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
  t = RegExp(r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\.').firstMatch(
    spruch,
  );
  if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
  fail('Unbekannter Zauberspruch auf dem Band: „$spruch“');
}

/// Die Zahlen auf den Antwort-Kristallen, wie sie dastehen: (Index, Zahl).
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

/// Die falschen Kristalle der stehenden Aufgabe in Reihenfolge ihrer
/// Kristalle: (Index, Zahl) – gelesen wie ein Kind: Band ausrechnen, Zahlen
/// auf den Kristallen vergleichen.
List<(int, int)> falscheKristalle(WidgetTester tester) {
  final ergebnis = rechneVomBand(zauberspruchVon(tester));
  return kristallZahlen(tester).where((k) => k.$2 != ergebnis).toList();
}
