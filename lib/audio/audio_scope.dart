import 'package:flutter/widgets.dart';

import 'audio_service.dart';

/// Stellt den [AudioService] per [InheritedNotifier] bereit (N6, Entwurf
/// Abschnitt 1 – analog `ProgressScope`).
///
/// Der Dienst wird einmal in der App-Wurzel erzeugt und durchgereicht:
/// Schalter und Puzzle-Screen lesen ihn; geschrieben wird ausschließlich über
/// `toggle()` bzw. die Sound-Methoden des Dienstes selbst.
class AudioScope extends InheritedNotifier<AudioService> {
  const AudioScope({
    super.key,
    required AudioService service,
    required super.child,
  }) : super(notifier: service);

  /// Lese-Zugriff mit Abhängigkeit: baut das aufrufende Widget neu auf, wenn
  /// sich der Schalterzustand ändert (kleine Widgets, z. B. der Schalter).
  static AudioService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AudioScope>();
    assert(scope != null, 'Kein AudioScope über dem Widget gefunden.');
    return scope!.notifier!;
  }

  /// Lese-Zugriff ohne Rebuild-Abhängigkeit; `null`, wenn kein Scope
  /// bereitsteht (isolierte Tests, die die App-Wurzel nachbauen).
  static AudioService? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AudioScope>()?.notifier;
}
