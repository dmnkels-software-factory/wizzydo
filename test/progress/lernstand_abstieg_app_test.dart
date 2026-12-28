import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/schatzsuche/screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';

/// Lernstand fair einstufen, so wie ein Kind es erlebt (AP5, Issue 37): Über
/// die echte App-Wurzel werden im Rechen-Duell und in der Schatzsuche falsche
/// Antworten getippt – drei in Folge im selben Spiel senken die Stufe um
/// eins (sichtbar an der Pille auf dem Home), ein Spielwechsel setzt den
/// Fehlerzähler zurück, und ein abgelaufenes Zeitfenster der Schatzsuche
/// zählt nicht als Fehler.
///
/// Seit „Mehrfach-Tipps zählen nicht als Fehler“ (Issue 86) zählt in der
/// Schatzsuche jede falsche Option pro Aufgabe nur einmal: Für den Abstieg
/// tippt das Kind dort drei **verschiedene** falsche Kristalle – das geht nur
/// in Klasse 3/4 (vier Optionen); in Klasse 1–2 gibt es nur zwei falsche
/// Optionen je Aufgabe, ein Abstieg über die Schatzsuche ist dort seit Issue
/// 86 nicht mehr erreichbar (ein Treffer öffnet die nächste Aufgabe und
/// setzt den Fehlerzähler zurück). Die Schatzsuche-Tests laufen deshalb in
/// Klasse 3.
void main() {
  Finder key(String id) => find.byKey(ValueKey<String>(id));

  /// Startet die echte App mit [controller] in der Zielgröße 800×1280 dp.
  Future<void> starteApp(
    WidgetTester tester,
    ProgressController controller,
  ) async {
    tester.view.physicalSize = const Size(800, 1280) * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      LernolinoApp(
        progressController: controller,
        schatzSeed: 42,
        duellSeed: 42,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HomeScreen), findsOneWidget);
  }

  ProgressController controllerMit(int klasse) {
    final controller = ProgressController(
      initialState: ProgressState(lernstand: Lernstand(klasse: klasse)),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  /// Der Text unter dem Key [schluessel].
  String textUnter(WidgetTester tester, Key schluessel) => tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(schluessel),
          matching: find.byType(Text),
        ),
      )
      .data!;

  /// Löst den Spruch wie ein Kind: lesen und selbst ausrechnen – „a + b“ /
  /// „a − b“ (Klasse 1–2), „a × b“ / „a ÷ b“ und die Sachtexte (Klasse
  /// 3–4: ein Satz mit den Zahlen, danach die Frage).
  int rechne(String spruch) {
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
    var t = RegExp(r'^Der Drache findet (\d+) Münzen zu seinen (\d+)\.')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) + int.parse(t.group(2)!);
    t = RegExp(r'^Von (\d+) Sternen am Himmel verschwinden (\d+)\.')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
    t = RegExp(r'^Anna hat (\d+) Tüten mit je (\d+) Äpfeln\.')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
    t = RegExp(r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\.')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) - int.parse(t.group(2)!);
    t = RegExp(r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\.')
        .firstMatch(spruch);
    if (t != null) return int.parse(t.group(1)!) * int.parse(t.group(2)!);
    fail('Unbekannter Spruch auf dem Band: „$spruch“');
  }

  /// Die Zahlen auf den Antwort-Flächen `<praefix><i>`: (Index, Zahl).
  List<(int, int)> zahlen(WidgetTester tester, String praefix) {
    final liste = <(int, int)>[];
    for (var i = 0; i < 6; i++) {
      final flaeche = key('$praefix$i');
      if (flaeche.evaluate().isEmpty) break;
      final text = tester
          .widgetList<Text>(
            find.descendant(of: flaeche, matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .firstWhere(RegExp(r'^\d+$').hasMatch, orElse: () => '');
      if (text.isEmpty) break;
      liste.add((i, int.parse(text)));
    }
    return liste;
  }

  Finder stufenPille(String text) =>
      find.descendant(of: find.byType(HomeScreen), matching: find.text(text));

  Future<void> oeffneDuell(WidgetTester tester) async {
    await tester.tap(key('home-duell').hitTestable());
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(DuellScreen).hitTestable(), findsOneWidget);
  }

  /// Tippt im Duell daneben; die Verlust-Darstellung (1,4 s) verstreicht,
  /// die nächste Aufgabe steht.
  Future<void> tippeDuellFalsch(WidgetTester tester) async {
    final ergebnis = rechne(textUnter(tester, DuellKeys.zauberspruch));
    final falsch = zahlen(
      tester,
      'duell-antwort-',
    ).firstWhere((z) => z.$2 != ergebnis);
    await tester.tap(key('touch-antwort-duell-${falsch.$1}').hitTestable());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 1500));
  }

  Future<void> oeffneSchatzsuche(WidgetTester tester) async {
    await tester.tap(key('home-schatzsuche').hitTestable());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SchatzsucheScreen).hitTestable(), findsOneWidget);
    for (
      var i = 0;
      i < 30 && key('touch-antwort-0').hitTestable().evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(key('touch-antwort-0').hitTestable(), findsOneWidget);
  }

  /// Tippt in der Schatzsuche daneben – dieselbe Aufgabe bleibt gestellt.
  /// Seit Issue 86 zählt jede falsche Option pro Aufgabe nur einmal als
  /// Fehler: Für einen weiteren echten Fehler tippt [andere] den wievielten
  /// der falschen Kristalle (0 = der erste) – ein wiederholter Tipp auf
  /// dieselbe Option meldet nichts mehr.
  Future<void> tippeSchatzFalsch(WidgetTester tester, {int andere = 0}) async {
    final ergebnis = rechne(textUnter(tester, SchatzKeys.zauberspruch));
    final falsch = zahlen(
      tester,
      'schatz-antwort-',
    ).where((z) => z.$2 != ergebnis).skip(andere).first;
    await tester.tap(key('touch-antwort-${falsch.$1}').hitTestable());
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> zurueckZumHome(WidgetTester tester, Finder screen) async {
    await tester.tap(key('touch-zurueck').hitTestable());
    for (var i = 0; i < 10 && screen.evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(screen, findsNothing, reason: 'Der Screen ist geschlossen');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HomeScreen), findsOneWidget);
  }

  testWidgets(
    'Rechen-Duell: Drei falsche Antworten in Folge senken den Lernstand im '
    'Home um eine Stufe',
    (tester) async {
      final controller = controllerMit(2);
      await starteApp(tester, controller);
      expect(stufenPille('Stufe 2'), findsOneWidget);

      await oeffneDuell(tester);
      await tippeDuellFalsch(tester);
      await tippeDuellFalsch(tester);
      await zurueckZumHome(tester, find.byType(DuellScreen));
      expect(
        stufenPille('Stufe 2'),
        findsOneWidget,
        reason: 'Zwei Fehler in Folge senken noch nichts',
      );

      // Wieder im selben Spiel: der dritte Fehler in Folge – ohne richtigen
      // Versuch dazwischen – senkt den Stand.
      await oeffneDuell(tester);
      await tippeDuellFalsch(tester);
      await zurueckZumHome(tester, find.byType(DuellScreen));
      expect(stufenPille('Stufe 1'), findsOneWidget);
      expect(stufenPille('Stufe 2'), findsNothing);
      expect(controller.klasse, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Schatzsuche: Drei verschiedene falsche Antworten in Folge senken '
    'Klasse 3 auf „Stufe 2“ – ein wiederholter Tipp auf dieselbe Option '
    'zählt nicht (Issue 86)',
    (tester) async {
      final controller = controllerMit(3);
      await starteApp(tester, controller);
      expect(stufenPille('Stufe 3'), findsOneWidget);

      await oeffneSchatzsuche(tester);
      await tippeSchatzFalsch(tester);
      expect(controller.klasse, 3);
      // Dieselbe Option noch zweimal: seit Issue 86 kein weiterer Fehler.
      await tippeSchatzFalsch(tester);
      await tippeSchatzFalsch(tester);
      expect(controller.klasse, 3);
      expect(
        controller.state.lernstand.fehlerInFolge,
        1,
        reason: 'Dreimal dieselbe falsche Option: ein Fehler',
      );
      // Die beiden anderen falschen Kristalle der Aufgabe (Klasse 3 hat vier
      // Optionen): der dritte echte Fehler in Folge senkt den Stand.
      await tippeSchatzFalsch(tester, andere: 1);
      expect(controller.klasse, 3);
      await tippeSchatzFalsch(tester, andere: 2);
      expect(controller.klasse, 2);
      await zurueckZumHome(tester, find.byType(SchatzsucheScreen));
      expect(stufenPille('Stufe 2'), findsOneWidget);
      expect(stufenPille('Stufe 3'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Spielwechsel: Ein Fehler aus einem anderen Spiel setzt den Zähler '
    'zurück; erst drei in Folge im selben Spiel senken den Stand',
    (tester) async {
      final controller = controllerMit(3);
      await starteApp(tester, controller);
      expect(stufenPille('Stufe 3'), findsOneWidget);

      await oeffneSchatzsuche(tester);
      await tippeSchatzFalsch(tester);
      await tippeSchatzFalsch(tester, andere: 1);
      await zurueckZumHome(tester, find.byType(SchatzsucheScreen));

      // Ein Fehler im Duell: zählt für die Schatzsuche nicht.
      await oeffneDuell(tester);
      await tippeDuellFalsch(tester);
      await zurueckZumHome(tester, find.byType(DuellScreen));
      expect(stufenPille('Stufe 3'), findsOneWidget);

      // Der Fehlerzähler der Schatzsuche begann nach dem Spielwechsel von
      // vorn: erst drei neue Fehler in Folge (drei verschiedene falsche
      // Optionen, Issue 86) senken den Stand.
      await oeffneSchatzsuche(tester);
      await tippeSchatzFalsch(tester);
      expect(controller.klasse, 3, reason: 'Erst ein Fehler seit dem Wechsel');
      await tippeSchatzFalsch(tester, andere: 1);
      expect(controller.klasse, 3, reason: 'Zweit zwei Fehler in Folge');
      await tippeSchatzFalsch(tester, andere: 2);
      expect(controller.klasse, 2, reason: 'Drei in Folge → Abstieg');
      await zurueckZumHome(tester, find.byType(SchatzsucheScreen));
      expect(stufenPille('Stufe 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Schatzsuche: Abgelaufene Zeitfenster sind keine Fehler – der Lernstand '
    'bleibt, auch nach drei Fenstern in Folge',
    (tester) async {
      final controller = controllerMit(2);
      await starteApp(tester, controller);
      await oeffneSchatzsuche(tester);

      // Drei Zeitfenster der ersten Truhe laufen vollständig ab (Klasse 2:
      // 24,5 s je Fenster).
      for (var fenster = 0; fenster < Lernstand.abstiegsSchwelle; fenster++) {
        for (var i = 0; i < 56; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
      }
      expect(controller.klasse, 2, reason: 'Kein Abstieg durch Zeitdruck');
      expect(controller.state.lernstand.fehlerInFolge, 0);
      expect(
        controller.state.lernstand.fenster,
        isEmpty,
        reason: 'An den Lernstand wurde gar nichts gemeldet',
      );
      await zurueckZumHome(tester, find.byType(SchatzsucheScreen));
      expect(stufenPille('Stufe 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
