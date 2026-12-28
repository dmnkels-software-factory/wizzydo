/// Ligen des Blitz-Rechen-Duells (N12, Entwurf Abschnitt 4).
///
/// Aufstieg nach [siegeBisAufstieg] Siegen je Liga (Entwurfsentscheidung,
/// Abschnitt 3): Holz → Bronze → Silber → Gold. Jeder Aufstieg schaltet die
/// Urkunde der geschafften Liga als Sticker frei (Anbindung an lib/progress).
///
/// Reines Dart ohne Flutter-Importe, damit `lib/progress` die Aufstiegslogik
/// ohne UI-Abhängigkeit nutzen kann (Anforderung 13 des Grundgerüsts).
enum DuellLiga {
  /// Startliga.
  holz('Holz-Liga'),

  /// Erste Aufstiegsliga.
  bronze('Bronze-Liga'),

  /// Zweite Aufstiegsliga.
  silber('Silber-Liga'),

  /// Höchste Liga – hier gibt es die Gold-Urkunde.
  gold('Gold-Liga');

  const DuellLiga(this.anzeigeName);

  /// Freundlicher Name für die Anzeige („Holz-Liga“).
  final String anzeigeName;

  /// Anzahl der Ligen – const-Navigation ohne `values.length` (das in
  /// const-Konstruktoren von `lib/progress` nicht auswertbar ist).
  static const int anzahl = 4;

  /// Siege je Liga bis zum Aufstieg (Entwurf, Abschnitt 3).
  static const int siegeBisAufstieg = 3;

  /// Liga an Position [index] (0-basiert, Holz = 0).
  static DuellLiga fuerIndex(int index) {
    RangeError.checkValueInInterval(index, 0, values.length - 1, 'index');
    return values[index];
  }
}
