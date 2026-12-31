import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/games/markt/kasse.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/generator.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/market/geld_stueck.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart' show ladeBilderbuchSchriften;
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP9 (Issue 37 „Markt: große Beträge ohne Dauertippen“), geändert
/// mit Issue #111: Einen 1000-€-Schein gibt es nicht, große Beträge werden mit
/// mehreren 500ern gelegt.
///
/// Akzeptanzkriterien:
/// 21. „Im Markt (Klasse 4) ist jede Aufgabe mit höchstens sechs Tipps lösbar.“
/// 22. „Der Markt zeigt keinen 1000-€-Schein; 1.000 € und 2.000 € lassen sich
///     mit 500-€-Scheinen bezahlen.“
///
/// Gespielt wird über die echte App-Wurzel (`LernolinoApp` aus `main.dart`) in
/// beiden Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus:
/// 800×1280 dp): Start auf dem Home-Screen („Stufe 4“), Öffnen des Mathe-Markts
/// über die Spielkarte, Lesen von Wizzys Satz, den Preisschildern und Stapeln,
/// eigenes Ausrechnen, gieriges Tippen der sichtbaren Geldstücke im
/// Geld-Schlitten (größter Schein: 500 €), Prüfen der sichtbaren Tisch-Summe,
/// Fehlerhinweis, „Zurück“, „Bezahlen“, „Nochmal“ über mehrere volle Runden
/// sowie „Fertig“ zurück zum Home mit geprüftem Fortschritt. Ergänzt um eine
/// unabhängige Eigenschaftsprüfung über 1.000 Klasse-4-Runden (5.000 Aufgaben)
/// und Pixel-/Layout-Prüfungen der großen Scheine.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Höchstzahl zulässiger Tipps je Aufgabe laut Spezifikation (inkl.
  /// „Bezahlen“-Knopf bei Kassen-Aufträgen, 1 Tipp bei Antwort-Blasen).
  const maxTipps = 6;

  /// Obergrenze der Geldbeträge im Mathe-Markt in Klasse 4 laut Spezifikation.
  const obergrenzeKlasse4 = 2000;

  /// Dauer des Lobs zwischen zwei Markt-Aufträgen (1,6 s) plus Puffer.
  const lobDauer = Duration(milliseconds: 1900);

  /// Unabhängige gierige Scheinauswahl über die gegebenen Nennwerte (prüft die
  /// Anwendung nicht gegen ihre eigene Hilfsmethode).
  List<int> gierigeAuswahl(int betrag, List<int> nennwerte) {
    final absteigend = [...nennwerte]..sort((a, b) => b.compareTo(a));
    final gewaehlt = <int>[];
    var rest = betrag;
    while (rest > 0) {
      final passt = absteigend.firstWhere(
        (w) => w <= rest,
        orElse: () => fail(
          'Betrag $betrag € lässt sich mit $absteigend nicht legen (Rest $rest).',
        ),
      );
      gewaehlt.add(passt);
      rest -= passt;
      if (gewaehlt.length > 100) {
        fail('Betrag $betrag € übersteigt 100 Stücke (Rest $rest).');
      }
    }
    return gewaehlt;
  }

  /// Findet deterministisch den kleinsten Startwert `marktSeed` für
  /// `LernolinoApp`, dessen Klasse-4-Runde [bedingung] erfüllt. Der Test selbst
  /// liest anschließend ausschließlich vom Bildschirm und rechnet neu.
  int findeKlasse4Seed(bool Function(List<MarktAuftrag> runde) bedingung) {
    const gen = MatheGenerator();
    for (var seed = 0; seed < 5000; seed++) {
      final rng = math.Random(seed);
      final auftraege = <MarktAuftrag>[
        for (var i = 0; i < MarktRunde.auftraegeZahlStandard; i++)
          MarktSzenarien.auftragFuerIndex(
            index: i,
            klasse: 4,
            generator: gen,
            rng: rng,
          ),
      ];
      if (bedingung(auftraege)) return seed;
    }
    fail('Kein passender Klasse-4-Seed in 0..4999 gefunden.');
  }

  Future<({ProgressController controller, RecordingSoundBackend sound})>
  starteMarktApp(
    WidgetTester tester, {
    required Size groesse,
    required int marktSeed,
    Lernstand lernstand = const Lernstand(klasse: 4),
  }) async {
    final controller = ProgressController(
      initialState: ProgressState(lernstand: lernstand),
    );
    addTearDown(controller.dispose);
    final sound = RecordingSoundBackend();
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: sound,
        progressController: controller,
        marktSeed: marktSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    erwarteKopfleiste(
      tester,
      wo: 'Home vor Marktstart',
      stufe: '${lernstand.klasse}',
    );
    return (controller: controller, sound: sound);
  }

  Future<void> oeffneMarktMitBildern(WidgetTester tester) async {
    await oeffneMarkt(tester);
    await ladeBilder(tester);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  /// Wartet kurz, bis eventuelle InkWell-Splashes abgeklungen sind.
  Future<void> foto(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 600));
    await ladeBilder(tester);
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

  /// Liest die Farben am gerenderten Bildschirm (logische Koordinaten).
  Future<List<Color>> farbenAnPunkten(
    WidgetTester tester,
    List<Offset> punkte,
  ) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final farben = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        final bytes = await image.toByteData();
        final massstab =
            image.width /
            (tester.view.physicalSize.width / tester.view.devicePixelRatio);
        Color pixel(Offset punkt) {
          final x = (punkt.dx * massstab).floor().clamp(0, image.width - 1);
          final y = (punkt.dy * massstab).floor().clamp(0, image.height - 1);
          final i = (y * image.width + x) * 4;
          return Color.fromARGB(
            bytes!.getUint8(i + 3),
            bytes.getUint8(i),
            bytes.getUint8(i + 1),
            bytes.getUint8(i + 2),
          );
        }

        return [for (final punkt in punkte) pixel(punkt)];
      } finally {
        image.dispose();
      }
    });
    return farben!;
  }

  (int, int, int, int) kanaele(Color c) {
    final argb = c.toARGB32();
    return (
      (argb >> 16) & 0xFF,
      (argb >> 8) & 0xFF,
      argb & 0xFF,
      (argb >> 24) & 0xFF,
    );
  }

  /// Mitternachtsblau des 500-€-Scheins: Blau führt klar vor Rot und Grün.
  bool istNachtblau(Color c) {
    final (r, g, b, a) = kanaele(c);
    return a == 255 && b >= 90 && b - r >= 40 && b - g >= 50;
  }

  /// Koralle des 200-€-Scheins: Rot führt klar vor Grün und Blau.
  bool istKoralle(Color c) {
    final (r, g, b, a) = kanaele(c);
    return a == 255 && r >= 180 && r - g >= 60 && r - b >= 60;
  }

  Offset relativ(Rect r, double fx, double fy) =>
      Offset(r.left + r.width * fx, r.top + r.height * fy);

  /// Die Geldstücke des Schlittens in Bildschirm-Reihenfolge (oben nach unten,
  /// links nach rechts): (Wert, Key, Rechteck).
  List<(int, Key, Rect)> schlittenAmBildschirm(WidgetTester tester) {
    final stuecke = [
      for (final (wert, k) in geldStuecke(tester))
        (wert, k, tester.getRect(find.byKey(k))),
    ];
    stuecke.sort((a, b) {
      final dy = a.$3.center.dy - b.$3.center.dy;
      if (dy.abs() > 2) return dy.compareTo(0);
      return a.$3.left.compareTo(b.$3.left);
    });
    return stuecke;
  }

  /// Prüft Regal, Preisschilder, Tisch-Karte, gelegtes Geld, Geld-Schlitten
  /// und Knöpfe auf Überlauf, Überschneidung und Touch-Ziel-Mindestgröße.
  void pruefeKassenLayout(
    WidgetTester tester,
    Size groesse, {
    required String wo,
  }) {
    expect(
      tester.takeException(),
      isNull,
      reason: '$wo: kein Layout-Überlauf (RenderFlex o. ä.)',
    );
    final breite = groesse.width;
    final hoehe = groesse.height;

    // Preisschilder im Regal liegen vollständig im Bildschirm und überlappen
    // einander nicht.
    final schilder = imMarkt(find.byType(PreisSchild)).evaluate().toList();
    final schildRects = [
      for (final el in schilder) tester.getRect(find.byWidget(el.widget)),
    ]..sort((a, b) => a.left.compareTo(b.left));
    for (var i = 0; i < schildRects.length; i++) {
      final r = schildRects[i];
      expect(
        r.left,
        greaterThanOrEqualTo(-0.5),
        reason: '$wo: Preisschild $i ragt nicht links hinaus ($r)',
      );
      expect(
        r.right,
        lessThanOrEqualTo(breite + 0.5),
        reason: '$wo: Preisschild $i ragt nicht rechts hinaus ($r)',
      );
      if (i > 0) {
        expect(
          r.left,
          greaterThanOrEqualTo(schildRects[i - 1].right - 0.5),
          reason:
              '$wo: Preisschilder ${i - 1} und $i überlappen sich nicht '
              '(${schildRects[i - 1]} vs $r)',
        );
      }
    }

    // Tisch-Karte und Summe vollständig sichtbar; gelegte Geldstücke liegen
    // innerhalb der Tisch-Karte und überlappen nicht die Summe.
    final tischRect = tester.getRect(imMarkt(find.byKey(MarktKeys.tisch)));
    final summeRect = tester.getRect(imMarkt(find.byKey(MarktKeys.summe)));
    expect(tischRect.left, greaterThanOrEqualTo(0), reason: '$wo: Tisch links');
    expect(
      tischRect.right,
      lessThanOrEqualTo(breite + 0.5),
      reason: '$wo: Tisch rechts',
    );
    expect(
      summeRect.right,
      lessThanOrEqualTo(tischRect.right + 0.5),
      reason: '$wo: Summe liegt in der Tisch-Karte',
    );
    expect(
      summeRect.bottom,
      lessThanOrEqualTo(tischRect.bottom + 0.5),
      reason: '$wo: Summe ragt nicht unten aus der Tisch-Karte',
    );
    final tischStuecke = find.descendant(
      of: imMarkt(find.byKey(MarktKeys.tisch)),
      matching: find.byType(GeldStueckBild),
    );
    for (var i = 0; i < tischStuecke.evaluate().length; i++) {
      final r = tester.getRect(tischStuecke.at(i));
      expect(
        r.left,
        greaterThanOrEqualTo(tischRect.left - 1),
        reason: '$wo: Geldstück $i auf dem Tisch bleibt links in der Karte',
      );
      expect(
        r.right,
        lessThanOrEqualTo(summeRect.left + 1),
        reason: '$wo: Geldstück $i auf dem Tisch überlappt nicht die Summe',
      );
      expect(
        r.top,
        greaterThanOrEqualTo(tischRect.top - 2),
        reason: '$wo: Geldstück $i auf dem Tisch bleibt oben in der Karte',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(tischRect.bottom + 2),
        reason: '$wo: Geldstück $i auf dem Tisch bleibt unten in der Karte',
      );
    }

    // Geld-Schlitten: alle Stücke ≥ 72×72 dp, im Bildschirm, unter dem Tisch
    // und über den Knöpfen, ohne Überschneidung.
    final zurueckRect = tester.getRect(
      imMarkt(find.byKey(MarktKeys.zuruecklegen)),
    );
    final bezahlenRect = tester.getRect(
      imMarkt(find.byKey(MarktKeys.bezahlen)),
    );
    final knopfOben = math.min(zurueckRect.top, bezahlenRect.top);
    final schlitten = schlittenAmBildschirm(tester);
    for (var i = 0; i < schlitten.length; i++) {
      final (wert, _, r) = schlitten[i];
      expect(
        r.width,
        greaterThanOrEqualTo(72),
        reason: '$wo: Touch-Breite von $wert € ≥ 72 dp',
      );
      expect(
        r.height,
        greaterThanOrEqualTo(72),
        reason: '$wo: Touch-Höhe von $wert € ≥ 72 dp',
      );
      expect(r.left, greaterThanOrEqualTo(-0.5), reason: '$wo: $wert € links');
      expect(
        r.right,
        lessThanOrEqualTo(breite + 0.5),
        reason: '$wo: $wert € rechts',
      );
      expect(
        r.top,
        greaterThanOrEqualTo(tischRect.bottom - 1),
        reason: '$wo: $wert € liegt unter dem Tisch',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(knopfOben + 1),
        reason: '$wo: $wert € liegt über den Knöpfen',
      );
      expect(
        r.bottom,
        lessThanOrEqualTo(hoehe + 0.5),
        reason: '$wo: $wert € im Bildschirm',
      );
      for (var j = i + 1; j < schlitten.length; j++) {
        expect(
          r.overlaps(schlitten[j].$3.deflate(0.5)),
          isFalse,
          reason:
              '$wo: $wert € und ${schlitten[j].$1} € im Schlitten überlappen '
              'sich nicht',
        );
      }
    }
  }

  /// Liest den aktuellen Markt-Auftrag rein vom Bildschirm und berechnet die
  /// Lösung wie ein Kind.
  ({
    String art,
    String satz,
    int ziel,
    bool mitKasse,
    int? npcSchein,
    int regalZahl,
  })
  liesAuftragVomBildschirm(WidgetTester tester) {
    final satz = marktSatzVon(tester);
    if (marktAntwort(0).evaluate().isEmpty &&
        vergleichStapelwahlSatz.hasMatch(satz)) {
      // Schritt 1 des Stapel-Vergleichs (Issue #7): nur die Stapel-Frage,
      // keine Antwort-Blasen – die Anzahlen stehen schon auf den Schildern
      // der Stapel-Karten; das Ergebnis ist die Differenz.
      final a = int.parse(schildZahl(tester, MarktKeys.stapelA));
      final b = int.parse(schildZahl(tester, MarktKeys.stapelB));
      return (
        art: 'vergleich',
        satz: satz,
        ziel: a - b,
        mitKasse: false,
        npcSchein: null,
        regalZahl: 2,
      );
    }
    if (marktAntwort(0).evaluate().isNotEmpty) {
      final istVergleich = vergleichSatz.hasMatch(satz);
      expect(
        istVergleich || teilSatz.hasMatch(satz),
        isTrue,
        reason: 'Blasen-Auftrag ist Vergleich oder Teilen – gelesen: „$satz“',
      );
      final a = int.parse(
        schildZahl(
          tester,
          istVergleich ? MarktKeys.stapelA : MarktKeys.teilenAepfel,
        ),
      );
      final b = int.parse(
        schildZahl(
          tester,
          istVergleich ? MarktKeys.stapelB : MarktKeys.teilenTueten,
        ),
      );
      return (
        art: istVergleich ? 'vergleich' : 'teilen',
        satz: satz,
        ziel: istVergleich ? a - b : a ~/ b,
        mitKasse: false,
        npcSchein: null,
        regalZahl: 2,
      );
    }

    final regal = waren(tester);
    if (wechselSatz.hasMatch(satz)) {
      final m = wechselSatz.firstMatch(satz)!;
      final wareName = m.group(2)!;
      final schein = int.parse(m.group(3)!);
      expect(
        regal,
        hasLength(1),
        reason: 'Verkäufer-Auftrag zeigt genau eine Ware im Regal („$satz“)',
      );
      final preis = preisDerWare(tester, wareName);
      return (
        art: 'verkaeufer',
        satz: satz,
        ziel: schein - preis,
        mitKasse: true,
        npcSchein: schein,
        regalZahl: regal.length,
      );
    }
    if (vielfachSatz.hasMatch(satz)) {
      final m = vielfachSatz.firstMatch(satz)!;
      final anzahl = int.parse(m.group(1)!);
      final einzelPreis = int.parse(m.group(3)!);
      expect(
        regal,
        hasLength(anzahl),
        reason:
            'Vielfach-Kauf „$satz“: Regal muss genau $anzahl Waren zeigen '
            '(nicht abgeschnitten), gefunden: ${regal.length}',
      );
      for (final (_, _, schildText) in regal) {
        expect(
          schildText,
          '$einzelPreis €',
          reason: 'Jedes Preisschild im Vielfach-Kauf zeigt $einzelPreis €',
        );
      }
      return (
        art: 'vielfach',
        satz: satz,
        ziel: anzahl * einzelPreis,
        mitKasse: true,
        npcSchein: null,
        regalZahl: regal.length,
      );
    }

    final m = kundenSatz.firstMatch(satz);
    expect(
      m,
      isNotNull,
      reason: 'Kunden-Auftrag folgt dem erwarteten Satzmuster – „$satz“',
    );
    expect(
      regal,
      hasLength(3),
      reason: 'Kunden-Auftrag zeigt drei Waren im Regal (zwei genannt, eine Deko)',
    );
    final ziel =
        preisDerWare(tester, m!.group(2)!) + preisDerWare(tester, m.group(4)!);
    return (
      art: 'kunde',
      satz: satz,
      ziel: ziel,
      mitKasse: true,
      npcSchein: null,
      regalZahl: regal.length,
    );
  }

  /// Tippt die Antwort-Blase mit [ziel] wie ein Kind. Steht der Stapel-
  /// Vergleich noch in Schritt 1 (Issue #7: keine Blasen, nur die Stapel-
  /// Frage), wählt das Kind zuerst den größeren Stapel (ein Tipp, kein
  /// Versuch) und tippt dann die Blase. Liefert die Zahl der Tipps.
  Future<int> tippeMarktBlasenAuftrag(WidgetTester tester, int ziel) async {
    var tipps = 0;
    if (marktAntwort(0).evaluate().isEmpty) {
      final a = int.parse(schildZahl(tester, MarktKeys.stapelA));
      final b = int.parse(schildZahl(tester, MarktKeys.stapelB));
      await tester.tap(
        imMarkt(find.byKey(a >= b ? MarktKeys.stapelA : MarktKeys.stapelB))
            .hitTestable(),
      );
      await tester.pump(const Duration(milliseconds: 120));
      tipps++;
      expect(
        vergleichSatz.hasMatch(marktSatzVon(tester)),
        isTrue,
        reason: 'Nach der Stapelwahl steht „Wie viele mehr?“ (Schritt 2)',
      );
    }
    final blase = marktAntworten(tester).where((x) => x.$2 == ziel).toList();
    expect(blase, hasLength(1), reason: 'Ergebnis $ziel auf einer Blase');
    await tester.tap(marktAntwort(blase.single.$1).hitTestable());
    await tester.pump(const Duration(milliseconds: 120));
    return tipps + 1;
  }

  /// Legt [ziel] gierig über die sichtbaren Knöpfe des Geld-Schlittens hin,
  /// prüft nach jedem Tipp die sichtbare Tisch-Summe und gibt die Anzahl der
  /// Geld-Tipps sowie die gelegten Nennwerte zurück.
  Future<({int geldTipps, List<int> gelegt})>
  legeGierigUeberSchlitten(WidgetTester tester, int ziel) async {
    final verfuegbar = geldStuecke(tester);
    final nennwerte = [for (final (w, _) in verfuegbar) w];
    final plan = gierigeAuswahl(ziel, nennwerte);
    expect(
      plan,
      everyElement(lessThanOrEqualTo(500)),
      reason: 'Der größte Schein im Schlitten ist der 500er ($nennwerte)',
    );
    var laufendeSumme = 0;
    for (var i = 0; i < plan.length; i++) {
      final wert = plan[i];
      await tippeStueck(tester, wert);
      laufendeSumme += wert;
      expect(
        tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).data,
        '$laufendeSumme €',
        reason: 'Nach Tipp ${i + 1} ($wert €) zeigt der Tisch $laufendeSumme €',
      );
      expect(
        find.descendant(
          of: imMarkt(find.byKey(MarktKeys.tisch)),
          matching: find.byType(GeldStueckBild),
        ),
        findsNWidgets(i + 1),
        reason: 'Auf dem Tisch liegen sichtbar ${i + 1} Geldstücke',
      );
    }
    return (geldTipps: plan.length, gelegt: plan);
  }

  /// Startet über „Nochmal“ eine frische Markt-Runde.
  Future<void> marktNochmal(WidgetTester tester) async {
    expect(
      key('markt-nochmal').hitTestable(),
      findsOneWidget,
      reason: 'Knopf „Nochmal“ auf dem Rundenende-Screen',
    );
    await tester.tap(key('markt-nochmal').hitTestable());
    for (var i = 0; i < 10 && marktRundenEnde().evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(marktRundenEnde(), findsNothing, reason: 'Neue Runde läuft');
    expect(marktSpruch(), findsOneWidget, reason: 'Erster Auftrag der neuen Runde');
  }

  /// Zählt die gefüllten Sterne auf dem Rundenende-Screen.
  int rundenEndeSterne(WidgetTester tester) => find
      .descendant(
        of: marktRundenEnde(),
        matching: find.byWidgetPredicate(
          (w) => w is Image && assetVon(w) == BilderbuchAssets.stern,
        ),
      )
      .evaluate()
      .length;

  List<String> gespielteEffekte(RecordingSoundBackend sound) => sound.plays
      .map((call) => call.asset)
      .whereType<String>()
      .toList(growable: false);

  // ===========================================================================
  // Kriterium 21: Im Markt (Klasse 4) ist jede Aufgabe mit höchstens sechs
  //               Tipps lösbar.
  // ===========================================================================
  group(
    'AP9-21 (Issue 37) Im Markt (Klasse 4) ist jede Aufgabe mit höchstens sechs Tipps lösbar',
    () {
      for (final (name, groesse, rundenZahl) in <(String, Size, int)>[
        ('600x960', kleinGeraet, 6),
        ('800x1280', grossGeraet, 10),
      ]) {
        testWidgets(
          'AP9-21a ($name dp): $rundenZahl volle Klasse-4-Runden in der '
          'echten App (Home → Markt → „Nochmal“ → „Fertig“ → Home) – jeder '
          'Betrag ≤ 2.000 €, jede Aufgabe in ≤ 6 Tipps inkl. „Bezahlen“ '
          'lösbar, alle 5 Szenarien und Beträge ab 1.000 € im Einsatz',
          (tester) async {
            await starteMarktApp(tester, groesse: groesse, marktSeed: 17);
            final sterneVorher = 0;
            final muenzenVorher = ProgressState.startMuenzen;
            erwarteKopfleiste(
              tester,
              wo: 'Home vor $rundenZahl Runden',
              stufe: '4',
              sterne: sterneVorher,
              muenzen: muenzenVorher,
            );
            erwarteHomeKarten(
              tester,
              wo: 'Home vor Markt',
              puzzle: 0,
              schaetze: 0,
              markt: 0,
              urkunden: 0,
            );

            await oeffneMarktMitBildern(tester);

            final geseheneArten = <String, int>{};
            var auftraegeAbTausend = 0;
            final npcScheine = <int>{};
            var maxGesamtTipps = 0;
            var maxZielBetrag = 0;

            for (var runde = 1; runde <= rundenZahl; runde++) {
              if (runde > 1) await marktNochmal(tester);
              for (var nr = 1; nr <= MarktRunde.auftraegeZahlStandard; nr++) {
                final lage = 'Runde $runde, Auftrag $nr ($name dp)';
                final auftrag = liesAuftragVomBildschirm(tester);
                geseheneArten[auftrag.art] =
                    (geseheneArten[auftrag.art] ?? 0) + 1;

                final int gesamtTipps;
                if (auftrag.mitKasse) {
                  expect(
                    auftrag.ziel,
                    inInclusiveRange(1, obergrenzeKlasse4),
                    reason:
                        '$lage („${auftrag.satz}“): Zielbetrag ${auftrag.ziel} € '
                        'überschreitet die Klasse-4-Obergrenze $obergrenzeKlasse4 €',
                  );
                  if (auftrag.ziel > maxZielBetrag) {
                    maxZielBetrag = auftrag.ziel;
                  }
                  if (auftrag.ziel >= 1000) auftraegeAbTausend++;
                  if (auftrag.npcSchein case final schein?) {
                    npcScheine.add(schein);
                  }

                  final ergebnis = await legeGierigUeberSchlitten(
                    tester,
                    auftrag.ziel,
                  );
                  pruefeKassenLayout(tester, groesse, wo: '$lage nach Legen');

                  // Höchstens 6 Tipps insgesamt (Geldstücke + „Bezahlen“).
                  gesamtTipps = ergebnis.geldTipps + 1;
                  expect(
                    ergebnis.geldTipps,
                    lessThanOrEqualTo(maxTipps),
                    reason:
                        '$lage („${auftrag.satz}“, ${auftrag.ziel} €): '
                        '${ergebnis.geldTipps} Geld-Tipps (${ergebnis.gelegt})',
                  );
                  expect(
                    gesamtTipps,
                    lessThanOrEqualTo(maxTipps),
                    reason:
                        '$lage („${auftrag.satz}“, ${auftrag.ziel} €): '
                        '$gesamtTipps Tipps inkl. „Bezahlen“ (> $maxTipps)',
                  );
                  await tippeBezahlen(tester);
                } else {
                  // Stapel-Vergleich oder Teilen: Teilen 1 Tipp auf die
                  // richtige Blase; der Stapel-Vergleich seit Issue #7 zwei
                  // (größerer Stapel wählen, dann die Blase) – beides ≤ 6.
                  gesamtTipps = await tippeMarktBlasenAuftrag(tester, auftrag.ziel);
                  expect(
                    gesamtTipps,
                    auftrag.art == 'vergleich' ? 2 : 1,
                    reason: '$lage („${auftrag.satz}“): $gesamtTipps Tipps',
                  );
                }

                if (gesamtTipps > maxGesamtTipps) maxGesamtTipps = gesamtTipps;
                expect(
                  find.text(MarktTexte.lob).hitTestable(),
                  findsOneWidget,
                  reason: '$lage („${auftrag.satz}“) muss gelöst werden',
                );
                await tester.pump(lobDauer);
                expect(tester.takeException(), isNull, reason: lage);
              }

              await tester.pump(const Duration(milliseconds: 300));
              expect(
                find.byType(RundenEndeScreen),
                findsOneWidget,
                reason: 'Runde $runde endet mit dem gemeinsamen Rundenende',
              );
              expect(find.text('Runde geschafft!'), findsOneWidget);
              expect(
                rundenEndeSterne(tester),
                3,
                reason: 'Runde $runde ohne Fehlversuch bringt 3 Sterne',
              );
            }

            // Alle fünf Klasse-4-Szenarien wurden tatsächlich durchgespielt.
            for (final art in const <String>[
              'kunde',
              'verkaeufer',
              'vergleich',
              'vielfach',
              'teilen',
            ]) {
              expect(
                geseheneArten[art],
                rundenZahl,
                reason: 'Szenario $art kam in jeder der $rundenZahl Runden vor',
              );
            }
            expect(
              auftraegeAbTausend,
              greaterThanOrEqualTo(2),
              reason: 'Mehrere Aufträge ≥ 1.000 € wurden in der App gespielt',
            );
            expect(
              npcScheine.difference({200, 500}),
              isEmpty,
              reason: 'Der Kunde im Verkäufer-Szenario zahlt mit 200 oder 500 €',
            );
            expect(maxZielBetrag, lessThanOrEqualTo(obergrenzeKlasse4));
            expect(maxGesamtTipps, lessThanOrEqualTo(maxTipps));

            await marktFertig(tester);
            erwarteKopfleiste(
              tester,
              wo: 'Home nach $rundenZahl Markt-Runden',
              stufe: '4',
              sterne: sterneVorher + rundenZahl * 5,
              muenzen: muenzenVorher + rundenZahl * 7,
            );
            erwarteHomeKarten(
              tester,
              wo: 'Home nach Markt',
              puzzle: 0,
              schaetze: 0,
              markt: math.min(rundenZahl, ProgressState.marktStickerCount),
              urkunden: 0,
            );
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 4)),
        );
      }

      testWidgets(
        'AP9-21b: Grenzfälle in der echten App – 2.000 € (Obergrenze mit '
        'vierstelligem Preisschild, 4×500 € + Bezahlen = 5 Tipps), 1.800/1.900 € '
        '(5 Scheine + Bezahlen = 6 Tipps), 6×80 € = 480 € (6 Waren im Regal, '
        '5 Scheine + Bezahlen = 6 Tipps) und Verkäufer mit 500-€-Schein – '
        'alle sauber lesbar ohne Überlauf',
        (tester) async {
          // 1. Exakt 2.000 € mit vierstelligem Preisschild in beiden Zielgrößen.
          final seed2000 = findeKlasse4Seed(
            (r) =>
                r[0].art == MarktAuftragArt.kunde &&
                r[0].zielBetrag == 2000 &&
                r[0].waren.any((w) => w.preis >= 1200),
          );
          for (final (name, groesse) in geraete) {
            await starteMarktApp(tester, groesse: groesse, marktSeed: seed2000);
            await oeffneMarktMitBildern(tester);
            final a0 = liesAuftragVomBildschirm(tester);
            expect(a0.art, 'kunde');
            expect(a0.ziel, 2000, reason: 'Obergrenze 2.000 € am Bildschirm');
            expect(
              waren(tester).any(
                (w) => int.parse(preisMuster.firstMatch(w.$3)!.group(1)!) >= 1000,
              ),
              isTrue,
              reason: 'Vierstelliges Preisschild steht im Regal',
            );
            final gelegt = await legeGierigUeberSchlitten(tester, 2000);
            expect(
              gelegt.gelegt,
              const <int>[500, 500, 500, 500],
              reason: '2.000 € wird gierig mit 4× 500-€-Schein gelegt',
            );
            expect(
              gelegt.geldTipps + 1,
              5,
              reason: '4 Scheine + Bezahlen = 5 Tipps (≤ 6)',
            );
            pruefeKassenLayout(tester, groesse, wo: '2000 € ($name dp)');
            await foto(tester, 'ap9-markt-klasse4-2000-$name');
            await tippeBezahlen(tester);
            expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          }

          // 2. Gemischter Großbetrag (1.800 € oder 1.900 €: 5 Scheine + Bezahlen
          //    = 6 Tipps) bei 800×1280 dp.
          final seedGemischt = findeKlasse4Seed(
            (r) =>
                r[0].art == MarktAuftragArt.kunde &&
                (r[0].zielBetrag == 1800 || r[0].zielBetrag == 1900),
          );
          await starteMarktApp(
            tester,
            groesse: grossGeraet,
            marktSeed: seedGemischt,
          );
          await oeffneMarktMitBildern(tester);
          final gemischt = liesAuftragVomBildschirm(tester);
          expect(gemischt.ziel, anyOf(1800, 1900));
          final gelegtGemischt = await legeGierigUeberSchlitten(
            tester,
            gemischt.ziel,
          );
          expect(
            gelegtGemischt.gelegt,
            [500, 500, 500, 200, gemischt.ziel - 1700],
            reason: '${gemischt.ziel} € braucht 5 Scheine (3×500+200+100/200)',
          );
          expect(gelegtGemischt.geldTipps + 1, maxTipps);
          pruefeKassenLayout(tester, grossGeraet, wo: 'Gemischt ${gemischt.ziel} €');
          await foto(tester, 'ap9-markt-klasse4-gemischt-800x1280');
          await tippeBezahlen(tester);
          expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 3. Verkäufer mit 500-€-Schein bei 800×1280 dp.
          final seedWechsel500 = findeKlasse4Seed(
            (r) =>
                r[1].art == MarktAuftragArt.verkaeufer &&
                r[1].schein == 500 &&
                r[1].zielBetrag >= 300,
          );
          await starteMarktApp(
            tester,
            groesse: grossGeraet,
            marktSeed: seedWechsel500,
          );
          await oeffneMarktMitBildern(tester);
          // Auftrag 0 lösen, um zum Verkäufer-Auftrag (Index 1) zu gelangen.
          final erster = liesAuftragVomBildschirm(tester);
          await legeGierigUeberSchlitten(tester, erster.ziel);
          await tippeBezahlen(tester);
          await tester.pump(lobDauer);

          final wechsel = liesAuftragVomBildschirm(tester);
          expect(wechsel.art, 'verkaeufer');
          expect(wechsel.npcSchein, 500);
          expect(wechsel.ziel, inInclusiveRange(300, 400));
          final gelegtWechsel = await legeGierigUeberSchlitten(
            tester,
            wechsel.ziel,
          );
          expect(gelegtWechsel.geldTipps + 1, lessThanOrEqualTo(maxTipps));
          pruefeKassenLayout(tester, grossGeraet, wo: 'Wechselgeld auf 500 €');
          await foto(tester, 'ap9-markt-klasse4-wechselgeld-500-800x1280');
          await tippeBezahlen(tester);
          expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 4. Schwierigster Vielfach-Kauf: 6 Waren à 80 € = 480 € (5 Scheine
          //    200+200+50+20+10 + Bezahlen = 6 Tipps) im kleinen 600×960-Format.
          final seed480 = findeKlasse4Seed(
            (r) =>
                r[3].art == MarktAuftragArt.vielfach &&
                r[3].zielBetrag == 480 &&
                r[3].waren.length == 6,
          );
          await starteMarktApp(
            tester,
            groesse: kleinGeraet,
            marktSeed: seed480,
          );
          await oeffneMarktMitBildern(tester);
          // Aufträge 0, 1, 2 durchspielen bis zum Vielfach-Kauf (Index 3).
          for (var i = 0; i < 3; i++) {
            final a = liesAuftragVomBildschirm(tester);
            if (a.mitKasse) {
              await legeGierigUeberSchlitten(tester, a.ziel);
              await tippeBezahlen(tester);
            } else {
              await tippeMarktBlasenAuftrag(tester, a.ziel);
            }
            await tester.pump(lobDauer);
          }

          final vielfach = liesAuftragVomBildschirm(tester);
          expect(vielfach.art, 'vielfach');
          expect(vielfach.regalZahl, 6, reason: '6 Waren sichtbar im Regal');
          expect(vielfach.ziel, 480);
          final gelegt480 = await legeGierigUeberSchlitten(tester, 480);
          expect(
            gelegt480.gelegt,
            const <int>[200, 200, 50, 20, 10],
            reason: '480 € gierig: 5 Scheine',
          );
          expect(
            gelegt480.geldTipps + 1,
            6,
            reason: '5 Scheine + Bezahlen = exakt 6 Tipps (Obergrenze)',
          );
          pruefeKassenLayout(tester, kleinGeraet, wo: 'Vielfach 6×80 € = 480 €');
          await foto(tester, 'ap9-markt-klasse4-vielfach-600x960');
          await tippeBezahlen(tester);
          expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );

      test(
        'AP9-21c (Eigenschaftsprüfung): 1.000 Klasse-4-Markt-Runden (5.000 '
        'Aufgaben) – jeder Betrag ≤ 2.000 €, Regal/Satz/Ziel stimmen überein, '
        'unabhängige gierige Auswahl löst jede Aufgabe in ≤ 6 Tipps inkl. '
        '„Bezahlen“',
        () {
          final kasse4 = Kasse.fuerKlasse(4);
          final nennwerte4 = [for (final s in kasse4.geldStuecke) s.wert];
          expect(
            nennwerte4,
            const <int>[1, 2, 5, 10, 20, 50, 100, 200, 500],
          );

          var kunden = 0;
          var verkaeufer = 0;
          var vielfach = 0;
          var blasen = 0;
          var exakt1000 = 0;
          var exakt2000 = 0;
          var exakt1900 = 0;
          var exakt480 = 0;
          var npc500 = 0;
          var maxGeldTipps = 0;
          var maxGesamtTipps = 0;

          for (var seed = 0; seed < 1000; seed++) {
            final runde = MarktRunde(klasse: 4, rng: math.Random(seed));
            for (var i = 0; i < MarktRunde.auftraegeZahlStandard; i++) {
              final auftrag = runde.auftrag!;
              final lage = 'Seed $seed, Auftrag $i (${auftrag.art.name})';
              if (auftrag.istKassenAuftrag) {
                final ziel = auftrag.zielBetrag;
                expect(
                  ziel,
                  inInclusiveRange(1, obergrenzeKlasse4),
                  reason: '$lage: Zielbetrag $ziel € > $obergrenzeKlasse4 €',
                );
                final scheine = gierigeAuswahl(ziel, nennwerte4);
                final gesamtTipps = scheine.length + 1;
                expect(
                  scheine.length,
                  lessThanOrEqualTo(maxTipps),
                  reason: '$lage: $ziel € braucht ${scheine.length} Scheine',
                );
                expect(
                  gesamtTipps,
                  lessThanOrEqualTo(maxTipps),
                  reason:
                      '$lage: $ziel € braucht $gesamtTipps Tipps inkl. '
                      '„Bezahlen“ ($scheine)',
                );
                if (scheine.length > maxGeldTipps) {
                  maxGeldTipps = scheine.length;
                }
                if (gesamtTipps > maxGesamtTipps) {
                  maxGesamtTipps = gesamtTipps;
                }
                if (ziel == 1000) exakt1000++;
                if (ziel == 2000) exakt2000++;
                if (ziel == 1900) exakt1900++;
                if (ziel == 480) exakt480++;

                switch (auftrag.art) {
                  case MarktAuftragArt.kunde:
                    kunden++;
                    expect(auftrag.waren, hasLength(2), reason: lage);
                    expect(
                      auftrag.waren[0].preis + auftrag.waren[1].preis,
                      ziel,
                      reason: lage,
                    );
                    expect(auftrag.dekoWare, isNotNull, reason: lage);
                    expect(
                      auftrag.dekoWare!.preis,
                      inInclusiveRange(1, obergrenzeKlasse4),
                      reason: '$lage: Deko-Preis im Rahmen',
                    );
                  case MarktAuftragArt.verkaeufer:
                    verkaeufer++;
                    expect(
                      auftrag.schein,
                      anyOf(200, 500),
                      reason: '$lage: NPC-Schein',
                    );
                    if (auftrag.schein == 500) npc500++;
                    expect(
                      auftrag.schein! - auftrag.waren.single.preis,
                      ziel,
                      reason: lage,
                    );
                  case MarktAuftragArt.vielfach:
                    vielfach++;
                    final n = auftrag.aufgabe.zahlen.first;
                    final p = auftrag.aufgabe.zahlen.last;
                    expect(n, inInclusiveRange(3, 6), reason: lage);
                    expect(auftrag.waren, hasLength(n), reason: lage);
                    expect(n * p, ziel, reason: lage);
                  default:
                    fail('Unerwartete Kassen-Art: ${auftrag.art}');
                }
              } else {
                blasen++;
                expect(
                  auftrag.aufgabe.optionen,
                  contains(auftrag.aufgabe.antwort),
                  reason: '$lage: richtige Antwort steht auf einer Blase',
                );
              }
              runde.debugLoeseAuftrag();
              runde.tick(MarktRunde.lobDauer);
            }
            expect(runde.phase, MarktRundenPhase.abgeschlossen);
            runde.dispose();
          }

          expect(kunden, 1000);
          expect(verkaeufer, 1000);
          expect(vielfach, 1000);
          expect(blasen, 2000);
          expect(exakt1000, greaterThan(10), reason: '1.000 € kommt vor');
          expect(exakt2000, greaterThan(10), reason: '2.000 € wird erreicht');
          expect(exakt1900, greaterThan(10), reason: '1.900 € kommt vor');
          expect(exakt480, greaterThan(10), reason: '6×80 € = 480 € kommt vor');
          expect(npc500, greaterThan(300), reason: 'Verkäufer mit 500 €');
          expect(maxGeldTipps, lessThanOrEqualTo(5));
          expect(maxGesamtTipps, lessThanOrEqualTo(maxTipps));
        },
      );
    },
  );

  // ===========================================================================
  // Kriterium 22 (Issue #111): Der Markt zeigt keinen 1000-€-Schein; 1.000 €
  //               und 2.000 € lassen sich mit 500-€-Scheinen bezahlen.
  // ===========================================================================
  group(
    'AP9-22 (Issue 37, geändert mit #111) Kein 1000-€-Schein: große Beträge mit 500-€-Scheinen',
    () {
      for (final (name, groesse) in geraete) {
        testWidgets(
          'AP9-22a ($name dp): kein 1000-€-Schein im Schlitten, der 500er ist '
          'der größte (eigenes PNG im Schein-Format, deutlich vom 200er '
          'unterschieden, Touch ≥ 72 dp) → 2× tippen (1000 € auf dem Tisch, '
          'Snap-Ton) → 4× tippen (2000 €) → Fehlversuch mit Hinweis → '
          '„Zurück“ → 2× 500 € + „Bezahlen“ löst 1000-€-Aufgabe → ganze Runde '
          'bis Rundenende → „Fertig“ → Home-Fortschritt steigt',
          (tester) async {
            final seed1000 = findeKlasse4Seed(
              (r) =>
                  r[0].art == MarktAuftragArt.kunde && r[0].zielBetrag == 1000,
            );
            final start = await starteMarktApp(
              tester,
              groesse: groesse,
              marktSeed: seed1000,
            );
            final sound = start.sound;
            await oeffneMarktMitBildern(tester);
            sound.calls.clear();

            // Der erste Auftrag verlangt exakt 1.000 €.
            final erster = liesAuftragVomBildschirm(tester);
            expect(erster.art, 'kunde');
            expect(erster.ziel, 1000);

            // Schlitten-Ordnung: 2 Reihen, aufsteigend bis 500 €, kein 1000er.
            final schlitten = schlittenAmBildschirm(tester);
            expect(
              [for (final (w, _, _) in schlitten) w],
              const <int>[1, 2, 5, 10, 20, 50, 100, 200, 500],
              reason:
                  'Klasse-4-Geld-Schlitten zeigt 1/2/5/10/20 oben und '
                  '50/100/200/500 unten',
            );
            expect(imMarkt(key('markt-schein-1000')), findsNothing);
            // Genau zwei Reihen (oben 5, unten 4).
            for (final oben in schlitten.take(5)) {
              for (final unten in schlitten.skip(5)) {
                expect(
                  oben.$3.bottom,
                  lessThanOrEqualTo(unten.$3.top + 1),
                  reason: 'Obere Reihe liegt klar über unterer Reihe',
                );
              }
            }

            // 500-€-Schein im Schlitten prüfen: Key, Touch-Ziel, Semantik,
            // PNG-Asset (kein CustomPaint), Proportionen (~1,81) und
            // gerendertes Mitternachtsblau, deutlich verschieden vom 200er
            // (Koralle).
            final schein500 = imMarkt(key('markt-schein-500'));
            expect(schein500.hitTestable(), findsOneWidget);
            final scheinRect = tester.getRect(schein500);
            expect(scheinRect.width, greaterThanOrEqualTo(72));
            expect(scheinRect.height, greaterThanOrEqualTo(72));
            expect(
              imMarkt(find.byType(CustomPaint)),
              findsNothing,
              reason: 'Kein CustomPaint – alle Scheine ohne Selbstzeichnen',
            );
            final scheinSemantik = tester.widget<Semantics>(
              find
                  .ancestor(of: schein500, matching: find.byType(Semantics))
                  .first,
            );
            expect(
              scheinSemantik.properties.label,
              '500-Euro-Schein hinlegen',
            );
            final scheinBildFinder = find.descendant(
              of: schein500,
              matching: find.byType(Image),
            );
            expect(scheinBildFinder, findsOneWidget);
            final scheinImage = tester.widget<Image>(scheinBildFinder);
            expect(assetVon(scheinImage), BilderbuchAssets.schein500);
            expect(scheinImage.fit, BoxFit.contain);
            final bildRect = tester.getRect(scheinBildFinder);
            expect(
              bildRect.width / bildRect.height,
              closeTo(EuroGeld.scheinVerhaeltnis, 0.08),
              reason: '500-€-Schein hat die Proportionen der Scheine (~1,81)',
            );

            // Pixel-Stichprobe: 500 € ist Mitternachtsblau, 200 € Koralle.
            final schein200Rect = tester.getRect(
              find.descendant(
                of: imMarkt(key('markt-schein-200')),
                matching: find.byType(GeldStueckBild),
              ),
            );
            final punkte500 = <Offset>[
              for (final fx in const [0.14, 0.32, 0.50, 0.68, 0.86])
                for (final fy in const [0.20, 0.50, 0.80])
                  relativ(bildRect, fx, fy),
            ];
            final punkte200 = <Offset>[
              for (final fx in const [0.14, 0.32, 0.50, 0.68, 0.86])
                for (final fy in const [0.20, 0.50, 0.80])
                  relativ(schein200Rect, fx, fy),
            ];
            final alleFarben = await farbenAnPunkten(tester, [
              ...punkte500,
              ...punkte200,
            ]);
            final farben500 = alleFarben.sublist(0, punkte500.length);
            final farben200 = alleFarben.sublist(punkte500.length);
            expect(
              farben500.where(istNachtblau).length,
              greaterThanOrEqualTo(6),
              reason: '500-€-Schein ist sichtbar mitternachtsblau: $farben500',
            );
            expect(farben500.where(istKoralle).length, 0);
            expect(
              farben200.where(istKoralle).length,
              greaterThanOrEqualTo(6),
              reason: '200-€-Schein ist sichtbar korallenrot: $farben200',
            );
            expect(farben200.where(istNachtblau).length, 0);
            // Jeder Schein zeigt sein eigenes Bild.
            for (final (wert, asset) in const [
              (50, BilderbuchAssets.schein50),
              (100, BilderbuchAssets.schein100),
              (200, BilderbuchAssets.schein200),
              (500, BilderbuchAssets.schein500),
            ]) {
              final bild = find.descendant(
                of: imMarkt(key('markt-schein-$wert')),
                matching: find.byType(Image),
              );
              expect(bild, findsOneWidget, reason: '$wert €');
              expect(assetVon(tester.widget<Image>(bild)), asset);
            }

            // Tisch beginnt leer (0 €).
            expect(
              tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).data,
              '0 €',
            );

            // 2× auf den 500-€-Schein tippen → 1000 € sichtbar auf dem Tisch.
            await tippeStueck(tester, 500);
            await tippeStueck(tester, 500);
            expect(
              gespielteEffekte(sound),
              contains(AudioService.snapAsset),
              reason: 'Hinlegen des 500-€-Scheins spielt den Snap-Klang',
            );
            expect(
              tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).data,
              '1000 €',
            );
            final tischBilder = find.descendant(
              of: imMarkt(find.byKey(MarktKeys.tisch)),
              matching: find.byType(Image),
            );
            expect(tischBilder, findsNWidgets(2));
            expect(
              assetVon(tester.widget<Image>(tischBilder.first)),
              BilderbuchAssets.schein500,
              reason: 'Auf dem Tisch liegt die 500-€-Schein-Grafik',
            );
            await ladeBilder(tester);
            final tischScheinRect = tester.getRect(tischBilder.first);
            final tischScheinFarben = await farbenAnPunkten(tester, [
              for (final fx in const [0.18, 0.38, 0.52, 0.82])
                for (final fy in const [0.30, 0.55, 0.78])
                  relativ(tischScheinRect, fx, fy),
            ]);
            expect(
              tischScheinFarben.where(istNachtblau).length,
              greaterThanOrEqualTo(5),
              reason:
                  '500-€-Schein auf dem Tisch ist sichtbar (Mitternachtsblau): '
                  '$tischScheinFarben',
            );
            pruefeKassenLayout(tester, groesse, wo: '1000 € auf Tisch ($name)');
            await foto(tester, 'ap9-markt-klasse4-1000-$name');

            // 4× tippen → 2000 € auf dem Tisch, alle vier Scheine sichtbar.
            await tippeStueck(tester, 500);
            await tippeStueck(tester, 500);
            expect(
              tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).data,
              '2000 €',
            );
            expect(tischBilder, findsNWidgets(4));
            final b0 = tester.getRect(tischBilder.at(0));
            final b1 = tester.getRect(tischBilder.at(1));
            expect(
              b0.left,
              lessThan(b1.left),
              reason: 'Die Scheine liegen in Legereihenfolge auf dem Tisch',
            );

            // Falscher Betrag (2000 € bei 1000-€-Auftrag) → freundlicher
            // Hinweis in Orange, kein Überlauf, Auftrag bleibt stehen.
            sound.calls.clear();
            await tippeBezahlen(tester);
            expect(
              gespielteEffekte(sound),
              contains(AudioService.wrongAsset),
              reason: 'Falscher Betrag spielt weichen Fehlton',
            );
            expect(
              imMarkt(find.byKey(MarktKeys.hinweis)).hitTestable(),
              findsOneWidget,
            );
            expect(
              tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).style?.color,
              BilderbuchFarben.orange,
              reason: 'Falsche Summe färbt sich freundlich orange (kein Rot)',
            );
            pruefeKassenLayout(
              tester,
              groesse,
              wo: '2000 € mit Hinweis ($name)',
            );
            if (name == '600x960') {
              await foto(tester, 'ap9-markt-klasse4-hinweis-600x960');
            }

            // „Zurück“ räumt den Tisch wieder komplett ab.
            await tester.tap(
              imMarkt(find.byKey(MarktKeys.zuruecklegen)).hitTestable(),
            );
            await tester.pump(const Duration(milliseconds: 80));
            expect(
              tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).data,
              '0 €',
            );
            expect(tischBilder, findsNothing);

            // 2× 500 € + „Bezahlen“ (3 Tipps) löst die 1000-€-Aufgabe.
            sound.calls.clear();
            await tippeStueck(tester, 500);
            await tippeStueck(tester, 500);
            await tippeBezahlen(tester);
            expect(
              gespielteEffekte(sound),
              contains(AudioService.solvedAsset),
              reason: 'Passende 1000-€-Zahlung spielt den Erfolgsklang',
            );
            expect(
              imMarkt(find.byKey(MarktKeys.lob)).hitTestable(),
              findsOneWidget,
            );
            expect(find.text(MarktTexte.lob), findsOneWidget);
            await tester.pump(lobDauer);

            // Übrige 4 Aufträge der Runde zu Ende spielen → Rundenende → Fertig.
            for (var nr = 2; nr <= MarktRunde.auftraegeZahlStandard; nr++) {
              final a = liesAuftragVomBildschirm(tester);
              if (a.mitKasse) {
                final gelegt = await legeGierigUeberSchlitten(tester, a.ziel);
                expect(gelegt.geldTipps + 1, lessThanOrEqualTo(maxTipps));
                await tippeBezahlen(tester);
              } else {
                await tippeMarktBlasenAuftrag(tester, a.ziel);
              }
              expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
              await tester.pump(lobDauer);
            }

            await tester.pump(const Duration(milliseconds: 300));
            expect(find.byType(RundenEndeScreen), findsOneWidget);
            expect(find.text('Runde geschafft!'), findsOneWidget);
            await marktFertig(tester);

            erwarteKopfleiste(
              tester,
              wo: 'Home nach 1000-€-Markt-Runde',
              stufe: '4',
              sterne: 5,
              muenzen: ProgressState.startMuenzen + 7,
            );
            erwarteHomeKarten(
              tester,
              wo: 'Home nach 1000-€-Markt-Runde',
              puzzle: 0,
              schaetze: 0,
              markt: 1,
              urkunden: 0,
            );
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 2)),
        );
      }

      testWidgets(
        'AP9-22b (800x1280 dp): Übergang Klasse 3 → Klasse 4 im Spiel – '
        'nach Rundenabschluss steigt der Lernstand auf Stufe 4, und nach '
        '„Nochmal“ stehen dieselben neun Geldstücke bis 500 € im Schlitten '
        '(kein 1000-€-Schein)',
        (tester) async {
          // 15 richtige Antworten im Fenster der Klasse 3 (Issue 8: Aufstieg
          // erst nach 16 von 20): schon die erste richtige Antwort der
          // fehlerfreien Markt-Runde (5 Aufgaben) bringt 16 → Aufstieg in
          // Klasse 4; die Runde rechnet zu Ende in Klasse 3 (eingefroren).
          await starteMarktApp(
            tester,
            groesse: grossGeraet,
            marktSeed: 1,
            lernstand: const Lernstand(
              klasse: 3,
              fenster: <bool>[
                true, true, true, true, true, //
                true, true, true, true, true, //
                true, true, true, true, true,
              ],
            ),
          );
          await oeffneMarktMitBildern(tester);

          // Klasse 3: neun Stücke bis 500 €.
          expect(
            [for (final (w, _, _) in schlittenAmBildschirm(tester)) w],
            const <int>[1, 2, 5, 10, 20, 50, 100, 200, 500],
            reason: 'Der größte Schein in Klasse 3 ist der 500er',
          );
          expect(imMarkt(key('markt-schein-1000')), findsNothing);

          // Klasse-3-Runde fehlerfrei lösen.
          for (var nr = 1; nr <= MarktRunde.auftraegeZahlStandard; nr++) {
            final a = liesAuftragVomBildschirm(tester);
            if (a.mitKasse) {
              await legeGierigUeberSchlitten(tester, a.ziel);
              await tippeBezahlen(tester);
            } else {
              await tippeMarktBlasenAuftrag(tester, a.ziel);
            }
            expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
            await tester.pump(lobDauer);
          }

          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(RundenEndeScreen), findsOneWidget);

          // „Nochmal“ startet die neue Runde in der aufgestiegenen Klasse 4:
          // Die Beträge werden größer, die Geldstücke bleiben dieselben.
          await marktNochmal(tester);
          await ladeBilder(tester);
          expect(
            [for (final (w, _, _) in schlittenAmBildschirm(tester)) w],
            const <int>[1, 2, 5, 10, 20, 50, 100, 200, 500],
            reason: 'Auch in Klasse 4 ist der 500er der größte Schein',
          );
          expect(imMarkt(key('markt-schein-1000')), findsNothing);

          await tippeStueck(tester, 500);
          await tippeStueck(tester, 500);
          expect(
            tester.widget<Text>(imMarkt(find.byKey(MarktKeys.summe))).data,
            '1000 €',
          );
          await tester.tap(
            imMarkt(find.byKey(MarktKeys.zuruecklegen)).hitTestable(),
          );
          await tester.pump(const Duration(milliseconds: 80));

          // Auch diese Klasse-4-Runde sauber abschließen und auf dem Home
          // „Stufe 4“ prüfen.
          for (var nr = 1; nr <= MarktRunde.auftraegeZahlStandard; nr++) {
            final a = liesAuftragVomBildschirm(tester);
            if (a.mitKasse) {
              expect(a.ziel, lessThanOrEqualTo(obergrenzeKlasse4));
              final gelegt = await legeGierigUeberSchlitten(tester, a.ziel);
              expect(gelegt.geldTipps + 1, lessThanOrEqualTo(maxTipps));
              await tippeBezahlen(tester);
            } else {
              await tippeMarktBlasenAuftrag(tester, a.ziel);
            }
            expect(find.text(MarktTexte.lob).hitTestable(), findsOneWidget);
            await tester.pump(lobDauer);
          }

          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(RundenEndeScreen), findsOneWidget);
          await marktFertig(tester);
          erwarteKopfleiste(
            tester,
            wo: 'Home nach Aufstieg Klasse 3 → Klasse 4',
            stufe: '4',
            sterne: 10,
            muenzen: ProgressState.startMuenzen + 14,
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 2)),
      );
    },
  );
}
