/// Merkliste der gezählten falschen Antworten einer Runde (Issue „Mehrfach-
/// Tipps zählen nicht als Fehler“).
///
/// Wiederholte Tipps auf dieselbe falsche Antwort – dieselbe Option in der
/// Schatzsuche, „Bezahlen“ mit unveränderter falscher Summe im Markt –
/// belasten den Lernstand künftig nur einmal: Pro Aufgabe zählt jede falsche
/// Antwort höchstens einmal als Fehler. Echte neue Fehlversuche (andere
/// Option, geänderte falsche Summe) zählen weiter, und drei echte Fehler
/// senken weiterhin Stufe und Sterne – die Regeln des Lernstands
/// (`lib/mathe/lernstand.dart`) bleiben unverändert, nur die Meldungen aus
/// den Runden werden seltener.
library;

/// Zählt falsche Antworten **einer Runde** (Aufgabe) und meldet nur neue an
/// den Lernstand.
///
/// Eine Instanz gehört zu genau einer Aufgabe: Die Runde erzeugt sie mit dem
/// Auftrag und verwirft sie mit ihm – damit ist die Merkliste bei jeder neuen
/// Runde leer, auch nach einem Abstieg. Sie ist die einzige Stelle, die
/// Fehler aus den Runden an den Lernstand meldet ([antwortMelder], wie ihn
/// die Runden bereits kennen: `Lernstand` ist unveränderlich, der Stand
/// lebt im `ProgressController`).
///
/// Der Schlüssel [melde] ist die falsche Antwort in kanonischer Wertform –
/// der geprüfte Betrag in Euro als `int` (Markt) bzw. die getippte Option
/// (Schatzsuche) – nie ein `double`, damit dieselbe Antwort wirklich
/// dieselbe bleibt.
class RundenFehlerzaehler {
  RundenFehlerzaehler({required void Function(bool richtig)? antwortMelder})
    : _melder = antwortMelder;

  final void Function(bool richtig)? _melder;

  /// Die in dieser Runde bereits gezählten falschen Antworten.
  final Set<Object> _gezaehlt = <Object>{};

  /// Zahl verschiedener falscher Antworten dieser Runde.
  int get anzahl => _gezaehlt.length;

  /// Meldet die falsche Antwort [falscheAntwort]: `true` = in dieser Runde
  /// noch nicht gezählt → an den Lernstand gemeldet (genau einmal);
  /// `false` = bereits gezählt → keine Meldung, kein Versuch.
  bool melde(Object falscheAntwort) {
    if (!_gezaehlt.add(falscheAntwort)) return false;
    _melder?.call(false);
    return true;
  }

  /// Ob [falscheAntwort] in dieser Runde schon gezählt wurde.
  bool bereitsGezaehlt(Object falscheAntwort) =>
      _gezaehlt.contains(falscheAntwort);
}
