import 'package:material_ui/material_ui.dart';

import 'pausen_scope.dart';
import 'pausen_steuerung.dart';

/// Einziger Einstieg für modale Bottom-Sheets der App (Issue #88 AP1, Entwurf
/// Abschnitt 2): wie `showModalBottomSheet`, aber solange das Sheet offen ist,
/// gilt der Pausengrund [PausenGrund.bottomSheet] an der [PausenSteuerung]
/// des Aufrufer-Kontexts – das Spiel darunter steht still. Der Grund wird mit
/// einem Tiefenzähler gemeldet (auch verschachtelte Sheets) und im
/// `finally` wieder aufgehoben: Tipp neben das Sheet, Herunterziehen, die
/// Zurück-Taste und ein Abbruch laufen alle über das Ende der Route.
///
/// Ohne [PausenScope] am Kontext (isolierte Tests ohne App-Wurzel) öffnet
/// [zeigen] das Sheet einfach ohne Pausenmeldung. In der App-Wurzel zählt
/// zusätzlich der [PausenNavigatorBeobachter] jedes modale Sheet – auch
/// Aufrufe, die nicht über [zeigen] laufen; doppelt gezählt ist unschädlich,
/// weil beide symmetrisch an- und abmelden.
class AppBottomSheet {
  AppBottomSheet._();

  /// Öffnet ein modales Bottom-Sheet wie `showModalBottomSheet` und hält
  /// [PausenGrund.bottomSheet] bis zum Schließen oben. Die Parameter
  /// entsprechen denen von `showModalBottomSheet`.
  static Future<T?> zeigen<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    RouteSettings? routeSettings,
    Color? backgroundColor,
    String? barrierLabel,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
    BoxConstraints? constraints,
    Color? barrierColor,
    bool isScrollControlled = false,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    bool? showDragHandle,
    bool useSafeArea = false,
    Offset? anchorPoint,
  }) async {
    final steuerung = PausenScope.maybeOf(context);
    steuerung?.grundHinzu(PausenGrund.bottomSheet);
    try {
      return await showModalBottomSheet<T>(
        context: context,
        builder: builder,
        routeSettings: routeSettings,
        backgroundColor: backgroundColor,
        barrierLabel: barrierLabel,
        elevation: elevation,
        shape: shape,
        clipBehavior: clipBehavior,
        constraints: constraints,
        barrierColor: barrierColor,
        isScrollControlled: isScrollControlled,
        useRootNavigator: useRootNavigator,
        isDismissible: isDismissible,
        enableDrag: enableDrag,
        showDragHandle: showDragHandle,
        useSafeArea: useSafeArea,
        anchorPoint: anchorPoint,
      );
    } finally {
      steuerung?.grundWeg(PausenGrund.bottomSheet);
    }
  }
}

/// Navigator-Beobachter der App-Wurzel (Issue #88 AP1): Jedes modale
/// Bottom-Sheet (`ModalBottomSheetRoute`), das über den Navigator geöffnet
/// wird, meldet [PausenGrund.bottomSheet] an die [PausenSteuerung] – und beim
/// Schließen wieder ab, egal wie (Tipp daneben, Herunterziehen, Zurück-Taste,
/// `removeRoute`, `replace`). So bleibt kein Sheet unwirksam, das nicht über
/// [AppBottomSheet.zeigen] geöffnet wurde; andere Routen (Spiele, Dialoge,
/// Liga-Übersicht) zählt der Beobachter nicht.
class PausenNavigatorBeobachter extends NavigatorObserver {
  PausenNavigatorBeobachter(this.steuerung);

  final PausenSteuerung steuerung;

  void _merke(Route<dynamic>? route, {required bool dazu}) {
    if (route is! ModalBottomSheetRoute<dynamic>) return;
    if (dazu) {
      steuerung.grundHinzu(PausenGrund.bottomSheet);
    } else {
      steuerung.grundWeg(PausenGrund.bottomSheet);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _merke(route, dazu: true);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _merke(route, dazu: false);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _merke(route, dazu: false);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _merke(oldRoute, dazu: false);
    _merke(newRoute, dazu: true);
  }
}
