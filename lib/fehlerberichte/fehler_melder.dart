/// Meldung bewusst abgefangener Fehler (Entwurf AP3 „Bewusst abgefangene
/// Fehler an Sentry melden“; AP4 ergänzt den Fehler-Breadcrumb vor jeder
/// Meldung – die Navigations-Breadcrumbs liegen in
/// `navigations_breadcrumbs.dart`).
///
/// Jede `try/catch`-Stelle, die einen Fehler bewusst abfängt und weiterläuft,
/// meldet ihn über [meldeGefangenenFehler] (bzw. einen injizierten
/// `fehlerMelder`, der standardmäßig darauf zeigt) – so bleibt kein Fehler
/// unbemerkt, der nur auf echten Geräten auftritt. Die Meldung läuft über den
/// aktiven [Fehlerkanal]: Produktiv `Sentry.captureException`, sofern das SDK
/// aktiv ist; in Tests und lokalen Bauten ohne Schlüssel bleibt Sentry aus
/// und der Aufruf ist wirkungslos. Das Inventar aller Fangstellen steht in
/// `docs/fehlerberichte.md`, der Wachtest
/// `test/fehlerberichte/catch_stellen_test.dart` hält es aktuell.
library;

import 'fehler_kanal.dart';

export 'fehler_kanal.dart';

/// Meldet einen bewusst abgefangenen Fehler, nach dem die App weiterläuft:
/// Fehler und Stacktrace gehen an den aktiven [Fehlerkanal] (produktiv
/// `Sentry.captureException`). Feuer-und-vergessen – der Aufrufer wartet nie
/// auf das Senden (Entwurf Abschnitt 6: keine Wartezeit im Spiel).
///
/// Seit AP4 (Anforderung 9) entsteht vor der Meldung ein Fehler-Breadcrumb
/// – nur die Fehlerart, ohne Meldungstext – und zwar über denselben Kanal:
/// Der Eintrag liegt im Verlauf, bevor der Bericht zusammengesetzt wird, und
/// landet so im selben Bericht (Entwurf AP3/AP4: „erst Fehler-Breadcrumb,
/// dann captureException“).
void meldeGefangenenFehler(Object fehler, StackTrace stackTrace) {
  final kanal = fehlerKanal;
  kanal.fuegeBreadcrumbHinzu(FehlerBreadcrumb.fehler(fehler));
  kanal.meldeException(fehler, stackTrace);
}

/// Fehler mit technischem Kontext (Entwurf: nur technische Daten): Hüllt einen
/// abgefangenen Fehler so ein, dass der Bericht sagt, *bei welchem Vorgang*
/// er auftrat – z. B. `Audio play` oder der Asset-Pfad eines Puzzlemotivs.
/// Die ursprüngliche Fehlerart und -meldung stehen im Text; der Stacktrace
/// des Ursprungs wird unverändert mitgemeldet. Als Kontext gehören nur
/// technische Angaben (Vorgang, Asset-Pfad) hinein – nie Texte oder Eingaben
/// aus der Oberfläche.
class FehlerMitKontext implements Exception {
  /// Erzeugt die Hülle aus [kontext] (technischer Vorgang) und [ursache].
  const FehlerMitKontext({required this.kontext, required this.ursache});

  /// Technischer Kontext (Vorgang, Asset-Pfad) – keine Nutzereingabe.
  final String kontext;

  /// Der abgefangene Fehler.
  final Object ursache;

  @override
  String toString() => '$kontext: $ursache';
}

/// Bremse für wiederkehrende Fehlermeldungen einer Quelle (Muster aus
/// `GeraeteVorleser`, das seine Fehler höchstens dreimal je Vorleser meldet):
/// Scheitert eine Quelle bei jedem Aufruf mit demselben Fehler, ist er nach
/// den ersten Meldungen bekannt – die Fehlerberichte werden nicht geflutet,
/// der App-Ablauf bleibt unberührt.
///
/// Meldet höchstens [hoechstzahl] Fehler insgesamt und je [quelle] (z. B.
/// Vorgang oder Asset-Pfad) höchstens einen – so ist von jedem Vorgang der
/// erste Fehlschlag mit seiner echten Ursache dabei.
class Fehlermeldebremse {
  /// Erzeugt die Bremse mit mindestens 1 Meldung; [melden] ist der Empfänger
  /// der durchgelassenen Meldungen (Standard: [meldeGefangenenFehler], also
  /// der aktive Fehlerkanal).
  Fehlermeldebremse({
    this.hoechstzahl = standardHoechstzahl,
    void Function(Object fehler, StackTrace stackTrace)? melden,
  }) : assert(hoechstzahl > 0, 'hoechstzahl muss mindestens 1 sein'),
       _melden = melden ?? meldeGefangenenFehler;

  /// Standardhöchstzahl, wie beim Vorleser.
  static const int standardHoechstzahl = 3;

  /// Höchstzahl Meldungen insgesamt.
  final int hoechstzahl;

  final void Function(Object fehler, StackTrace stackTrace) _melden;

  final Set<String> _gemeldeteQuellen = <String>{};

  /// Zahl bereits gemeldeter Fehler.
  int get gemeldet => _gemeldeteQuellen.length;

  /// Meldet [fehler] mit [stackTrace], wenn [hoechstzahl] noch nicht erreicht
  /// ist und [quelle] noch nicht gemeldet wurde; `true` genau dann, wenn
  /// gemeldet wurde.
  bool melde(Object fehler, StackTrace stackTrace, {String quelle = ''}) {
    if (gemeldet >= hoechstzahl) return false;
    if (!_gemeldeteQuellen.add(quelle)) return false;
    _melden(fehler, stackTrace);
    return true;
  }
}
