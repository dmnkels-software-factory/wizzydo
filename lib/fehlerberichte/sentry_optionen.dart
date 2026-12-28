/// Sentry-Optionen des aktiven Betriebs (Spezifikation Anforderung 5 und 9,
/// Issue #37 AP6, Issue #38 AP1 Datenschutz/Allowlist).
///
/// Die Konfiguration ist eine eigene kleine Funktion, damit ein Test sie an
/// einem frischen `SentryFlutterOptions` ohne Netzwerk prüfen kann; die
/// eigentliche Initialisierung bleibt in `main()` über [starteApp]
/// (`app_start.dart`).
///
/// Strukturelle Trennung (Issue #38 AP1): Dieses Modul hat keinen Zugriff auf
/// die Sticker-Welt oder den Welt-Zustand; zusätzlich stellen Allowlists in
/// [bereinigeSentryEvent] und [breadcrumbAllowListe] sicher, dass weder
/// Geschlecht noch gewählte Welt über Tags, Kontexte, Extras, Breadcrumbs oder
/// Routennamen in einen Fehlerbericht gelangen.
library;

import 'package:sentry_flutter/sentry_flutter.dart';

import 'id_filter.dart';

export 'fehlerberichte_konfiguration.dart' show standardUmgebung;

/// Weltneutrale Routen- und Screen-Namen der App (Issue #38 AP1, Entwurf
/// Abschnitt 1 und 3): verraten in Navigations-Breadcrumbs nichts über die
/// gewählte Sticker-Welt oder das Geschlecht des Kindes.
class WeltNeutraleRouten {
  WeltNeutraleRouten._();

  static const String weltwahl = 'weltwahl';
  static const String home = 'home';
  static const String puzzle = 'puzzle';
  static const String stickerbuch = 'stickerbuch';
  static const String elternbereich = 'elternbereich';
  static const String schatzsuche = 'schatzsuche';
  static const String markt = 'markt';
  static const String duell = 'duell';
  static const String ligen = 'ligen';

  /// Sperren-Dialog der Erwachsenen-Sperre (Issue #85): „Nochmal von vorn“
  /// und Eltern-Bereich liegen hinter derselben Aufgabe.
  static const String erwachsenensperre = 'erwachsenensperre';

  /// Hinweis-Dialog beim Start nach einem „sonstigen“ Ladefehler (Issue #87
  /// AP2, z. B. fehlgeschlagene Migration): „Oh, hoppla! … Weiter“.
  static const String spielstandHinweis = 'spielstand-hinweis';

  /// Alle definierten weltneutralen Routen der App.
  static const List<String> alle = <String>[
    weltwahl,
    home,
    puzzle,
    stickerbuch,
    elternbereich,
    schatzsuche,
    markt,
    duell,
    ligen,
    erwachsenensperre,
    spielstandHinweis,
  ];
}

/// Breadcrumb-Kategorien, die Sentry durchlässt: Navigation (Routenwechsel)
/// und Fehler. Alles andere (Konsolenausgaben, App-Lebenszyklus, System-,
/// Netzwerk- und Nutzerinteraktions-Ereignisse) wird verworfen – insbesondere
/// nichts, das Texte oder Eingaben aus der Oberfläche tragen könnte.
const Set<String> erlaubteBreadcrumbKategorien = <String>{'navigation', 'error'};

/// Technische Kontext-Schlüssel, die im Fehlerbericht verbleiben dürfen
/// (Allowlist gemäß Entwurf Abschnitt 3). Jeder App-Zustandskontext außerhalb
/// dieser Liste wird vor dem Versand entfernt.
const Set<String> erlaubteKontextSchluessel = <String>{
  'app',
  'device',
  'os',
  'runtime',
  'runtimes',
  'gpu',
  'culture',
  'trace',
};

/// Technische SDK-Tags, die im Fehlerbericht verbleiben dürfen (Allowlist).
/// Eigene App-Zustands-Tags (z. B. Welt, Geschlecht) werden verworfen.
const Set<String> erlaubteTagSchluessel = <String>{
  'event.origin',
  'event.environment',
  'level',
  'mechanism',
  'handled',
};

/// Platzhalter für entfernte Welt- oder Geschlechtsbegriffe in Fehlermeldungen.
const String sensiblerTextPlatzhalter = '[entfernt]';

/// Begriffe, die auf Geschlecht oder Sticker-Welt hinweisen könnten (Abwehr
/// in der Tiefe für Breadcrumbs, Tags, Transaktionsnamen, Meldungen und
/// Exception-Texte). Weltneutrale Routennamen wie `weltwahl` bleiben
/// ausdrücklich erlaubt; bei `male` schützen Buchstabengrenzen normale
/// deutsche Wörter wie „minimale“ oder „maximale“.
final RegExp _weltOderGeschlechtMuster = RegExp(
  r'prinzessin(?:nen)?|fahrzeug(?:e|en|s)?|m(?:ae|ä)dchen|'
  r'junge(?:n|s)?|geschlecht(?:s|er|ern)?|gender|'
  r'female|(?<![a-zäöüß])male(?![a-zäöüß])|girls?|boys?|'
  r'sticker[_-]?welt(?:en)?',
  caseSensitive: false,
);

/// Ersetzt alle Hinweise auf gewählte Welt oder Geschlecht in [text] durch
/// [sensiblerTextPlatzhalter].
String bereinigeWeltUndGeschlechtsText(String text) =>
    text.replaceAll(_weltOderGeschlechtMuster, sensiblerTextPlatzhalter);

bool _enthaeltWeltOderGeschlecht(String? wert) =>
    wert != null && _weltOderGeschlechtMuster.hasMatch(wert);

bool _mapEnthaeltWeltOderGeschlecht(Map<String, dynamic>? daten) {
  if (daten == null || daten.isEmpty) return false;
  for (final eintrag in daten.entries) {
    if (_enthaeltWeltOderGeschlecht(eintrag.key)) return true;
    final wert = eintrag.value;
    if (wert is String && _enthaeltWeltOderGeschlecht(wert)) return true;
    if (wert is Map &&
        _mapEnthaeltWeltOderGeschlecht(
          wert.map((k, v) => MapEntry<String, dynamic>('$k', v)),
        )) {
      return true;
    }
  }
  return false;
}

/// Trägt alle Einstellungen des aktiven Betriebs in [options] ein.
///
/// Datenschutz (Zielgruppe sind Kinder, Issue #37 AP6 & Issue #38 AP1): Es
/// werden nur bei Fehlern und Abstürzen technische Daten gemeldet – keine
/// Sitzungsmeldungen (`enableAutoSessionTracking = false`), keine
/// personenbezogenen Daten (`sendDefaultPii = false`), keine Nutzer- oder
/// Geräte-/Installations-ID sowie keine Welt-/Geschlechtsangaben
/// ([bereinigeSentryEvent] als `beforeSend`), keine Bildschirmfotos, keine
/// View-Hierarchie, kein Performance-Tracing (`tracesSampleRate = 0`), kein
/// Session Replay, kein Nutzerfeedback (dafür müsste `options.feedback`
/// abgerufen werden – das geschieht bewusst nie). Breadcrumbs laufen über eine
/// Allow-Liste ([erlaubteBreadcrumbKategorien]) und alle automatischen Quellen
/// des SDK sind abgeschaltet.
void konfiguriereSentryOptionen(
  SentryFlutterOptions options, {
  required String umgebung,
}) {
  options
    ..environment = umgebung
    // AP6 (Anforderung 12 / Kriterium 14): Fehlerberichte nur bei Fehlern –
    // keine Sitzungsmeldungen bei App-Start oder Lebenszyklus-Wechseln (gilt
    // für Flutter und wird an das native Android-SDK durchgereicht).
    ..enableAutoSessionTracking = false
    ..sendDefaultPii = false
    ..attachScreenshot = false
    ..attachViewHierarchy = false
    ..tracesSampleRate = 0.0
    // Kein Performance-Tracing: auch die App-Start-Messung des nativen SDK
    // aus (spart Arbeit beim Start auf der Minimumshardware).
    ..enableAutoPerformanceTracing = false
    // Kein Session Replay (beide Raten aus; `null` = deaktiviert).
    ..replay.sessionSampleRate = null
    ..replay.onErrorSampleRate = null
    // Breadcrumbs nur für Navigation und Fehler: alle automatischen Quellen
    // des SDK aus (Konsolen-/debugPrint-Ausgaben, native Quellen wie Activity-
    // Lebenszyklus und Systemereignisse, Nutzerinteraktionen mit Widget-Texten).
    ..enablePrintBreadcrumbs = false
    ..enableAutoNativeBreadcrumbs = false
    ..enableUserInteractionBreadcrumbs = false
    ..enableUserInteractionTracing = false
    // Allow-Liste als letzter Filter – fängt auch künftige SDK-Quellen ab.
    ..beforeBreadcrumb = breadcrumbAllowListe
    // AP6 + Issue #38 AP1: entfernt vor dem Versand jegliche Nutzer- und
    // Geräte-/Installations-ID sowie alle nicht erlaubten Tags, Kontexte,
    // Extras und sensiblen Breadcrumbs/Routen.
    ..beforeSend = bereinigeSentryEvent;
}

/// `beforeSend`-Filter (Issue #37 AP6 & Issue #38 AP1):
/// - Entfernt Nutzerdaten (insbesondere die vom nativen Android-SDK erzeugte
///   Installations-UUID) sowie Geräte-Kennungen (`device_unique_identifier`,
///   `id`) aus dem Geräte-Kontext.
/// - Beschränkt Kontexte ([erlaubteKontextSchluessel]) und Tags
///   ([erlaubteTagSchluessel]) per Allowlist, entfernt `extra` vollständig und
///   filtert Breadcrumbs/Transaktion, sodass weder Geschlecht noch gewählte
///   Sticker-Welt jemals im Fehlerbericht erscheinen.
/// - Alle technischen Diagnosedaten (Modell, Android-Version, Stacktrace,
///   App-Version) bleiben unverändert erhalten.
SentryEvent? bereinigeSentryEvent(SentryEvent event, Hint hint) {
  entferneKennungen(event);

  // Kontexte: nur technische Allowlist-Schlüssel behalten.
  final unbekannteKontexte = event.contexts.keys
      .where((schluessel) => !erlaubteKontextSchluessel.contains(schluessel))
      .toList();
  for (final schluessel in unbekannteKontexte) {
    event.contexts.remove(schluessel);
  }

  // Tags: nur technische Allowlist-Schlüssel ohne Welt-/Geschlechtshinweis.
  final tags = event.tags;
  if (tags != null) {
    final bereinigteTags = <String, String>{};
    for (final eintrag in tags.entries) {
      if (erlaubteTagSchluessel.contains(eintrag.key) &&
          !_enthaeltWeltOderGeschlecht(eintrag.value)) {
        bereinigteTags[eintrag.key] = eintrag.value;
      }
    }
    event.tags = bereinigteTags.isEmpty ? null : bereinigteTags;
  }

  // Extra-Felder: nie App-Zustand über ungetyptes `extra` mitsenden.
  // ignore: deprecated_member_use
  event.extra = null;

  // Breadcrumbs: erneut über die Allowlist filtern.
  final breadcrumbs = event.breadcrumbs;
  if (breadcrumbs != null) {
    final gefiltert = breadcrumbs
        .map((b) => breadcrumbAllowListe(b, hint))
        .whereType<Breadcrumb>()
        .toList();
    event.breadcrumbs = gefiltert.isEmpty ? null : gefiltert;
  }

  // Transaktions-/Routenname und Culprit: weltneutral halten.
  if (_enthaeltWeltOderGeschlecht(event.transaction)) {
    event.transaction = null;
  }
  if (_enthaeltWeltOderGeschlecht(event.culprit)) {
    event.culprit = null;
  }

  // Event-Nachricht (formatiert, Vorlage und Parameter): gegen Welt- und
  // Geschlechtsbegriffe bereinigen.
  final nachricht = event.message;
  if (nachricht != null) {
    nachricht.formatted = bereinigeWeltUndGeschlechtsText(nachricht.formatted);
    if (nachricht.template != null) {
      nachricht.template = bereinigeWeltUndGeschlechtsText(nachricht.template!);
    }
    final params = nachricht.params;
    if (params != null) {
      nachricht.params = params.map<dynamic>((param) {
        if (param is String) {
          return bereinigeWeltUndGeschlechtsText(param);
        }
        final text = '$param';
        return _enthaeltWeltOderGeschlecht(text)
            ? sensiblerTextPlatzhalter
            : param;
      }).toList();
    }
  }

  // Exception-Texte (z. B. SQLite-Bind-Parameter oder Plattform-Meldungen):
  // gegen Welt- und Geschlechtsbegriffe bereinigen; Stacktraces bleiben für
  // die technische Fehlerdiagnose erhalten.
  final exceptions = event.exceptions;
  if (exceptions != null) {
    for (final ausnahme in exceptions) {
      if (ausnahme.value != null) {
        ausnahme.value = bereinigeWeltUndGeschlechtsText(ausnahme.value!);
      }
      if (ausnahme.type != null) {
        ausnahme.type = bereinigeWeltUndGeschlechtsText(ausnahme.type!);
      }
      if (ausnahme.module != null) {
        ausnahme.module = bereinigeWeltUndGeschlechtsText(ausnahme.module!);
      }
      final mechanism = ausnahme.mechanism;
      if (mechanism != null) {
        if (mechanism.description != null) {
          mechanism.description = bereinigeWeltUndGeschlechtsText(
            mechanism.description!,
          );
        }
        if (_mapEnthaeltWeltOderGeschlecht(mechanism.data)) {
          mechanism.data = null;
        }
      }
    }
  }

  // Fingerprint: keine Welt-/Geschlechtsbegriffe mitschleppen.
  final fingerprint = event.fingerprint;
  if (fingerprint != null) {
    event.fingerprint = fingerprint
        .map(bereinigeWeltUndGeschlechtsText)
        .toList();
  }

  return event;
}

/// `beforeBreadcrumb`-Filter: lässt nur Breadcrumbs der Kategorien in
/// [erlaubteBreadcrumbKategorien] passieren, die keinen Hinweis auf Geschlecht
/// oder Sticker-Welt tragen; verwirft alles andere.
Breadcrumb? breadcrumbAllowListe(Breadcrumb? breadcrumb, Hint hint) {
  if (breadcrumb == null) return null;
  final kategorie = breadcrumb.category;
  if (kategorie == null) return null;
  if (!erlaubteBreadcrumbKategorien.contains(kategorie)) return null;
  if (_enthaeltWeltOderGeschlecht(breadcrumb.message) ||
      _mapEnthaeltWeltOderGeschlecht(breadcrumb.data)) {
    return null;
  }
  return breadcrumb;
}
