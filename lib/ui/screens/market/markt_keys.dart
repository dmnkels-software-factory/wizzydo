import 'package:flutter/widgets.dart';

import '../../../games/markt/kasse.dart';
import '../../../games/markt/szenarien.dart';

/// Bestehende Keys des Mathe-Markts (N11) – sie bleiben trotz des
/// Bilderbuch-Looks stabil (Abnahme der Rolle Test). Die interaktiven
/// Bausteine tragen zusätzlich die `touch-`-Keys der Konvention.
abstract final class MarktKeys {
  /// Zurück-Knopf der Kopfleiste (umschließt `touch-zurueck`).
  static const Key zurueck = ValueKey<String>('markt-zurueck');

  /// Wizzys Satz zum Auftrag (die Sprechblase; im Lob die Lob-Zeile) –
  /// genau ein `Text` darin, als `Text.rich` mit hervorgehobenen Waren.
  static const Key spruch = ValueKey<String>('markt-spruch');

  /// Tisch-Karte („Auf dem Tisch“) mit dem Geld und der Summe.
  static const Key tisch = ValueKey<String>('markt-tisch');

  /// Die sichtbare Summe auf dem Tisch („13 €“).
  static const Key summe = ValueKey<String>('markt-summe');

  /// Hinweis nach einem falschen Betrag („Fast! Zähl die Münzen nochmal.“).
  static const Key hinweis = ValueKey<String>('markt-hinweis');

  /// Lob-Zeile, solange die Kasse klingelt („Super! Die Kasse klingelt!“).
  static const Key lob = ValueKey<String>('markt-lob');

  /// Früherer Knopf „Zurücklegen“ (Entwurf: „Zurück“ mit Bogen-Pfeil). Der
  /// Knopf ist seit Issue 6 weg (er nahm dem Kind das Geld weg, ohne dass es
  /// das verstand); der Key bleibt für stabile Tests unverändert – kein
  /// Widget der App trägt ihn mehr.
  static const Key zuruecklegen = ValueKey<String>('markt-zuruecklegen');

  /// „Bezahlen“ – die Kasse.
  static const Key bezahlen = ValueKey<String>('markt-bezahlen');

  /// Geldstück [wert] im Geld-Schlitten (Münze oder Schein).
  static Key stueck(GeldStueck stueck) => ValueKey<String>(
    'markt-${stueck.istSchein ? 'schein' : 'muenze'}-${stueck.wert}',
  );

  /// Ware [index] der Waren-Reihe (Key trägt das Motiv, wie bisher).
  static Key ware(int index, String motiv) =>
      ValueKey<String>('markt-ware-$index-$motiv');

  /// Die beiden Stapel des Stapel-Vergleichs.
  static const Key stapelA = ValueKey<String>('markt-stapel-a');
  static const Key stapelB = ValueKey<String>('markt-stapel-b');

  /// Äpfel-Haufen und Tüten des Teilen-Szenarios.
  static const Key teilenAepfel = ValueKey<String>('markt-teilen-aepfel');
  static const Key teilenTueten = ValueKey<String>('markt-teilen-tueten');

  /// Antwort-Blase [index] (umschließt `touch-antwort-markt-<index>`).
  static Key antwort(int index) => ValueKey<String>('markt-antwort-$index');
}

/// Texte des Mathe-Markts im Bilderbuch-Stil (Entwurf 06_mathe_markt). Hinweis
/// und Lob sind unverändert, die Abnahme prüft sie.
abstract final class MarktTexte {
  /// Zeile über der Summe (Käufe, Vielfach-Kauf).
  static const String tisch = 'Auf dem Tisch';

  /// Zeile über der Summe im Verkäufer-Szenario.
  static const String wechselgeld = 'Wechselgeld';

  static const String hinweis = 'Fast! Zähl die Münzen nochmal.';

  /// Hinweis-Banner bei „Bezahlen“ mit leerem Tisch (Issue 86): ein Hinweis,
  /// keine Fehlerreaktion, kein Versuch.
  static const String hinweisLeererTisch = 'Leg erst Geld auf den Tisch!';

  /// Hinweis-Banner bei „Bezahlen“ mit einer bereits gezählten falschen
  /// Summe (Issue 86): kein weiterer Fehler, kein Versuch.
  static const String hinweisWiederholt = 'Schon probiert! Rechne noch mal.';

  /// Hinweis-Banner bei erneutem Tipp auf eine bereits gezählte falsche
  /// Antwort-Blase (Stapel-Vergleich, Teilen, Zählen; Issue 86).
  static const String hinweisWiederholtBlase =
      'Schon probiert! Such eine andere Zahl.';

  static const String lob = 'Super! Die Kasse klingelt!';

  /// Der grüne Knopf der Kasse: „Bezahlen“, wenn das Kind Geld hinlegt (Kunde,
  /// Vielfach-Kauf) – und „Fertig“, wenn es als Verkäufer Wechselgeld
  /// herausgibt (Issue 6: „Bezahlen“ verwirrte dort, das Kind kassiert nicht).
  /// Der frühere Knopf „Zurück“ (`MarktTexte.zuruecklegen`) ist entfallen.
  static const String bezahlen = 'Bezahlen';
  static const String fertig = 'Fertig';

  /// Lücke auf den Antwort-Blasen, solange keine Zahl steht (nur Tests).
  static const String frage = '?';
}

/// Wizzys Satz zum Auftrag (Entwurf: „Ich nehme den **Ball** und das
/// **Buch**. Wie viel kostet das?“): der Klartext für Semantik und Tests
/// sowie die hervorgehobenen Stellen (Waren, Geldbeträge) in Lila-Dunkel.
class MarktSatz {
  const MarktSatz(this.text, [this.akzente = const <String>[]]);

  /// Der ganze Satz.
  final String text;

  /// Teilstrings des Satzes, die in Lila-Dunkel hervorgehoben werden – in
  /// der Reihenfolge, in der sie im Satz stehen.
  final List<String> akzente;

  /// Der Satz als TextSpan in [stil]: die Akzente in [akzentFarbe], der Rest
  /// im Stil.
  TextSpan span(TextStyle stil, {required Color akzentFarbe}) {
    final kinder = <InlineSpan>[];
    var rest = text;
    for (final akzent in akzente) {
      final stelle = rest.indexOf(akzent);
      if (stelle < 0) continue;
      if (stelle > 0) kinder.add(TextSpan(text: rest.substring(0, stelle)));
      kinder.add(
        TextSpan(
          text: akzent,
          style: stil.copyWith(color: akzentFarbe),
        ),
      );
      rest = rest.substring(stelle + akzent.length);
    }
    if (rest.isNotEmpty) kinder.add(TextSpan(text: rest));
    return TextSpan(style: stil, children: kinder);
  }

  /// Satz zum Kundenauftrag [auftrag] – je Szenario:
  /// - Kunde: „Ich nehme den Apfel und das Buch. Wie viel kostet das?“
  ///   (nur die beiden Waren des Auftrags, nie die dritte im Regal)
  /// - Verkäufer: „… und zahle mit 10 €. Wie viel Wechselgeld bekomme ich?“
  /// - Vielfach-Kauf: „Ich nehme 3 Bälle für je 5 €. Wie viel kostet das?“
  /// - Stapel-Vergleich: „Welcher Stapel hat mehr Äpfel? Wie viele mehr?“
  /// - Teilen: „18 Äpfel gerecht auf 3 Tüten. Wie viele in jede Tüte?“
  static MarktSatz fuer(MarktAuftrag auftrag) {
    const vergleich = MarktSatz(
      'Welcher Stapel hat mehr Äpfel? Wie viele mehr?',
    );
    switch (auftrag.art) {
      case MarktAuftragArt.kunde:
        // Die beiden Waren des Auftrags (Entwurf 06: „… den Ball und das
        // Buch“) – die dritte Ware im Regal bleibt ungenannt.
        final waren = auftrag.waren;
        if (waren.length < 2) return vergleich;
        final a = waren[0];
        final b = waren[1];
        return MarktSatz(
          'Ich nehme ${a.artikel} ${a.name} und ${b.artikel} ${b.name}. '
          'Wie viel kostet das?',
          <String>[a.name, b.name],
        );
      case MarktAuftragArt.verkaeufer:
        if (auftrag.waren.isEmpty) return vergleich;
        final ware = auftrag.waren.single;
        final schein = auftrag.schein ?? 0;
        return MarktSatz(
          'Ich nehme ${ware.artikel} ${ware.name} und zahle mit $schein €. '
          'Wie viel Wechselgeld bekomme ich?',
          <String>[ware.name, '$schein €'],
        );
      case MarktAuftragArt.vielfach:
        final n = auftrag.aufgabe.zahlen.isNotEmpty
            ? auftrag.aufgabe.zahlen.first
            : auftrag.waren.length;
        if (n == 0 || auftrag.waren.isEmpty) return vergleich;
        final preis = auftrag.waren.first.preis;
        final plural = n == 1
            ? auftrag.waren.first.name
            : auftrag.waren.first.plural;
        return MarktSatz(
          'Ich nehme $n $plural für je $preis €. Wie viel kostet das?',
          <String>['$n $plural', '$preis €'],
        );
      case MarktAuftragArt.vergleich:
        return vergleich;
      case MarktAuftragArt.teilen:
        final aepfel = auftrag.teilenAepfel;
        final tueten = auftrag.teilenTueten;
        return MarktSatz(
          '$aepfel Äpfel gerecht auf $tueten Tüten. Wie viele in jede Tüte?',
          <String>['$aepfel Äpfel', '$tueten Tüten'],
        );
      case MarktAuftragArt.zaehlen:
        // Einstiegsstufe (AP5): die Anzahl steht nirgends im Satz.
        return const MarktSatz('Wie viele Äpfel hat der Stapel? Zähl sie!');
    }
  }
}
