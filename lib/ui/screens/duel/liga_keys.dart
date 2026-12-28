import 'package:flutter/widgets.dart';

import '../../../games/duell/liga.dart';

/// Bestehende Keys der Liga-Übersicht (N12-3) – sie bleiben trotz des
/// Bilderbuch-Looks (AP8, Entwurf 08_ligen) stabil. Der Index ist weiter der
/// Liga-Index (Holz = 0 … Gold = 3), unabhängig von der Reihenfolge auf dem
/// Bildschirm (der Entwurf zeigt Gold oben). Die interaktiven Bausteine tragen
/// zusätzlich die `touch-`-Keys der Konvention (`touch-zurueck`, `touch-ton`,
/// `touch-liga-spielen`, `touch-sprechblase`).
abstract final class LigaKeys {
  /// Zurück-Knopf der Kopfleiste (umschließt `touch-zurueck`).
  static const Key zurueck = ValueKey<String>('liga-zurueck');

  /// Karte der Liga [index] (0 = Holz … 3 = Gold).
  static Key karte(int index) => ValueKey<String>('liga-karte-$index');

  /// Medaille der Liga [index] (`liga_holz` … `liga_gold` aus `assets/ui/`).
  static Key urkunde(int index) => ValueKey<String>('liga-urkunde-$index');

  /// Status der Karte: Statustext („Noch gesperrt“, „Urkunde geschafft!“)
  /// oder die Sieg-Kreise („2 von 3 Siegen“).
  static const Key status = ValueKey<String>('liga-status');

  /// Knopf „Spielen“ der aktuellen Liga (umschließt `touch-liga-spielen`).
  static const Key spielen = ValueKey<String>('liga-spielen');

  /// Funki über den Karten (`drache_freut`).
  static const Key drache = ValueKey<String>('liga-drache');

  /// Wizzys Sprechblase (umschließt `touch-sprechblase`).
  static const Key sprechblase = ValueKey<String>('liga-sprechblase');
}

/// Texte der Liga-Übersicht im Bilderbuch-Stil (Entwurf 08_ligen).
abstract final class LigaTexte {
  static const String titel = 'Ligen';
  static const String gesperrt = 'Noch gesperrt';
  static const String geschafft = 'Urkunde geschafft!';
  static const String siege = 'Siege';
  static const String spielen = 'Spielen';

  /// Wizzys Satz: „Noch 1 Sieg bis zur Silber-Urkunde!“ – in der höchsten
  /// Liga mit allen Urkunden „Alle Urkunden geschafft – du bist Meister!“.
  static String wizzyText({
    required int siegeBisAufstieg,
    required DuellLiga liga,
    required bool alleUrkunden,
  }) {
    if (alleUrkunden) return 'Alle Urkunden geschafft – du bist Meister!';
    final rest = siegeBisAufstieg;
    return 'Noch $rest ${rest == 1 ? 'Sieg' : 'Siege'} bis zur '
        '${kurzName(liga)}-Urkunde!';
  }

  /// Name ohne „-Liga“ („Silber-Liga“ → „Silber“).
  static String kurzName(DuellLiga liga) =>
      liga.anzeigeName.replaceFirst('-Liga', '');
}
