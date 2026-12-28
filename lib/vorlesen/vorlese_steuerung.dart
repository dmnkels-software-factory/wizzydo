import 'dart:async' show scheduleMicrotask, unawaited;

import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'vorlese_texte.dart';
import 'vorleser.dart';

/// Art eines vorgelesenen Texts – bestimmte, welche Meldung gewinnt, wenn
/// mehrere Widgets im selben Frame melden (z. B. beim ersten Aufbau eines
/// Screens die Aufgabe und eine Sprechblase): die Aufgabe vor der Blase, die
/// Blase vor dem Hinweis, der Hinweis vor dem Lob, das Lob vor reinen Infos.
enum VorleseArt {
  /// Rein auskunftgebender Text („Sticker 2 · Teil 2 von 3“).
  info,

  /// Lob-Band („Super! Die Truhe ist offen!“).
  lob,

  /// Hinweis nach einem Fehler, Rundenende, Feier.
  hinweis,

  /// Sprechblase (Wizzy, Funki).
  sprechblase,

  /// Rechenaufgabe (Spruch-Band, Kundenauftrag).
  aufgabe,
}

/// Zentrale Vorlese-Steuerung (AP2, Entwurf Abschnitt 1): ChangeNotifier in
/// der App-Wurzel, per [VorleseScope] verteilt.
///
/// - **Automatik:** Widgets melden ihren Text beim ersten Erscheinen und bei
///   Textwechsel ([melden]); die Steuerung stoppt eine laufende Wiedergabe
///   und spricht den neuen Text. Gleicher Text wie aktuell wird nicht
///   erneut gesprochen (kein Flackern bei Rebuilds).
/// - **Wiederholen:** Der Vorlese-Knopf meldet denselben Text mit
///   `erzwingen` – stoppt die laufende Wiedergabe und spielt ihn erneut ab.
/// - **Vorrang:** Mehrere Meldungen eines Frames werden gebündelt; die
///   wichtigste ([VorleseArt], Rang) gewinnt, Duplikate des aktuellen Texts
///   fallen vorher heraus. So bleibt beim Aufbau eines Screens die Aufgabe
///   stehen und wird nicht von Funkis Blase oder einem Hinweis verdrängt.
/// - **Keine Stimme:** Meldet der [Vorleser] keine deutsche Stimme, erscheint
///   einmal pro Sitzung der Hinweis [vorleseHinweisNichtMoeglich] über
///   [hinweisZeigen] (SnackBar der App-Wurzel); alles bleibt bedienbar.
/// - **Antwort-Timer:** [spricht] zeigt laufende Wiedergabe an – Duell und
///   Schatzsuche lassen ihre Timer in der Zeit stillstehen. Hängt das
///   Einrichten der Stimme, endet die Wiedergabe spätestens mit der
///   Zeitgrenze der [SprachAusgabe] (Issue #88 AP4) – die Timer laufen
///   weiter, das Spiel bleibt ohne Stimme bedienbar.
/// - **Spielstart:** [spielStart] startet das Einrichten entkoppelt und
///   erlaubt nach einem Fehlschlag den nächsten Versuch.
/// - **Stopp:** [stoppen] bei Screenwechsel und App-Pause.
///
/// Die Meldungen werden pro Frame gebündelt (Mikrotask), nie in build
/// gesprochen; das Sprechen selbst läuft asynchron außerhalb des Frames.
class VorleseSteuerung extends ChangeNotifier {
  VorleseSteuerung({required this.vorleser, this.fehlerMelder});

  /// Sprachausgabe, über die gesprochen wird.
  final Vorleser vorleser;

  /// Meldet Fehler des Vorlesers, ohne zu werfen (Sentry, falls aktiv).
  final VorleseFehlerMelder? fehlerMelder;

  /// Blendet den Hinweis ein (von der App-Wurzel gesetzt; SnackBar).
  void Function(String text)? hinweisZeigen;

  String? _aktuell;
  bool _spricht = false;
  bool _hinweisGezeigt = false;
  bool _entsorgt = false;

  /// Laufende Nummer der Wiedergabe: eine ältere beendet sich, ohne den
  /// Zustand einer neueren zu überschreiben.
  int _folge = 0;

  final List<_Meldung> _warteschlange = <_Meldung>[];
  bool _spuelenGeplant = false;

  /// Der aktuell (zuletzt) vorgelesene Text; `null` nach [stoppen].
  String? get aktuell => _aktuell;

  /// Läuft gerade eine Wiedergabe? (Antwort-Timer der Spiele warten.)
  bool get spricht => _spricht;

  /// Ob der Hinweis „Vorlesen geht auf diesem Tablet nicht.“ diese Sitzung
  /// schon gezeigt wurde.
  bool get hinweisGezeigt => _hinweisGezeigt;

  /// Neuer Spielstart (Issue #88 AP4): Das Einrichten einer
  /// [SprachAusgabe] startet entkoppelt (`unawaited`) – es blockiert weder
  /// den Rundenbeginn noch die Antwort-Timer, und hängt es über seine
  /// Zeitgrenze, läuft das Spiel ohne Stimme weiter. Nach einem Fehlschlag
  /// erlaubt erst der nächste Spielstart den nächsten Versuch
  /// ([SprachAusgabe.sitzungBeginn]); die Spiele rufen das beim Öffnen ihres
  /// Screens. Ohne [SprachAusgabe] (anderer [Vorleser]) geschieht nichts.
  void spielStart() {
    final vorleser = this.vorleser;
    if (vorleser is! SprachAusgabe) return;
    vorleser.sitzungBeginn();
    unawaited(vorleser.initialisieren());
  }

  /// Meldet einen angezeigten Text.
  ///
  /// [art] regelt den Vorrang gegen andere Meldungen desselben Frames; mit
  /// [erzwingen] wird derselbe Text erneut gesprochen (Vorlese-Knopf: erst
  /// stoppen, dann wiederholen).
  void melden(String text, {VorleseArt art = VorleseArt.hinweis, bool erzwingen = false}) {
    if (text.isEmpty) return;
    _warteschlange.add(_Meldung(text, art, erzwingen));
    if (!_spuelenGeplant) {
      _spuelenGeplant = true;
      scheduleMicrotask(_spuelen);
    }
  }

  /// Prüft die Meldungen des Frames und startet die beste.
  void _spuelen() {
    _spuelenGeplant = false;
    if (_warteschlange.isEmpty) return;
    final meldungen = List<_Meldung>.of(_warteschlange);
    _warteschlange.clear();
    _Meldung? beste;
    for (final meldung in meldungen) {
      // Derselbe Text wie aktuell: nur erzwungen (Wiederholung) erneut.
      if (!meldung.erzwingen && meldung.text == _aktuell) continue;
      if (beste == null ||
          (meldung.erzwingen && !beste.erzwingen) ||
          (meldung.erzwingen == beste.erzwingen &&
              meldung.art.index > beste.art.index)) {
        beste = meldung;
      }
    }
    if (beste == null) return;
    unawaited(_vorsprechen(beste.text, stoppenVorher: beste.erzwingen));
  }

  Future<void> _vorsprechen(String text, {required bool stoppenVorher}) async {
    final folge = ++_folge;
    final lief = _spricht;
    _aktuell = text;
    if (!vorleser.verfuegbar) {
      _zeigeHinweis();
      _setzeSpricht(false);
      return;
    }
    _setzeSpricht(true);
    try {
      // Laufende Wiedergabe ersetzen bzw. (Wiederholung) zuerst stoppen.
      if (stoppenVorher || lief) await vorleser.stoppen();
      if (folge != _folge) return;
      await vorleser.sprechen(text);
    } catch (fehler, stackTrace) {
      fehlerMelder?.call(fehler, stackTrace);
    }
    if (folge != _folge) return;
    // Die Geräte-Stimme stellt ihre Verfügbarkeit erst beim ersten Sprechen fest.
    if (!vorleser.verfuegbar) _zeigeHinweis();
    _setzeSpricht(false);
  }

  /// Meldet, dass der Bildschirm-Teil, der [text] gezeigt hat, verschwindet
  /// (AP2): Ist er der aktuelle Text, gilt er nicht mehr als vorgelesen –
  /// erscheint er später wieder, liest die Steuerung ihn erneut (der Hinweis
  /// der Tisch-Karte nach dem nächsten falschen Betrag). Die laufende
  /// Wiedergabe läuft weiter (kein Stopp – der Hinweis wird nicht
  /// abgeschnitten, nur weil das Kind schon handelt); ein anderer aktueller
  /// Text bleibt unberührt.
  void vergessen(String text) {
    if (_entsorgt || text.isEmpty || _aktuell != text) return;
    _aktuell = null;
  }

  /// Stoppt die laufende Wiedergabe und vergisst den aktuellen Text
  /// (Screenwechsel, App-Pause).
  Future<void> stoppen() async {
    _folge++;
    _aktuell = null;
    _warteschlange.clear();
    _setzeSpricht(false);
    try {
      await vorleser.stoppen();
    } catch (fehler, stackTrace) {
      fehlerMelder?.call(fehler, stackTrace);
    }
  }

  void _zeigeHinweis() {
    if (_hinweisGezeigt) return;
    _hinweisGezeigt = true;
    hinweisZeigen?.call(vorleseHinweisNichtMoeglich);
  }

  void _setzeSpricht(bool wert) {
    if (_spricht == wert || _entsorgt) return;
    _spricht = wert;
    notifyListeners();
  }

  @override
  void dispose() {
    _entsorgt = true;
    super.dispose();
  }
}

class _Meldung {
  const _Meldung(this.text, this.art, this.erzwingen);

  final String text;
  final VorleseArt art;
  final bool erzwingen;
}
