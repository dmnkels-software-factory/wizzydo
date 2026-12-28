import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:lernolino/ui/widgets/skala.dart';
import 'package:material_ui/material_ui.dart';

/// Innenraum einer Stapel-Karte in der Waren-Reihe.
typedef Innenraum = ({
  double breite,
  double hoehe,
  double abstand,
  double kanteMax,
});

/// 800-Rahmen (Entwurf 06_mathe_markt): Karte 180 breit (150 × 1,2),
/// Bildfläche 150 hoch, Rand 4 – Zwischenraum 4, Äpfel höchstens 44.
const Innenraum innen800 = (
  breite: 172,
  hoehe: 142,
  abstand: 4,
  kanteMax: 44,
);

/// Dasselbe bei 600 × 960 (Faktor 0,75).
const Innenraum innen600 = (
  breite: 129,
  hoehe: 106.5,
  abstand: 3,
  kanteMax: 33,
);

/// Toleranz für Fließkomma-Vergleiche (dp).
const eps = 1e-6;

/// Stapel-Karten des Mathe-Markts (Stapel-Vergleich, Teilen): Das Raster der
/// Äpfel ([StapelRaster.planen]) passt immer in die Bildfläche der Karte –
/// bis neun Äpfel bleiben drei Reihen mit Kante 44 (800-Rahmen), ab zehn
/// wechselt das Raster auf vier Spalten mit kleinerer Kante statt hinter dem
/// Preisschild zu verschwinden (Konvention „Nichts darf überlaufen“;
/// Regression zur Abnahme AP6-3b).
void main() {
  group('StapelRaster.planen', () {
    StapelRaster planen(int n, Innenraum innen) => StapelRaster.planen(
      anzahl: n,
      breite: innen.breite,
      hoehe: innen.hoehe,
      abstand: innen.abstand,
      kanteMax: innen.kanteMax,
    );

    test('bis neun Äpfel: volle Kante 44, höchstens drei Spalten (wie bisher)', () {
      for (var n = 1; n <= 9; n++) {
        final r = planen(n, innen800);
        expect(r.kante, closeTo(44, eps), reason: '$n Äpfel: Kante');
        // Vier Äpfel liegen als 2 × 2 (regelmäßiger als 3 + 1), sonst in
        // vollen Reihen zu dreien.
        expect(r.spalten, n == 4 ? 2 : math.min(3, n), reason: '$n Äpfel: Spalten');
        expect(r.zeilen, (n / r.spalten).ceil(), reason: '$n Äpfel: Reihen');
      }
    });

    test('zehn bis zwölf Äpfel (800-Rahmen): vier Spalten, drei Reihen, Kante 40', () {
      // Vier Reihen à 44 bräuchten 188 dp – die Bildfläche hat 142.
      for (var n = 10; n <= 12; n++) {
        final r = planen(n, innen800);
        expect(r.spalten, 4, reason: '$n Äpfel: Spalten');
        expect(r.zeilen, 3, reason: '$n Äpfel: Reihen');
        expect(r.kante, closeTo(40, eps), reason: '$n Äpfel: Kante');
      }
    });

    test('zehn bis zwölf Äpfel (600 × 960): vier Spalten, drei Reihen, Kante 30', () {
      for (var n = 10; n <= 12; n++) {
        final r = planen(n, innen600);
        expect(r.spalten, 4, reason: '$n Äpfel: Spalten');
        expect(r.zeilen, 3, reason: '$n Äpfel: Reihen');
        expect(r.kante, closeTo(30, eps), reason: '$n Äpfel: Kante');
      }
    });

    test('regelmäßige Raster: größte Kante, wenigste Reihen, wenigste Spalten', () {
      // Spalten · 100 + Reihen als eine Zahl.
      int form(int n) => planen(n, innen800).spalten * 100 + planen(n, innen800).zeilen;

      expect(form(1), 101);
      expect(form(2), 201, reason: '2 nebeneinander');
      expect(form(3), 301, reason: '3 nebeneinander');
      expect(form(4), 202, reason: '2 × 2 statt 3 + 1');
      expect(form(5), 302, reason: '3 + 2');
      expect(form(6), 302, reason: '3 + 3');
      expect(form(7), 303, reason: '3 + 3 + 1');
      expect(form(8), 303, reason: '3 + 3 + 2');
      expect(form(9), 303, reason: '3 × 3');
    });

    test('jedes geplante Raster passt in Breite und Höhe', () {
      const raume = <Innenraum>[
        innen800,
        innen600,
        (breite: 80, hoehe: 60, abstand: 2, kanteMax: 44),
        (breite: 30, hoehe: 200, abstand: 1, kanteMax: 20),
        (breite: 200, hoehe: 30, abstand: 3, kanteMax: 44),
        (breite: 17.3, hoehe: 9.1, abstand: 0.7, kanteMax: 12),
      ];
      for (final innen in raume) {
        for (var n = 1; n <= 12; n++) {
          final r = planen(n, innen);
          final lage = '$n Äpfel in ${innen.breite} × ${innen.hoehe}: $r';
          expect(
            r.spalten * r.kante + (r.spalten - 1) * innen.abstand,
            lessThanOrEqualTo(innen.breite + eps),
            reason: 'Breite – $lage',
          );
          expect(
            r.zeilen * r.kante + (r.zeilen - 1) * innen.abstand,
            lessThanOrEqualTo(innen.hoehe + eps),
            reason: 'Höhe – $lage',
          );
          expect(
            r.kante,
            lessThanOrEqualTo(innen.kanteMax + eps),
            reason: 'Kante – $lage',
          );
          expect(r.kante, greaterThanOrEqualTo(0), reason: 'Kante nie negativ – $lage');
          // Genau so viele Reihen, wie die Spalten brauchen, und keine leere.
          expect(r.zeilen, (n / r.spalten).ceil(), reason: 'Reihen – $lage');
          expect(
            r.zeilen == 1 || (r.zeilen - 1) * r.spalten < n,
            isTrue,
            reason: 'Keine leere Reihe – $lage',
          );
        }
      }
    });

    test('ohne Platz wird die Kante 0, nie negativ', () {
      final r = planen(
        5,
        const (breite: 0, hoehe: 0, abstand: 4, kanteMax: 44),
      );
      expect(r.kante, 0);
      expect(r.zeilen, 1);
      expect(r.spalten, 5);
    });

    test('mindestens ein Apfel', () {
      expect(() => planen(0, innen800), throwsAssertionError);
    });
  });

  group('StapelKarte', () {
    const stapelKey = ValueKey<String>('stapel');

    /// Pumpt die Karte wie in der Waren-Reihe bei Vergleich/Teilen: Stelle
    /// 180 (800) bzw. 135 (600) breit, Bildfläche 150 bzw. 112,5 hoch.
    Future<void> pumpe(
      WidgetTester tester, {
      required int aepfel,
      required double faktor,
    }) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: Scaffold(
            body: BilderbuchSkala(
              faktor: faktor,
              child: Center(
                child: StapelKarte(
                  key: stapelKey,
                  zahl: aepfel,
                  aepfel: aepfel,
                  breite: 180 * faktor,
                  bildHoehe: 150 * faktor,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    /// Reihen der Äpfel (Anzahl je Oberkante, von oben nach unten).
    List<int> reihen(WidgetTester tester) {
      final jeReihe = <String, int>{};
      final aepfel = find.descendant(
        of: find.byKey(stapelKey),
        matching: find.byType(Image),
      );
      for (var i = 0; i < aepfel.evaluate().length; i++) {
        final oben = tester.getRect(aepfel.at(i)).top.toStringAsFixed(2);
        jeReihe[oben] = (jeReihe[oben] ?? 0) + 1;
      }
      return jeReihe.values.toList();
    }

    /// Konvention „Nichts darf überlaufen“ (wie die Abnahme AP6-3b): Jeder
    /// Apfel liegt zwischen der Oberkante der Karte und der Unterkante der
    /// Bildfläche (10 × Faktor über dem Preisschild), überlappt kein
    /// Preisschild und ragt nicht seitlich heraus; alle sind gleich groß.
    /// Rückgabe: Kante der Äpfel.
    double pruefeOhneUeberlauf(WidgetTester tester, double faktor) {
      final stapel = find.byKey(stapelKey);
      final karte = tester.getRect(stapel);
      final schild = tester.getRect(
        find.descendant(of: stapel, matching: find.byType(PreisSchild)),
      );
      final bildFlaecheUnten = schild.top - BilderbuchMasse.wareGap * faktor;
      final aepfel = find.descendant(of: stapel, matching: find.byType(Image));
      final kanten = <double>{};
      for (var i = 0; i < aepfel.evaluate().length; i++) {
        final r = tester.getRect(aepfel.at(i));
        kanten.add(r.width);
        final lage = 'Apfel $i: $r, Karte: $karte, Preisschild: $schild';
        expect(r.top, greaterThanOrEqualTo(karte.top - 0.5), reason: lage);
        expect(r.bottom, lessThanOrEqualTo(bildFlaecheUnten + 0.5), reason: lage);
        expect(r.overlaps(schild), isFalse, reason: lage);
        expect(r.left, greaterThanOrEqualTo(karte.left - 0.5), reason: lage);
        expect(r.right, lessThanOrEqualTo(karte.right + 0.5), reason: lage);
      }
      expect(kanten, hasLength(1), reason: 'Alle Äpfel gleich groß: $kanten');
      expect(tester.takeException(), isNull, reason: 'Kein Layout-Überlauf');
      return kanten.single;
    }

    testWidgets('zwölf Äpfel (800-Rahmen): 4 × 3 mit Kante 40, alles in der Karte', (
      tester,
    ) async {
      await pumpe(tester, aepfel: 12, faktor: 1);
      expect(
        find.descendant(of: find.byKey(stapelKey), matching: find.byType(Image)),
        findsNWidgets(12),
      );
      expect(reihen(tester), [4, 4, 4]);
      expect(pruefeOhneUeberlauf(tester, 1), closeTo(40, eps));
    });

    testWidgets('zehn Äpfel (800-Rahmen): 4 + 4 + 2 mit Kante 40', (tester) async {
      await pumpe(tester, aepfel: 10, faktor: 1);
      expect(reihen(tester), [4, 4, 2]);
      expect(pruefeOhneUeberlauf(tester, 1), closeTo(40, eps));
    });

    testWidgets('neun Äpfel (800-Rahmen): 3 × 3 mit Kante 44 (unverändert)', (
      tester,
    ) async {
      await pumpe(tester, aepfel: 9, faktor: 1);
      expect(reihen(tester), [3, 3, 3]);
      expect(pruefeOhneUeberlauf(tester, 1), closeTo(44, eps));
    });

    testWidgets('zwölf Äpfel (600 × 960): 4 × 3 mit Kante 30, alles in der Karte', (
      tester,
    ) async {
      await pumpe(tester, aepfel: 12, faktor: 0.75);
      expect(reihen(tester), [4, 4, 4]);
      expect(pruefeOhneUeberlauf(tester, 0.75), closeTo(30, eps));
    });

    testWidgets('mehr als zwölf Äpfel: zwölf gezeigt, die Zahl auf dem Schild stimmt', (
      tester,
    ) async {
      await pumpe(tester, aepfel: 300, faktor: 1);
      expect(
        find.descendant(of: find.byKey(stapelKey), matching: find.byType(Image)),
        findsNWidgets(12),
      );
      expect(reihen(tester), [4, 4, 4]);
      expect(find.text('300'), findsOneWidget);
      pruefeOhneUeberlauf(tester, 1);
    });

    testWidgets('Wort-Karte (Tüten): kein Apfel, kein Raster, das Wort auf der Karte', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.bilderbuch,
          home: Scaffold(
            body: Center(
              child: StapelKarte(
                key: stapelKey,
                zahl: 3,
                aepfel: 0,
                wort: 'Tüten',
                breite: 180,
                bildHoehe: 150,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.descendant(of: find.byKey(stapelKey), matching: find.byType(Image)),
        findsNothing,
      );
      expect(find.text('Tüten'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
