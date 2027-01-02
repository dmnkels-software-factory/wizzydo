import 'package:flutter/widgets.dart';

/// Bestehende Keys der Zahlen-Schatzsuche (N10) – sie bleiben trotz des
/// Bilderbuch-Looks stabil (Abnahme der Rolle Test, `abnahme_helfer`).
/// Die interaktiven Bausteine tragen zusätzlich die `touch-`-Keys der
/// Konvention (`touch-zurueck`, `touch-ton`, `touch-antwort-<n>`).
abstract final class SchatzKeys {
  /// Zurück-Knopf der Kopfleiste (umschließt `touch-zurueck`).
  static const Key zurueck = ValueKey<String>('schatz-zurueck');

  /// Der Zauberspruch (Aufgabentext) auf dem Spruch-Band – genau ein `Text`
  /// darunter, damit die Abnahme ihn lesen und ausrechnen kann.
  static const Key zauberspruch = ValueKey<String>('schatz-zauberspruch');

  /// Hinweis nach einer falschen Antwort. Ein abgelaufenes Zeitfenster zeigt
  /// ihn nicht (Issue #2): Nachdenken kostet keinen Versuch.
  static const Key hinweis = ValueKey<String>('schatz-hinweis');

  /// Lob-Band während des Laufs zur nächsten Truhe.
  static const Key lob = ValueKey<String>('schatz-lob');

  /// Antwort-Kristall [index] (umschließt `touch-antwort-<index>`).
  static Key antwort(int index) => ValueKey<String>('schatz-antwort-$index');

  /// Truhe [index] der Karte (Issue #11) – je Ebene ihr äußerstes Widget, nur
  /// im Baum, wenn die Ebene sichtbar ist; `tester.getRect` liefert den
  /// Anzeige-Rahmen (skaliert, versetzt, gedreht). So findet die Abnahme die
  /// Ebenen je Truhe ohne Zählung über die Bild-Finder.
  ///
  /// Geschlossene Truhe (offen < 0,4): die Grafik `truhe.png` unter dem
  /// Wackel-`Transform` (Drehwinkel aus der Matrix) – [truheGeschlossen].
  /// Das Glühen (Silhouette, `Opacity` mit der Deckkraft) gibt es bei jeder
  /// Truhe, bei offener mit Deckkraft 0 – [truheGluehen]. Offene Truhe
  /// (offen ≥ 0,4) stapelt vier Ebenen – [truheStrahlen] (`Opacity`),
  /// [truheDeckel] (`Transform.scale`), [truheSchatz] (`Transform.translate`
  /// über der `Opacity`), [truheKoerper] (das Bild).
  static Key truheGeschlossen(int index) =>
      ValueKey<String>('schatz-truhe-geschlossen-$index');

  static Key truheGluehen(int index) =>
      ValueKey<String>('schatz-truhe-gluehen-$index');

  static Key truheStrahlen(int index) =>
      ValueKey<String>('schatz-truhe-strahlen-$index');

  static Key truheDeckel(int index) =>
      ValueKey<String>('schatz-truhe-deckel-$index');

  static Key truheSchatz(int index) =>
      ValueKey<String>('schatz-truhe-schatz-$index');

  static Key truheKoerper(int index) =>
      ValueKey<String>('schatz-truhe-koerper-$index');

  /// Flamme [index] der Fackel-Pille (Issue #11 AP2) – das `Transform.scale`
  /// der Flamme (Skalierung 1, beim Entzünden 1 → 1,5 → 1 um die Mitte; im
  /// Widget unter dem Key steht die Matrix); nur im Baum, wenn die Flamme
  /// dargestellt wird (auch verloschen/grau). Brennend ist sie, wenn über
  /// ihrem Bild kein `ColorFiltered` liegt; `tester.getRect` liefert den
  /// Rahmen ohne die Puls-Skalierung (die Mitte bleibt bei beiden gleich).
  static Key fackel(int index) => ValueKey<String>('schatz-fackel-$index');

  /// Der fliegende Edelstein (Issue #11 AP2): die Bildfläche unter dem
  /// `Transform` seiner Bahn von der offenen Truhe zur Flamme (das Bild
  /// `edelstein.png`) – nur im Baum, solange der Flug läuft; `tester.getRect`
  /// liefert den skalierten und verschobenen Anzeige-Rahmen (Mitte und Breite
  /// auf der Bahn, 48 → 24 im Entwurf).
  static const Key edelstein = ValueKey<String>('schatz-edelstein');
}

/// Texte der Schatzsuche im Bilderbuch-Stil (Entwurf 05_schatzsuche; die
/// Hinweis- und Lob-Texte sind unverändert, die Abnahme prüft sie).
abstract final class SchatzTexte {
  /// Badge über dem Spruch-Band.
  static const String zauberspruch = 'Zauberspruch';

  static const String hinweis = 'Fast! Probier es nochmal.';

  /// Hinweis-Banner bei einem wiederholten Tipp auf eine bereits gezählte
  /// falsche Option (Issue 86, Entwurf Abschnitt 4): ein Hinweis, keine
  /// Fehlerreaktion – kein Ton, kein orangenes Wackeln, kein weiterer Fehler.
  static const String hinweisWiederholt =
      'Schon probiert! Such eine andere Zahl.';

  static const String lob = 'Super! Die Truhe ist offen!';

  /// Lücke im Spruch-Band.
  static const String frage = '?';
}
