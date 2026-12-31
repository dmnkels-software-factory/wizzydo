import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue 8 „Eltern wählen die Stufe 1 bis 4“): Kriterien 4–6.
///
/// Akzeptanzkriterien der Spezifikation (AP2):
///
/// 4. „Ist „Grundschule" gewählt, zeigt der Eltern-Bereich darunter vier
///    Knöpfe „Stufe 1" bis „Stufe 4", die aktuelle Stufe ist markiert; bei
///    „Vorschule" erscheinen keine Stufen-Knöpfe.“
/// 5. „Tippt ein Elternteil auf „Stufe 3", ist die Klasse danach 3, das
///    Antwortfenster leer, `fehlerInFolge` 0, der Stand gespeichert und
///    „Stufe 3" markiert; das Spiel rechnet danach mit dieser Klasse.“
/// 6. „Nach einem Neustart der App ist die gewählte Stufe noch aktiv und im
///    Eltern-Bereich markiert.“
///
/// Erlebt wie ein Elternteil: App öffnen (echte App-Wurzel aus `main.dart`,
/// der Fortschritt kommt wie auf dem Gerät aus einer SQLite-Datei), den
/// Lautsprecher-Knopf der Kopfleiste lange drücken, die Erwachsenen-Sperre
/// bestehen, im Eltern-Bereich unter der Karte „Grundschule“ die Stufe
/// antippen – und lesen, was das Häkchen, die Stufen-Pille des Home und die
/// Aufgaben im Duell zeigen. Auf dem Fire HD 10 (600×960) zieht das
/// Elternteil den Sheet-Inhalt zuerst nach oben, bis die Stufen-Zeile
/// vollständig im Sheet liegt; auf dem Lenovo M10 Plus (800×1280) steht sie
/// sofort da.
///
/// - **AP2-4:** Frischer Start („Stufe 1“): vier Knöpfe „Stufe 1“ … „Stufe 4“
///   unter den Karten Vorschule/Grundschule, Häkchen genau einmal auf
///   „Stufe 1“, die markierte in Lila, die übrigen auf dem weißen Blatt;
///   „Vorschule“ tippen → keine Stufen-Knöpfe, kein Häkchen, Home
///   „Zählen bis 10“; „Grundschule“ tippen → Knöpfe wieder da, Häkchen auf
///   „Stufe 1“.
/// - **AP2-5:** Kind in „Stufe 2“ (aus der Datei geladen) tippt im Duell
///   zweimal daneben – zwei falsche Antworten im Fenster, zwei Fehler in
///   Folge, gespeichert. Elternteil tippt „Stufe 3“: Häkchen auf „Stufe 3“,
///   Home „Stufe 3“, Klasse 3, Fenster leer, 0 Fehler in Folge, in der Datei
///   gespeichert. Danach stellt das Duell Aufgaben der Klasse 3 (kleines
///   1×1, Geteilt, Sachaufgaben oder Plus/Minus im Zahlenraum 1.000 –
///   Klasse 2 stellte nur „a + b“/„a − b“ bis 100).
/// - **AP2-6:** „Stufe 3“ gewählt, App geschlossen (Widget-Baum weg,
///   Datenbank zu), neu gestartet: Home „Stufe 3“, Eltern-Bereich zeigt
///   „Stufe 3“ mit Häkchen, das Duell rechnet mit Klasse 3.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Symbole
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
  var warnungVorher = false;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_issue8_ap2_');
    // Eine zweite Verbindung auf dieselbe Datei (Stand mit frischer
    // Verbindung lesen, während die App offen ist) lässt drift nur warnen.
    warnungVorher = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  tearDown(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = warnungVorher;
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  File dbDatei() =>
      File('${tempOrdner.path}/${DriftProgressStore.dateiName}');

  // ---- Finder --------------------------------------------------------------

  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);
  Finder stufeKnopf(int stufe) => inSheet(
    find.byWidgetPredicate(
      (w) => w is ElternStufeKnopf && w.stufe == stufe,
    ),
  );
  Finder stufeTouch(int stufe) =>
      inSheet(find.byKey(ElternStufeKeys.touch(stufe)));
  Finder haekchenIn(int stufe) =>
      find.descendant(of: stufeKnopf(stufe), matching: find.byIcon(Icons.check));
  Finder haekchenImSheet() => inSheet(find.byIcon(Icons.check));
  Finder startKarte(RechenStart start) => inSheet(
    find.byWidgetPredicate(
      (w) => w is ElternStartKarte && w.start == start,
    ),
  );
  Finder startTouch(RechenStart start) =>
      inSheet(find.byKey(ElternKeys.rechenStartTouch(start)));
  Finder stufenPille(String text) =>
      find.descendant(of: find.byType(Kopfleiste), matching: find.text(text));

  bool markiert(WidgetTester tester, int stufe) =>
      tester.widget<ElternStufeKnopf>(stufeKnopf(stufe)).ausgewaehlt;
  bool startGewaehlt(WidgetTester tester, RechenStart start) =>
      tester.widget<ElternStartKarte>(startKarte(start)).ausgewaehlt;

  // ---- App, Sitzung, Eltern-Bereich ----------------------------------------

  /// Startet die App wie auf dem Gerät: [stand] liegt in der SQLite-Datei
  /// (das Kind hat vorher gespielt), der Fortschritt wird vor `runApp` aus
  /// der Datei geladen (`ProgressController.ladenAusStore`), die Wurzel ist
  /// `LernolinoApp(progressController: …)`. Ohne [stand] ist es ein frischer
  /// Start ohne gespeicherten Stand.
  Future<Sitzung> starteApp(
    WidgetTester tester,
    Size groesse,
    File datei, {
    ProgressState? stand,
  }) async {
    final store = DriftProgressStore.datei(datei);
    if (stand != null) {
      await store.speichern(stand);
    }
    final controller = await ProgressController.ladenAusStore(store);
    final sitzung = Sitzung(store: store, controller: controller);
    addTearDown(sitzung.schliessen);
    await starteAppMitStand(tester, groesse, controller);
    return sitzung;
  }

  /// Öffnet den Eltern-Bereich wie ein Elternteil: langes Drücken auf den
  /// Lautsprecher-Knopf der Kopfleiste, danach die Erwachsenen-Sperre
  /// bestehen (Issue #85 AP2); erst dann fährt das Sheet hoch.
  Future<void> oeffneElternbereich(WidgetTester tester) async {
    expect(
      sheet(),
      findsNothing,
      reason: 'Vor dem langen Drücken ist kein Eltern-Sheet offen.',
    );
    expect(
      find.byKey(tonKnopf).hitTestable(),
      findsOneWidget,
      reason: 'Der Lautsprecher-Knopf der Kopfleiste ist sichtbar.',
    );
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await bestaetigeErwachsenenSperre(tester);
    expect(
      sheet(),
      findsOneWidget,
      reason: 'Langes Drücken auf den Lautsprecher öffnet nach bestandener '
          'Erwachsenen-Sperre den Eltern-Bereich.',
    );
    expect(inSheet(find.text('Für Eltern')), findsOneWidget);
    expect(inSheet(find.text('Rechen-Start')), findsOneWidget);
    expect(
      inSheet(find.text('Vorschule')),
      findsOneWidget,
      reason: 'Karte „Vorschule“ des Rechen-Starts',
    );
    expect(
      inSheet(find.text('Grundschule')),
      findsOneWidget,
      reason: 'Karte „Grundschule“ des Rechen-Starts',
    );
    await dekodiereBilder(tester);
  }

  /// Schließt das Sheet wie ein Elternteil: Tipp neben das Sheet (oben auf
  /// den abgedunkelten Home).
  Future<void> schliesseElternbereich(WidgetTester tester) async {
    expect(find.byType(ModalBarrier), findsWidgets);
    await tester.tapAt(const Offset(30, 40));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      sheet(),
      findsNothing,
      reason: 'Tipp neben das Sheet schließt den Eltern-Bereich.',
    );
    erwarteHomeScreen(tester);
  }

  /// Zieht der Sheet-Inhalt wie ein Elternteil nach oben, bis die
  /// Stufen-Zeile vollständig im Sheet liegt – auf 800×1280 steht sie schon
  /// da (kein Zug), auf 600×960 nach dem Zug. Ein Zug am Inhalt scrollt das
  /// Sheet, statt es zu schließen.
  Future<void> scrolleStufenzeileInSicht(WidgetTester tester) async {
    final scrollView = inSheet(find.byKey(ElternKeys.sheet));
    for (var i = 0; i < 8; i++) {
      final sheetRect = tester.getRect(sheet());
      final zeile = tester.getRect(stufeTouch(1));
      if (zeile.bottom <= sheetRect.bottom + 0.5) break;
      await tester.drag(
        scrollView,
        Offset(0, -math.max(60.0, zeile.bottom - sheetRect.bottom + 40)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        sheet(),
        findsOneWidget,
        reason: 'Das Ziehen am Inhalt scrollt das Sheet, statt es zu '
            'schließen.',
      );
    }
    final sheetRect = tester.getRect(sheet());
    final zeile = tester.getRect(stufeTouch(1));
    expect(
      zeile.bottom,
      lessThanOrEqualTo(sheetRect.bottom + 0.5),
      reason: 'Die Stufen-Zeile liegt vollständig im sichtbaren Sheet '
          '(Zeile unten ${zeile.bottom}, Sheet unten ${sheetRect.bottom}).',
    );
    expect(
      zeile.top,
      greaterThanOrEqualTo(sheetRect.top),
      reason: 'Die Stufen-Zeile beginnt im sichtbaren Sheet.',
    );
  }

  /// Tippt [ziel] wie ein Elternteil. Liegt das Ziel (noch) nicht offen –
  /// auf 600×960 steht die Stufen-Zeile ohne Scrollen teilweise unter dem
  /// Sheet-Rand –, wird es vorher in den sichtbaren Bereich gescrollt.
  Future<void> tippeImSheet(WidgetTester tester, Finder ziel) async {
    if (ziel.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(ziel);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(
      ziel.hitTestable(),
      findsOneWidget,
      reason: 'Das Ziel muss sichtbar und antippbar sein.',
    );
    await tester.tap(ziel.hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Bildschirmfoto für den Owner nach `build/abnahme-bilder/` (kein
  /// Kriterium) – mit dekodierten Grafiken, damit alles zu sehen ist.
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  // ---- Sichtbarkeit: Farben am Bildschirm -----------------------------------

  /// Farbe des Bildschirms an [punkt] (logische Koordinaten) – das, was ein
  /// Nutzer dort sieht (Muster `captureImage` aus flutter_test).
  Future<Color> farbeAmPunkt(WidgetTester tester, Offset punkt) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final farbe = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        final bytes = await image.toByteData();
        final massstab =
            image.width /
            (tester.view.physicalSize.width / tester.view.devicePixelRatio);
        final x = (punkt.dx * massstab).floor().clamp(0, image.width - 1);
        final y = (punkt.dy * massstab).floor().clamp(0, image.height - 1);
        final i = (y * image.width + x) * 4;
        return Color.fromARGB(
          bytes!.getUint8(i + 3),
          bytes.getUint8(i),
          bytes.getUint8(i + 1),
          bytes.getUint8(i + 2),
        );
      } finally {
        image.dispose();
      }
    });
    return farbe!;
  }

  int kanalAbstand(Color a, Color b) {
    final ga = a.toARGB32();
    final gb = b.toARGB32();
    int kanal(int wert, int shift) => (wert >> shift) & 0xFF;
    return math.max(
      math.max(
        (kanal(ga, 16) - kanal(gb, 16)).abs(),
        (kanal(ga, 8) - kanal(gb, 8)).abs(),
      ),
      ((ga & 0xFF) - (gb & 0xFF)).abs(),
    );
  }

  bool istFarbe(Color c, Color ziel, {int toleranz = 10}) =>
      (c.toARGB32() >> 24) == 255 && kanalAbstand(c, ziel) <= toleranz;

  Future<void> erwarteFarbe(
    WidgetTester tester,
    Offset punkt,
    Color ziel, {
    required String was,
  }) async {
    final c = await farbeAmPunkt(tester, punkt);
    expect(
      istFarbe(c, ziel),
      isTrue,
      reason: '$was bei $punkt zeigt $c, erwartet $ziel.',
    );
  }

  // ---- Aufgaben im Duell ------------------------------------------------------

  List<int> zahlenIn(String text) => RegExp(r'\d+')
      .allMatches(text)
      .map((m) => int.parse(m.group(0)!))
      .toList();

  /// Ob [spruch] eine Aufgabe der Klasse 3 ist, wie ein Kind sie auf dem Band
  /// liest: kleines 1×1 („7 × 8“), Geteilt („42 ÷ 6“), eine Sachaufgabe
  /// („Der Drache findet …“, „Von … Sternen …“, „Anna hat … Tüten …“) oder
  /// Plus/Minus im Zahlenraum 1.000 (beide Zahlen über 100).
  bool istKlasse3Aufgabe(String spruch) {
    if (RegExp(r'^\d+ [×÷] \d+$').hasMatch(spruch)) return true;
    if (RegExp(
      r'^(Der Drache findet \d+ Münzen|Von \d+ Sternen am Himmel|Anna hat \d+ Tüten)',
    ).hasMatch(spruch)) {
      return true;
    }
    return RegExp(r'^\d+ [+] \d+$|^\d+ − \d+$').hasMatch(spruch) &&
        zahlenIn(spruch).every((zahl) => zahl > 100);
  }

  /// Ob [spruch] eine Aufgabe der Klasse 2 ist: nur „a + b“/„a − b“ mit
  /// Zahlen bis 100 (Zehnerübergang), nichts darüber.
  bool istKlasse2Aufgabe(String spruch) =>
      RegExp(r'^\d+ [+] \d+$|^\d+ − \d+$').hasMatch(spruch) &&
      zahlenIn(spruch).every((zahl) => zahl <= 100);

  /// Liest den gespeicherten Stand mit einer frischen Verbindung aus der
  /// Datei – so, wie ihn der nächste App-Start vorfindet.
  Future<ProgressState?> liesStandAusDatei(File datei) async {
    final store = DriftProgressStore.datei(datei);
    try {
      return await store.laden();
    } finally {
      await store.schliessen();
    }
  }

  /// Verliert die laufende Duell-Aufgabe durch einen falschen Tipp (wie in
  /// der AP1-Abnahme) und wartet, bis die nächste Aufgabe auf dem Band steht.
  Future<void> verliereDuellAufgabe(WidgetTester tester) async {
    await tippeDuellFalsch(tester);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(
      duellSpruch(),
      findsOneWidget,
      reason: 'Nach der verlorenen Aufgabe steht die nächste auf dem Band.',
    );
  }

  // ---- Die Knopfreihe ---------------------------------------------------------

  /// Prüft die Stufen-Knöpfe unter der gewählten Karte „Grundschule“: vier
  /// Knöpfe „Stufe 1“ … „Stufe 4“ von links nach rechts, unter den Karten
  /// Vorschule/Grundschule, jede Fläche mindestens 72 dp, vollständig im
  /// Sheet und antippbar; genau [aktuell] ist markiert (Häkchen, Lila,
  /// „selected“), die übrigen nicht (weißes Sheet, kein Häkchen).
  Future<void> pruefeStufenknoepfe(
    WidgetTester tester,
    Size groesse, {
    required int aktuell,
    required String wo,
  }) async {
    final s = BilderbuchSkala.fuer(groesse);
    expect(
      inSheet(find.byType(ElternStufeKnopf)),
      findsNWidgets(4),
      reason: '$wo: vier Stufen-Knöpfe im Eltern-Bereich',
    );
    expect(
      inSheet(find.text(ElternTexte.stufe)),
      findsOneWidget,
      reason: '$wo: Beschriftung „Stufe“',
    );
    expect(
      startGewaehlt(tester, RechenStart.grundschule),
      isTrue,
      reason: '$wo: „Grundschule“ ist gewählt',
    );
    expect(
      startGewaehlt(tester, RechenStart.vorschule),
      isFalse,
      reason: '$wo: „Vorschule“ ist nicht gewählt',
    );
    expect(
      haekchenImSheet(),
      findsOneWidget,
      reason: '$wo: genau ein Häkchen im Eltern-Bereich – die Markierung der '
          'aktuellen Stufe',
    );
    final grundschule = tester.getRect(startKarte(RechenStart.grundschule));
    final vorschule = tester.getRect(startKarte(RechenStart.vorschule));
    final sheetRect = tester.getRect(sheet());
    final mitten = <double>[];
    for (var stufe = Lernstand.startStufe;
        stufe <= Lernstand.maxKlasse;
        stufe++) {
      final markiertAktuell = stufe == aktuell;
      expect(
        inSheet(find.text('Stufe $stufe')),
        findsOneWidget,
        reason: '$wo: Knopf „Stufe $stufe“',
      );
      expect(
        stufeTouch(stufe).hitTestable(),
        findsOneWidget,
        reason: '$wo: „Stufe $stufe“ ist sichtbar und antippbar',
      );
      final r = tester.getRect(stufeTouch(stufe));
      mitten.add(r.center.dx);
      expect(
        r.top,
        greaterThanOrEqualTo(math.max(grundschule.bottom, vorschule.bottom)),
        reason: '$wo: „Stufe $stufe“ steht unter den Karten '
            '„Vorschule“/„Grundschule“',
      );
      expect(
        r.width,
        greaterThanOrEqualTo(72),
        reason: '$wo: „Stufe $stufe“ ist mindestens 72 dp breit',
      );
      expect(
        r.height,
        greaterThanOrEqualTo(72),
        reason: '$wo: „Stufe $stufe“ ist mindestens 72 dp hoch',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(sheetRect.bottom + 0.5),
        reason: '$wo: „Stufe $stufe“ liegt vollständig im Sheet',
      );
      expect(
        markiert(tester, stufe),
        markiertAktuell,
        reason: '$wo: „Stufe $stufe“ ist '
            '${markiertAktuell ? 'die markierte aktuelle Stufe' : 'nicht markiert'}',
      );
      expect(
        haekchenIn(stufe),
        markiertAktuell ? findsOneWidget : findsNothing,
        reason: '$wo: Das Häkchen steht '
            '${markiertAktuell ? 'auf' : 'nicht auf'} „Stufe $stufe“',
      );
      expect(
        tester
            .widget<Semantics>(
              inSheet(find.byKey(ElternStufeKeys.semantik(stufe))),
            )
            .properties
            .selected,
        markiertAktuell,
        reason: '$wo: Bedienungshilfen lesen „Stufe $stufe“ als '
            '${markiertAktuell ? 'gewählt' : 'nicht gewählt'}',
      );
    }
    for (var i = 1; i < mitten.length; i++) {
      expect(
        mitten[i],
        greaterThan(mitten[i - 1]),
        reason: '$wo: „Stufe ${i + 1}“ steht rechts von „Stufe $i“',
      );
    }
    // Sichtbar: die markierte Stufe in Lila, eine andere auf dem weißen
    // Blatt (Punkt in der Pille links neben der Beschriftung). Das Ripple
    // eines letzten Tipps ist verklungen.
    await tester.pump(const Duration(milliseconds: 800));
    Offset pillePunkt(int stufe) {
      final r = tester.getRect(stufeTouch(stufe));
      return Offset(r.left + 8 * s, r.top + 16);
    }

    await erwarteFarbe(
      tester,
      pillePunkt(aktuell),
      BilderbuchFarben.elternStufeAktiv,
      was: '$wo: Knopf „Stufe $aktuell“ (markiert, Lila)',
    );
    final andere = aktuell == Lernstand.startStufe
        ? Lernstand.startStufe + 1
        : Lernstand.startStufe;
    await erwarteFarbe(
      tester,
      pillePunkt(andere),
      BilderbuchFarben.karte,
      was: '$wo: Knopf „Stufe $andere“ (nicht markiert, weißes Sheet)',
    );
  }

  // ---- Kriterium 4: Knöpfe bei Grundschule, keine bei Vorschule --------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-4 ($name dp): Frischer Start („Stufe 1“) → Lautsprecher lange drücken '
      '→ Eltern-Bereich: unter der gewählten Karte „Grundschule“ vier Knöpfe '
      '„Stufe 1“ … „Stufe 4“ (je ≥ 72 dp, nach dem Ziehen vollständig sichtbar '
      'und antippbar), Häkchen genau einmal auf „Stufe 1“ → „Vorschule“ tippen → '
      'keine Stufen-Knöpfe, kein Häkchen, Home „Zählen bis 10“ → „Grundschule“ '
      'tippen → Knöpfe wieder da, Häkchen auf „Stufe 1“',
      (tester) async {
        await starteApp(tester, groesse, dbDatei());
        erwarteKopfleiste(tester, wo: 'Home (frischer Start)', stufe: '1');

        // ---- Eltern-Bereich öffnen: Grundschule ist gewählt ------------
        await oeffneElternbereich(tester);
        expect(
          startGewaehlt(tester, RechenStart.grundschule),
          isTrue,
          reason: 'Ein frischer Start rechnet ab Stufe 1: „Grundschule“ ist '
              'gewählt',
        );
        await scrolleStufenzeileInSicht(tester);
        await pruefeStufenknoepfe(
          tester,
          groesse,
          aktuell: 1,
          wo: 'Eltern-Bereich (Grundschule, $name)',
        );
        await foto(
          tester,
          'issue8-ap2-elternbereich-grundschule-stufe1-$name',
        );

        // ---- „Vorschule“ tippen: keine Stufen-Knöpfe ------------------
        await tippeImSheet(tester, startTouch(RechenStart.vorschule));
        expect(
          startGewaehlt(tester, RechenStart.vorschule),
          isTrue,
          reason: '„Vorschule“ ist nach dem Tipp gewählt',
        );
        expect(
          startGewaehlt(tester, RechenStart.grundschule),
          isFalse,
          reason: '„Grundschule“ ist nach dem Tipp nicht mehr gewählt',
        );
        expect(
          inSheet(find.byType(ElternStufeKnopf)),
          findsNothing,
          reason: 'Bei „Vorschule“ erscheinen keine Stufen-Knöpfe',
        );
        for (var stufe = Lernstand.startStufe;
            stufe <= Lernstand.maxKlasse;
            stufe++) {
          expect(
            inSheet(find.text('Stufe $stufe')),
            findsNothing,
            reason: 'Bei „Vorschule“ gibt es keinen Knopf „Stufe $stufe“',
          );
          expect(
            inSheet(find.byKey(ElternStufeKeys.touch(stufe))),
            findsNothing,
            reason: 'Bei „Vorschule“ gibt es keine Touch-Fläche '
                '„Stufe $stufe“',
          );
          expect(
            inSheet(find.byKey(ElternStufeKeys.haekchen(stufe))),
            findsNothing,
          );
        }
        expect(
          inSheet(find.text(ElternTexte.stufe)),
          findsNothing,
          reason: 'Bei „Vorschule“ gibt es keine Beschriftung „Stufe“',
        );
        expect(
          haekchenImSheet(),
          findsNothing,
          reason: 'Bei „Vorschule“ trägt kein Knopf das Häkchen',
        );
        expect(
          stufenPille('Zählen bis 10'),
          findsOneWidget,
          reason: 'Die Stufen-Pille des Home hinter dem Sheet folgt sofort: '
              '„Zählen bis 10“',
        );
        expect(
          stufenPille('Stufe 1'),
          findsNothing,
          reason: 'Auf dem Home steht nicht mehr „Stufe 1“',
        );
        await foto(tester, 'issue8-ap2-elternbereich-vorschule-ohne-stufen-$name');

        // ---- „Grundschule“ tippen: Knöpfe wieder da, Häkchen auf 1 ---
        await tippeImSheet(tester, startTouch(RechenStart.grundschule));
        expect(
          startGewaehlt(tester, RechenStart.grundschule),
          isTrue,
          reason: '„Grundschule“ ist wieder gewählt',
        );
        expect(
          startGewaehlt(tester, RechenStart.vorschule),
          isFalse,
          reason: '„Vorschule“ ist nicht mehr gewählt',
        );
        await scrolleStufenzeileInSicht(tester);
        await pruefeStufenknoepfe(
          tester,
          groesse,
          aktuell: 1,
          wo: 'Eltern-Bereich (zurück auf „Grundschule“, $name)',
        );
        expect(
          stufenPille('Stufe 1'),
          findsOneWidget,
          reason: 'Die Stufen-Pille des Home zeigt wieder „Stufe 1“',
        );
        expect(
          stufenPille('Zählen bis 10'),
          findsNothing,
          reason: 'Auf dem Home steht nicht mehr „Zählen bis 10“',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $name dp',
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  // ---- Kriterium 5: „Stufe 3“ tippen -----------------------------------------

  for (final (name, groesse) in geraete) {
    testWidgets(
      'AP2-5 ($name dp): Kind in „Stufe 2“ (aus der Datei geladen) tippt im Duell '
      'zweimal daneben (Fenster [falsch, falsch], 2 Fehler in Folge, '
      'gespeichert) → Eltern-Bereich: Häkchen auf „Stufe 2“ → „Stufe 3“ tippen → '
      'Häkchen auf „Stufe 3“, Home „Stufe 3“; Klasse 3, Fenster leer, 0 Fehler in '
      'Folge, in der Datei gespeichert → Sheet schließen → das Duell stellt '
      'Aufgaben der Klasse 3',
      (tester) async {
        final datei = dbDatei();
        final sitzung = await starteApp(
          tester,
          groesse,
          datei,
          stand: const ProgressState(lernstand: Lernstand(klasse: 2)),
        );
        final controller = sitzung.controller;
        erwarteKopfleiste(tester, wo: 'Home (Kind in Klasse 2)', stufe: '2');

        // ---- Das Kind tippt im Duell zweimal daneben -------------------
        await oeffneDuell(tester);
        expect(
          istKlasse2Aufgabe(duellSpruchVon(tester)),
          isTrue,
          reason: 'Vor der Wahl rechnet das Duell Aufgaben der Klasse 2 '
              '(„a + b“/„a − b“ bis 100) – gelesen: „${duellSpruchVon(tester)}“',
        );
        await verliereDuellAufgabe(tester);
        await verliereDuellAufgabe(tester);
        await duellZurueckLaufend(tester);
        erwarteKopfleiste(tester, wo: 'Home nach zwei Fehlern im Duell', stufe: '2');
        await controller.ausstehendeSpeicherungen;
        expect(controller.klasse, 2, reason: 'Zwei Fehler steigen noch nicht ab');
        expect(
          controller.state.lernstand.fenster,
          <bool>[false, false],
          reason: 'Vor der Wahl stehen zwei falsche Antworten im Fenster',
        );
        expect(
          controller.state.lernstand.fehlerInFolge,
          2,
          reason: 'Vor der Wahl zählt der Lernstand zwei Fehler in Folge',
        );
        final vorDerWahl = await liesStandAusDatei(datei);
        expect(vorDerWahl, isNotNull, reason: 'Der Stand liegt in der Datei');
        expect(vorDerWahl!.klasse, 2);
        expect(vorDerWahl.lernstand.fenster, <bool>[false, false]);

        // ---- Elternteil öffnet den Eltern-Bereich ----------------------
        await oeffneElternbereich(tester);
        await scrolleStufenzeileInSicht(tester);
        await pruefeStufenknoepfe(
          tester,
          groesse,
          aktuell: 2,
          wo: 'Eltern-Bereich vor der Wahl ($name)',
        );

        // ---- „Stufe 3“ tippen ------------------------------------------
        await tippeImSheet(tester, stufeTouch(3));
        expect(
          haekchenIn(3),
          findsOneWidget,
          reason: 'Nach dem Tipp trägt „Stufe 3“ das Häkchen',
        );
        expect(
          markiert(tester, 3),
          isTrue,
          reason: '„Stufe 3“ ist markiert',
        );
        for (final andere in <int>[1, 2, 4]) {
          expect(
            markiert(tester, andere),
            isFalse,
            reason: '„Stufe $andere“ ist nach dem Tipp nicht markiert',
          );
          expect(
            haekchenIn(andere),
            findsNothing,
            reason: '„Stufe $andere“ trägt kein Häkchen mehr',
          );
        }
        expect(
          haekchenImSheet(),
          findsOneWidget,
          reason: 'Genau ein Häkchen im Eltern-Bereich',
        );
        expect(
          stufenPille('Stufe 3'),
          findsOneWidget,
          reason: 'Die Stufen-Pille des Home hinter dem Sheet folgt sofort: '
              '„Stufe 3“',
        );
        expect(
          stufenPille('Stufe 2'),
          findsNothing,
          reason: 'Auf dem Home steht nicht mehr „Stufe 2“',
        );
        expect(controller.klasse, 3, reason: 'Die Klasse ist danach 3');
        expect(
          controller.rechenStart,
          RechenStart.grundschule,
          reason: 'Das Kind rechnet ab Stufe 3 – „Grundschule“',
        );
        expect(
          controller.state.lernstand.fenster,
          isEmpty,
          reason: 'Das Antwortfenster ist nach der Wahl leer',
        );
        expect(
          controller.state.lernstand.fehlerInFolge,
          0,
          reason: 'fehlerInFolge ist nach der Wahl 0',
        );
        await controller.ausstehendeSpeicherungen;
        final gespeichert = await liesStandAusDatei(datei);
        expect(
          gespeichert,
          isNotNull,
          reason: 'Der Stand nach der Wahl liegt in der Datei',
        );
        expect(gespeichert!.klasse, 3, reason: 'Gespeichert: Klasse 3');
        expect(
          gespeichert.lernstand.fenster,
          isEmpty,
          reason: 'Gespeichert: Antwortfenster leer',
        );
        expect(
          gespeichert.xp,
          vorDerWahl.xp,
          reason: 'Der übrige Fortschritt (XP) bleibt, wie er war',
        );
        await pruefeStufenknoepfe(
          tester,
          groesse,
          aktuell: 3,
          wo: 'Eltern-Bereich nach „Stufe 3“ ($name)',
        );
        if (groesse == grossGeraet) {
          await foto(tester, 'issue8-ap2-elternbereich-stufe3-gewaehlt-$name');
        }

        // ---- Sheet schließen: Home zeigt „Stufe 3“ --------------------
        await schliesseElternbereich(tester);
        erwarteKopfleiste(tester, wo: 'Home nach der Wahl', stufe: '3');
        if (groesse == grossGeraet) {
          await foto(tester, 'issue8-ap2-home-stufe3-$name');
        }

        // ---- Das Spiel rechnet mit Klasse 3 ---------------------------
        await oeffneDuell(tester);
        if (groesse == grossGeraet) {
          await foto(tester, 'issue8-ap2-duell-klasse3-$name');
        }
        for (var aufgabe = 1; aufgabe <= 3; aufgabe++) {
          final spruch = duellSpruchVon(tester);
          expect(
            istKlasse3Aufgabe(spruch),
            isTrue,
            reason: 'Aufgabe $aufgabe des Duells nach der Wahl „Stufe 3“ ist '
                'eine Aufgabe der Klasse 3 (1×1, Geteilt, Sachaufgabe oder '
                'Plus/Minus über 100) – gelesen: „$spruch“',
          );
          expect(
            istKlasse2Aufgabe(spruch),
            isFalse,
            reason: 'Aufgabe $aufgabe ist keine Klasse-2-Aufgabe mehr – '
                'gelesen: „$spruch“',
          );
          if (aufgabe < 3) await loeseDuellFrage(tester);
        }
        await duellZurueckLaufend(tester);
        erwarteKopfleiste(
          tester,
          wo: 'Home nach drei Aufgaben der Klasse 3',
          stufe: '3',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Kein Überlauf bei $name dp',
        );
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }

  // ---- Kriterium 6: Die Wahl überlebt den Neustart ---------------------------

  testWidgets(
    'AP2-6 (800x1280 dp): Eltern wählen „Stufe 3“ → App schließen (Datenbank '
    'zu) → neu starten (Fortschritt aus derselben Datei) → Home „Stufe 3“, '
    'Eltern-Bereich zeigt „Stufe 3“ mit Häkchen → das Duell rechnet mit '
    'Klasse 3',
    (tester) async {
      final datei = dbDatei();

      // ---- Sitzung 1: „Stufe 3“ wählen -----------------------------
      final sitzung1 = await starteApp(tester, grossGeraet, datei);
      erwarteKopfleiste(tester, wo: 'Erster Start', stufe: '1');
      await oeffneElternbereich(tester);
      await scrolleStufenzeileInSicht(tester);
      await pruefeStufenknoepfe(
        tester,
        grossGeraet,
        aktuell: 1,
        wo: 'Eltern-Bereich vor der Wahl',
      );
      await tippeImSheet(tester, stufeTouch(3));
      expect(haekchenIn(3), findsOneWidget, reason: '„Stufe 3“ ist markiert');
      expect(
        stufenPille('Stufe 3'),
        findsOneWidget,
        reason: 'Die Stufen-Pille des Home zeigt „Stufe 3“',
      );
      await sitzung1.controller.ausstehendeSpeicherungen;
      expect(
        (await liesStandAusDatei(datei))!.klasse,
        3,
        reason: 'Die Wahl liegt in der Datei, bevor die App geschlossen wird',
      );

      // ---- App schließen (Widget-Baum weg, Datenbank zu) ----------
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await sitzung1.schliessen();
      expect(sheet(), findsNothing);
      expect(find.byType(Kopfleiste), findsNothing);

      // ---- Sitzung 2: neu starten, derselbe Datei -----------------
      final sitzung2 = await starteApp(tester, grossGeraet, datei);
      expect(
        sitzung2.controller.klasse,
        3,
        reason: 'Nach dem Neustart ist die gewählte Stufe noch aktiv',
      );
      erwarteKopfleiste(tester, wo: 'Nach dem Neustart', stufe: '3');
      expect(
        stufenPille('Stufe 1'),
        findsNothing,
        reason: 'Nach dem Neustart steht nicht mehr „Stufe 1“',
      );

      await oeffneElternbereich(tester);
      await pruefeStufenknoepfe(
        tester,
        grossGeraet,
        aktuell: 3,
        wo: 'Eltern-Bereich nach dem Neustart',
      );
      await foto(tester, 'issue8-ap2-neustart-elternbereich-stufe3-800x1280');
      await schliesseElternbereich(tester);
      erwarteKopfleiste(tester, wo: 'Home nach dem Neustart', stufe: '3');

      // ---- Noch aktiv im Spiel: Das Duell rechnet mit Klasse 3 ----
      await oeffneDuell(tester);
      final spruch = duellSpruchVon(tester);
      expect(
        istKlasse3Aufgabe(spruch),
        isTrue,
        reason: 'Nach dem Neustart stellt das Duell Aufgaben der Klasse 3 – '
            'gelesen: „$spruch“',
      );
      await duellZurueckLaufend(tester);
      erwarteKopfleiste(tester, wo: 'Home nach dem Duell-Blick', stufe: '3');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}

/// Eine App-Sitzung wie auf dem Gerät: der Fortschritt wurde vor `runApp` aus
/// der SQLite-Datei geladen (`ProgressController.ladenAusStore`), die Wurzel
/// ist `LernolinoApp(progressController: …)`.
class Sitzung {
  Sitzung({required this.store, required this.controller});

  /// Die Ablage der Sitzung (eine SQLite-Datei im Testverzeichnis).
  final DriftProgressStore store;

  /// Der Controller der App (einzige Zustandsquelle der UI).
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
