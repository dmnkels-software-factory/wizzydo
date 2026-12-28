/// Navigations-Breadcrumbs (Entwurf AP4 „Breadcrumbs für Navigation und
/// Fehler“, Spezifikation Anforderung 9): Bei jedem Routenwechsel des
/// Navigators entsteht ein Eintrag mit der Art des Wechsels und dem
/// weltneutralen Routennamen – ohne Argumente, ohne Texte oder Eingaben aus
/// der Oberfläche.
///
/// Entwurfsentscheidung: ein eigener [NavigationsBreadcrumbObserver] statt
/// des mitgelieferten `SentryNavigatorObserver`, weil er garantiert nur
/// Routenname und Wechselart aufzeichnet (keine Argumente aus den
/// `RouteSettings`, keine Widget-Texte) und sein Verhalten nicht von der
/// SDK-Version abhängt. Er hängt nur am Wurzel-Navigator der `MaterialApp`
/// (`main.dart`), damit jeder Wechsel genau einmal erscheint.
///
/// Die Einträge laufen über den aktiven [Fehlerkanal] – produktiv
/// `Sentry.addBreadcrumb`, ohne aktives SDK wirkungslos; in Tests zeichnet
/// der Fake-Kanal sie auf. Welche Kategorien das SDK durchlässt, entscheidet
/// zusätzlich die Allow-Liste `breadcrumbAllowListe` (`sentry_optionen.dart`).
library;

import 'package:flutter/widgets.dart' show NavigatorObserver, Route;

import 'fehler_kanal.dart';

/// Beobachtet Routenwechsel eines Navigators und trägt sie als
/// Navigations-Breadcrumb ein: `push`, `pop`, `replace` und `remove`, jeweils
/// mit dem Namen der Route, deren Zustand sich ändert.
///
/// Unbenannte Routen (z. B. die Startseite der App, Dialoge ohne
/// `routeSettings`) bekommen keinen Eintrag – sie hätten keinen
/// Informationsgehalt. Dasselbe gilt für den allerersten Push des Navigators:
/// Er legt die Startseite an und ist kein Bildschirmwechsel.
class NavigationsBreadcrumbObserver extends NavigatorObserver {
  /// Erzeugt den Beobachter. Ohne [kanal] gilt zum Zeitpunkt des Wechsels der
  /// aktive Fehlerkanal ([fehlerKanal]) – so beobachtet ein Test über den
  /// getauschten Fake-Kanal, ohne den Beobachter zu kennen.
  NavigationsBreadcrumbObserver({Fehlerkanal? kanal}) : _fest = kanal;

  final Fehlerkanal? _fest;

  bool _startseiteGelegt = false;

  Fehlerkanal get _kanal => _fest ?? fehlerKanal;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (!_startseiteGelegt) {
      _startseiteGelegt = true;
      return;
    }
    _merke(FehlerBreadcrumbArt.push, route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _merke(FehlerBreadcrumbArt.pop, route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _merke(FehlerBreadcrumbArt.replace, newRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _merke(FehlerBreadcrumbArt.remove, route);

  void _merke(FehlerBreadcrumbArt art, Route<dynamic>? route) {
    // Nur der Name aus den RouteSettings – Argumente (settings.arguments)
    // und Widget-Texte werden nie gelesen.
    final name = route?.settings.name;
    if (name == null || name.isEmpty) return;
    _kanal.fuegeBreadcrumbHinzu(FehlerBreadcrumb.navigation(art, name));
  }
}
