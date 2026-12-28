/// Fehlerkanal (Entwurf „Fehlerberichte an Sentry“, AP3): die einzige Stelle,
/// über die die App einen bewusst abgefangenen Fehler an den Fehlerdienst
/// meldet – und seit AP4 der einzige Weg, auf dem Breadcrumbs entstehen.
///
/// Schmale, austauschbare Schnittstelle statt verteilter SDK-Aufrufe: Im
/// Produktivbetrieb meldet [SentryFehlerkanal] per `Sentry.captureException`
/// bzw. trägt Breadcrumbs per `Sentry.addBreadcrumb` ein – beides nur, wenn
/// das SDK aktiv ist. Tests tauschen den aktiven Kanal
/// ([fehlerKanalFuerTests]) gegen einen aufzeichnenden Fake; so bleiben alle
/// Prüfungen ohne Netzwerk, und kein Test startet Sentry.
///
/// Breadcrumbs (AP4, Spezifikation Anforderung 9): Nur Navigation und Fehler
/// ([FehlerBreadcrumbKategorie]) – Routenname bzw. Fehlerart, keine
/// Argumente, keine Meldungstexte, keine Eingaben aus der Oberfläche. Die
/// Allow-Liste `breadcrumbAllowListe` in `sentry_optionen.dart` lässt im SDK
/// ohnehin nur diese beiden Kategorien durch.
library;

import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show immutable, visibleForTesting;
import 'package:sentry_flutter/sentry_flutter.dart'
    show Breadcrumb, Sentry, SentryLevel;

/// Kategorie eines Breadcrumbs (Entwurf AP4): nur Navigation (Routenwechsel)
/// und Fehler – die einzigen Quellen, die die App aufzeichnet.
enum FehlerBreadcrumbKategorie {
  /// Routenwechsel des Navigators.
  navigation,

  /// Ein an Sentry gemeldeter, bewusst abgefangener Fehler.
  error,
}

/// Art des Eintrags: die Art des Routenwechsels oder `fehler` für die
/// Meldung eines Fehlers.
enum FehlerBreadcrumbArt { push, pop, replace, remove, fehler }

/// Ein Breadcrumb der App (Entwurf AP4: eigener Datentyp, bewusst kein
/// SDK-Typ): Art des Wechsels bzw. des Eintrags und ein Name – der
/// weltneutrale Routenname bzw. bei einem Fehler nur dessen Fehlerart
/// (`runtimeType`). Keine Argumente, keine Meldungstexte, keine Eingaben aus
/// der Oberfläche.
@immutable
class FehlerBreadcrumb {
  /// Eintrag mit Kategorie, Art und Name.
  const FehlerBreadcrumb({
    required this.kategorie,
    required this.art,
    required this.name,
  });

  /// Navigations-Eintrag: Routenwechsel der Art [art] mit der Route [name].
  const FehlerBreadcrumb.navigation(FehlerBreadcrumbArt art, String name)
    : this(
        kategorie: FehlerBreadcrumbKategorie.navigation,
        art: art,
        name: name,
      );

  /// Fehler-Eintrag für [fehler]: nur seine Fehlerart, nie seine Meldung –
  /// die könnte Eingaben oder Dateiinhalte tragen.
  FehlerBreadcrumb.fehler(Object fehler)
    : this(
        kategorie: FehlerBreadcrumbKategorie.error,
        art: FehlerBreadcrumbArt.fehler,
        name: fehler.runtimeType.toString(),
      );

  /// Kategorie (`navigation` oder `error`).
  final FehlerBreadcrumbKategorie kategorie;

  /// Art des Routenwechsels bzw. `fehler`.
  final FehlerBreadcrumbArt art;

  /// Weltneutraler Routenname bzw. Fehlerart.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is FehlerBreadcrumb &&
      other.kategorie == kategorie &&
      other.art == art &&
      other.name == name;

  @override
  int get hashCode => Object.hash(kategorie, art, name);

  @override
  String toString() => '${kategorie.name} ${art.name} $name';
}

/// Meldet einen Fehler, den die App bewusst abgefangen hat, um weiterzulaufen
/// (Spezifikation Anforderung 8), und trägt Breadcrumbs ein (Anforderung 9).
/// Aufrufe sind fire-and-forget: Sie warten nie auf das Netz und werfen nie.
abstract interface class Fehlerkanal {
  /// Meldet [fehler] mit [stackTrace] an den Fehlerdienst.
  void meldeException(Object fehler, StackTrace stackTrace);

  /// Fügt [eintrag] zum Breadcrumb-Verlauf hinzu.
  void fuegeBreadcrumbHinzu(FehlerBreadcrumb eintrag);
}

/// Produktiver Kanal: `Sentry.captureException` (Fehler und Stacktrace) bzw.
/// `Sentry.addBreadcrumb` – nur bei aktivem SDK. Ohne Initialisierung
/// (Tests, lokale Bauten ohne Schlüssel) sind die Aufrufe wirkungslos.
class SentryFehlerkanal implements Fehlerkanal {
  /// Erzeugt den produktiven Kanal.
  const SentryFehlerkanal();

  @override
  void meldeException(Object fehler, StackTrace stackTrace) {
    if (!Sentry.isEnabled) return;
    unawaited(Sentry.captureException(fehler, stackTrace: stackTrace));
  }

  @override
  void fuegeBreadcrumbHinzu(FehlerBreadcrumb eintrag) {
    if (!Sentry.isEnabled) return;
    // Der Ringpuffer des SDK nimmt den Eintrag synchron an (die Allow-Liste
    // läuft dabei); der Bericht eines unmittelbar folgenden Fehlers enthält
    // ihn damit.
    unawaited(Sentry.addBreadcrumb(sentryBreadcrumb(eintrag)));
  }
}

/// Überträgt [eintrag] in einen Breadcrumb des SDK – reine Abbildung ohne
/// SDK-Aufruf, damit ein Test sie ohne Sentry prüfen kann: Kategorie und Typ
/// sind `navigation` bzw. `error` (so stellt die Sentry-Konsole den Eintrag
/// als Navigation bzw. Fehler dar), der Name steht als Meldung und die Art im
/// Datenfeld `art` – mehr nicht.
Breadcrumb sentryBreadcrumb(FehlerBreadcrumb eintrag) => Breadcrumb(
  message: eintrag.name,
  category: eintrag.kategorie.name,
  type: eintrag.kategorie.name,
  level: eintrag.kategorie == FehlerBreadcrumbKategorie.error
      ? SentryLevel.error
      : SentryLevel.info,
  data: <String, dynamic>{'art': eintrag.art.name},
);

Fehlerkanal _fehlerKanal = const SentryFehlerkanal();

/// Der aktive Fehlerkanal – im Produktivbetrieb [SentryFehlerkanal].
Fehlerkanal get fehlerKanal => _fehlerKanal;

/// Nur Tests: ersetzt den aktiven Kanal (z. B. durch einen aufzeichnenden
/// Fake). Jeder Test stellt den bisherigen Kanal in `addTearDown` wieder her.
@visibleForTesting
set fehlerKanalFuerTests(Fehlerkanal kanal) => _fehlerKanal = kanal;
