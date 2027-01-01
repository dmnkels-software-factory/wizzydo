import 'dart:math' as math;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/duell_screen.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_frage_block.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';

/// Geseedeter Rng wie im Golden-Vergleich der Verlust-Darstellung: Die
/// Aufgaben hängen allein vom [seed] ab (der Generator zieht nur `nextInt`),
/// der Treffer-Wurf des Drachen (`nextDouble`) vom festen [treffer]-Wert –
/// `0.0` trifft in jeder Liga (Holz-Liga: Quote 0,35).
class _SeedRng implements math.Random {
  _SeedRng(this.seed, {required this.treffer}) : _inner = math.Random(seed);

  final int seed;
  final double treffer;
  final math.Random _inner;

  @override
  double nextDouble() => treffer;

  @override
  int nextInt(int max) => _inner.nextInt(max);

  @override
  bool nextBool() => _inner.nextBool();
}

/// Rechen-Duell: Holt Funki den Punkt, steht im Band der Trost
/// „Funki war schneller! Gleich klappt’s.“ statt des Lobs; bei richtiger
/// Antwort des Kindes bleibt „Super! Weiter geht’s!“.
///
/// Fall a) Holt der Drache den Punkt, steht dort ein eigener, freundlicher
///        Text ohne Lob – die Zeit des Drachen läuft deterministisch ab
///        (Treffer erzwungen).
/// Fall b) Bei richtiger Antwort bleibt das Lob.
///
/// Beide Fälle auf beiden Zielgrößen (800 × 1280 und 600 × 960 dp) über den
/// echten [DuellScreen] mit geladenen Schriften; dazu ein Bildschirmfoto
/// nach `build/abnahme-bilder/` (kein Prüfkriterium – für die Sichtprüfung,
/// dass der längere Text vollständig im Band steht).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(ladeBilderbuchSchriften);

  const kleinGeraet = Size(600, 960);
  const grossGeraet = Size(800, 1280);
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Funkis Bedenkzeit im Duell dieser Tests (Klasse 1, Holz-Liga) in ganzen
  /// Sekunden – über die Formel abgelesen statt fest eingeschrieben, seit
  /// Issue 9 AP1 (`max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)`): 12 s,
  /// vorher 8 s. Puffer der Warteschleife: 4 s.
  final funkiSekunden = DuellRunde.drachenVerzoegerung(
    klasse: 1,
    ligaIndex: 0,
  ).round();

  /// Pumpt einen frischen Duell-Screen für ein Duell mit festem [seed] und
  /// erzwungenem Drachen-Treffer (wie im Golden `duell_rundenverlust`).
  Future<DuellRunde> pumpeDuell(WidgetTester tester, Size groesse) async {
    tester.view.physicalSize = groesse;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final controller = ProgressController();
    addTearDown(controller.dispose);
    final duell = DuellRunde(
      klasse: 1,
      ligaIndex: 0,
      rng: _SeedRng(23, treffer: 0.0),
      antwortMelder: controller.erfasseMatheAntwort,
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Wizzydo',
        theme: AppTheme.bilderbuch,
        home: audioBereich(
          tester,
          ProgressScope(
            controller: controller,
            child: DuellScreen(runde: duell),
          ),
        ),
      ),
    );
    await dekodiereBilder(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return duell;
  }

  /// Lässt die Zeit des Drachen in 1-s-Schritten ablaufen (kein Zeitsprung
  /// über `DuellScreen.zeitsprungSchwelle`), bis er getippt hat.
  Future<void> funkiTipptNachZeitablauf(
    WidgetTester tester,
    DuellRunde duell,
  ) async {
    var sekunden = 0;
    while (duell.phase == DuellPhase.frage) {
      await tester.pump(const Duration(seconds: 1));
      if (++sekunden > funkiSekunden + 4) {
        fail('Funki tippt auch nach $sekunden s nicht an.');
      }
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Finder band() => find.byKey(DuellKeys.lob);
  Finder spruchBand() => find.byKey(DuellKeys.spruch);
  Finder trostBand() => find.byKey(DuellKeys.funkiSchneller);
  Finder trostText() => find.text(DuellTexte.funkiSchneller);
  Finder lobText() => find.text(DuellTexte.lob);

  /// Der gerenderte Text liegt vollständig im Band (nicht abgeschnitten,
  /// läuft nicht aus dem Band heraus).
  void erwarteTextImBand(
    WidgetTester tester,
    Finder text, {
    required String was,
  }) {
    final textRect = tester.getRect(text);
    final bandRect = tester.getRect(band());
    expect(
      textRect.left,
      greaterThanOrEqualTo(bandRect.left),
      reason: '$was beginnt im Band: $textRect in $bandRect',
    );
    expect(
      textRect.right,
      lessThanOrEqualTo(bandRect.right),
      reason: '$was endet im Band: $textRect in $bandRect',
    );
    expect(
      textRect.top,
      greaterThanOrEqualTo(bandRect.top),
      reason: '$was beginnt im Band: $textRect in $bandRect',
    );
    expect(
      textRect.bottom,
      lessThanOrEqualTo(bandRect.bottom),
      reason: '$was endet im Band: $textRect in $bandRect',
    );
    // Der Text ist sichtbar (nicht auf Null geschrumpft): mindestens die
    // Höhe einer einzeiligen Fredoka-Zeile in halber Lob-Größe.
    final skala = BilderbuchSkala.of(tester.element(text));
    expect(
      textRect.height,
      greaterThanOrEqualTo(BilderbuchSchrift.lob.fontSize! * skala * 0.5),
      reason: '$was ist lesbar (Höhe ${textRect.height})',
    );
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(WidgetTester tester, String name) async {
    await dekodiereBilder(tester);
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  group('DuellTexte.funkiSchneller', () {
    test('lautet exakt „Funki war schneller! Gleich klappt’s.“ mit typographischem '
        'Apostroph', () {
      expect(
        DuellTexte.funkiSchneller,
        'Funki war schneller! Gleich klappt’s.',
      );
      expect(
        DuellTexte.funkiSchneller,
        contains('\u2019'),
        reason: 'Apostroph wie im Lob („Super! Weiter geht’s!“)',
      );
      expect(
        DuellTexte.funkiSchneller,
        isNot(contains("'")),
        reason: 'kein gerader Apostroph',
      );
      expect(DuellTexte.funkiSchneller, isNot(DuellTexte.lob));
      expect(
        DuellTexte.funkiSchneller.toLowerCase(),
        isNot(contains('super')),
        reason: 'kein Lob im Trost',
      );
    });
  });

  for (final (name, groesse) in geraete) {
    final skala = BilderbuchSkala.fuer(groesse);

    testWidgets(
      'a) Drachenzeit läuft ab (Treffer erzwungen) → Band zeigt „Funki war '
      'schneller! Gleich klappt’s.“, kein Lob ($name dp)',
      (tester) async {
        final duell = await pumpeDuell(tester, groesse);
        expect(duell.phase, DuellPhase.frage);
        expect(
          spruchBand(),
          findsOneWidget,
          reason: 'Vorher steht die Aufgabe',
        );

        await funkiTipptNachZeitablauf(tester, duell);
        expect(
          duell.phase,
          DuellPhase.drache,
          reason: 'Funki hat den Stern geholt',
        );
        expect(duell.dracheSterne, 1);
        expect(duell.kindSterne, 0);

        // Das Band steht wie bisher an Stelle des Spruch-Bands (gleicher Key,
        // gleiche Höhe – nichts springt) …
        expect(
          band().hitTestable(),
          findsOneWidget,
          reason: 'Das Band steht statt des Spruch-Bands (duell-lob)',
        );
        expect(spruchBand(), findsNothing);
        expect(
          tester.getRect(band()).height,
          closeTo(132 * skala, 1),
          reason: 'Band so hoch wie das Spruch-Band',
        );
        expect(
          find.ancestor(of: band(), matching: find.byType(LobBand)),
          findsOneWidget,
          reason: 'Dieselbe Pille wie das Lob-Band',
        );
        // … zeigt aber den Trost-Text statt des Lobs.
        expect(
          trostBand(),
          findsOneWidget,
          reason: 'Der Trost-Zustand trägt seinen eigenen Key (duell-funki-schneller)',
        );
        expect(
          trostText().hitTestable(),
          findsOneWidget,
          reason: '„Funki war schneller! Gleich klappt’s.“ ist zu lesen',
        );
        expect(
          lobText(),
          findsNothing,
          reason: 'Kein „Super! Weiter geht’s!“, wenn Funki den Punkt holt',
        );
        expect(
          find.descendant(of: band(), matching: trostText()),
          findsOneWidget,
          reason: 'Der Trost-Text steht im Band',
        );
        erwarteTextImBand(tester, trostText(), was: 'Der Trost-Text');
        // Der Text steht in der unveränderten Lob-Schrift (Fredoka 700/52,
        // skaliert) – nur der Inhalt wechselt.
        final stil = DefaultTextStyle.of(tester.element(trostText())).style
            .merge(tester.widget<Text>(trostText()).style);
        expect(stil.fontFamily, 'Fredoka');
        expect(stil.fontWeight, FontWeight.w700);
        expect(stil.fontSize, closeTo(52 * skala, 0.6));
        expect(stil.color, BilderbuchFarben.lilaDunkel);
        // Semantik und Vorlese-Meldung nennen den Trost, nicht das Lob.
        expect(
          find.ancestor(
            of: band(),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  w.properties.label == DuellTexte.funkiSchneller,
            ),
          ),
          findsOneWidget,
          reason: 'Die Semantik des Bands nennt den Trost-Text',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'Trost-Zustand ohne Überlauf',
        );
        await bildschirmfoto(tester, 'duell-funki-punkt-trost-$name');
      },
    );

    testWidgets(
      'b) Richtige Antwort des Kindes → Lob „Super! Weiter geht’s!“ bleibt, '
      'kein Trost-Text ($name dp)',
      (tester) async {
        final duell = await pumpeDuell(tester, groesse);
        final frage = duell.aufgabe!;
        final richtigIndex = frage.optionen.indexOf(frage.antwort);
        expect(richtigIndex, greaterThanOrEqualTo(0));

        await tester.tap(find.byKey(DuellKeys.antwort(richtigIndex)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        expect(duell.phase, DuellPhase.erfolg);
        expect(duell.kindSterne, 1);
        expect(duell.dracheSterne, 0);
        expect(
          band().hitTestable(),
          findsOneWidget,
          reason: 'Das Lob-Band steht (duell-lob)',
        );
        expect(spruchBand(), findsNothing);
        expect(
          lobText().hitTestable(),
          findsOneWidget,
          reason: 'Bei richtiger Antwort bleibt das Lob',
        );
        expect(
          trostText(),
          findsNothing,
          reason: 'Kein Trost bei richtigem Treffer',
        );
        expect(
          trostBand(),
          findsNothing,
          reason: 'Der Trost-Key ist nur im Drachen-Punkt-Zustand im Baum',
        );
        expect(
          find.descendant(of: band(), matching: lobText()),
          findsOneWidget,
          reason: 'Das Lob steht im Band',
        );
        erwarteTextImBand(tester, lobText(), was: 'Das Lob');
        expect(
          tester.takeException(),
          isNull,
          reason: 'Lob-Zustand ohne Überlauf',
        );
        await bildschirmfoto(tester, 'duell-richtige-antwort-lob-$name');
      },
    );
  }
}
