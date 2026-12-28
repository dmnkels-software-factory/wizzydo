import 'dart:math';

import 'sperre_aufgabe.dart';

/// Ergebnis von [SperreLogik.bestatigen].
enum SperrePruefung { richtig, falsch, abgebrochen }

/// Eingabe- und Versuchslogik der Erwachsenen-Sperre (Issue #85, Entwurf
/// Abschnitt 3) – reines Dart ohne Flutter; der Dialog
/// (`sperre_dialog.dart`) ist nur ihre Ansicht.
///
/// Die Logik hält den gesamten Zustand eines Sperren-Durchlaufs: die aktuelle
/// Aufgabe, die getippten Ziffern (höchstens [maxZiffern] – alle Produkte
/// sind dreistellig) und die Zahl der Fehlversuche (0 … [maxFehlversuche]).
/// Nichts wird gespeichert: Jedes Öffnen der Sperre beginnt mit einer neuen
/// Aufgabe und null Fehlversuchen (Spezifikation Anforderung 8).
class SperreLogik {
  /// Erzeugt die Logik mit einer ersten Aufgabe aus [aufgabe] oder – falls
  /// nicht gegeben – aus [rng] (ohne `rng`: echt zufällig).
  SperreLogik({Random? rng, SperreAufgabe? aufgabe})
    : _rng = rng ?? Random(),
      _aufgabe = aufgabe ?? erzeugeSperreAufgabe(rng ?? Random());

  /// Fehlversuche bis zum Abbruch: Nach drei falschen Antworten schließt der
  /// Dialog ohne Aktion (Spezifikation Anforderung 5).
  static const int maxFehlversuche = 3;

  /// Höchstens so viele Ziffern; weitere Tipps werden ignoriert.
  static const int maxZiffern = 3;

  /// Anzeige, solange keine Ziffer getippt ist.
  static const String platzhalter = '—';

  final Random _rng;
  SperreAufgabe _aufgabe;
  String _eingabe = '';
  int _fehlerVersuche = 0;

  /// Die aktuelle Aufgabe.
  SperreAufgabe get aufgabe => _aufgabe;

  /// Die getippten Ziffern als Zahl (z. B. „156“) oder der Platzhalter „—“.
  /// Eine führende Null wird nicht angenommen (kein Produkt beginnt mit 0),
  /// die Ziffernfolge ist damit immer die kanonische Zahl.
  String get anzeige => _eingabe.isEmpty ? platzhalter : _eingabe;

  /// Ob bereits eine Ziffer getippt ist („Bestätigen“ erst dann freigeschaltet).
  bool get hatEingabe => _eingabe.isNotEmpty;

  /// Bisherige falsche Antworten (0 … [maxFehlversuche]).
  int get fehlerVersuche => _fehlerVersuche;

  /// Noch erlaubte falsche Antworten, bevor die Sperre abbricht.
  int get restlicheVersuche => maxFehlversuche - _fehlerVersuche;

  /// Hängt die Ziffer [z] (0–9) an. Mehr als [maxZiffern] Ziffern und eine
  /// führende Null werden ignoriert.
  void tippeZiffer(int z) {
    assert(z >= 0 && z <= 9, 'Nur Ziffern 0–9.');
    if (_eingabe.length >= maxZiffern) return;
    if (_eingabe.isEmpty && z == 0) return;
    _eingabe += String.fromCharCode(0x30 + z);
  }

  /// Entfernt die letzte getippte Ziffer (ohne Eingabe: wirkungslos).
  void loescheZiffer() {
    if (_eingabe.isEmpty) return;
    _eingabe = _eingabe.substring(0, _eingabe.length - 1);
  }

  /// Prüft die Eingabe gegen [aufgabe]:
  /// - richtig: [SperrePruefung.richtig] – der Aufrufer führt die geschützte
  ///   Aktion aus;
  /// - falsch: [SperrePruefung.falsch] – sofort eine neue Aufgabe und leere
  ///   Eingabe;
  /// - dritte falsche Antwort (auch eine leere Eingabe zählt als falsch):
  ///   [SperrePruefung.abgebrochen] – der Aufrufer schließt ohne Aktion.
  SperrePruefung bestatigen() {
    if (_eingabe == _aufgabe.produkt.toString()) {
      return SperrePruefung.richtig;
    }
    _fehlerVersuche++;
    _eingabe = '';
    if (_fehlerVersuche >= maxFehlversuche) {
      return SperrePruefung.abgebrochen;
    }
    _aufgabe = erzeugeSperreAufgabe(_rng);
    return SperrePruefung.falsch;
  }
}
