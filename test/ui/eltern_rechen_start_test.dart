import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/tone_settings.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/progress/progress_store.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';

/// Rechen-Start im Eltern-Bereich (AP5b, Issue 37, Anforderung 10): So wie
/// es Eltern eines Vorschulkindes erleben – langes Drücken auf den
/// Lautsprecher (seit Issue #85 AP2 hinter der Erwachsenen-Sperre), im
/// Abschnitt „Rechen-Start“ die Karte „Vorschule“ tippen:
/// Die Stufen-Pille auf dem Home zeigt „Zählen bis 10“, die Mathe-Spiele
/// stellen Aufgaben der Einstiegsstufe, und die Wahl überlebt den Neustart.
/// „Grundschule“ bringt ein Kind aus der Einstiegsstufe in die bisherige
/// Startstufe Klasse 1 zurück; ein Kind ab Klasse 1 behält seinen Fortschritt.
void main() {
  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore tonStore;

  const Key tonKnopf = ValueKey<String>('touch-ton');

  setUp(() {
    backend = RecordingSoundBackend();
    tonStore = InMemoryAudioPresetStore();
  });

  Finder key(String id) => find.byKey(ValueKey<String>(id));
  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);
  Finder startKarte(RechenStart start) =>
      find.byWidgetPredicate((w) => w is ElternStartKarte && w.start == start);
  Finder startTouch(RechenStart start) =>
      inSheet(find.byKey(ElternKeys.rechenStartTouch(start)));
  Finder stufenPille(String text) =>
      find.descendant(of: find.byType(HomeScreen), matching: find.text(text));

  bool gewaehlt(WidgetTester tester, RechenStart start) =>
      tester.widget<ElternStartKarte>(startKarte(start)).ausgewaehlt;

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Startet die echte App-Wurzel in [groesse]; über [ablage] eine eigene
  /// Fortschritts-Ablage (Neustart-Abläufe), über [weltStore] ein frischer
  /// erster Start, über [schluessel] ein Neustart erzwingt (frischer
  /// Zustand, dieselbe Ablage).
  Future<ProgressController> starteApp(
    WidgetTester tester,
    Size groesse, {
    ProgressStore? ablage,
    StickerWeltStore? weltStore,
    Key? schluessel,
  }) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: schluessel,
        soundBackend: backend,
        presetStore: tonStore,
        progressStore: ablage,
        stickerWeltStore: weltStore,
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    return tester.widget<ProgressScope>(find.byType(ProgressScope)).notifier!;
  }

  /// Öffnet den Eltern-Bereich wie ein Elternteil: langes Drücken auf den
  /// Lautsprecher-Knopf der Kopfleiste öffnet die Sperre (Issue #85 AP2),
  /// die gelöste Aufgabe das Sheet.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(SperreKeys.dialog), findsOneWidget);
    expect(sheet(), findsNothing);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsOneWidget);
  }

  /// Schließt das Sheet wie ein Elternteil: Tipp neben das Sheet.
  Future<void> schliesseElternbereich(WidgetTester tester) async {
    await tester.tapAt(const Offset(30, 40));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsNothing);
  }

  /// Tippt [ziel] wie ein Elternteil: Ist es nicht schon treffbar (seit
  /// Issue #8 AP2 scrollt das Sheet auf 600×960 unter Wizzys Begrüßung und
  /// die Stufen-Zeile liegt teilweise unter dem Falz), wird es vorher in den
  /// sichtbaren Bereich gescrollt – sonst bleibt der Scroll-Offset stehen
  /// (ein blindes `ensureVisible` würde das Sheet auch bei sichtbarem Ziel
  /// verschieben).
  Future<void> tippe(WidgetTester tester, Finder ziel) async {
    if (ziel.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(ziel);
      await tester.pump();
    }
    await tester.tap(ziel.hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Der Ring (5 dp) der gewählten Karte, wie die Abnahme ihn liest.
  List<BoxShadow>? schatten(WidgetTester tester, RechenStart start) {
    final kasten = tester.widget<Container>(
      find
          .descendant(of: startKarte(start), matching: find.byType(Container))
          .first,
    );
    return (kasten.decoration! as BoxDecoration).boxShadow;
  }

  /// Breite des [text] in [stil] (eine Zeile) – zum Vergleich mit der Fläche,
  /// die dem Text in der Karte bleibt.
  double textBreite(String text, TextStyle stil) {
    final maler = TextPainter(
      text: TextSpan(text: text, style: stil),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return maler.width;
  }

  /// Effektiver Textstil eines Text-Widgets (wie RichText ihn auflöst).
  TextStyle stilVon(WidgetTester tester, Finder text) {
    final widget = tester.widget<Text>(text);
    return DefaultTextStyle.of(tester.element(text)).style.merge(widget.style);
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

  /// Summanden von „a + b“.
  List<int> summanden(String spruch) {
    final m = RegExp(r'^(\d+)\s*\+\s*(\d+)$').firstMatch(spruch)!;
    return <int>[int.parse(m.group(1)!), int.parse(m.group(2)!)];
  }

  setUpAll(ladeBilderbuchSchriften);

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP5b-1 ($name dp): Eltern-Bereich zeigt „Rechen-Start“ mit Vorschule '
      'und Grundschule; ein frischer Stand hat „Grundschule“ gewählt, Home '
      'zeigt „Stufe 1“; Karten mindestens 72 dp, Texte passen in eine Zeile, '
      'kein Überlauf',
      (tester) async {
        final controller = await starteApp(tester, groesse);
        expect(stufenPille('Stufe 1'), findsOneWidget);
        expect(controller.rechenStart, RechenStart.grundschule);
        await oeffneElternbereich(tester);

        expect(inSheet(find.text(ElternTexte.rechenStart)), findsOneWidget);
        expect(inSheet(find.text('Vorschule')), findsOneWidget);
        expect(inSheet(find.text('Zählen bis 10')), findsOneWidget);
        expect(inSheet(find.text('Grundschule')), findsOneWidget);
        expect(inSheet(find.text('Ab Stufe 1')), findsOneWidget);
        expect(gewaehlt(tester, RechenStart.grundschule), isTrue);
        expect(gewaehlt(tester, RechenStart.vorschule), isFalse);
        expect(schatten(tester, RechenStart.grundschule), isNotEmpty);
        expect(
          schatten(tester, RechenStart.vorschule) ?? const <BoxShadow>[],
          isEmpty,
          reason: 'Nur die gewählte Karte trägt den Ring',
        );
        expect(
          stufenPille('Stufe 1'),
          findsOneWidget,
          reason: 'Das bloße Öffnen ändert nichts',
        );

        // Gleiche Höhe wie die Sticker-Welt-Karten, nebeneinander, darunter.
        final v = tester.getRect(startKarte(RechenStart.vorschule));
        final g = tester.getRect(startKarte(RechenStart.grundschule));
        final welt = tester.getRect(
          find.byWidgetPredicate((w) => w is ElternWeltKarte).first,
        );
        expect(v.height, closeTo(welt.height, 0.5));
        expect(g.height, closeTo(welt.height, 0.5));
        expect(v.top, closeTo(g.top, 0.5));
        expect(v.overlaps(g), isFalse);
        expect(
          v.top,
          greaterThanOrEqualTo(welt.bottom),
          reason: 'Der Abschnitt liegt unter der Sticker-Welt',
        );

        for (final start in RechenStart.values) {
          final flaeche = tester.getSize(startTouch(start));
          expect(flaeche.width, greaterThanOrEqualTo(72));
          expect(flaeche.height, greaterThanOrEqualTo(72));
          final r = tester.getRect(startTouch(start));
          expect(r.top, greaterThanOrEqualTo(0));
          expect(r.bottom, lessThanOrEqualTo(groesse.height + 0.5));
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(groesse.width + 0.5));
        }

        // Texte passen mit den echten Schriften in ihre Zeile (kein
        // Auslassungs-Punkt): Der Text ist nicht breiter als seine Fläche.
        for (final text in <String>[
          'Vorschule',
          'Grundschule',
          'Zählen bis 10',
          'Ab Stufe 1',
        ]) {
          final finder = inSheet(find.text(text));
          final box = tester.getSize(finder);
          final breite = textBreite(text, stilVon(tester, finder));
          expect(
            breite,
            lessThanOrEqualTo(box.width + 0.5),
            reason: '„$text“ wird abgeschnitten ($breite > ${box.width})',
          );
        }

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AP5b-2 ($name dp): „Vorschule“ tippen → Ring wechselt, Home hinter '
      'dem Sheet und nach dem Schließen „Zählen bis 10“; „Grundschule“ '
      'bringt „Stufe 1“ zurück',
      (tester) async {
        final controller = await starteApp(tester, groesse);
        await oeffneElternbereich(tester);

        await tippe(tester, startTouch(RechenStart.vorschule));
        expect(gewaehlt(tester, RechenStart.vorschule), isTrue);
        expect(gewaehlt(tester, RechenStart.grundschule), isFalse);
        expect(schatten(tester, RechenStart.vorschule), isNotEmpty);
        expect(
          schatten(tester, RechenStart.grundschule) ?? const <BoxShadow>[],
          isEmpty,
        );
        expect(controller.klasse, Lernstand.einstiegsStufe);
        expect(controller.rechenStart, RechenStart.vorschule);
        expect(
          stufenPille('Zählen bis 10'),
          findsOneWidget,
          reason: 'Die Pille auf dem Home folgt sofort',
        );
        expect(stufenPille('Stufe 1'), findsNothing);

        await schliesseElternbereich(tester);
        expect(stufenPille('Zählen bis 10').hitTestable(), findsOneWidget);

        // Erneut öffnen: Die Wahl steht noch (Ring auf „Vorschule“).
        await oeffneElternbereich(tester);
        expect(gewaehlt(tester, RechenStart.vorschule), isTrue);

        // Zurück in die Grundschule: bisherige Startstufe Klasse 1.
        await tippe(tester, startTouch(RechenStart.grundschule));
        expect(gewaehlt(tester, RechenStart.grundschule), isTrue);
        expect(controller.klasse, Lernstand.startStufe);
        expect(stufenPille('Stufe 1'), findsOneWidget);
        expect(stufenPille('Zählen bis 10'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'AP5b-3: Erster Start wie ein Vorschulkind – Sticker-Welt wählen, im '
    'Eltern-Bereich „Vorschule“ tippen → Home zeigt „Zählen bis 10“',
    (tester) async {
      await starteApp(
        tester,
        grossGeraet,
        weltStore: InMemoryStickerWeltStore(),
      );
      // Erster Start: Die Weltwahl ohne Lesetext erscheint.
      expect(find.byType(WeltwahlScreen), findsOneWidget);
      await tester.tap(
        find
            .byKey(WeltwahlKeys.karteTouch(StickerWelt.prinzessinnen))
            .hitTestable(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();
      expect(
        stufenPille('Stufe 1'),
        findsOneWidget,
        reason: 'Standard: Grundschüler beginnen in Klasse 1',
      );

      await oeffneElternbereich(tester);
      await tippe(tester, startTouch(RechenStart.vorschule));
      await schliesseElternbereich(tester);
      expect(
        stufenPille('Zählen bis 10').hitTestable(),
        findsOneWidget,
        reason: 'Das Vorschulkind beginnt in der Einstiegsstufe',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AP5b-4: Der Vorschul-Start überlebt den Neustart; „Nochmal von vorn“ '
    'beginnt wieder in Klasse 1',
    (tester) async {
      final ablage = InMemoryProgressStore();
      var controller = await starteApp(
        tester,
        grossGeraet,
        ablage: ablage,
        schluessel: const ValueKey<String>('app-1'),
      );
      await oeffneElternbereich(tester);
      await tippe(tester, startTouch(RechenStart.vorschule));
      await controller.ausstehendeSpeicherungen;
      expect((await ablage.laden())!.klasse, Lernstand.einstiegsStufe);

      // Neustart (Taskkill): Das Kind beginnt in der Einstiegsstufe.
      await tester.pumpWidget(const SizedBox.shrink());
      controller = await starteApp(
        tester,
        grossGeraet,
        ablage: ablage,
        schluessel: const ValueKey<String>('app-2'),
      );
      expect(controller.klasse, Lernstand.einstiegsStufe);
      expect(stufenPille('Zählen bis 10').hitTestable(), findsOneWidget);
      await oeffneElternbereich(tester);
      expect(gewaehlt(tester, RechenStart.vorschule), isTrue);

      // „Nochmal von vorn“: alles zurück – auch der Rechen-Start.
      controller.resetAll();
      await tester.pump();
      expect(controller.klasse, Lernstand.startStufe);
      expect(gewaehlt(tester, RechenStart.grundschule), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AP5b-5: Nach der Wahl „Vorschule“ stellt die Schatzsuche Aufgaben der '
    'Einstiegsstufe (Plus bis 10)',
    (tester) async {
      final controller = await starteApp(tester, grossGeraet);
      await oeffneElternbereich(tester);
      await tippe(tester, startTouch(RechenStart.vorschule));
      await schliesseElternbereich(tester);

      await tester.tap(key('home-schatzsuche').hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      for (
        var i = 0;
        i < 30 && key('touch-antwort-0').hitTestable().evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(key('touch-antwort-0').hitTestable(), findsOneWidget);
      final teile = summanden(textUnter(tester, SchatzKeys.zauberspruch));
      expect(teile.every((t) => t <= 10), isTrue, reason: 'Zahlenraum 10');
      expect(teile.reduce((a, b) => a + b), lessThanOrEqualTo(10));
      expect(controller.klasse, Lernstand.einstiegsStufe);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AP5b-6: Ein Kind ab Klasse 1 behält bei „Grundschule“ Klasse und '
    'Fenster; in der Einstiegsstufe angekommen zeigt der Eltern-Bereich '
    '„Vorschule“ gewählt',
    (tester) async {
      final controller = ProgressController(
        initialState: const ProgressState(
          lernstand: Lernstand(klasse: 3, fenster: <bool>[true, true]),
        ),
      );
      addTearDown(controller.dispose);
      stelleGroesseEin(tester, grossGeraet);
      await tester.pumpWidget(
        LernolinoApp(
          soundBackend: backend,
          presetStore: tonStore,
          progressController: controller,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await oeffneElternbereich(tester);
      expect(gewaehlt(tester, RechenStart.grundschule), isTrue);

      // Abstieg bis in die Einstiegsstufe (drei Fehler in Folge je Stufe).
      await schliesseElternbereich(tester);
      for (var runde = 0; runde < 3; runde++) {
        controller
          ..erfasseMatheAntwort(false, spiel: MatheSpiel.duell)
          ..erfasseMatheAntwort(false, spiel: MatheSpiel.duell)
          ..erfasseMatheAntwort(false, spiel: MatheSpiel.duell);
      }
      expect(controller.klasse, Lernstand.einstiegsStufe);
      await tester.pump();
      await oeffneElternbereich(tester);
      expect(gewaehlt(tester, RechenStart.vorschule), isTrue);

      await tippe(tester, startTouch(RechenStart.grundschule));
      expect(controller.klasse, Lernstand.startStufe);
      expect(controller.state.lernstand.fenster, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AP5b-7: Darstellung ohne Fortschritt: kein Abschnitt „Rechen-Start“; '
    'mit Stand, aber ohne Rückruf: Karten mit Ring, nicht tappbar',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ElternBereichInhalt(ton: ToneSettings.standard),
            ),
          ),
        ),
      );
      expect(find.text(ElternTexte.stickerWelt), findsOneWidget);
      expect(find.text(ElternTexte.rechenStart), findsNothing);
      expect(find.byType(ElternStartKarte), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ElternBereichInhalt(
                ton: ToneSettings.standard,
                rechenStart: RechenStart.vorschule,
              ),
            ),
          ),
        ),
      );
      expect(find.text(ElternTexte.rechenStart), findsOneWidget);
      expect(gewaehlt(tester, RechenStart.vorschule), isTrue);
      expect(gewaehlt(tester, RechenStart.grundschule), isFalse);
      expect(
        find.byKey(ElternKeys.rechenStartTouch(RechenStart.vorschule)),
        findsNothing,
        reason: 'Ohne Rückruf keine Touch-Fläche (reine Darstellung)',
      );
      expect(tester.takeException(), isNull);
    },
  );

  // ---- Issue #8 AP2: Eltern wählen die Stufe 1 bis 4 ----------------------

  Finder stufeKnopf(int stufe) =>
      find.byWidgetPredicate((w) => w is ElternStufeKnopf && w.stufe == stufe);
  Finder stufeTouch(int stufe) =>
      inSheet(find.byKey(ElternStufeKeys.touch(stufe)));
  Finder haekchenIn(int stufe) => find.descendant(
    of: stufeKnopf(stufe),
    matching: find.byIcon(Icons.check),
  );
  bool markiert(WidgetTester tester, int stufe) =>
      tester.widget<ElternStufeKnopf>(stufeKnopf(stufe)).ausgewaehlt;

  /// Startet die echte App-Wurzel mit einem Kind in Klasse 2 (Häkchen soll
  /// nicht auf der Startstufe 1 stehen).
  Future<ProgressController> starteAppKlasse2(
    WidgetTester tester,
    Size g,
  ) async {
    final controller = ProgressController(
      initialState: const ProgressState(lernstand: Lernstand(klasse: 2)),
    );
    addTearDown(controller.dispose);
    stelleGroesseEin(tester, g);
    await tester.pumpWidget(
      LernolinoApp(
        soundBackend: backend,
        presetStore: tonStore,
        progressController: controller,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    return controller;
  }

  /// Prüft die Knopfreihe unter der Karte „Grundschule“ bei [groesse]: vier
  /// Knöpfe, Häkchen genau einmal auf [aktuell], Beschriftung links, jede
  /// Fläche ≥ 72 dp, Texte einzeilig (keine Auslassung), kein Überlauf – und
  /// dass die Reihe vollständig im Sheet liegt und erreichbar ist: Seit
  /// Issue #8 AP2 bleibt das Sheet unter Wizzys Begrüßung (AP10) und scrollt
  /// auf 600×960 dafür innen; die Reihe ist dann ohne Scrollen nur teilweise
  /// im sichtbaren Ausschnitt und wird durch Scrollen vollständig sichtbar
  /// und treffbar (auf 800×1280 ist sie sofort vollständig sichtbar).
  Future<void> pruefeStufenreihe(
    WidgetTester tester,
    Size groesse, {
    required int aktuell,
  }) async {
    final s = BilderbuchSkala.fuer(groesse);
    expect(inSheet(find.byType(ElternStufeKnopf)), findsNWidgets(4));
    expect(inSheet(find.text(ElternTexte.stufe)), findsOneWidget);
    expect(inSheet(find.byIcon(Icons.check)), findsOneWidget);
    final grundschule = tester.getRect(startKarte(RechenStart.grundschule));
    final label = tester.getRect(inSheet(find.text(ElternTexte.stufe)));
    expect(label.left, closeTo(44 * s, 1), reason: '„Stufe“ links im Sheet');
    expect(
      label.width,
      closeTo(150 * s, 1),
      reason: 'Beschriftung 150 breit wie die Regler',
    );
    final inhalt = tester.getRect(find.byType(ElternBereichInhalt));
    final flaechen = <int, Rect>{};
    for (var stufe = 1; stufe <= 4; stufe++) {
      expect(
        markiert(tester, stufe),
        stufe == aktuell,
        reason: '„Stufe $stufe“',
      );
      expect(
        haekchenIn(stufe),
        stufe == aktuell ? findsOneWidget : findsNothing,
      );
      final text = inSheet(find.text('Stufe $stufe'));
      expect(text, findsOneWidget);
      // Einzeilig mit den echten Schriften: nicht breiter als seine Fläche.
      final box = tester.getSize(text);
      final breite = textBreite('Stufe $stufe', stilVon(tester, text));
      expect(
        breite,
        lessThanOrEqualTo(box.width + 0.5),
        reason: '„Stufe $stufe“ wird abgeschnitten',
      );
      final r = tester.getRect(stufeTouch(stufe));
      flaechen[stufe] = r;
      expect(
        r.top,
        greaterThanOrEqualTo(grundschule.bottom),
        reason: '„Stufe $stufe“ unter den Karten',
      );
      expect(r.width, greaterThanOrEqualTo(72));
      expect(r.height, closeTo(72, 0.5), reason: 'Touch-Zeile 72 dp');
      expect(r.left, greaterThanOrEqualTo(label.right));
      expect(r.right, lessThanOrEqualTo(groesse.width - 44 * s + 1));
      // Ganz im Scroll-Inhalt des Sheets (nicht abgeschnitten, kein Überlauf).
      expect(
        r.top,
        greaterThanOrEqualTo(inhalt.top - 0.5),
        reason: '„Stufe $stufe“ im Sheet-Inhalt',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(inhalt.bottom + 0.5),
        reason: '„Stufe $stufe“ im Sheet-Inhalt',
      );
      expect(
        tester
            .widget<Semantics>(find.byKey(ElternStufeKeys.semantik(stufe)))
            .properties
            .selected,
        stufe == aktuell,
      );
    }
    for (var i = 1; i <= 4; i++) {
      for (var j = i + 1; j <= 4; j++) {
        expect(
          flaechen[i]!.overlaps(flaechen[j]!),
          isFalse,
          reason: '„Stufe $i“/„Stufe $j“',
        );
      }
      expect(
        flaechen[i]!.width,
        closeTo(flaechen[1]!.width, 1),
        reason: 'gleich breit',
      );
    }
    // Erreichbar: Nach dem Scrollen (hier bis zum Ende) steht die ganze Reihe
    // im sichtbaren Ausschnitt des Sheets und ist treffbar; das Sheet selbst
    // bleibt unter Wizzys Begrüßung stehen (AP10) – es springt nicht.
    final sheetVorher = tester.getRect(sheet());
    await tester.ensureVisible(stufeTouch(4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.getRect(sheet()),
      sheetVorher,
      reason: 'Das Sheet scrollt innen',
    );
    final sichtbar = tester.getRect(find.byKey(ElternKeys.sheet));
    for (var stufe = 1; stufe <= 4; stufe++) {
      final r = tester.getRect(stufeTouch(stufe));
      expect(
        r.top,
        greaterThanOrEqualTo(sichtbar.top - 0.5),
        reason: '„Stufe $stufe“ sichtbar',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(sichtbar.bottom + 0.5),
        reason: '„Stufe $stufe“ sichtbar',
      );
      expect(r.right, lessThanOrEqualTo(groesse.width + 0.5));
      expect(
        stufeTouch(stufe).hitTestable(),
        findsOneWidget,
        reason: '„Stufe $stufe“ treffbar',
      );
    }
    expect(
      tester.takeException(),
      isNull,
      reason: 'Kein Überlauf bei $groesse',
    );
  }

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-1 (Issue 8, $name dp): Bei Grundschule zeigt der Eltern-Bereich unter '
      'den Karten „Stufe“ mit vier Knöpfen „Stufe 1“ bis „Stufe 4“, Häkchen auf '
      'der aktuellen Stufe, jede Fläche ≥ 72 dp, Texte einzeilig, kein Überlauf – '
      'die Reihe ist (nach Scrollen) vollständig sichtbar und treffbar',
      (tester) async {
        await starteAppKlasse2(tester, groesse);
        await oeffneElternbereich(tester);
        await pruefeStufenreihe(tester, groesse, aktuell: 2);
      },
    );
  }

  testWidgets(
    'AP2-2 (Issue 8): „Stufe 3“ tippen → Häkchen wandert, Klasse 3, Home '
    '„Stufe 3“; „Vorschule“ → keine Stufen-Knöpfe; „Grundschule“ → Knöpfe '
    'wieder da mit Häkchen auf „Stufe 1“',
    (tester) async {
      final controller = await starteApp(tester, grossGeraet);
      await oeffneElternbereich(tester);
      await pruefeStufenreihe(tester, grossGeraet, aktuell: 1);

      await tippe(tester, stufeTouch(3));
      expect(controller.klasse, 3);
      expect(markiert(tester, 3), isTrue);
      expect(markiert(tester, 1), isFalse);
      expect(inSheet(find.byIcon(Icons.check)), findsOneWidget);
      expect(haekchenIn(3), findsOneWidget);
      expect(
        stufenPille('Stufe 3'),
        findsOneWidget,
        reason: 'Die Pille auf dem Home folgt sofort',
      );
      expect(stufenPille('Stufe 1'), findsNothing);

      await schliesseElternbereich(tester);
      expect(stufenPille('Stufe 3').hitTestable(), findsOneWidget);
      await oeffneElternbereich(tester);
      expect(markiert(tester, 3), isTrue, reason: 'Die Wahl steht noch');

      final sheetVorher = tester.getRect(sheet());
      final grundschuleVorher = tester.getRect(
        startKarte(RechenStart.grundschule),
      );
      await tippe(tester, startTouch(RechenStart.vorschule));
      expect(controller.klasse, Lernstand.einstiegsStufe);
      expect(inSheet(find.byType(ElternStufeKnopf)), findsNothing);
      expect(inSheet(find.text(ElternTexte.stufe)), findsNothing);
      expect(inSheet(find.byIcon(Icons.check)), findsNothing);
      // Der Platz der Knopfreihe bleibt reserviert: Das Sheet springt beim
      // Wechsel Vorschule/Grundschule nicht (Karten bleiben, wo sie sind).
      expect(tester.getRect(sheet()), sheetVorher);
      expect(
        tester.getRect(startKarte(RechenStart.grundschule)),
        grundschuleVorher,
      );

      await tippe(tester, startTouch(RechenStart.grundschule));
      expect(controller.klasse, Lernstand.startStufe);
      // Der Wechsel hat das Sheet nicht verschoben: die Karten stehen noch,
      // wo sie waren (kein Scroll-Sprung durch den Neuaufbau der Reihe).
      expect(
        tester.getRect(startKarte(RechenStart.grundschule)),
        grundschuleVorher,
      );
      await pruefeStufenreihe(tester, grossGeraet, aktuell: 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AP2-3 (Issue 8): Darstellung: Ohne Rückruf keine Touch-Fläche (reine '
    'Darstellung), bei Vorschule keine Stufen-Knöpfe, das Häkchen folgt der '
    'Klasse',
    (tester) async {
      Future<void> zeige(ElternBereichInhalt inhalt) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: inhalt)),
        ),
      );

      await zeige(
        ElternBereichInhalt(
          ton: ToneSettings.standard,
          rechenStart: RechenStart.grundschule,
          klasse: 3,
        ),
      );
      expect(find.byType(ElternStufeKnopf), findsNWidgets(4));
      expect(markiert(tester, 3), isTrue);
      expect(haekchenIn(3), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(
        find.byKey(ElternStufeKeys.touch(3)),
        findsNothing,
        reason: 'Ohne Rückruf keine Touch-Fläche',
      );

      await zeige(
        ElternBereichInhalt(
          ton: ToneSettings.standard,
          rechenStart: RechenStart.vorschule,
          klasse: Lernstand.einstiegsStufe,
        ),
      );
      expect(find.byType(ElternStufeKnopf), findsNothing);
      expect(find.text(ElternTexte.stufe), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  // Schmale Bildschirme (der Owner testet auf einem Pixel 7 Pro, 412 × 915
  // dp): Die Beschriftung „Stufe“ rückt über die Reihe, die vier Knöpfe
  // teilen sich die ganze Breite – jeder mindestens 72 dp breit und 72 dp
  // hoch, Texte einzeilig, kein Überlauf; nach dem Scrollen sind alle vier
  // treffbar.
  for (final (name, groesse) in const <(String, Size)>[
    ('412x915', Size(412, 915)),
    ('360x800', Size(360, 800)),
  ]) {
    testWidgets(
      'AP2-4 (Issue 8, $name dp): Auf Phone-Breite steht „Stufe“ über der '
      'Reihe, die vier Knöpfe teilen sich die Breite (je ≥ 72 dp), Häkchen auf '
      'der aktuellen Stufe, Texte einzeilig, kein Überlauf – nach dem Scrollen '
      'alle vier treffbar',
      (tester) async {
        await starteAppKlasse2(tester, groesse);
        await oeffneElternbereich(tester);
        expect(inSheet(find.byType(ElternStufeKnopf)), findsNWidgets(4));
        expect(inSheet(find.byIcon(Icons.check)), findsOneWidget);
        expect(haekchenIn(2), findsOneWidget);
        final label = tester.getRect(inSheet(find.text(ElternTexte.stufe)));
        final flaechen = <int, Rect>{};
        for (var stufe = 1; stufe <= 4; stufe++) {
          expect(markiert(tester, stufe), stufe == 2, reason: '„Stufe $stufe“');
          final text = inSheet(find.text('Stufe $stufe'));
          expect(text, findsOneWidget);
          expect(
            textBreite('Stufe $stufe', stilVon(tester, text)),
            lessThanOrEqualTo(tester.getSize(text).width + 0.5),
            reason: '„Stufe $stufe“ wird nicht abgeschnitten',
          );
          final r = tester.getRect(stufeTouch(stufe));
          flaechen[stufe] = r;
          expect(
            r.top,
            greaterThanOrEqualTo(label.bottom),
            reason: '„Stufe $stufe“ unter der Beschriftung (schmal: darüber)',
          );
          expect(
            r.width,
            greaterThanOrEqualTo(72),
            reason: '„Stufe $stufe“ ≥ 72 dp breit',
          );
          expect(r.height, closeTo(72, 0.5), reason: 'Touch-Zeile 72 dp');
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(groesse.width + 0.5));
        }
        for (var i = 1; i <= 4; i++) {
          for (var j = i + 1; j <= 4; j++) {
            expect(
              flaechen[i]!.overlaps(flaechen[j]!),
              isFalse,
              reason: '„Stufe $i“/„Stufe $j“ überlappen nicht',
            );
          }
          expect(
            flaechen[i]!.width,
            closeTo(flaechen[1]!.width, 1),
            reason: 'gleich breit',
          );
        }
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $groesse',
        );

        await tester.ensureVisible(stufeTouch(4));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final sichtbar = tester.getRect(find.byKey(ElternKeys.sheet));
        for (var stufe = 1; stufe <= 4; stufe++) {
          final r = tester.getRect(stufeTouch(stufe));
          expect(
            r.top,
            greaterThanOrEqualTo(sichtbar.top - 0.5),
            reason: '„Stufe $stufe“ sichtbar',
          );
          expect(
            r.bottom,
            lessThanOrEqualTo(sichtbar.bottom + 0.5),
            reason: '„Stufe $stufe“ sichtbar',
          );
          expect(
            stufeTouch(stufe).hitTestable(),
            findsOneWidget,
            reason: '„Stufe $stufe“ treffbar',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
