import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';

/// Unit-Tests der zentralen Pausensteuerung (Issue #88 AP1, Entwurf
/// Abschnitt 3): mehrere Gründe, Idempotenz, Tiefenzähler für verschachtelte
/// Sheets und Benachrichtigung nur bei echter Änderung.
void main() {
  late PausenSteuerung steuerung;
  late int meldungen;

  setUp(() {
    steuerung = PausenSteuerung();
    meldungen = 0;
    steuerung.addListener(() => meldungen++);
  });

  tearDown(() => steuerung.dispose());

  test('Neue Steuerung ist nicht pausiert und hat keine aktiven Gründe', () {
    expect(steuerung.pausiert, isFalse);
    expect(steuerung.aktiveGruende, isEmpty);
  });

  test('setzeGrund meldet einen Grund an und hebt ihn wieder auf', () {
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    expect(steuerung.pausiert, isTrue);
    expect(steuerung.aktiveGruende, {PausenGrund.elternbereich});
    expect(meldungen, 1);

    steuerung.setzeGrund(PausenGrund.elternbereich, false);
    expect(steuerung.pausiert, isFalse);
    expect(steuerung.aktiveGruende, isEmpty);
    expect(meldungen, 2);
  });

  test('setzeGrund ist idempotent: kein doppelter Grund, keine doppelte Meldung',
      () {
    steuerung.setzeGrund(PausenGrund.hintergrund, true);
    steuerung.setzeGrund(PausenGrund.hintergrund, true);
    expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});
    expect(meldungen, 1);

    steuerung.setzeGrund(PausenGrund.hintergrund, false);
    steuerung.setzeGrund(PausenGrund.hintergrund, false);
    expect(steuerung.pausiert, isFalse);
    expect(meldungen, 2);
  });

  test('Mehrere Gründe: pausiert, bis der letzte wegfällt', () {
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    steuerung.setzeGrund(PausenGrund.hintergrund, true);
    steuerung.setzeGrund(PausenGrund.bottomSheet, true);
    expect(
      steuerung.aktiveGruende,
      {PausenGrund.elternbereich, PausenGrund.hintergrund,
       PausenGrund.bottomSheet},
    );

    steuerung.setzeGrund(PausenGrund.elternbereich, false);
    steuerung.setzeGrund(PausenGrund.hintergrund, false);
    expect(steuerung.pausiert, isTrue,
        reason: 'Das Sheet ist noch offen');
    expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});

    steuerung.setzeGrund(PausenGrund.bottomSheet, false);
    expect(steuerung.pausiert, isFalse);
  });

  test('Löst ein Grund den anderen ab, bleibt pausiert (Anzahl Meldungen = 3)',
      () {
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    // Eltern-Bereich schließt, während die App schon im Hintergrund war.
    steuerung.setzeGrund(PausenGrund.hintergrund, true);
    steuerung.setzeGrund(PausenGrund.elternbereich, false);
    expect(steuerung.pausiert, isTrue);
    expect(steuerung.aktiveGruende, {PausenGrund.hintergrund});

    steuerung.setzeGrund(PausenGrund.hintergrund, false);
    expect(steuerung.pausiert, isFalse);
    // Meldung bei: Eltern-Bereich an, Hintergrund an (Menge geändert),
    // Eltern-Bereich weg (Menge geändert), Hintergrund weg.
    expect(meldungen, 4);
  });

  test('Tiefenzähler: zwei Sheets offen, der Grund fällt erst mit dem letzten',
      () {
    steuerung.grundHinzu(PausenGrund.bottomSheet);
    steuerung.grundHinzu(PausenGrund.bottomSheet);
    expect(steuerung.pausiert, isTrue);
    expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});
    expect(meldungen, 1,
        reason: 'Das zweite Sheet ändert die Menge nicht: keine Meldung');

    steuerung.grundWeg(PausenGrund.bottomSheet);
    expect(steuerung.pausiert, isTrue, reason: 'Noch ein Sheet offen');
    expect(meldungen, 1);

    steuerung.grundWeg(PausenGrund.bottomSheet);
    expect(steuerung.pausiert, isFalse);
    expect(meldungen, 2);
  });

  test('grundWeg ohne zugehörigen grundHinzu ist wirkungslos', () {
    steuerung.grundWeg(PausenGrund.bottomSheet);
    expect(steuerung.pausiert, isFalse);
    expect(meldungen, 0);

    steuerung.grundHinzu(PausenGrund.bottomSheet);
    steuerung.grundWeg(PausenGrund.bottomSheet);
    steuerung.grundWeg(PausenGrund.bottomSheet);
    expect(steuerung.pausiert, isFalse);
    expect(meldungen, 2);
  });

  test('setzeGrund(false) hebt auch einen gezählten Grund komplett auf', () {
    steuerung.grundHinzu(PausenGrund.bottomSheet);
    steuerung.setzeGrund(PausenGrund.bottomSheet, false);
    expect(steuerung.pausiert, isFalse);
    // Ein späterer grundWeg für den bereits aufgehobenen Grund: wirkungslos.
    steuerung.grundWeg(PausenGrund.bottomSheet);
    expect(steuerung.pausiert, isFalse);
  });

  test('aktiveGruende ist unveränderlich', () {
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    expect(() => steuerung.aktiveGruende.clear(), throwsUnsupportedError);
    expect(steuerung.aktiveGruende, {PausenGrund.elternbereich});
  });
}
