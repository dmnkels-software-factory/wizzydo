import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP1 (Auftrag „Rechen-Duell: ‚Super! Weiter geht’s!‘ auch dann,
/// wenn der Drache den Punkt holt“): Holt Funki im Rechen-Duell den Punkt,
/// zeigt das Band den Trost „Funki war schneller! Gleich klappt’s.“ – ohne
/// Lob. Beantwortet das Kind die Aufgabe richtig, bleibt das Lob
/// „Super! Weiter geht’s!“.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// A1. „Läuft im Duell die Zeit des Drachen ab (Treffer erzwungen), zeigt das
///     Band „Funki war schneller! Gleich klappt’s.“; das Lob „Super! Weiter
///     geht’s!“ fehlt.“
/// A2. „Beantwortet das Kind die Aufgabe richtig, zeigt das Band weiter
///     „Super! Weiter geht’s!“.“
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (Start auf dem Home, fester Duell-Seed), Karte „Rechen-Duell“ antippen,
/// den Zauberspruch auf dem Band **lesen und selbst ausrechnen**, Blasen
/// antippen. Geprüft wird allein am Sichtbaren: Funkis Grafik und Blase, das
/// Band unter der Aufgabe (sein Text, vollständig im Band), die Sterne der
/// Spielerkarten. Der Ablauf eines Duells:
///
/// 1. Das Kind tippt nicht, Funkis Zeit läuft ab (Klasse 1, Holz-Liga: 8 s),
///    er trifft – mit dem Duell-Seed 42 trifft er die erste Aufgabe (Treffer
///    erzwungen; dieselbe Voraussetzung nutzt die AP3-Abnahme) → das Band
///    zeigt den Trost, kein Lob (A1).
/// 2. Nach der kurzen Darstellung kommt die nächste Aufgabe; das Kind rechnet
///    sie und tippt die richtige Blase → das Band zeigt das Lob, keinen Trost
///    (A2).
/// 3. Die übernächste Aufgabe tippt das Kind daneben → Funki holt den Punkt
///    auch so, das Band zeigt wieder den Trost, kein Lob (der zweite Weg des
///    Drachen-Punkts aus dem Auftrag).
/// 4. Zurück zum Home.
///
/// Zeit ist fake: Funkis Timer und die kurze Darstellung nach einem Stern
/// (1,4 s) laufen über den Ticker des Screens und werden in Schritten unter
/// der Zeitsprung-Schwelle (2 s) über `tester.pump(<Dauer>)` angetrieben.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Die Texte im Wortlaut der Spezifikation (typographischer Apostroph).
  const trost = 'Funki war schneller! Gleich klappt’s.';
  const lob = 'Super! Weiter geht’s!';

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// festen Seeds und dem aufzeichnenden Ton-Backend – ein frischer
  /// App-Start mit leerem Fortschritt; der Home-Screen ist sichtbar.
  Future<void> starteApp(WidgetTester tester, Size groesse) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: RecordingSoundBackend(),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium – für
  /// die Sichtprüfung, dass der längere Text vollständig im Band steht).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  Finder band() => imDuell(find.byKey(DuellKeys.lob));
  Finder trostBand() => imDuell(find.byKey(DuellKeys.funkiSchneller));
  Finder trostText() => find.text(trost);
  Finder lobText() => find.text(lob);

  /// Der Text [text] steht vollständig im Band (beginnt und endet innerhalb
  /// des Band-Rechtecks) und ist nicht auf null geschrumpft.
  void erwarteTextImBand(WidgetTester tester, Finder text, {required String was}) {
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
    expect(
      textRect.width,
      greaterThan(bandRect.width * 0.5),
      reason: '$was ist lesbar (Breite ${textRect.width} von '
          '${bandRect.width})',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: '$was: kein Überlauf',
    );
  }

  /// Das Band, wenn Funki den Punkt geholt hat: dieselbe Pille wie das Lob
  /// (Key `duell-lob`, Höhe 132 skaliert), darauf der Trost – kein Lob.
  void erwarteTrostBand(WidgetTester tester, Size groesse, {required String wo}) {
    final skala = BilderbuchSkala.fuer(groesse);
    expect(
      band().hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Band steht an Stelle des Spruch-Bands (duell-lob)',
    );
    expect(
      duellSpruch(),
      findsNothing,
      reason: '$wo: Die verlorene Aufgabe steht nicht mehr auf dem Band',
    );
    expect(
      tester.getRect(band()).height,
      closeTo(132 * skala, 1),
      reason: '$wo: Das Band ist so hoch wie vorher (nichts springt)',
    );
    expect(
      trostBand(),
      findsOneWidget,
      reason: '$wo: Der Trost-Zustand des Bands trägt seinen eigenen Key',
    );
    expect(
      find.descendant(of: band(), matching: trostText()),
      findsOneWidget,
      reason: '$wo: „$trost“ steht im Band',
    );
    expect(
      trostText().hitTestable(),
      findsOneWidget,
      reason: '$wo: „$trost“ ist zu lesen',
    );
    expect(
      lobText(),
      findsNothing,
      reason: '$wo: Kein Lob „$lob“, wenn Funki den Punkt holt',
    );
    erwarteTextImBand(tester, trostText(), was: '$wo: Der Trost-Text');
  }

  /// Das Band nach einer richtigen Antwort des Kindes: das Lob wie bisher,
  /// kein Trost.
  void erwarteLobBand(WidgetTester tester, {required String wo}) {
    expect(
      band().hitTestable(),
      findsOneWidget,
      reason: '$wo: Das Lob-Band steht an Stelle des Spruch-Bands (duell-lob)',
    );
    expect(
      duellSpruch(),
      findsNothing,
      reason: '$wo: Die gelöste Aufgabe steht nicht mehr auf dem Band',
    );
    expect(
      find.descendant(of: band(), matching: lobText()),
      findsOneWidget,
      reason: '$wo: „$lob“ steht im Band',
    );
    expect(
      lobText().hitTestable(),
      findsOneWidget,
      reason: '$wo: Bei richtiger Antwort bleibt das Lob',
    );
    expect(
      trostText(),
      findsNothing,
      reason: '$wo: Kein Trost bei richtiger Antwort',
    );
    expect(
      trostBand(),
      findsNothing,
      reason: '$wo: Der Trost-Key ist nur im Drachen-Punkt-Zustand im Baum',
    );
    erwarteTextImBand(tester, lobText(), was: '$wo: Das Lob');
  }

  /// Das Kind tippt nicht: Funkis Zeit läuft in Schritten unter der
  /// Zeitsprung-Schwelle ab, bis seine Sprechblase steht.
  Future<void> warteBisFunkiTippt(WidgetTester tester) async {
    var halbeSekunden = 0;
    while (imDuell(find.byKey(DuellKeys.dracheWahl)).evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 500));
      if (++halbeSekunden > 26) {
        fail('Funki tippt auch nach 13 s nicht selbst an.');
      }
    }
  }

  /// Wartet die kurze Darstellung nach einem Stern ab, bis die nächste
  /// Aufgabe auf dem Band steht (oder das Duell zu Ende ist).
  Future<void> warteAufNaechsteAufgabe(WidgetTester tester) async {
    for (
      var i = 0;
      i < 12 &&
          duellSpruch().evaluate().isEmpty &&
          duellRundenEnde().evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(
      duellSpruch().evaluate().isNotEmpty ||
          duellRundenEnde().evaluate().isNotEmpty,
      isTrue,
      reason: 'Nach der kurzen Darstellung kommt die nächste Aufgabe (oder das '
          'Rundenende)',
    );
  }

  /// Das Kind tippt die Blase [index]; der erste Frame baut die Darstellung,
  /// nach 60 ms steht sie.
  Future<void> tippeBlase(WidgetTester tester, int index) async {
    await tester.tap(blaseTouch(index).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  for (final (name, groesse) in geraete) {
    // Die Dateinamen tragen wie die ap38-Abnahme eine Schritt-Nummer und die
    // Größe immer ausgeschrieben: `ap1-*` wird auch von den Bildern früherer
    // Pakete (Weltwahl, App-Start, Fortschritt …) belegt, und die Sichtprüfung
    // zeigt nur die ersten zwölf alphabetisch – ohne Nummer fielen die Bilder
    // des Bands hinter die der anderen Pakete zurück.
    final suffix = '-$name';

    testWidgets(
      'AP1 ($name dp): App starten → Rechen-Duell → Kind wartet, Funkis Zeit '
      'läuft ab (Treffer erzwungen): Band zeigt „Funki war schneller! Gleich '
      'klappt’s.“, kein „Super! Weiter geht’s!“ → nächste Aufgabe richtig: '
      'Band zeigt „Super! Weiter geht’s!“ → übernächste Aufgabe falsch: '
      'wieder der Trost → zurück zum Home',
      (tester) async {
        await starteApp(tester, groesse);
        await oeffneDuell(tester);

        // ---- A1: Funkis Zeit läuft ab, er trifft – Trost statt Lob -------
        final aufgabe1 = duellSpruchVon(tester);
        final ergebnis1 = rechneDuell(aufgabe1);
        expect(
          funkiGrafik(tester),
          BilderbuchAssets.dracheDenkt,
          reason: 'Funki überlegt noch',
        );
        expect(band(), findsNothing, reason: 'Vorher steht die Aufgabe');
        expect(lobText(), findsNothing);
        expect(trostText(), findsNothing);

        await warteBisFunkiTippt(tester);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        // Voraussetzung des Ablaufs: Funki trifft (Seed $spielSeed).
        expect(
          funkiBlase(tester),
          'Ich hab’s! $ergebnis1',
          reason: 'Voraussetzung: Funki trifft nach Time-out (Seed $spielSeed) '
              '– „$aufgabe1“',
        );
        expect(
          funkiGrafik(tester),
          BilderbuchAssets.dracheFreut,
          reason: 'Funki freut sich über den Stern',
        );
        expect(
          imDuell(find.byKey(DuellKeys.dracheDenkt)),
          findsNothing,
          reason: 'Funki überlegt nicht mehr',
        );
        expect(
          duellSterne(tester, DuellKeys.dracheSterne),
          1,
          reason: 'Der Stern der Aufgabe liegt bei Funki',
        );
        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          0,
          reason: 'Das Kind hat keinen Stern',
        );
        erwarteTrostBand(tester, groesse, wo: 'Nach Funkis Treffer');
        // Die Antwort-Blasen bleiben stehen, gesperrt.
        expect(
          blasen(tester),
          isNotEmpty,
          reason: 'Die Antwort-Blasen der verlorenen Aufgabe bleiben stehen',
        );
        await foto(tester, 'ap1-01-funki-punkt-trost$suffix');

        // Nach der kurzen Darstellung kommt die nächste Aufgabe; Funki
        // rechnet wieder.
        await warteAufNaechsteAufgabe(tester);
        final aufgabe2 = duellSpruchVon(tester);
        expect(
          aufgabe2,
          isNot(aufgabe1),
          reason: 'Die verlorene Aufgabe kommt nicht wieder',
        );
        expect(funkiGrafik(tester), BilderbuchAssets.dracheDenkt);
        expect(band(), findsNothing, reason: 'Die nächste Aufgabe steht');
        expect(trostText(), findsNothing);
        expect(lobText(), findsNothing);

        // ---- A2: Richtige Antwort des Kindes – Lob bleibt -----------------
        final ergebnis2 = rechneDuell(aufgabe2);
        final reihe2 = blasen(tester);
        final richtig2 = reihe2.where((b) => b.$2 == ergebnis2).toList();
        expect(
          richtig2,
          hasLength(1),
          reason: 'Die Antwort $ergebnis2 steht auf einer Blase – Blasen: '
              '${reihe2.map((b) => b.$2).toList()}',
        );
        await tippeBlase(tester, richtig2.single.$1);

        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          1,
          reason: 'Die richtige Antwort gibt den Stern für „Du“',
        );
        expect(
          duellSterne(tester, DuellKeys.dracheSterne),
          1,
          reason: 'Funkis Stern bleibt',
        );
        expect(
          funkiGrafik(tester),
          BilderbuchAssets.dracheFreut,
          reason: 'Funki freut sich über den Treffer des Kindes',
        );
        erwarteLobBand(tester, wo: 'Nach der richtigen Antwort');
        await foto(tester, 'ap1-02-richtige-antwort-lob$suffix');

        // ---- Dritter Punkt: Falsche Antwort – wieder der Trost ------------
        await warteAufNaechsteAufgabe(tester);
        final aufgabe3 = duellSpruchVon(tester);
        expect(aufgabe3, isNot(aufgabe2), reason: 'Eine neue Aufgabe');
        final ergebnis3 = rechneDuell(aufgabe3);
        final reihe3 = blasen(tester);
        final falsch3 = reihe3.where((b) => b.$2 != ergebnis3).toList();
        expect(falsch3, isNotEmpty, reason: 'Es gibt Blasen mit falschen Zahlen');
        await tippeBlase(tester, falsch3.first.$1);

        expect(
          funkiBlase(tester),
          'Ich hab’s! $ergebnis3',
          reason: 'Funkis Blase nennt die richtige Antwort von „$aufgabe3“',
        );
        expect(
          duellSterne(tester, DuellKeys.dracheSterne),
          2,
          reason: 'Der Stern der Aufgabe liegt bei Funki',
        );
        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          1,
          reason: 'Die Sterne des Kindes bleiben (kein Abzug)',
        );
        expect(
          duellRundenEnde(),
          findsNothing,
          reason: 'Das Duell läuft weiter',
        );
        erwarteTrostBand(tester, groesse, wo: 'Nach der falschen Antwort');
        await foto(tester, 'ap1-03-falsche-antwort-trost$suffix');

        // Gesperrt: Ein Tipp auf die richtige Blase bringt nichts mehr.
        final richtig3 = reihe3.where((b) => b.$2 == ergebnis3).toList();
        await tester.tap(blaseTouch(richtig3.single.$1).hitTestable());
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          1,
          reason: 'Die richtige Blase ist gesperrt: kein Stern für das Kind',
        );
        erwarteTrostBand(tester, groesse, wo: 'Nach dem Tipp auf die gesperrte Blase');

        // Nach der kurzen Darstellung läuft das Duell weiter.
        await warteAufNaechsteAufgabe(tester);
        expect(duellSpruchVon(tester), isNot(aufgabe3));
        expect(band(), findsNothing, reason: 'Die nächste Aufgabe steht');
        expect(trostText(), findsNothing);
        expect(lobText(), findsNothing);
        expect(duellSterne(tester, DuellKeys.kindSterne), 1);
        expect(duellSterne(tester, DuellKeys.dracheSterne), 2);

        // Zurück zum Home-Screen.
        await duellZurueckLaufend(tester);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }
}
