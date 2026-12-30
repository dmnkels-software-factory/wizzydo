import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart'
    show
        Directionality,
        Localizations,
        MediaQuery,
        Text,
        TextPainter,
        TextSpan,
        UniqueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Rect, Size;
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP4 (Issue 37 „Klasse 4: falsche Antworten nicht am Aussehen
/// erkennbar“).
///
/// Akzeptanzkriterien der Spezifikation:
///
/// 9. „In Klasse 4 sehen falsche Antworten bei Plus, Minus und Division
///    genauso „rund“ aus wie die richtige.“
/// 10. „Falsche Antworten stammen aus mehreren Distanz-Klassen (nah und fern),
///     sodass die Größe der Abweichung keinen Rückschluss erlaubt.“
///
/// Gespielt wird wie ein Kind in Klasse 4 es erlebt: die echte App-Wurzel aus
/// `main.dart` (Start auf dem Home, Kopfleiste „Stufe 4“, feste Startwerte),
/// Karte „Schatzsuche“, „Rechen-Duell“ oder „Mathe-Markt“ antippen, den
/// Zauberspruch auf dem Band **lesen und selbst ausrechnen**, die Zahlen auf
/// den Kristallen bzw. Blasen lesen, die richtige antippen, weiterspielen –
/// Runde für Runde („Nochmal“), bis von jeder Rechenart genug Aufgaben zu
/// sehen waren, dann „Fertig“ zurück zum Home. Geprüft wird allein am
/// Sichtbaren; der Test rechnet selbst und zählt selbst.
///
/// Was „genauso rund“ und „nah“/„fern“ heißen (Lesart des Tests):
/// - **Rund:** Anzahl der Nullen am Ende einer Zahl. 168000 endet auf drei,
///   167000 auch, 167001 auf keine. „Genauso rund“ = gleiche Anzahl endender
///   Nullen wie die richtige Antwort – genau das Merkmal, an dem vorher die
///   richtige zu erkennen war („die einzige Zahl auf 000“).
/// - **Distanz-Klasse:** Abstand einer falschen Antwort von der richtigen in
///   Rundungs-Schritten (10^(endende Nullen) der richtigen Antwort; beim
///   Dividieren z. B. 10 oder 100). *Nah* = 1–2 Schritte (nur die letzte
///   Stelle vor den Nullen verrutscht), *fern* = ab 3 Schritten.
/// - **Kein Rückschluss:** Über alle gesehenen Aufgaben trifft keine Regel
///   „immer die kleinste / größte / mittlere / dem Mittelwert nächste Zahl“
///   zuverlässig – Raten nach Wert gewinnt nicht.
/// - **Genauso aussehen (Darstellung, Nachbesserung nach dem Review):** Auf
///   den Antwort-Kristallen der Schatzsuche steht in jeder Aufgabe jede der
///   vier Zahlen **einzeilig** (eine Zeile hoch, kein Umbruch mitten in der
///   Zahl), **vollständig auf ihrem Kristall** und **genau so groß wie die
///   anderen drei** – keine Zahl hebt sich durch Zeilenumbruch oder Größe
///   von den anderen ab. (Vorher brachen sechsstellige Zahlen je nach
///   Ziffernbreite um; im Foto war die richtige 165000 die einzige
///   einzeilige Zahl.) Geprüft wird an jedem Kristall der gesehenen
///   Schatzsuche-Aufgaben, in beiden Zielgrößen; die Zahlen werden dafür
///   so nachgemessen, wie sie gemalt werden.
///
/// Plus, Minus und Division sind alle Aufgaben mit diesen Rechenzeichen auf
/// dem Band („168000 + 23000“, „456000 − 12000“, „360 ÷ 3“) und die
/// Sachaufgabe mit Minus („Die Burg zählt … Steine, … fallen ab“); die
/// Division im Mathe-Markt („360 Äpfel gerecht auf 3 Tüten“) kommt dazu.
///
/// Zeit ist fake: der Lauf zur nächsten Truhe (5 s), Funkis Antwortzeit und
/// das kurze Feiern laufen über die Ticker der Spiele und werden allein über
/// `tester.pump(<Dauer>)` angetrieben. Die Schriften Fredoka und Nunito
/// werden geladen, damit Text und Ziffern auf den Bildschirmfotos lesbar
/// sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// festen Startwerten und einem Kind in Klasse 4 – der Home-Screen ist
  /// sichtbar und die Kopfleiste zeigt „Stufe 4“.
  Future<void> starteKlasse4App(WidgetTester tester, Size groesse) async {
    final controller = ProgressController(
      initialState: const ProgressState(lernstand: Lernstand(klasse: 4)),
    );
    addTearDown(controller.dispose);
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: RecordingSoundBackend(),
        progressController: controller,
        schatzSeed: schatzStartwert,
        marktSeed: marktStartwert,
        duellSeed: duellStartwert,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    erwarteKopfleiste(tester, wo: 'Home (Kind in Klasse 4)', stufe: '4');
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Macht beim ersten Sehen einer Rechenart ein Bildschirmfoto unter dem
  /// Namen aus [namen] (Rechenarten ohne Namen bleiben unfotografiert).
  Future<void> Function(GeseheneAufgabe, int) fotoBeimErstenMal(
    WidgetTester tester,
    Map<Rechenart, String> namen,
  ) {
    final fotografiert = <Rechenart>{};
    return (aufgabe, _) async {
      final name = namen[aufgabe.art];
      if (name == null || !fotografiert.add(aufgabe.art)) return;
      await foto(tester, name);
    };
  }

  // Bildschirmfotos des Pakets (kein Prüfkriterium, acht Stück): Schatzsuche
  // in 800 × 1280 mit Plus, Minus und Division, in 600 × 960 mit Plus und
  // Minus (die langen, sechstelligen Zahlen), Rechen-Duell mit Plus und
  // Division, Mathe-Markt beim Teilen.
  group('AP4-9 (Issue 37) In Klasse 4 sehen falsche Antworten genauso „rund“ aus wie die richtige', () {
    for (final (name, groesse) in geraete) {
      testWidgets(
        'AP4-9a ($name dp): Schatzsuche in Klasse 4 – Runde für Runde '
        'spielen: Bei Plus, Minus und Division enden alle falschen Antworten '
        'auf den Kristallen auf genauso viele Nullen wie die richtige, und '
        'jede Zahl steht einzeilig, gleich groß und auf ihrem Kristall → '
        '„Fertig“ → Home',
        (tester) async {
          await starteKlasse4App(tester, groesse);
          final aufgaben = await spieleSchatzsuche(
            tester,
            beiAufgabe: fotoBeimErstenMal(
              tester,
              name == '800x1280'
                  ? {
                      Rechenart.plus: 'ap37-ap4-schatzsuche-plus',
                      Rechenart.minus: 'ap37-ap4-schatzsuche-minus',
                      Rechenart.division: 'ap37-ap4-schatzsuche-division',
                    }
                  : {
                      Rechenart.plus: 'ap37-ap4-schatzsuche-plus-$name',
                      Rechenart.minus: 'ap37-ap4-schatzsuche-minus-$name',
                    },
            ),
          );
          pruefeGleichRund(aufgaben, wo: 'Schatzsuche ($name dp)');
          erwarteHomeScreen(tester);
          erwarteKopfleiste(
            tester,
            wo: 'Home nach der Schatzsuche',
            stufe: '4',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );
    }

    testWidgets(
      'AP4-9b (800x1280 dp): Rechen-Duell in Klasse 4 – Duell für Duell '
      'gewinnen: Bei Plus, Minus und Division enden alle falschen Antworten '
      'auf den Blasen auf genauso viele Nullen wie die richtige → „Fertig“ → '
      'Home',
      (tester) async {
        await starteKlasse4App(tester, grossGeraet);
        final aufgaben = await spieleDuelle(
          tester,
          beiAufgabe: fotoBeimErstenMal(tester, {
            Rechenart.plus: 'ap37-ap4-duell-plus',
            Rechenart.division: 'ap37-ap4-duell-division',
          }),
        );
        pruefeGleichRund(
          aufgaben,
          wo: 'Rechen-Duell (800x1280 dp)',
          min: minJeRechenartAndere,
        );
        erwarteHomeScreen(tester);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );

    testWidgets(
      'AP4-9c (800x1280 dp): Mathe-Markt in Klasse 4 – „N Äpfel gerecht auf '
      'M Tüten“: Die falschen Antworten auf den Blasen enden auf genauso '
      'viele Nullen wie die richtige → „Fertig“ → Home',
      (tester) async {
        await starteKlasse4App(tester, grossGeraet);
        final aufgaben = await spieleMarkt(
          tester,
          beiAufgabe: fotoBeimErstenMal(tester, {
            Rechenart.division: 'ap37-ap4-markt-teilen',
          }),
        );
        pruefeGleichRund(
          aufgaben,
          wo: 'Mathe-Markt (800x1280 dp)',
          rechenarten: const {Rechenart.division},
          min: minJeRechenartAndere,
        );
        erwarteHomeScreen(tester);
        expect(tester.takeException(), isNull);
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  });

  group(
    'AP4-10 (Issue 37) Falsche Antworten stammen aus mehreren Distanz-Klassen',
    () {
      for (final (name, groesse) in geraete) {
        testWidgets(
          'AP4-10a ($name dp): Schatzsuche in Klasse 4 – Runde für Runde '
          'spielen: Falsche Antworten liegen teils nah (1–2 Rundungs-Schritte) '
          'und teils fern (ab 3) – je Aufgabe beide Klassen, bei Plus, Minus '
          'und Division; keine Regel nach Wert trifft zuverlässig → „Fertig“ → '
          'Home',
          (tester) async {
            await starteKlasse4App(tester, groesse);
            final aufgaben = await spieleSchatzsuche(tester);
            pruefeDistanzKlassen(aufgaben, wo: 'Schatzsuche ($name dp)');
            erwarteHomeScreen(tester);
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 8)),
        );
      }

      testWidgets(
        'AP4-10b (800x1280 dp): Rechen-Duell in Klasse 4 – Duell für Duell '
        'gewinnen: Auch auf den Blasen liegen die falschen Antworten teils nah '
        'und teils fern; keine Regel nach Wert trifft zuverlässig',
        (tester) async {
          await starteKlasse4App(tester, grossGeraet);
          final aufgaben = await spieleDuelle(tester);
          pruefeDistanzKlassen(
            aufgaben,
            wo: 'Rechen-Duell (800x1280 dp)',
            min: minJeRechenartAndere,
          );
          erwarteHomeScreen(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );

      testWidgets(
        'AP4-10c (800x1280 dp): Mathe-Markt in Klasse 4 – „N Äpfel gerecht auf '
        'M Tüten“: Auch auf den Blasen liegen die falschen Antworten teils nah '
        'und teils fern; keine Regel nach Wert trifft zuverlässig',
        (tester) async {
          await starteKlasse4App(tester, grossGeraet);
          final aufgaben = await spieleMarkt(tester);
          pruefeDistanzKlassen(
            aufgaben,
            wo: 'Mathe-Markt (800x1280 dp)',
            rechenarten: const {Rechenart.division},
            min: minJeRechenartAndere,
          );
          erwarteHomeScreen(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );
    },
  );
}

// ---- Startwerte ------------------------------------------------------------

/// Feste Startwerte der Test-Seams je Spiel – so gewählt, dass in wenigen
/// Runden von jeder Rechenart des Kriteriums genug Aufgaben vorkommen
/// (Schatzsuche: vier Runden, Duell: sechs Duelle, Markt: sechs Runden) und
/// die drei Spiele unterschiedliche Aufgaben stellen.
const int schatzStartwert = 125;
const int duellStartwert = 28;
const int marktStartwert = 55;

/// Mindestzahl gesehener Aufgaben je Rechenart (Plus, Minus, Division) in der
/// Schatzsuche, bevor ein Ablauf als geprüft gilt.
const int minJeRechenartKlasse = 7;

/// Dasselbe für Rechen-Duell und Mathe-Markt.
const int minJeRechenartAndere = 6;

// ---- Rechenarten und eigenes Rechnen ----------------------------------------

/// Rechenarten, wie ein Kind sie am Zauberspruch erkennt.
enum Rechenart { plus, minus, division, mal, vergleich, unbekannt }

/// Die Rechenarten der Kriterien 9 und 10.
const Set<Rechenart> kriteriumRechenarten = {
  Rechenart.plus,
  Rechenart.minus,
  Rechenart.division,
};

final RegExp _rechnungMuster = RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$');
final RegExp _burgMuster = RegExp(
  r'^Die Burg zählt (\d+) Steine, (\d+) fallen ab\. Wie viele bleiben\?$',
);
final RegExp _schiffMuster = RegExp(
  r'^Ein Schiff lädt (\d+) Kisten mit je (\d+) Münzen\. Wie viele Münzen\?$',
);

/// Rechenart eines Zauberspruchs (Rechenzeichen bzw. Sachaufgaben-Form).
Rechenart rechenartVon(String spruch) {
  final m = _rechnungMuster.firstMatch(spruch);
  if (m != null) {
    return switch (m.group(2)) {
      '+' => Rechenart.plus,
      '−' => Rechenart.minus,
      '÷' => Rechenart.division,
      _ => Rechenart.mal,
    };
  }
  if (_burgMuster.hasMatch(spruch)) return Rechenart.minus;
  if (_schiffMuster.hasMatch(spruch)) return Rechenart.mal;
  return Rechenart.unbekannt;
}

/// Rechnet den Zauberspruch vom Band selbst („168000 + 23000“, „360 ÷ 3“,
/// die Sachaufgaben der Klasse 4).
int rechneSpruch(String spruch) {
  final m = _rechnungMuster.firstMatch(spruch);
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
  final burg = _burgMuster.firstMatch(spruch);
  if (burg != null) {
    return int.parse(burg.group(1)!) - int.parse(burg.group(2)!);
  }
  final schiff = _schiffMuster.firstMatch(spruch);
  if (schiff != null) {
    return int.parse(schiff.group(1)!) * int.parse(schiff.group(2)!);
  }
  fail('Unbekannter Zauberspruch auf dem Band: „$spruch“');
}

/// Anzahl der Nullen am Ende von [wert] (168000 → 3, 300 → 2, 7 → 0).
int endendeNullen(int wert) {
  var nullen = 0;
  var rest = wert;
  while (rest != 0 && rest % 10 == 0) {
    nullen++;
    rest ~/= 10;
  }
  return nullen;
}

/// Rundungs-Schritt von [wert]: 10^(endende Nullen) – 168000 → 1000,
/// 120 → 10, 7 → 1.
int rundungsSchritt(int wert) {
  var schritt = 1;
  for (var i = endendeNullen(wert); i > 0; i--) {
    schritt *= 10;
  }
  return schritt;
}

/// Eine Zahl auf einem Antwort-Kristall, wie sie dasteht: ihr Wert und die
/// Maße, in denen sie gezeichnet wird – die Grundlage der Darstellungs-Prüfung
/// (einzeilig, vollständig auf dem Kristall, gleich groß wie die anderen).
class GeseheneZahl {
  const GeseheneZahl({
    required this.wert,
    required this.kristall,
    required this.layout,
    required this.gemalt,
    required this.einzeilig,
    required this.zelle,
  });

  final int wert;

  /// Nummer des Kristalls (0–3, Reihenfolge auf dem Bildschirm).
  final int kristall;

  /// Größe des Text-Widgets im Layout (ohne Verkleinerung) – eine in zwei
  /// Zeilen umgebrochene Zahl ist doppelt so hoch wie [einzeilig].
  final Size layout;

  /// Rahmen, in dem die Zahl gemalt wird (global, eine etwaige Verkleinerung
  /// ist enthalten) – so weit reicht die Zahl auf dem Bildschirm.
  final Rect gemalt;

  /// Größe der Zahl in einer Zeile bei unbeschränkter Breite, in dem Stil,
  /// in dem sie gezeichnet wird.
  final Size einzeilig;

  /// Fläche des Kristalls (Touch-Ziel), global.
  final Rect zelle;
}

/// Eine Aufgabe, wie ein Kind sie auf dem Bildschirm sieht: der Zauberspruch
/// (bzw. Wizzys Satz) und die Zahlen auf den Kristallen bzw. Blasen – dazu
/// das selbst ausgerechnete Ergebnis.
class GeseheneAufgabe {
  GeseheneAufgabe({
    required this.ort,
    required this.spruch,
    required this.art,
    required this.richtige,
    required this.optionen,
    this.zahlen = const <GeseheneZahl>[],
  });

  /// Spiel, in dem die Aufgabe gestellt wurde.
  final String ort;

  /// Aufgabentext, wie er dasteht.
  final String spruch;

  final Rechenart art;

  /// Selbst ausgerechnetes Ergebnis.
  final int richtige;

  /// Zahlen auf den Kristallen bzw. Blasen in Reihenfolge des Bildschirms.
  final List<int> optionen;

  /// Die Zahlen auf den Kristallen, wie sie dasteht (nur Schatzsuche; leer
  /// bei den anderen Spielen) – Grundlage der Darstellungs-Prüfung.
  final List<GeseheneZahl> zahlen;

  /// Die falschen Antworten (alle Optionen außer der richtigen).
  List<int> get falsche => optionen.where((o) => o != richtige).toList();

  /// Abstand der falschen Antwort [option] von der richtigen in
  /// Rundungs-Schritten.
  int schritte(int option) =>
      (option - richtige).abs() ~/ rundungsSchritt(richtige);

  @override
  String toString() =>
      '$ort: „$spruch“ = $richtige; Optionen $optionen (${art.name})';
}

/// Die Aufgaben der Rechnungen [rechenarten] unter den gesehenen Aufgaben.
List<GeseheneAufgabe> zurSache(
  List<GeseheneAufgabe> aufgaben,
  Set<Rechenart> rechenarten,
) => [
  for (final a in aufgaben)
    if (rechenarten.contains(a.art)) a,
];

/// Zählt die gesehenen Aufgaben je Rechenart der [gesuchten].
Map<Rechenart, int> zahlJeRechenart(
  List<GeseheneAufgabe> aufgaben,
  Set<Rechenart> gesuchte,
) => {
  for (final art in gesuchte) art: aufgaben.where((a) => a.art == art).length,
};

/// Ob von jeder Rechenart in [gesuchte] mindestens [min] Aufgaben zu sehen
/// waren.
bool genugGesehen(
  List<GeseheneAufgabe> aufgaben,
  Set<Rechenart> gesuchte,
  int min,
) => gesuchte.every((art) => aufgaben.where((a) => a.art == art).length >= min);

// ---- Kriterium 9: genauso rund ----------------------------------------------

/// Prüft die gesehenen Aufgaben auf Kriterium 9: Jede falsche Antwort bei
/// [rechenarten] endet auf genauso viele Nullen wie die richtige – und von
/// jeder Rechenart wurden mindestens [min] Aufgaben gesehen.
void pruefeGleichRund(
  List<GeseheneAufgabe> aufgaben, {
  required String wo,
  Set<Rechenart> rechenarten = kriteriumRechenarten,
  int min = minJeRechenartKlasse,
}) {
  final stichprobe = zurSache(aufgaben, rechenarten);
  final zahlen = zahlJeRechenart(aufgaben, rechenarten);
  for (final art in rechenarten) {
    expect(
      zahlen[art],
      greaterThanOrEqualTo(min),
      reason:
          '$wo: Mindestens $min ${art.name}-Aufgaben in Klasse 4 gesehen '
          '(gesehen: $zahlen)',
    );
  }
  // Die Prüfung ist nicht leer: Die richtigen Antworten enden auf Nullen
  // (glatte Tausender bzw. glatte Zehner) – genau daran war die richtige
  // vorher zu erkennen.
  final rundeAntworten = stichprobe.where((a) => a.richtige % 10 == 0).length;
  expect(
    rundeAntworten * 2,
    greaterThanOrEqualTo(stichprobe.length),
    reason:
        '$wo: Die richtigen Antworten von Plus, Minus und Division in '
        'Klasse 4 sind rund (glatte Zahlen) – sonst lehrt die Regel '
        '„genauso rund“ nichts ($rundeAntworten von ${stichprobe.length})',
  );
  final auffaellig = <String>[];
  for (final a in stichprobe) {
    final nullen = endendeNullen(a.richtige);
    for (final falsch in a.falsche) {
      if (endendeNullen(falsch) != nullen) {
        auffaellig.add(
          '${a.ort}: „${a.spruch}“ = ${a.richtige} (endet auf $nullen Nullen) – '
          'die falsche Antwort $falsch endet auf '
          '${endendeNullen(falsch)} Nullen; auf dem Bildschirm: '
          '${a.optionen}',
        );
      }
    }
  }
  expect(
    auffaellig,
    isEmpty,
    reason:
        '$wo: In Klasse 4 muss jede falsche Antwort bei Plus, Minus '
        'und Division genauso rund aussehen wie die richtige (gleiche '
        'Anzahl endender Nullen):\n${auffaellig.join('\n')}',
  );
}

// ---- Kriterium 10: mehrere Distanz-Klassen ----------------------------------

/// Raten nach Wert: Welche Zahl würde ein Kind tippen, das nicht rechnet?
typedef WertRegel = int Function(List<int> optionen);

int _kleinste(List<int> o) => o.reduce((a, b) => a < b ? a : b);
int _groesste(List<int> o) => o.reduce((a, b) => a > b ? a : b);

/// Die Zahl mit der kleinsten Abstandssumme zu allen anderen (bei Gleichstand
/// die kleinere).
int _mitte(List<int> o) {
  int summe(int x) => o.map((v) => (v - x).abs()).reduce((p, q) => p + q);
  return o.reduce((a, b) {
    final sa = summe(a);
    final sb = summe(b);
    return sa < sb || (sa == sb && a < b) ? a : b;
  });
}

/// Die Zahl, die dem Mittelwert aller vier am nächsten liegt (bei Gleichstand
/// die kleinere).
int _mittelwert(List<int> o) {
  final mittel = o.reduce((a, b) => a + b) / o.length;
  return o.reduce((a, b) {
    final da = (a - mittel).abs();
    final db = (b - mittel).abs();
    return da < db || (da == db && a < b) ? a : b;
  });
}

/// Die Regeln nach Wert, die ein ratendes Kind anwenden könnte.
const Map<String, WertRegel> wertRegeln = {
  'immer die kleinste Zahl': _kleinste,
  'immer die größte Zahl': _groesste,
  'immer die Zahl mit den nächsten Nachbarn (Mitte)': _mitte,
  'immer die Zahl beim Mittelwert': _mittelwert,
};

/// Prüfungen zu Kriterium 10 über die gesehenen Aufgaben.
void pruefeDistanzKlassen(
  List<GeseheneAufgabe> aufgaben, {
  required String wo,
  Set<Rechenart> rechenarten = kriteriumRechenarten,
  int min = minJeRechenartKlasse,
}) {
  final stichprobe = [
    for (final a in zurSache(aufgaben, rechenarten))
      if (a.optionen.length >= 3) a,
  ];
  final zahlen = zahlJeRechenart(aufgaben, rechenarten);
  for (final art in rechenarten) {
    expect(
      zahlen[art],
      greaterThanOrEqualTo(min),
      reason:
          '$wo: Mindestens $min ${art.name}-Aufgaben in Klasse 4 gesehen '
          '(gesehen: $zahlen)',
    );
  }

  // Je Aufgabe beide Klassen: mindestens eine nahe und eine ferne falsche
  // Antwort.
  final ohneBeide = <String>[];
  for (final a in stichprobe) {
    final abstaende = a.falsche.map(a.schritte).toList()..sort();
    final nah = abstaende.where((k) => k >= 1 && k <= 2).length;
    final fern = abstaende.where((k) => k >= 3).length;
    if (nah == 0 || fern == 0) {
      ohneBeide.add(
        '${a.ort}: „${a.spruch}“ = ${a.richtige} – falsche Antworten '
        '${a.falsche} liegen ${fern == 0 ? 'alle nah' : 'alle fern'} '
        '($abstaende Rundungs-Schritte)',
      );
    }
  }
  expect(
    ohneBeide,
    isEmpty,
    reason:
        '$wo: Falsche Antworten stammen aus mehreren Distanz-Klassen – '
        'jede Aufgabe braucht eine nahe (1–2 Rundungs-Schritte) und eine '
        'ferne (ab 3) falsche Antwort:\n${ohneBeide.join('\n')}',
  );

  // Über alle Aufgaben: Beide Klassen sind bei jeder Rechenart vertreten.
  for (final art in rechenarten) {
    var nah = 0;
    var fern = 0;
    for (final a in stichprobe.where((a) => a.art == art)) {
      for (final k in a.falsche.map(a.schritte)) {
        if (k <= 2) {
          nah++;
        } else {
          fern++;
        }
      }
    }
    expect(
      nah,
      greaterThanOrEqualTo(2),
      reason:
          '$wo: Bei ${art.name} in Klasse 4 gibt es nahe falsche '
          'Antworten (1–2 Rundungs-Schritte daneben)',
    );
    expect(
      fern,
      greaterThanOrEqualTo(2),
      reason:
          '$wo: Bei ${art.name} in Klasse 4 gibt es ferne falsche '
          'Antworten (ab 3 Rundungs-Schritten daneben)',
    );
  }

  // Kein Rückschluss durch die Größe der Abweichung: Über alle Aufgaben
  // hinweg trifft keine Regel nach Wert zuverlässig zu (in höchstens 85 von
  // 100 Aufgaben; ohne Rechnen trifft eine von vier Zahlen).
  for (final MapEntry(key: regel, value: tippe) in wertRegeln.entries) {
    var treffer = 0;
    for (final a in stichprobe) {
      if (tippe(a.optionen) == a.richtige) treffer++;
    }
    expect(
      treffer * 100,
      lessThanOrEqualTo(stichprobe.length * 85),
      reason:
          '$wo: Die Regel „$regel“ trifft in $treffer von '
          '${stichprobe.length} Aufgaben zu – die Größe der Abweichung '
          'erlaubt keinen Rückschluss auf die richtige Antwort',
    );
  }
}

// ---- Schatzsuche -----------------------------------------------------------

/// Größe der Zahl [text] in einer Zeile: unbeschränkte Breite, derselbe
/// Stil, dieselbe Schrift-Skalierung und Schriftrichtung wie beim Zeichnen.
/// Eine Zahl, die auf zwei Zeilen umgebrochen wird, ist im Layout etwa doppelt
/// so hoch.
Size einzeiligeGroesse(WidgetTester tester, Text text) {
  final context = tester.element(find.byWidget(text));
  final messer = TextPainter(
    text: TextSpan(text: text.data, style: text.style),
    textDirection: text.textDirection ?? Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: text.locale ?? Localizations.maybeLocaleOf(context),
    maxLines: 1,
  )..layout();
  final groesse = Size(messer.width, messer.height);
  messer.dispose();
  return groesse;
}

/// Die Aufgabe der Schatzsuche, wie sie dasteht: Zauberspruch auf dem Band,
/// Zahlen auf den Kristallen – jede mit den Maßen, in denen sie gezeichnet
/// wird.
GeseheneAufgabe liesSchatzAufgabe(WidgetTester tester) {
  final spruch = zauberspruchVon(tester);
  final optionen = <int>[];
  final zahlen = <GeseheneZahl>[];
  for (var i = 0; i < 4; i++) {
    final kristall = imSchatz(key('touch-antwort-$i'));
    if (kristall.hitTestable().evaluate().isEmpty) break;
    final zelle = tester.getRect(kristall);
    final gelesen = <GeseheneZahl>[];
    for (final element
        in find
            .descendant(of: kristall, matching: find.byType(Text))
            .evaluate()) {
      final text = element.widget as Text;
      final daten = text.data ?? '';
      if (!RegExp(r'^\d+$').hasMatch(daten)) continue;
      final finder = find.byWidget(text);
      gelesen.add(
        GeseheneZahl(
          wert: int.parse(daten),
          kristall: i,
          layout: tester.getSize(finder),
          gemalt: tester.getRect(finder),
          einzeilig: einzeiligeGroesse(tester, text),
          zelle: zelle,
        ),
      );
    }
    expect(
      gelesen,
      hasLength(1),
      reason:
          'Schatzsuche: Auf Antwort-Kristall $i steht genau eine Zahl '
          '(„$spruch“)',
    );
    optionen.add(gelesen.single.wert);
    zahlen.addAll(gelesen);
  }
  expect(
    optionen,
    hasLength(4),
    reason:
        'Schatzsuche: vier Antwort-Kristalle '
        'in Klasse 4 („$spruch“)',
  );
  return GeseheneAufgabe(
    ort: 'Schatzsuche',
    spruch: spruch,
    art: rechenartVon(spruch),
    richtige: rechneSpruch(spruch),
    optionen: optionen,
    zahlen: zahlen,
  );
}

/// Zulässige Abweichung beim Messen (dp).
const double messToleranz = 0.5;

/// Prüft die Darstellung der vier Zahlen einer Schatzsuche-Aufgabe (Teil von
/// Kriterium 9 – „genauso aussehen wie die richtige“): Jede Zahl steht
/// einzeilig (im Layout genau eine Zeile hoch), vollständig innerhalb ihres
/// Kristalls und genauso hoch wie die anderen drei. Sonst scheitert der Test
/// mit Aufgabe, Zahlen und Maßen.
void pruefeZahlenEinzeilig(GeseheneAufgabe a) {
  if (a.zahlen.length != 4) return;
  String dp(double wert) => wert.toStringAsFixed(1);
  final macken = <String>[];
  for (final z in a.zahlen) {
    if ((z.layout.height - z.einzeilig.height).abs() > 1) {
      macken.add(
        'Die Zahl ${z.wert} auf Kristall ${z.kristall} steht in mehreren '
        'Zeilen: im Layout ${dp(z.layout.height)} dp hoch, eine Zeile wären '
        '${dp(z.einzeilig.height)} dp',
      );
    }
    if (z.gemalt.left < z.zelle.left - messToleranz ||
        z.gemalt.right > z.zelle.right + messToleranz ||
        z.gemalt.top < z.zelle.top - messToleranz ||
        z.gemalt.bottom > z.zelle.bottom + messToleranz) {
      macken.add(
        'Die Zahl ${z.wert} auf Kristall ${z.kristall} ragt über ihren '
        'Kristall hinaus: Zahl ${z.gemalt}, Kristall ${z.zelle}',
      );
    }
  }
  final hoehen = [for (final z in a.zahlen) z.gemalt.height];
  if (hoehen.any((h) => (h - hoehen.first).abs() > messToleranz)) {
    macken.add(
      'Die Zahlen sind unterschiedlich groß (Höhen in dp, Kristall 0–3: '
      '${hoehen.map(dp).join(', ')}) – eine hebt sich von den anderen ab',
    );
  }
  expect(
    macken,
    isEmpty,
    reason:
        'Schatzsuche: „${a.spruch}“ = ${a.richtige}; auf dem Bildschirm '
        '${a.optionen}. In Klasse 4 muss auf den Antwort-Kristallen jede '
        'Zahl einzeilig, vollständig auf ihrem Kristall und genauso groß '
        'wie die anderen drei dastehen – sonst ist am Aussehen zu sehen, '
        'welche Zahl die richtige ist:\n${macken.join('\n')}',
  );
}

/// Meldet den Stand der Darstellungs-Prüfung nach dem Durchspielen (alle
/// Aufgaben sind bereits in [pruefeZahlenEinzeilig] geprüft).
void layoutZusammenfassung(List<GeseheneAufgabe> aufgaben, String wo) {
  final plusMinus = aufgaben
      .where((a) => a.art == Rechenart.plus || a.art == Rechenart.minus)
      .length;
  final sechsStellig = aufgaben
      .where(
        (a) => a.zahlen.any((z) => z.wert >= 100000),
      )
      .length;
  debugPrint(
    'LAYOUT-PRÜFUNG (Prüfkriterium, bestanden) $wo: ${aufgaben.length} '
    'Schatzsuche-Aufgaben mit je vier Zahlen geprüft, davon $plusMinus mit '
    'Plus/Minus und $sechsStellig mit mindestens einer sechstelligen Zahl – '
    'in jeder stehen alle vier Zahlen einzeilig, gleich groß und innerhalb '
    'ihres Kristalls',
  );
}

/// Spielt die Station wie ein Kind: die selbst ausgerechnete richtige Zahl
/// antippen – die Truhe springt auf (Lob-Band) – und den Lauf zur nächsten
/// Truhe verstreichen lassen.
Future<void> loeseSchatzstation(WidgetTester tester, GeseheneAufgabe a) async {
  final index = a.optionen.indexOf(a.richtige);
  expect(
    index,
    greaterThanOrEqualTo(0),
    reason:
        'Schatzsuche: Das ausgerechnete Ergebnis ${a.richtige} von '
        '„${a.spruch}“ steht auf einem Kristall (Optionen ${a.optionen})',
  );
  await tester.tap(kristallTouch(index).hitTestable());
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump(const Duration(milliseconds: 50));
  expect(
    imSchatz(key('schatz-lob')).hitTestable(),
    findsOneWidget,
    reason:
        'Schatzsuche: Die richtige Antwort öffnet die Truhe („${a.spruch}“)',
  );
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pump(const Duration(milliseconds: 1600));
}

/// „Nochmal“: frische Runde, bis die erste Aufgabe mit Kristallen dasteht.
Future<void> schatzNochmal(WidgetTester tester) async {
  expect(
    key('schatz-nochmal').hitTestable(),
    findsOneWidget,
    reason: 'Schatzsuche: Knopf „Nochmal“ des Rundenendes',
  );
  await tester.tap(key('schatz-nochmal').hitTestable());
  for (
    var i = 0;
    i < 30 && kristallTouch(0).hitTestable().evaluate().isEmpty;
    i++
  ) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(schatzRundenEnde(), findsNothing, reason: 'Die neue Runde läuft');
  expect(zauberspruch(), findsOneWidget, reason: 'Die erste Aufgabe steht');
  expect(
    kristallTouch(0).hitTestable(),
    findsOneWidget,
    reason: 'Schatzsuche: Die Antwort-Kristalle sind greifbar',
  );
}

/// Spielt die Schatzsuche in Klasse 4 wie ein Kind: Runde für Runde lösen
/// („Nochmal“), bis von jeder Rechenart des Kriteriums mindestens
/// [minJeRechenartKlasse] Aufgaben zu sehen waren – höchstens acht Runden –,
/// dann „Fertig“ zurück zum Home. Gibt alle gesehenen Aufgaben zurück.
Future<List<GeseheneAufgabe>> spieleSchatzsuche(
  WidgetTester tester, {
  Future<void> Function(GeseheneAufgabe aufgabe, int runde)? beiAufgabe,
}) async {
  await oeffneSchatzsuche(tester);
  final aufgaben = <GeseheneAufgabe>[];
  for (var runde = 1; runde <= 8; runde++) {
    if (runde > 1) await schatzNochmal(tester);
    for (
      var truhe = 0;
      truhe < 12 && schatzRundenEnde().evaluate().isEmpty;
      truhe++
    ) {
      final aufgabe = liesSchatzAufgabe(tester);
      aufgaben.add(aufgabe);
      // Erst das Bildschirmfoto (im Fehlerfall zeigt es den bemängelten
      // Stand), dann die Darstellungs-Prüfung.
      if (beiAufgabe != null) await beiAufgabe(aufgabe, runde);
      pruefeZahlenEinzeilig(aufgabe);
      await loeseSchatzstation(tester, aufgabe);
    }
    expect(
      schatzRundenEnde().hitTestable(),
      findsOneWidget,
      reason: 'Schatzsuche, Runde $runde: Rundenende nach der letzten Truhe',
    );
    expect(find.text('Runde geschafft!'), findsOneWidget);
    if (genugGesehen(aufgaben, kriteriumRechenarten, minJeRechenartKlasse)) {
      break;
    }
  }
  await schatzFertig(tester);
  layoutZusammenfassung(
    aufgaben,
    '${tester.view.physicalSize.width ~/ tester.view.devicePixelRatio} dp '
    'breit',
  );
  return aufgaben;
}

// ---- Rechen-Duell ----------------------------------------------------------

/// Die Aufgabe des Duells, wie sie dasteht: Zauberspruch auf dem Band, Zahlen
/// auf den Antwort-Blasen.
GeseheneAufgabe liesDuellAufgabe(WidgetTester tester) {
  final spruch = duellSpruchVon(tester);
  final optionen = [for (final (_, zahl) in blasen(tester)) zahl];
  expect(
    optionen,
    hasLength(4),
    reason: 'Rechen-Duell: vier Antwort-Blasen in Klasse 4 („$spruch“)',
  );
  return GeseheneAufgabe(
    ort: 'Rechen-Duell',
    spruch: spruch,
    art: rechenartVon(spruch),
    richtige: rechneSpruch(spruch),
    optionen: optionen,
  );
}

/// Wartet das kurze Feiern nach einem Stern ab, bis die nächste Aufgabe auf
/// dem Band steht (oder das Duell zu Ende ist).
Future<void> warteAufNaechsteDuellAufgabe(WidgetTester tester) async {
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
    reason:
        'Rechen-Duell: Nach dem Stern kommt die nächste Aufgabe (oder das '
        'Rundenende)',
  );
}

/// Spielt das Rechen-Duell in Klasse 4 wie ein Kind, das rechnet: Duell für
/// Duell gewinnen („Nochmal“), bis von jeder Rechenart des Kriteriums
/// mindestens [minJeRechenartAndere] Aufgaben zu sehen waren – höchstens zehn
/// Duelle –, dann „Fertig“ zurück zum Home. Gibt alle gesehenen Aufgaben
/// zurück.
Future<List<GeseheneAufgabe>> spieleDuelle(
  WidgetTester tester, {
  Future<void> Function(GeseheneAufgabe aufgabe, int duell)? beiAufgabe,
}) async {
  await oeffneDuell(tester);
  final aufgaben = <GeseheneAufgabe>[];
  for (var duell = 1; duell <= 10; duell++) {
    if (duell > 1) await duellNochmal(tester);
    var aufgabenImDuell = 0;
    while (duellRundenEnde().evaluate().isEmpty) {
      if (++aufgabenImDuell > 12) {
        fail('Rechen-Duell $duell endet nach 12 Aufgaben nicht.');
      }
      final aufgabe = liesDuellAufgabe(tester);
      aufgaben.add(aufgabe);
      if (beiAufgabe != null) await beiAufgabe(aufgabe, duell);
      await loeseDuellFrage(tester);
      await warteAufNaechsteDuellAufgabe(tester);
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.text('Duell gewonnen!'),
      findsOneWidget,
      reason: 'Duell $duell: Das rechnende Kind gewinnt (fünf Sterne)',
    );
    if (genugGesehen(aufgaben, kriteriumRechenarten, minJeRechenartAndere)) {
      break;
    }
  }
  await duellFertig(tester);
  return aufgaben;
}

// ---- Mathe-Markt -----------------------------------------------------------

/// Die Blasen-Aufgabe des Markts (Stapel-Vergleich oder Teilen), wie sie
/// dasteht: Zahlen auf den Preisschildern und auf den Antwort-Blasen.
GeseheneAufgabe liesMarktBlasenAufgabe(WidgetTester tester, String satz) {
  final vergleich = vergleichSatz.hasMatch(satz);
  expect(
    vergleich || teilSatz.hasMatch(satz),
    isTrue,
    reason:
        'Mathe-Markt: Antwort-Blasen gibt es nur beim Stapel-Vergleich '
        'oder Teilen – gelesen: „$satz“',
  );
  final a = int.parse(
    schildZahl(tester, vergleich ? MarktKeys.stapelA : MarktKeys.teilenAepfel),
  );
  final b = int.parse(
    schildZahl(tester, vergleich ? MarktKeys.stapelB : MarktKeys.teilenTueten),
  );
  final optionen = [for (final (_, zahl) in marktAntworten(tester)) zahl];
  expect(
    optionen,
    hasLength(4),
    reason: 'Mathe-Markt: vier Antwort-Blasen in Klasse 4 („$satz“)',
  );
  return GeseheneAufgabe(
    ort: 'Mathe-Markt',
    spruch: satz,
    art: vergleich ? Rechenart.vergleich : Rechenart.division,
    richtige: vergleich ? a - b : a ~/ b,
    optionen: optionen,
  );
}

/// Ob das Lob des Markts dasteht („Super! Die Kasse klingelt!“).
bool marktLobSichtbar(WidgetTester tester) =>
    find.text('Super! Die Kasse klingelt!').hitTestable().evaluate().isNotEmpty;

/// Löst den laufenden Auftrag wie ein Kind und lässt das kurze Lob
/// verstreichen – danach steht der nächste Auftrag (oder die Runde endet).
///
/// Betriebsblindstelle außerhalb von AP4: Beim Vielfach-Kauf in Klasse 4 zeigt
/// der Markt höchstens sechs Waren, der verlangte Betrag zählt aber bis zu
/// neun. Ein solcher Auftrag lässt sich vom Bildschirm aus nicht lösen; der
/// Test legt dann den Betrag der echten Warenzahl hin (nur zum Weiterspielen,
/// aus dem Auftrag des Warenregals gelesen) und meldet den Fall auf der
/// Konsole.
Future<void> loeseMarktauftrag(WidgetTester tester) async {
  final satz = marktSatzVon(tester);
  final vielfach = vielfachSatz.firstMatch(satz);
  if (vielfach == null) {
    await loeseMarktAuftrag(tester);
    return;
  }
  final preis = int.parse(vielfach.group(3)!);
  final gezeigt = int.parse(vielfach.group(1)!);
  await legeBetragHin(tester, gezeigt * preis);
  await tippeBezahlen(tester);
  if (!marktLobSichtbar(tester)) {
    final auftrag = tester.widget<WarenRegal>(find.byType(WarenRegal)).auftrag;
    final stueckzahl = auftrag.aufgabe.zahlen.first;
    debugPrint(
      'Mathe-Markt Klasse 4: „$satz“ ist mit dem gezeigten Betrag nicht '
      'lösbar – verlangt sind $stueckzahl × $preis € (Fall außerhalb von AP4; '
      'der Test spielt mit dem echten Betrag weiter).',
    );
    expect(
      find.byKey(MarktKeys.zuruecklegen).hitTestable(),
      findsOneWidget,
      reason: 'Mathe-Markt: Knopf „Zurück“ räumt den Tisch ab',
    );
    await tester.tap(find.byKey(MarktKeys.zuruecklegen).hitTestable());
    await tester.pump(const Duration(milliseconds: 80));
    await legeBetragHin(tester, stueckzahl * preis);
    await tippeBezahlen(tester);
    expect(
      marktLobSichtbar(tester),
      isTrue,
      reason:
          'Mathe-Markt: Der Betrag der echten Warenzahl löst den Auftrag '
          '(„$satz“)',
    );
  }
  await tester.pump(const Duration(milliseconds: 1900));
}

/// „Nochmal“: frische Markt-Runde, bis der erste Auftrag dasteht.
Future<void> marktNochmal(WidgetTester tester) async {
  expect(
    key('markt-nochmal').hitTestable(),
    findsOneWidget,
    reason: 'Mathe-Markt: Knopf „Nochmal“ des Rundenendes',
  );
  await tester.tap(key('markt-nochmal').hitTestable());
  for (var i = 0; i < 10 && marktRundenEnde().evaluate().isNotEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(marktRundenEnde(), findsNothing, reason: 'Die neue Runde läuft');
  expect(marktSpruch(), findsOneWidget, reason: 'Der erste Auftrag steht');
}

/// Spielt den Mathe-Markt in Klasse 4 wie ein Kind: Runde für Runde alle
/// Aufträge lösen („Nochmal“), bis mindestens [minJeRechenartAndere]
/// Teilen-Aufgaben zu sehen waren – höchstens acht Runden –, dann „Fertig“
/// zurück zum Home. Gibt die gesehenen Blasen-Aufgaben zurück (Vergleich und
/// Teilen).
Future<List<GeseheneAufgabe>> spieleMarkt(
  WidgetTester tester, {
  Future<void> Function(GeseheneAufgabe aufgabe, int runde)? beiAufgabe,
}) async {
  await oeffneMarkt(tester);
  final aufgaben = <GeseheneAufgabe>[];
  for (var runde = 1; runde <= 8; runde++) {
    if (runde > 1) await marktNochmal(tester);
    for (
      var auftrag = 0;
      auftrag < 10 && marktRundenEnde().evaluate().isEmpty;
      auftrag++
    ) {
      var satz = marktSatzVon(tester);
      if (vergleichStapelwahlSatz.hasMatch(satz)) {
        // Issue #7: Der Stapel-Vergleich startet in Schritt 1 (nur die
        // Stapel-Frage, keine Blasen) – erst den größeren Stapel wählen,
        // dann stehen die Blasen und die Aufgabe lässt sich lesen.
        await waehleGroesserenMarktStapel(tester);
        satz = marktSatzVon(tester);
      }
      if (marktAntwort(0).evaluate().isNotEmpty) {
        final aufgabe = liesMarktBlasenAufgabe(tester, satz);
        aufgaben.add(aufgabe);
        if (beiAufgabe != null) await beiAufgabe(aufgabe, runde);
      }
      await loeseMarktauftrag(tester);
    }
    expect(
      marktRundenEnde().hitTestable(),
      findsOneWidget,
      reason: 'Mathe-Markt, Runde $runde: Rundenende nach den Aufträgen',
    );
    if (aufgaben.where((a) => a.art == Rechenart.division).length >=
        minJeRechenartAndere) {
      break;
    }
  }
  await marktFertig(tester);
  return aufgaben;
}
