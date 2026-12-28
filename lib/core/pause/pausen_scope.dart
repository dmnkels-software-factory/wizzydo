import 'package:flutter/widgets.dart';

import 'pausen_steuerung.dart';

/// Stellt die [PausenSteuerung] per [InheritedNotifier] bereit (Issue #88
/// AP1 – analog `AudioScope`/`ProgressScope`).
///
/// Die Steuerung wird einmal in der App-Wurzel erzeugt und liegt über dem
/// Navigator, damit jede Route (auch die als Route gepushten Spiele) sie
/// findet. Spiele melden sich über eine [PausenKoppelung] an; der
/// Eltern-Bereich und [AppBottomSheet] setzen ihre Gründe direkt.
class PausenScope extends InheritedNotifier<PausenSteuerung> {
  const PausenScope({
    super.key,
    required PausenSteuerung steuerung,
    required super.child,
  }) : super(notifier: steuerung);

  /// Lese-Zugriff ohne Rebuild-Abhängigkeit; `null`, wenn kein Scope
  /// bereitsteht (isolierte Tests, die einen Spiel-Screen allein pumpen).
  static PausenSteuerung? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PausenScope>()?.notifier;
}
