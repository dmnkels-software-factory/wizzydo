import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/kasse.dart';
import 'package:lernolino/ui/screens/market/geld_schlitten.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// Geld-Schlitten des Mathe-Markts (Entwurf 06_mathe_markt): Der Nennwert
/// steigt wie im Entwurf – oben die kleine, unten die große Reihe, in der
/// Reihe von links nach rechts aufsteigend (Klasse 1: 1/2/5 € über
/// 10/20/50 €). Regression zum Review von PR #32: vorher lag das große Geld
/// links (50/20/10 € über 5/2/1 €).
void main() {
  /// Die Stücke der Kasse [klasse] in gemischter Reihenfolge, wie sie ein
  /// Aufrufer beliebig übergeben kann.
  List<GeldStueck> stuecke(int klasse) {
    final kasse = Kasse.fuerKlasse(klasse);
    return <GeldStueck>[
      for (final wert in <int>[
        20,
        1,
        50,
        5,
        2,
        10,
        if (klasse >= 3) ...<int>[200, 100, 500],
      ])
        kasse.geldStuecke.firstWhere((s) => s.wert == wert),
    ];
  }

  group('GeldSchlitten.aufReihen', () {
    test('Klasse 1: oben 1/2/5 €, unten 10/20/50 € – je Reihe aufsteigend', () {
      final reihen = GeldSchlitten.aufReihen(stuecke(1));
      expect(
        reihen.map((r) => r.map((s) => s.wert).toList()).toList(),
        <List<int>>[
          <int>[1, 2, 5],
          <int>[10, 20, 50],
        ],
      );
    });

    test('Klasse 3: fünf Stücke je Reihe, Münzen zuerst, großes Geld unten', () {
      final reihen = GeldSchlitten.aufReihen(stuecke(3));
      expect(reihen, hasLength(2), reason: 'neun Stücke in zwei Reihen');
      expect(
        reihen.map((r) => r.map((s) => s.wert).toList()).toList(),
        <List<int>>[
          <int>[1, 2, 5, 10, 20],
          <int>[50, 100, 200, 500],
        ],
      );
    });

    test('Klasse 4: dieselben neun Stücke wie Klasse 3, kein 1000-€-Schein (Issue #111)', () {
      final reihen = GeldSchlitten.aufReihen(stuecke(4));
      expect(reihen, hasLength(2), reason: 'neun Stücke in zwei Reihen');
      expect(
        reihen.map((r) => r.map((s) => s.wert).toList()).toList(),
        <List<int>>[
          <int>[1, 2, 5, 10, 20],
          <int>[50, 100, 200, 500],
        ],
      );
    });

    test('verändert die übergebene Liste nicht', () {
      final originale = stuecke(1);
      final kopie = List<GeldStueck>.of(originale);
      GeldSchlitten.aufReihen(originale);
      expect(originale, orderedEquals(kopie));
    });
  });

  for (final (name, groesse) in <(String, Size)>[
    ('600x960', const Size(600, 960)),
    ('800x1280', const Size(800, 1280)),
  ]) {
    testWidgets('Schlitten zeigt Klasse 1 wie im Entwurf: 1/2/5 € über 10/20/50 € ($name dp)', (
      tester,
    ) async {
      tester.view.physicalSize = groesse;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final skala = BilderbuchSkala.fuer(groesse);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: Scaffold(
            body: BilderbuchSkala(
              faktor: skala,
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: BilderbuchMasse.marktKnopfAussen * skala,
                  ),
                  child: GeldSchlitten(
                    stuecke: stuecke(1),
                    onHinlegen: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      Rect rect(int wert) =>
          tester.getRect(find.byKey(MarktKeys.stueck(Kasse.fuerKlasse(1).geldStuecke.firstWhere((s) => s.wert == wert))));

      // Zwei Reihen: Münzen (1/2/5 €) oben, Scheine (10/20/50 €) unten.
      for (final wert in <int>[1, 2, 5]) {
        for (final unten in <int>[10, 20, 50]) {
          expect(rect(wert).bottom, lessThanOrEqualTo(rect(unten).top), reason: '$wert € liegt über $unten €');
        }
      }
      // In jeder Reihe steigt der Nennwert von links nach rechts.
      for (final reihe in <List<int>>[
        <int>[1, 2, 5],
        <int>[10, 20, 50],
      ]) {
        for (var i = 1; i < reihe.length; i++) {
          expect(rect(reihe[i - 1]).right, lessThanOrEqualTo(rect(reihe[i]).left), reason: '${reihe[i - 1]} € links von ${reihe[i]} €');
          expect((rect(reihe[i - 1]).center.dy - rect(reihe[i]).center.dy).abs(), lessThanOrEqualTo(1), reason: '${reihe[i - 1]} € und ${reihe[i]} € in einer Reihe');
        }
      }
      // Touch-Flächen bleiben mindestens 72 × 72 dp.
      for (final wert in <int>[1, 2, 5, 10, 20, 50]) {
        expect(rect(wert).width, greaterThanOrEqualTo(72), reason: '$wert € breit');
        expect(rect(wert).height, greaterThanOrEqualTo(72), reason: '$wert € hoch');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('Schlitten zeigt Klasse 4 bis 500 € in zwei Reihen, alle ≥ 72 dp ($name dp)', (
      tester,
    ) async {
      tester.view.physicalSize = groesse;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final skala = BilderbuchSkala.fuer(groesse);
      GeldStueck? getippt;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: Scaffold(
            body: BilderbuchSkala(
              faktor: skala,
              child: Align(
                alignment: Alignment.topCenter,
                child: GeldSchlitten(
                  stuecke: stuecke(4),
                  onHinlegen: (s) => getippt = s,
                ),
              ),
            ),
          ),
        ),
      );

      final kasse4 = Kasse.fuerKlasse(4);
      Rect rect(int wert) => tester.getRect(
        find.byKey(MarktKeys.stueck(kasse4.geldStuecke.firstWhere((s) => s.wert == wert))),
      );

      for (final oben in <int>[1, 2, 5, 10, 20]) {
        for (final unten in <int>[50, 100, 200, 500]) {
          expect(rect(oben).bottom, lessThanOrEqualTo(rect(unten).top), reason: '$oben € über $unten €');
        }
      }
      for (final reihe in <List<int>>[
        <int>[1, 2, 5, 10, 20],
        <int>[50, 100, 200, 500],
      ]) {
        for (var i = 1; i < reihe.length; i++) {
          expect(rect(reihe[i - 1]).right, lessThanOrEqualTo(rect(reihe[i]).left));
          expect((rect(reihe[i - 1]).center.dy - rect(reihe[i]).center.dy).abs(), lessThanOrEqualTo(1));
        }
      }
      for (final s in kasse4.geldStuecke) {
        final r = rect(s.wert);
        expect(r.width, greaterThanOrEqualTo(72), reason: '${s.wert} € breit');
        expect(r.height, greaterThanOrEqualTo(72), reason: '${s.wert} € hoch');
        expect(r.left, greaterThanOrEqualTo(0), reason: '${s.wert} € links im Bild');
        expect(r.right, lessThanOrEqualTo(groesse.width + 0.5), reason: '${s.wert} € rechts im Bild');
      }

      // Der größte Schein ist der 500er; er ist antippbar und meldet 500 €.
      expect(find.byKey(const ValueKey<String>('markt-schein-1000')), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('markt-schein-500')));
      expect(getippt?.wert, 500);
      expect(getippt?.istSchein, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
