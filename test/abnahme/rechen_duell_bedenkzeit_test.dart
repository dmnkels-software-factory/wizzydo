import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Issue #9 „Rechen-Duell: in höheren Stufen zu wenig Zeit –
/// Stufe 4 höchstens 5 Sekunden“).
///
/// Akzeptanzkriterien der Spezifikation:
/// 1. „`drachenVerzoegerung` in `lib/games/duell/runde.dart` liefert für
///    Stufe 1–4 und Liga 0–20 exakt `math.max(8.0, const [12.0, 12.0, 14.0,
///    18.0][stufe - 1] - liga)`.“
/// 2. „Die Bedenkzeit ist für Stufe 1–4 und Liga 0–20 nie unter 8 Sekunden
///    und nimmt bei gleicher Liga mit der Stufe nicht ab.“
/// 3. „Die README beschreibt die neue Formel; die alte Formel
///    (`max(3, 9 − Stufe − 0,5 × Liga)`) steht nicht mehr in der README.“
///
/// Die Kriterien 1 und 2 prüfen das ganze Raster Stufe 1–4 × Liga 0–20 direkt
/// an der Formel (die Liga-Werte 4–20 sind im Spiel nicht erreichbar, die
/// Spezifikation verlangt sie mit Marge; die Erwartung wird im Test unabhängig
/// vom Code aufgeschrieben). Dazu spielen zwei Abläufe die Änderung so durch,
/// wie ein Kind sie erlebt: App starten, auf dem Home die Karte „Rechen-Duell“
/// antippen, nicht tippen und zusehen, wie lange Funki (Grafik `drache_denkt`,
/// Denk-Blase) nachdenkt, bevor er antwortet – in Klasse 1/Holz-Liga (12 s)
/// und in Klasse 4/Gold-Liga (15 s, Aufgaben wie „340 × 7“). Gemessen wird
/// ausschließlich am Sichtbaren (Funkis Grafik und Blase, Spruch-Band,
/// Sterne), in feinen 100-ms-Schritten (ein Sprung über 2 s gilt im Duell als
/// Zeitsprung und tickt nicht).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den gespeicherten Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Grundwerte der Spezifikation je Stufe 1–4 – unabhängig vom Code
  /// aufgeschrieben, damit ein Mitwandern der Formel auffällt.
  const grundwerte = <double>[12, 12, 14, 18];
  const stufen = <int>[1, 2, 3, 4];

  /// Liga-Bereich der Spezifikation: 0–20 (Annahme: realistische Werte mit
  /// Marge; im Spiel sind nur die Indizes 0–3 erreichbar).
  const ligaBereich = 21;

  /// Erwartung laut Spezifikation: `max(8 s, Grundwert[Stufe − 1] − Liga)`.
  double erwartet(int stufe, int liga) =>
      math.max(8.0, grundwerte[stufe - 1] - liga);

  /// Bisherige Formel (N12): `max(3, 9 − Stufe − 0,5 × Liga)` – nur für den
  /// Vergleich „länger als bisher“.
  double bisher(int stufe, int liga) => math.max(3.0, 9 - stufe - 0.5 * liga);

  double bedenkzeit(int stufe, int liga) =>
      DuellRunde.drachenVerzoegerung(klasse: stufe, ligaIndex: liga);

  // ---- Kriterium 1: exakte Formel ------------------------------------------

  group(
    'AP1-1 (Issue 9) drachenVerzoegerung liefert für Stufe 1–4 und Liga 0–20 '
    'exakt max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)',
    () {
      test('Raster Stufe 1–4 × Liga 0–20: exakter Wert', () {
        for (final stufe in stufen) {
          for (var liga = 0; liga < ligaBereich; liga++) {
            expect(
              bedenkzeit(stufe, liga),
              erwartet(stufe, liga),
              reason: 'Stufe $stufe, Liga $liga',
            );
          }
        }
      });

      test('Stützwerte als Literale (Liga 0, 3, 4, 10, 20) – unabhängig von '
          'der Formel im Code', () {
        // Liga 0 (Holz-Liga): die vier Grundwerte.
        expect(bedenkzeit(1, 0), 12.0);
        expect(bedenkzeit(2, 0), 12.0);
        expect(bedenkzeit(3, 0), 14.0);
        expect(
          bedenkzeit(4, 0),
          18.0,
          reason: 'Stufe 4 (Aufgaben wie „340 × 7“) denkt am längsten',
        );
        // Gold-Liga (Index 3): 9/9/11/15 – Funkis kürzeste Zeit im Spiel.
        expect(bedenkzeit(1, 3), 9.0);
        expect(bedenkzeit(2, 3), 9.0);
        expect(bedenkzeit(3, 3), 11.0);
        expect(bedenkzeit(4, 3), 15.0);
        // Liga 4: Stufe 1 und 2 am Boden 8, Stufe 3 bei 10, Stufe 4 bei 14.
        expect(bedenkzeit(1, 4), 8.0);
        expect(bedenkzeit(2, 4), 8.0);
        expect(bedenkzeit(3, 4), 10.0);
        expect(bedenkzeit(4, 4), 14.0);
        // Liga 10 und 20: alle Stufen am Boden 8.
        for (final stufe in stufen) {
          for (final liga in const [10, 20]) {
            expect(
              bedenkzeit(stufe, liga),
              8.0,
              reason: 'Stufe $stufe, Liga $liga',
            );
          }
        }
      });

      test(
        'Der Liga-Index wird direkt abgezogen (nicht mit 0,5 multipliziert)',
        () {
          // Mit 0,5 × Liga wäre Stufe 1/Liga 1 bei 8,5 und Stufe 4/Liga 1 bei
          // 17,5 – die Spezifikation verlangt 11 bzw. 17.
          expect(bedenkzeit(1, 1), 11.0);
          expect(bedenkzeit(1, 2), 10.0);
          expect(bedenkzeit(4, 1), 17.0);
          expect(bedenkzeit(4, 2), 16.0);
        },
      );
    },
  );

  // ---- Kriterium 2: nie unter 8 s, mit der Stufe nie kürzer ----------------

  group(
    'AP1-2 (Issue 9) Die Bedenkzeit ist für Stufe 1–4 und Liga 0–20 nie unter '
    '8 Sekunden und nimmt bei gleicher Liga mit der Stufe nicht ab',
    () {
      test('Raster: nie unter 8 Sekunden', () {
        for (final stufe in stufen) {
          for (var liga = 0; liga < ligaBereich; liga++) {
            expect(
              bedenkzeit(stufe, liga),
              greaterThanOrEqualTo(8.0),
              reason: 'Stufe $stufe, Liga $liga',
            );
          }
        }
      });

      test('Raster: bei gleicher Liga mit der Stufe nicht abnehmend '
          '(12, 12, 14, 18)', () {
        for (var liga = 0; liga < ligaBereich; liga++) {
          for (var i = 1; i < stufen.length; i++) {
            expect(
              bedenkzeit(stufen[i], liga),
              greaterThanOrEqualTo(bedenkzeit(stufen[i - 1], liga)),
              reason:
                  'Liga $liga: Stufe ${stufen[i]} denkt mindestens so lang '
                  'wie Stufe ${stufen[i - 1]}',
            );
          }
        }
      });

      test('Überall länger als bisher – vor allem in den höheren Stufen '
          '(„in höheren Stufen zu wenig Zeit“)', () {
        for (final stufe in stufen) {
          for (var liga = 0; liga < ligaBereich; liga++) {
            expect(
              bedenkzeit(stufe, liga),
              greaterThan(bisher(stufe, liga)),
              reason: 'Stufe $stufe, Liga $liga',
            );
          }
        }
        // Die Beispiele des Issues: Stufe 4 hatte 5 s (Holz-Liga) bzw. 3,5 s
        // (Gold-Liga) – jetzt 18 bzw. 15 s.
        expect(bisher(4, 0), 5.0);
        expect(bedenkzeit(4, 0), 18.0);
        expect(bisher(4, 3), 3.5);
        expect(bedenkzeit(4, 3), 15.0);
      });
    },
  );

  // ---- Kriterium 3: README ----------------------------------------------------

  group(
    'AP1-3 (Issue 9) Die README beschreibt die neue Formel; die alte Formel '
    '(max(3, 9 − Stufe − 0,5 × Liga)) steht nicht mehr in der README',
    () {
      test('README nennt die neue Formel: Grundwerte 12/12/14/18 je Stufe 1–4, '
          'Liga-Index abgezogen, nie unter 8 Sekunden', () {
        final readme = File('README.md').readAsStringSync();
        final standIndex = readme.indexOf(
          '## Stand – umgesetzte Arbeitspakete',
        );
        expect(standIndex, greaterThan(0));
        // Der aktuelle Hauptteil der README (vor dem Änderungsprotokoll).
        final hauptteil = readme.substring(0, standIndex);

        expect(
          hauptteil,
          contains('12, 12, 14 bzw. 18 Sekunden in Stufe 1–4'),
          reason: 'README muss die vier Grundwerte je Stufe nennen',
        );
        expect(
          hauptteil,
          allOf(contains('Liga-Index'), contains('nie unter 8 Sekunden')),
          reason: 'README muss den Liga-Abzug und den 8-Sekunden-Boden nennen',
        );
        expect(
          hauptteil,
          allOf(
            contains('`drachenVerzoegerung`'),
            contains('[12, 12, 14, 18]'),
            contains('max(8 s, [12, 12, 14, 18]'),
          ),
          reason:
              'README muss die Formel in der Schreibweise der Spezifikation '
              'nennen (Beschreibung und Projektstruktur)',
        );
      });

      test('Alte Formel steht in keiner Schreibweise mehr in der README', () {
        final readme = File('README.md').readAsStringSync().toLowerCase();
        for (final alt in const <String>[
          // „max(3, 9 − Stufe − 0,5 × Liga)“ und Varianten der Schreibweise
          'max(3, 9',
          'max(3 s, 9',
          'max(3 s,',
          '9 − stufe',
          '9 - stufe',
          '9 − klasse',
          '9 - klasse',
          '0,5 × liga',
          '0,5 * liga',
          '0.5 × liga',
          '0.5 * liga',
          '− 0,5 ×',
          '- 0,5 ×',
          '− 0.5 ×',
          '- 0.5 ×',
          '− 0,5 *',
          '- 0,5 *',
          '− 0.5 *',
          '- 0.5 *',
        ]) {
          expect(
            readme,
            isNot(contains(alt)),
            reason: 'Alte Bedenkzeit-Formel („$alt“) steht noch in der README',
          );
        }
      });
    },
  );

  // ---- Am Bildschirm: Funkis Bedenkzeit im Duell -----------------------------

  group('AP1 (Issue 9) am Bildschirm: Funki denkt im Duell nie unter 8 s nach', () {
    const geraete = <(String, Size)>[
      ('600x960', kleinGeraet),
      ('800x1280', grossGeraet),
    ];

    /// Lässt [dauer] in feinen Frame-Schritten von 100 ms verstreichen (kein
    /// Zeitsprung über 2 s).
    Future<void> lasseZeitVergehen(WidgetTester tester, Duration dauer) async {
      var restMs = dauer.inMilliseconds;
      const schrittMs = 100;
      while (restMs > 0) {
        final jetzt = restMs < schrittMs ? restMs : schrittMs;
        await tester.pump(Duration(milliseconds: jetzt));
        restMs -= jetzt;
      }
    }

    /// Pumpt in 100-ms-Schritten, bis Funkis Antwort-Blase (`duell-drache-wahl`)
    /// sichtbar ist, und gibt die verstrichene Dauer zurück; nach
    /// [hoechstens] schlägt der Test fehl.
    Future<Duration> missZeitBisFunkiAntwortet(
      WidgetTester tester, {
      required Duration hoechstens,
    }) async {
      var verstrichenMs = 0;
      const schrittMs = 100;
      while (imDuell(find.byKey(DuellKeys.dracheWahl)).evaluate().isEmpty) {
        if (verstrichenMs >= hoechstens.inMilliseconds) {
          fail(
            'Funki hat auch nach ${hoechstens.inSeconds} s nicht '
            'geantwortet.',
          );
        }
        await tester.pump(const Duration(milliseconds: schrittMs));
        verstrichenMs += schrittMs;
      }
      return Duration(milliseconds: verstrichenMs);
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

    /// Startet die echte App-Wurzel (800×1280 bzw. 600×960 dp) mit festem
    /// Duell-Seed und – optional – vorbelegtem Fortschritt; der Home-Screen
    /// ist sichtbar.
    Future<void> starteApp(
      WidgetTester tester,
      Size groesse, {
      ProgressController? controller,
    }) async {
      stelleGroesseEin(tester, groesse);
      await tester.pumpWidget(
        LernolinoApp(
          key: UniqueKey(),
          progressController: controller,
          schatzSeed: spielSeed,
          marktSeed: spielSeed,
          duellSeed: spielSeed,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      erwarteHomeScreen(tester);
    }

    /// Prüft am Sichtbaren, dass Funki noch überlegt: Denk-Grafik, Denk-Blase,
    /// keine Antwort-Blase, die Aufgabe steht noch, kein Stern für Funki.
    void erwarteFunkiDenktNoch(
      WidgetTester tester, {
      required String zeitpunkt,
      required String aufgabe,
    }) {
      expect(
        imDuell(find.byKey(DuellKeys.dracheWahl)),
        findsNothing,
        reason: '$zeitpunkt: Funki darf noch nicht geantwortet haben',
      );
      expect(
        imDuell(find.byKey(DuellKeys.dracheDenkt)),
        findsOneWidget,
        reason: '$zeitpunkt: Funki überlegt noch',
      );
      expect(
        funkiGrafik(tester),
        BilderbuchAssets.dracheDenkt,
        reason: '$zeitpunkt: Funkis Grafik ist drache_denkt',
      );
      expect(
        duellSpruchVon(tester),
        aufgabe,
        reason: '$zeitpunkt: dieselbe Aufgabe steht weiter auf dem Band',
      );
      expect(
        duellSterne(tester, DuellKeys.dracheSterne),
        0,
        reason: '$zeitpunkt: Funki hat noch keinen Stern',
      );
      expect(
        duellSterne(tester, DuellKeys.kindSterne),
        0,
        reason: '$zeitpunkt: das Kind hat nicht getippt',
      );
    }

    /// Spielt den Ablauf wie ein Kind, das nur zuschaut: App starten, das
    /// Duell öffnen, nicht tippen. Nach 8,0 s denkt Funki noch; er antwortet
    /// erst nach seiner Bedenkzeit aus der Formel ([stufe], [ligaIndex]).
    Future<void> zuschauenUndBedenkzeitMessen(
      WidgetTester tester, {
      required Size groesse,
      required ProgressController? controller,
      required String ligaName,
      required int stufe,
      required int ligaIndex,
      required int antwortBlasen,
      required String fotoName,
    }) async {
      final erwartetDur = Duration(
        milliseconds: (erwartet(stufe, ligaIndex) * 1000).round(),
      );
      await starteApp(tester, groesse, controller: controller);
      await oeffneDuell(tester);
      final aufgabe = duellSpruchVon(tester);
      expect(
        find.descendant(of: duellLigaBand(), matching: find.text(ligaName)),
        findsOneWidget,
        reason: 'Das Duell läuft in der $ligaName',
      );
      expect(
        blasen(tester),
        hasLength(antwortBlasen),
        reason: 'Stufe $stufe zeigt $antwortBlasen Antwort-Blasen',
      );
      erwarteFunkiDenktNoch(tester, zeitpunkt: 'Zu Beginn', aufgabe: aufgabe);

      // 8,0 s lang nicht tippen: Funki denkt weiter (bisher tippte er in
      // Stufe 4/Gold-Liga schon nach 3,5 s, in Stufe 1 nach 8 s).
      await lasseZeitVergehen(tester, const Duration(seconds: 8));
      erwarteFunkiDenktNoch(
        tester,
        zeitpunkt: '8,0 s nach dem Stellen der Aufgabe',
        aufgabe: aufgabe,
      );
      if (groesse == grossGeraet) await foto(tester, fotoName);

      // Funki antwortet nach seiner Bedenkzeit (abzüglich des Öffnen-Übergangs,
      // der schon vor der Messung tickte) – gemessen vom Ende des Öffnens.
      final rest = await missZeitBisFunkiAntwortet(
        tester,
        hoechstens: erwartetDur,
      );
      final gemessen = const Duration(seconds: 8) + rest;
      expect(
        gemessen,
        greaterThanOrEqualTo(erwartetDur - const Duration(seconds: 2)),
        reason:
            'Funki antwortet erst nach knapp ${erwartetDur.inSeconds} s '
            '(Stufe $stufe, $ligaName) – gemessen: $gemessen',
      );
      expect(
        gemessen,
        lessThanOrEqualTo(erwartetDur),
        reason:
            'Funki antwortet spätestens nach ${erwartetDur.inSeconds} s '
            '(Stufe $stufe, $ligaName) – gemessen: $gemessen',
      );
      expect(
        imDuell(find.byKey(DuellKeys.dracheWahl)),
        findsOneWidget,
        reason: 'Nach der Bedenkzeit zeigt Funki seine Antwort-Blase',
      );
      expect(
        funkiBlase(tester),
        matches(RegExp(r'^(Ich hab’s!|Hmm … vielleicht)\s\d+[?!]?$')),
        reason: 'Funkis Blase nennt eine Zahl (Treffer oder Murmeln)',
      );
      if (groesse == grossGeraet) await foto(tester, '$fotoName-antwort');

      // Das Duell läuft weiter; der Zuschauer verlässt es über „Zurück“.
      expect(duellRundenEnde(), findsNothing, reason: 'Das Duell läuft noch');
      await duellZurueckLaufend(tester);
      expect(tester.takeException(), isNull);
    }

    ProgressController goldStand() {
      final c = ProgressController(
        initialState: const ProgressState(
          duellLiga: 3,
          duellUrkunden: 3,
          lernstand: Lernstand(klasse: 4),
        ),
      );
      addTearDown(c.dispose);
      return c;
    }

    for (final (name, groesse) in geraete) {
      testWidgets(
        'AP1-Ablauf ($name dp): App starten → Rechen-Duell (Klasse 1, '
        'Holz-Liga) → '
        'nicht tippen: Funki denkt nach 8 s noch → Antwort nach 12 s → Blase '
        'zeigt Treffer oder Murmeln → zurück zum Home',
        (tester) async {
          await zuschauenUndBedenkzeitMessen(
            tester,
            groesse: groesse,
            controller: null,
            ligaName: 'Holz-Liga',
            stufe: 1,
            ligaIndex: 0,
            antwortBlasen: 3,
            fotoName: 'issue9-ap1-duell-funki-denkt-klasse1-holz',
          );
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );

      testWidgets('AP1-Ablauf ($name dp): App starten (Klasse 4, Gold-Liga) → '
          'Rechen-Duell → '
          'nicht tippen: Funki denkt nach 8 s noch → Antwort nach 15 s → Blase '
          'zeigt Treffer oder Murmeln → zurück zum Home', (tester) async {
        await zuschauenUndBedenkzeitMessen(
          tester,
          groesse: groesse,
          controller: goldStand(),
          ligaName: 'Gold-Liga',
          stufe: 4,
          ligaIndex: 3,
          antwortBlasen: 4,
          fotoName: 'issue9-ap1-duell-funki-denkt-klasse4-gold',
        );
      }, timeout: const Timeout(Duration(minutes: 3)));
    }
  });
}
