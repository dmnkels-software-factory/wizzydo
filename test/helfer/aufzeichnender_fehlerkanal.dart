import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/fehler_kanal.dart';

/// Gemeinsamer Fake des Fehlerkanals (Entwurf „Fehlerberichte an Sentry“,
/// AP3: `AufzeichnenderFehlerkanal` unter `test/helfer/`): zeichnet jede
/// Meldung mit Fehler und Stacktrace auf – die Beobachtung läuft über die
/// schmale Kanal-Schnittstelle, nicht über SDK-Internas; kein Test startet
/// Sentry oder öffnet eine Verbindung.
///
/// Seit AP4 zeichnet er auch jede Breadcrumb-Eintragung auf ([breadcrumbs])
/// und führt über beides ein gemeinsames Protokoll ([protokoll]) in
/// Eingangsreihenfolge – so prüfbar ist, dass der Fehler-Breadcrumb vor der
/// Meldung entsteht.
class AufzeichnenderFehlerkanal implements Fehlerkanal {
  /// Bisherige Meldungen in Reihenfolge des Eingangs.
  final List<Fehlermeldung> meldungen = <Fehlermeldung>[];

  /// Bisherige Breadcrumbs in Reihenfolge des Eingangs.
  final List<FehlerBreadcrumb> breadcrumbs = <FehlerBreadcrumb>[];

  /// Meldungen ([Fehlermeldung]) und Breadcrumbs ([FehlerBreadcrumb])
  /// gemeinsam in Eingangsreihenfolge.
  final List<Object> protokoll = <Object>[];

  /// Die gemeldeten Fehler (ohne Stacktrace) in Eingangsreihenfolge.
  List<Object> get fehler =>
      meldungen.map((meldung) => meldung.fehler).toList();

  @override
  void meldeException(Object fehler, StackTrace stackTrace) {
    final meldung = Fehlermeldung(fehler, stackTrace);
    meldungen.add(meldung);
    protokoll.add(meldung);
  }

  @override
  void fuegeBreadcrumbHinzu(FehlerBreadcrumb eintrag) {
    breadcrumbs.add(eintrag);
    protokoll.add(eintrag);
  }
}

/// Eine aufgezeichnete Meldung.
class Fehlermeldung {
  const Fehlermeldung(this.fehler, this.stackTrace);

  /// Der gemeldete Fehler.
  final Object fehler;

  /// Der mitgemeldete Stacktrace.
  final StackTrace stackTrace;
}

/// Tauscht für einen Test den aktiven Fehlerkanal gegen einen
/// [AufzeichnenderFehlerkanal] und stellt den bisherigen Kanal danach wieder
/// her (`addTearDown`). Nur für Tests: Produktiv meldet der Kanal an Sentry.
AufzeichnenderFehlerkanal verwendeAufzeichnendenFehlerkanal() {
  final bisher = fehlerKanal;
  final kanal = AufzeichnenderFehlerkanal();
  addTearDown(() => fehlerKanalFuerTests = bisher);
  fehlerKanalFuerTests = kanal;
  return kanal;
}
