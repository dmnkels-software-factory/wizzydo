import 'dart:math';

/// Rechenaufgabe der Erwachsenen-Sperre (Issue #85, Spezifikation
/// Anforderung 2): eine Multiplikation „a × b“ mit zwei verschiedenen
/// Faktoren aus 12 bis 19 – jenseits des kleinen und großen Einmaleins, für
/// Erwachsene aber im Kopf lösbar. Alle Produkte sind dreistellig
/// (156–342), die Eingabe braucht damit höchstens drei Ziffern.
class SperreAufgabe {
  const SperreAufgabe(this.a, this.b)
    : assert(
        a >= minFaktor && a <= maxFaktor,
        'Faktor a muss zwischen $minFaktor und $maxFaktor liegen.',
      ),
        assert(
          b >= minFaktor && b <= maxFaktor,
          'Faktor b muss zwischen $minFaktor und $maxFaktor liegen.',
        ),
        assert(a != b, 'Die Faktoren müssen verschieden sein.');

  /// Kleinster und größter Faktor (einschließlich).
  static const int minFaktor = 12;
  static const int maxFaktor = 19;

  /// Multiplikationszeichen (U+00D7) zwischen den Faktoren.
  static const String malZeichen = '\u00D7';

  /// Erster Faktor.
  final int a;

  /// Zweiter Faktor.
  final int b;

  /// Die gesuchte Antwort.
  int get produkt => a * b;

  /// Die Aufgabe als lesbarer Text, exakt „a × b“: Multiplikationszeichen
  /// U+00D7 mit je einem Leerzeichen davor und dahinter, sonst nichts –
  /// dieses Format lesen die Abnahmetests (Key `sperre_aufgabe`).
  String get text => '$a $malZeichen $b';

  @override
  String toString() => text;
}

/// Erzeugt eine neue Aufgabe mit [rng]: a und b zufällig und verschieden aus
/// [SperreAufgabe.minFaktor] … [SperreAufgabe.maxFaktor].
SperreAufgabe erzeugeSperreAufgabe(Random rng) {
  final spanne = SperreAufgabe.maxFaktor - SperreAufgabe.minFaktor + 1;
  final a = SperreAufgabe.minFaktor + rng.nextInt(spanne);
  // b aus den übrigen Werten: eine Stufe unterhalb von a verschieben.
  var b = SperreAufgabe.minFaktor + rng.nextInt(spanne - 1);
  if (b >= a) b += 1;
  return SperreAufgabe(a, b);
}
