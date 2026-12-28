import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/markt/kasse.dart';
import 'package:lernolino/mathe/generator.dart';

/// Unit-Tests der Marktkasse (N11, Entwurf Abschnitt 7: „Marktkasse (Summen,
/// Wechselgeld)“): Legen, Summe, Zurücklegen, Ziel-Prüfung und der
/// Klassen-abhängige Geldschlitten.
void main() {
  Kasse kasseDerKlasse(int klasse) => Kasse.fuerKlasse(klasse);

  test('Münzen und Scheine wachsen sichtbar in der Summe', () {
    final kasse = kasseDerKlasse(1);
    final muenze5 = kasse.geldStuecke.firstWhere((s) => s.wert == 5);
    final schein20 = kasse.geldStuecke.firstWhere((s) => s.wert == 20);

    expect(kasse.summe, 0);
    kasse.legeDrauf(muenze5);
    expect(kasse.summe, 5);
    kasse.legeDrauf(schein20);
    kasse.legeDrauf(muenze5);
    expect(kasse.summe, 30);
    expect(kasse.gelegt, hasLength(3));
    expect(kasse.anzahlGelegt(5), 2);
    expect(kasse.anzahlGelegt(20), 1);
  });

  test('trifftZiel: nur der passende Betrag zählt', () {
    final kasse = kasseDerKlasse(2);
    final muenze10 = kasse.geldStuecke.firstWhere((s) => s.wert == 10);
    expect(kasse.trifftZiel(0), isTrue);
    kasse.legeDrauf(muenze10);
    expect(kasse.trifftZiel(10), isTrue);
    expect(kasse.trifftZiel(9), isFalse, reason: 'Zu wenig');
    expect(kasse.trifftZiel(11), isFalse, reason: 'Zu viel');
  });

  test('Zurücklegen räumt den Tisch komplett ab', () {
    final kasse = kasseDerKlasse(1);
    kasse.legeDrauf(kasse.geldStuecke.first);
    kasse.legeDrauf(kasse.geldStuecke.last);
    expect(kasse.summe, greaterThan(0));
    kasse.raeumeAb();
    expect(kasse.summe, 0);
    expect(kasse.gelegt, isEmpty);
  });

  test('Geldschlitten je Klasse (N11-1: Münzen und Scheine)', () {
    expect(
      kasseDerKlasse(1).geldStuecke.map((s) => '${s.wert}${s.istSchein ? 'S' : 'M'}'),
      ['1M', '2M', '5M', '10M', '20S', '50S'],
    );
    expect(
      kasseDerKlasse(2).geldStuecke,
      hasLength(6),
    );
    expect(
      kasseDerKlasse(3).geldStuecke.map((s) => s.wert),
      containsAll([100, 200, 500]),
    );
    expect(
      kasseDerKlasse(4).geldStuecke.where((s) => !s.istSchein).map((s) => s.wert),
      [1, 2, 5, 10],
    );
    expect(
      kasseDerKlasse(4).geldStuecke.map((s) => s.wert).toList(),
      [1, 2, 5, 10, 20, 50, 100, 200, 500],
      reason: 'Klasse 4 legt mit denselben Stücken wie Klasse 3 (Issue #111)',
    );
  });

  test('Es gibt in keiner Klasse einen 1000-€-Schein (Issue #111)', () {
    for (var klasse = MatheGenerator.minKlasse; klasse <= MatheGenerator.maxKlasse; klasse++) {
      expect(
        kasseDerKlasse(klasse).geldStuecke.map((s) => s.wert),
        everyElement(lessThanOrEqualTo(500)),
        reason: 'Klasse $klasse: größter Schein ist 500 €',
      );
    }
  });

  test('Große Beträge: mit mehreren 500ern legbar und gierigeTipps rechnet korrekt', () {
    final kasse = kasseDerKlasse(4);
    final schein500 = kasse.geldStuecke.firstWhere((s) => s.wert == 500);
    kasse.legeDrauf(schein500);
    kasse.legeDrauf(schein500);
    expect(kasse.summe, 1000);
    expect(kasse.trifftZiel(1000), isTrue);
    kasse.legeDrauf(schein500);
    kasse.legeDrauf(schein500);
    expect(kasse.summe, 2000);
    expect(kasse.trifftZiel(2000), isTrue);

    expect(kasse.gierigeTipps(0), 0);
    expect(kasse.gierigeTipps(1000), 2, reason: '2 × 500');
    expect(kasse.gierigeTipps(2000), 4, reason: '4 × 500');
    expect(kasse.gierigeTipps(1800), 5, reason: '3 × 500 + 200 + 100');
    expect(kasse.gierigeTipps(1900), 5, reason: '3 × 500 + 2 × 200');
    expect(kasse.gierigeTipps(480), 5, reason: '200 + 200 + 50 + 20 + 10');
  });

  test('Wechselgeld-Kontrolle: Schein − Preis ist mit Münzen legbar', () {
    // Typisches Klasse-1-Szenario: 10 € Schein, Ware für 6 € → 4 € Wechselgeld.
    final kasse = kasseDerKlasse(1);
    const schein = 10;
    const preis = 6;
    final ziel = schein - preis;
    var rest = ziel;
    final absteigend = kasse.geldStuecke.toList()
      ..sort((a, b) => b.wert.compareTo(a.wert));
    while (rest > 0) {
      final passt = absteigend.firstWhere((s) => s.wert <= rest);
      kasse.legeDrauf(passt);
      rest -= passt.wert;
    }
    expect(kasse.trifftZiel(ziel), isTrue);
  });
}
