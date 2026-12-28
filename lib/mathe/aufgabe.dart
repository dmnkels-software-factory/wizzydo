/// Modell einer Mathe-Aufgabe (N10, Entwurf Abschnitt 3).
///
/// Eine Aufgabe ist bewusst kein „Aufgabenblatt“: Sie trägt ihren Text als
/// [zauberspruch] (z. B. „7 + 8“ oder ab Klasse 3 einen kurzen Sachtext) und
/// immer fertige Antwort-[optionen] zum Antippen – keine Tastatureingabe
/// (Annahme der Spezifikation). Reine Dart-Klasse ohne Flutter-Importe, damit
/// der Generator direkt unit-testbar ist.
library;

/// Familien von Aufgaben entlang der Schwierigkeitsgeraden (Klasse 1–4).
///
/// Nicht jedes Spiel nutzt jede Familie: Die Schatzsuche (N10) fragt
/// Rechen- und Sachaufgaben, der Mathe-Markt (N11) zusätzlich die Geld- und
/// Vergleichsfamilien sowie ab Klasse 3 Vielfach-Käufe und Teilen – erzeugt
/// wird alles von **einem** Generator.
enum Aufgabenfamilie {
  /// Addition („7 + 8“).
  add,

  /// Subtraktion ohne Unterschreitung der 0.
  sub,

  /// Malnehmen (kleines 1×1 bzw. 3-stellig × 1-stellig).
  mul,

  /// Teilen ohne Rest.
  div,

  /// Geldbeträge zusammenzählen („3 € + 4 €“).
  geldSumme,

  /// Wechselgeld herausgeben (Schein − Preis).
  wechselgeld,

  /// Anzahlen vergleichen („Wie viele mehr?“).
  anzahlVergleich,

  /// Vielfach-Käufe („3 Tüten à 5 Äpfel“).
  vielfache,

  /// Eingekleidete Sachaufgabe (ab Klasse 3).
  sach,

  /// Zählen (Einstiegsstufe für Vorschulkinder, AP5): „Wie viele?“ – die
  /// Anzahl steht in `zahlen`; nur der Mathe-Markt kann sie darstellen
  /// (Apfel-Stapel), die übrigen Spiele fragen stattdessen Plus bis 10.
  zaehlen,
}

/// Eine konkrete Aufgabe für ein Spiel.
class MatheAufgabe {
  const MatheAufgabe({
    required this.klasse,
    required this.familie,
    required this.zauberspruch,
    required this.antwort,
    required this.optionen,
    this.zahlen = const <int>[],
  }) : assert(
         klasse >= 0 && klasse <= 4,
         'klasse muss 0 (Einstiegsstufe) .. 4 sein.',
       ),
       assert(antwort >= 0, 'Antworten sind nie negativ.'),
       assert(optionen.length >= 3, 'Mindestens 3 Antwort-Optionen.');

  /// Stufe, für die die Aufgabe erzeugt wurde: 0 = Einstiegsstufe für
  /// Vorschulkinder (Zählen und Plus bis 10, AP5), sonst Klassenstufe 1..4.
  final int klasse;

  /// Art der Aufgabe (siehe [Aufgabenfamilie]).
  final Aufgabenfamilie familie;

  /// Aufgabentext: Kurze Rechnung („7 + 8“) oder Sachtext ab Klasse 3.
  final String zauberspruch;

  /// Richtige Antwort (nie negativ, im Zahlenraum der Klasse).
  final int antwort;

  /// Antwort-Optionen inklusive der richtigen, gemischt.
  ///
  /// 3 Optionen in Klasse 1–2, 4 Optionen in Klasse 3–4 (Entwurf, offener
  /// Punkt „Anzahl der Antwort-Optionen“).
  final List<int> optionen;

  /// Operanden der Aufgabe in der Reihenfolge des [zauberspruchs] (z. B.
  /// `[3, 4]` für „3 € + 4 €“, `[10, 3]` für „10 € − 3 €“, `[3, 5]` für
  /// „3 Tüten à 5“, `[18, 3]` für „18 ÷ 3“).
  ///
  /// N11: Der Mathe-Markt malt seine Preisschilder, Scheine, Stapel – und im
  /// Teilen-Szenario den Äpfel-Haufen mit Tüten – aus diesen Operanden statt
  /// Aufgabentexte zu parsen. Die übrigen Rechenfamilien (±, ×, Sachaufgaben)
  /// tragen keine Operanden – kein Spiel braucht sie dort bislang.
  final List<int> zahlen;

  @override
  String toString() =>
      'MatheAufgabe($zauberspruch = $antwort, Klasse $klasse, '
      '$familie, Optionen $optionen)';
}
