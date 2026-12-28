import 'package:flutter/widgets.dart';

import 'progress_controller.dart';

/// Stellt den [ProgressController] per [InheritedNotifier] bereit (Entwurf,
/// Abschnitt 1: „dünn, per InheritedNotifier bereitgestellt“).
///
/// Der Controller wird einmal in `main` erzeugt und durchgereicht; alle
/// Bereiche (Puzzle-Screen, Stickerbuch) lesen denselben Fortschritt,
/// geschrieben wird ausschließlich über `onPuzzleSolved`.
class ProgressScope extends InheritedNotifier<ProgressController> {
  const ProgressScope({
    super.key,
    required ProgressController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Lese-Zugriff mit Abhängigkeit: baut das aufrufende Widget neu auf, wenn
  /// sich der Fortschritt ändert (nur für kleine Widgets verwenden, z. B.
  /// den Fortschritts-Header).
  static ProgressController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProgressScope>();
    assert(scope != null, 'Kein ProgressScope über dem Widget gefunden.');
    return scope!.notifier!;
  }

  /// Lese-Zugriff ohne Rebuild-Abhängigkeit (z. B. für State-Objekte, die nur
  /// auf den Controller zugreifen, ohne auf jede Änderung zu reagieren).
  static ProgressController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ProgressScope>()?.notifier;
}
