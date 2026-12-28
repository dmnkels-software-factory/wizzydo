import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/core/pause/app_lifecycle_beobachter.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';

/// Tests des Lifecycle-Beobachters (Issue #88 AP1): Der Hintergrundwechsel
/// (`paused`, mit `inactive`/`hidden` als Vorstufe) setzt den Grund
/// Hintergrund an der Pausensteuerung, `resumed` hebt ihn auf. Die Zustände
/// werden wie in den Duell-Tests über das Binding gemeldet.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PausenSteuerung steuerung;
  late AppLifecycleBeobachter beobachter;
  late int meldungen;

  setUp(() {
    steuerung = PausenSteuerung();
    meldungen = 0;
    steuerung.addListener(() => meldungen++);
    beobachter = AppLifecycleBeobachter(steuerung);
  });

  tearDown(() {
    beobachter.abmelden();
    steuerung.dispose();
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  test('Ohne Anmeldung ändert der Lifecycle nichts', () {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.paused,
    );
    expect(steuerung.pausiert, isFalse);
  });

  test('paused meldet den Grund Hintergrund, resumed hebt ihn auf', () {
    beobachter.anmelden();
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(steuerung.pausiert, isTrue);
    expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});

    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(steuerung.pausiert, isFalse);
    expect(steuerung.aktiveGruende, isEmpty);
    expect(meldungen, 2, reason: 'Genau die zwei echten Wechsel');
  });

  test('Android-Kette inactive → hidden → paused → hidden → inactive → resumed: '
      'Grund ab der Vorstufe, bis resumed', () {
    beobachter.anmelden();
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(steuerung.aktiveGruende, {PausenGrund.hintergrund},
        reason: 'inactive ist die Vorstufe und pausiert (AP7)');
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(steuerung.pausiert, isTrue);
    expect(meldungen, 1, reason: 'Keine doppelte Meldung innerhalb der Kette');

    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(steuerung.pausiert, isTrue);

    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(steuerung.pausiert, isFalse);
    expect(meldungen, 2);
  });

  test('Kurze inactive-Unterbrechung pausiert und setzt mit resumed fort', () {
    beobachter.anmelden();
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(steuerung.pausiert, isTrue);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(steuerung.pausiert, isFalse);
  });

  test('detached zählt als Hintergrund', () {
    beobachter.anmelden();
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.detached,
    );
    expect(steuerung.pausiert, isTrue);
  });

  test('doppeltes resumed ohne Pause: keine weitere Meldung', () {
    beobachter.anmelden();
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(meldungen, 0);
  });

  test('anmelden übernimmt den vom Binding zuletzt gemeldeten Zustand', () {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    beobachter.anmelden();
    expect(steuerung.pausiert, isTrue,
        reason: 'Ein Spiel, das im Hintergrund startet, steht sofort still');
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(steuerung.pausiert, isFalse);
  });

  test('abmelden beendet die Beobachtung', () {
    beobachter.anmelden();
    beobachter.abmelden();
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.paused,
    );
    expect(steuerung.pausiert, isFalse);
  });

  test('Hintergrund und Eltern-Bereich: der letzte Grund entscheidet', () {
    beobachter.anmelden();
    final binding = TestWidgetsFlutterBinding.instance;
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    steuerung.setzeGrund(PausenGrund.elternbereich, false);
    expect(steuerung.pausiert, isTrue);
    expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(steuerung.pausiert, isFalse);
  });
}
