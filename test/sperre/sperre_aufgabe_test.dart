import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/sperre/sperre_aufgabe.dart';

/// Generator und Textformat der Sperren-Aufgabe (Issue #85, Spezifikation
/// Anforderung 2, Entwurf Abschnitt 7).
void main() {
  test('1000 Aufgaben: a und b in 12–19, a ≠ b, Produkt dreistellig '
      '(156–342)', () {
    final rng = Random(20261219);
    final faktoren = <int>{};
    final produkte = <int>{};
    for (var i = 0; i < 1000; i++) {
      final aufgabe = erzeugeSperreAufgabe(rng);
      expect(aufgabe.a, inInclusiveRange(12, 19));
      expect(aufgabe.b, inInclusiveRange(12, 19));
      expect(aufgabe.a, isNot(aufgabe.b), reason: '$aufgabe');
      expect(aufgabe.produkt, inInclusiveRange(156, 342));
      expect(aufgabe.produkt, aufgabe.a * aufgabe.b);
      faktoren
        ..add(aufgabe.a)
        ..add(aufgabe.b);
      produkte.add(aufgabe.produkt);
    }
    // Zufällig: Alle acht Faktoren kommen vor – und mit ihnen alle 28
    // ungeordneten Paare (jedes hat ein eigenes Produkt).
    expect(faktoren, unorderedEquals(<int>[12, 13, 14, 15, 16, 17, 18, 19]));
    expect(produkte, hasLength(28));
  });

  test('text ist exakt „a × b“: Multiplikationszeichen U+00D7, je ein '
      'Leerzeichen davor und dahinter, sonst nichts', () {
    const aufgabe = SperreAufgabe(13, 17);
    expect(aufgabe.text, '13 \u00D7 17');
    expect(aufgabe.text.codeUnitAt(3), 0xD7);
    expect(aufgabe.text, isNot(contains('x')));
    expect(aufgabe.text, isNot(contains('*')));
    expect(aufgabe.toString(), '13 \u00D7 17');
    // Wie die Abnahmetests ihn parsen.
    final teile = aufgabe.text.split(' \u00D7 ');
    expect(teile, hasLength(2));
    expect(int.parse(teile[0]) * int.parse(teile[1]), aufgabe.produkt);
    expect(aufgabe.produkt, 221);
  });

  test('Konstruktor lehnt Faktoren außerhalb 12–19 und gleiche Faktoren ab', () {
    expect(() => SperreAufgabe(11, 17), throwsAssertionError);
    expect(() => SperreAufgabe(13, 20), throwsAssertionError);
    expect(() => SperreAufgabe(15, 15), throwsAssertionError);
    expect(const SperreAufgabe(12, 13).produkt, 156);
    expect(const SperreAufgabe(18, 19).produkt, 342);
  });
}
