/// Gesprochene Formen der Texte der App (AP2): Rechenzeichen, Euro und „à“
/// werden für die Sprachausgabe in Worte überführt, reine Rechnungen als
/// Frage („Wie viel ist 7 plus 5?“) gestellt. Mehrere Zeilen eines Bildschirms
/// (Rundenende, Belohnung, Feier) werden mit [saetzeVerbinden] zu einem Satz.
library;

/// Hängt die Teile eines Bildschirms zu einem gesprochenen Satz zusammen:
/// „Runde geschafft!“ + „3 von 3 Sternen“ + „6 XP“ → „Runde geschafft! 3 von
/// 3 Sternen. 6 XP.“ Ein Teil, der schon mit „!“, „?“ oder „.“ endet, wird
/// nur mit einem Leerzeichen angehängt; leere Teile entfallen.
String saetzeVerbinden(Iterable<String> teile) {
  final satz = StringBuffer();
  for (final teil in teile) {
    final text = teil.trim();
    if (text.isEmpty) continue;
    if (satz.isEmpty) {
      satz.write(text);
      continue;
    }
    final vorher = satz.toString();
    final schliesstAb =
        vorher.endsWith('!') || vorher.endsWith('?') || vorher.endsWith('.');
    satz.write(schliesstAb ? ' ' : '. ');
    satz.write(text);
  }
  final text = satz.toString();
  if (text.isEmpty ||
      text.endsWith('!') ||
      text.endsWith('?') ||
      text.endsWith('.')) {
    return text;
  }
  return '$text.';
}

/// Hinweis, wenn auf dem Gerät keine deutsche Stimme vorhanden ist
/// (Anforderung 4: kurz, unaufdringlich, einmal pro Sitzung).
const String vorleseHinweisNichtMoeglich =
    'Vorlesen geht auf diesem Tablet nicht.';

/// Ersetzt die Rechenzeichen eines Zauberspruchs durch Wörter
/// („6 × 4“ → „6 mal 4“, „24 ÷ 6“ → „24 geteilt durch 6“, „3 € + 4 €“ →
/// „3 Euro plus 4 Euro“, „3 Tüten à 5“ → „3 Tüten je 5“); übrige Texte
/// bleiben unverändert. Mehrfache Leerzeichen werden zusammengefasst.
String rechenzeichenGesprochen(String text) => text
    .replaceAll('×', ' mal ')
    .replaceAll('÷', ' geteilt durch ')
    .replaceAll('+', ' plus ')
    .replaceAll('−', ' minus ')
    .replaceAll('€', ' Euro ')
    .replaceAll('à', ' je ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

final RegExp _reineRechnung = RegExp(r'^\d+(?:\s*€)?\s*[+−×÷]\s*\d+(?:\s*€)?$');

/// Vielfach-Kauf des Mathe-Markts („3 Tüten à 5“).
final RegExp _vielfach = RegExp(r'^\d+ \S+ à \d+$');

/// Zauberspruch als gesprochene Aufgabe.
///
/// Reine Rechnungen („7 + 5“, „10 € − 3 €“) werden zur Frage („Wie viel ist
/// 7 plus 5?“), der Vielfach-Kauf („3 Tüten à 5“) zu „3 Tüten je 5. Wie viel
/// ist das?“; Sachtexte tragen ihre Frage schon selbst und werden nur
/// ausgeschrieben.
String aufgabeGesprochen(String zauberspruch) {
  final text = zauberspruch.replaceAll('=', ' ').trim();
  if (_reineRechnung.hasMatch(text)) {
    return 'Wie viel ist ${rechenzeichenGesprochen(text)}?';
  }
  if (_vielfach.hasMatch(text)) {
    return '${rechenzeichenGesprochen(text)}. Wie viel ist das?';
  }
  return rechenzeichenGesprochen(text);
}
