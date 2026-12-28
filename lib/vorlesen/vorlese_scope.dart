import 'package:flutter/widgets.dart';

import 'vorlese_steuerung.dart';

/// Stellt die [VorleseSteuerung] per [InheritedNotifier] bereit (AP2 – analog
/// `AudioScope` und `ProgressScope`).
///
/// Die Steuerung wird einmal in der App-Wurzel erzeugt und im `builder` über
/// dem Navigator verteilt, sodass jeder Screen und jede gepushte Route sie
/// erreicht. Gelesen wird über [maybeOf]; die Widgets melden selbst (siehe
/// [VorleseMeldung], `WizzySprechblase`, `SpruchBand`).
class VorleseScope extends InheritedNotifier<VorleseSteuerung> {
  const VorleseScope({
    super.key,
    required VorleseSteuerung steuerung,
    required super.child,
  }) : super(notifier: steuerung);

  /// Lese-Zugriff ohne Rebuild-Abhängigkeit; `null`, wenn kein Scope
  /// bereitsteht (isolierte Tests, die Screens ohne App-Wurzel pumpen).
  static VorleseSteuerung? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<VorleseScope>()?.notifier;
}

/// Ob ein Widget gerade wirklich zu sehen ist: sein Bereich liegt nicht im
/// versteckten Teil eines `IndexedStack` ([TickerMode]) und seine Route ist
/// die aktuelle ([ModalRoute.isCurrent]) – nicht von einer anderen Route
/// verdeckt. Wer dies in `didChangeDependencies` abruft, wird bei jedem
/// Sichtwechsel neu benachrichtigt und kann seinen Text erneut melden.
bool vorleseSichtbar(BuildContext context) {
  if (!TickerMode.valuesOf(context).enabled) return false;
  final route = ModalRoute.of(context);
  return route == null || route.isCurrent;
}
