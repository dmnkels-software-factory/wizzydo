import 'package:flutter/widgets.dart';

/// Bestehende Keys des Blitz-Rechen-Duells (N12) – sie bleiben trotz des
/// Bilderbuch-Looks (AP7, Entwurf 07_rechen_duell) stabil. Die interaktiven
/// Bausteine tragen zusätzlich die `touch-`-Keys der Konvention
/// (`touch-zurueck`, `touch-ton`, `touch-liga-info`, `touch-antwort-duell-<n>`).
abstract final class DuellKeys {
  /// Zurück-Knopf der Kopfleiste (umschließt `touch-zurueck`).
  static const Key zurueck = ValueKey<String>('duell-zurueck');

  /// Liga-Badge der Kopfleiste – Tippen öffnet die Liga-Übersicht (umschließt
  /// `touch-liga-info`).
  static const Key ligaInfo = ValueKey<String>('duell-liga-info');

  /// Spielerkarte „Du“ mit den Sternen des Kindes.
  static const Key kindSterne = ValueKey<String>('duell-kind-sterne');

  /// Spielerkarte „Funki“ mit den Sternen des Drachen.
  static const Key dracheSterne = ValueKey<String>('duell-drache-sterne');

  /// Punkte-Badge („240 Punkte“).
  static const Key punkte = ValueKey<String>('duell-punkte');

  /// Serie-Badge („3 richtig · ×2“).
  static const Key streak = ValueKey<String>('duell-streak');

  /// Funki in der Arena (Grafik `drache_denkt` / `drache` / `drache_freut`).
  static const Key drache = ValueKey<String>('duell-drache');

  /// Funkis Sprechblase, sobald er getippt hat (sein Wert).
  static const Key dracheWahl = ValueKey<String>('duell-drache-wahl');

  /// Funkis Sprechblase, während er überlegt.
  static const Key dracheDenkt = ValueKey<String>('duell-drache-denkt');

  /// Spruch-Band mit der Aufgabe.
  static const Key spruch = ValueKey<String>('duell-spruch');

  /// Der Aufgabentext („6 × 4“) auf dem Band – genau ein `Text` darunter.
  static const Key zauberspruch = ValueKey<String>('duell-zauberspruch');

  /// Hinweis nach einer falschen Antwort – bis einschließlich AP2 (Issue 37)
  /// als orangenes Badge über der Arena sichtbar. Seit AP3 kostet eine falsche
  /// Antwort die Aufgabe und wird wie Funkis Treffer nach Time-out
  /// dargestellt; das Duell zeigt den Hinweis nicht mehr. Der Key bleibt als
  /// stabile Benennung für die bestehenden Abnahmetests erhalten.
  static const Key hinweis = ValueKey<String>('duell-hinweis');

  /// Band an Stelle des Spruch-Bands, sobald ein Stern vergeben ist: nach
  /// einem Treffer des Kindes (Lob) und seit dem Auftrag „Super! Weiter
  /// geht’s! auch dann, wenn der Drache den Punkt holt“ auch, wenn Funki den
  /// Stern geholt hat (Trost, [funkiSchneller]). Der Name bleibt stabil –
  /// bestehende Tests finden das Band darüber in beiden Zuständen.
  static const Key lob = ValueKey<String>('duell-lob');

  /// Trost-Band, wenn Funki den Punkt geholt hat (umschließt das Band unter
  /// [lob]); nur in diesem Zustand im Baum, damit der Zustand gezielt
  /// auffindbar ist.
  static const Key funkiSchneller = ValueKey<String>('duell-funki-schneller');

  /// Antwort-Blase [index] (umschließt `touch-antwort-duell-<index>`).
  static Key antwort(int index) => ValueKey<String>('duell-antwort-$index');

  /// Rundenende (bis AP9 im bisherigen Look) mit seinen Knöpfen und Werten.
  static const Key rundenEnde = ValueKey<String>('duell-rundenende');
  static const Key xp = ValueKey<String>('duell-xp');
  static const Key nochmal = ValueKey<String>('duell-nochmal');
  static const Key fertig = ValueKey<String>('duell-fertig');
  static const Key aufstieg = ValueKey<String>('duell-aufstieg');
  static const Key urkunde = ValueKey<String>('duell-urkunde');
  static const Key urkundeName = ValueKey<String>('duell-urkunde-name');
  static const Key punkteEndergebnis = ValueKey<String>(
    'duell-punkte-endergebnis',
  );
  static const Key besteSerie = ValueKey<String>('duell-beste-serie');
  static const Key levelEndergebnis = ValueKey<String>(
    'duell-level-endergebnis',
  );
}

/// Texte des Rechen-Duells im Bilderbuch-Stil (Entwurf 07_rechen_duell). Die
/// Lob- und Rundenende-Texte sind unverändert, die Abnahme prüft sie.
abstract final class DuellTexte {
  static const String du = 'Du';
  static const String funki = 'Funki';
  static const String vs = 'VS';

  /// Hinweis nach einer falschen Antwort (bis AP2). Seit AP3 (Issue 37)
  /// wird eine falsche Antwort als Funkis Treffer dargestellt
  /// ([dracheRichtig]); das Duell zeigt den Hinweis nicht mehr. Der Text
  /// bleibt als stabile Benennung für die bestehenden Abnahmetests erhalten.
  static const String hinweis = 'Fast! Tipp noch einmal.';
  static const String lob = 'Super! Weiter geht’s!';

  /// Trost statt Lob, wenn Funki den Punkt geholt hat (sein Treffer nach
  /// Time-out oder eine falsche Antwort des Kindes): freundlich, ohne Lob.
  static const String funkiSchneller = 'Funki war schneller! Gleich klappt’s.';

  /// Lücke im Spruch-Band.
  static const String frage = '?';

  /// Serie-Badge: „3 richtig · ×2“.
  static String serie(int richtige, int multiplikator) =>
      '$richtige richtig · ×$multiplikator';

  /// Punkte-Badge: „240 Punkte“.
  static String punkte(int punkte) => '$punkte Punkte';

  /// Funki überlegt laut: „Hmm … 6 mal 4 …“ – das Rechenzeichen des
  /// Zauberspruchs wird gesprochen, andere Aufgaben stehen als Text.
  static String dracheDenkt(String zauberspruch) =>
      'Hmm … ${gesprochen(zauberspruch)} …';

  /// Funki murmelt daneben: „Hmm … vielleicht 28?“.
  static String dracheMurmelt(int wahl) => 'Hmm … vielleicht $wahl?';

  /// Funki liegt richtig: „Ich hab’s! 24“.
  static String dracheRichtig(int wahl) => 'Ich hab’s! $wahl';

  /// Ersetzt die Rechenzeichen eines Zauberspruchs durch Wörter
  /// („6 × 4“ → „6 mal 4“); Sachtexte bleiben unverändert.
  static String gesprochen(String zauberspruch) => zauberspruch
      .replaceAll('×', ' mal ')
      .replaceAll('÷', ' geteilt durch ')
      .replaceAll('+', ' plus ')
      .replaceAll('−', ' minus ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
