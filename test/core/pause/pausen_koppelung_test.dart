import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';
import 'package:lernolino/core/pause/pausierbar.dart';

/// Zählendes Test-Spiel für die Kopplung.
class _Zaehler implements Pausierbar {
  int pausiert = 0;
  int fortgesetzt = 0;

  @override
  void pausieren() => pausiert++;

  @override
  void fortsetzen() => fortgesetzt++;
}

/// Unit-Tests der PausenKoppelung (Issue #88 AP1, Entwurf Abschnitt 2): Sie
/// ruft bei jedem Wechsel von `pausiert` genau einmal `pausieren`/`fortsetzen`
/// auf – idempotent gegenüber doppelten Meldungen, Gründen, die einander
/// ablösen, und verschachtelten Sheets.
void main() {
  late PausenSteuerung steuerung;
  late _Zaehler ziel;
  late PausenKoppelung koppelung;

  setUp(() {
    steuerung = PausenSteuerung();
    ziel = _Zaehler();
    koppelung = PausenKoppelung(steuerung: steuerung, ziel: ziel);
  });

  tearDown(() => steuerung.dispose());

  test('koppeln gleicht ab: nicht pausiert → genau einmal fortsetzen', () {
    koppelung.koppeln();
    expect(ziel.pausiert, 0);
    expect(ziel.fortgesetzt, 1);
    expect(koppelung.pausiert, isFalse);
  });

  test('koppeln unter offenem Eltern-Bereich → genau einmal pausieren', () {
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    koppelung.koppeln();
    expect(ziel.pausiert, 1);
    expect(ziel.fortgesetzt, 0);
    expect(koppelung.pausiert, isTrue);
  });

  test('Wechsel pausieren/fortsetzen: je genau ein Aufruf', () {
    koppelung.koppeln();
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    expect(ziel.pausiert, 1);
    expect(ziel.fortgesetzt, 1);

    steuerung.setzeGrund(PausenGrund.elternbereich, false);
    expect(ziel.pausiert, 1);
    expect(ziel.fortgesetzt, 2);
    expect(koppelung.pausiert, isFalse);
  });

  test('Doppeltes Anmelden ohne Abmelden: nur ein pausieren', () {
    koppelung.koppeln();
    steuerung.setzeGrund(PausenGrund.hintergrund, true);
    steuerung.setzeGrund(PausenGrund.hintergrund, true);
    expect(ziel.pausiert, 1);

    steuerung.setzeGrund(PausenGrund.hintergrund, false);
    steuerung.setzeGrund(PausenGrund.hintergrund, false);
    expect(ziel.pausiert, 1);
    expect(ziel.fortgesetzt, 2);
  });

  test('Gründe, die einander ablösen, pausieren nicht erneut', () {
    koppelung.koppeln();
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    steuerung.setzeGrund(PausenGrund.bottomSheet, true);
    steuerung.setzeGrund(PausenGrund.elternbereich, false);
    expect(ziel.pausiert, 1, reason: 'Durchgehend pausiert: ein Aufruf');
    expect(ziel.fortgesetzt, 1);

    steuerung.setzeGrund(PausenGrund.bottomSheet, false);
    expect(ziel.pausiert, 1);
    expect(ziel.fortgesetzt, 2);
  });

  test('Verschachtelte Sheets: erst das letzte Schließen setzt fort', () {
    koppelung.koppeln();
    steuerung.grundHinzu(PausenGrund.bottomSheet);
    steuerung.grundHinzu(PausenGrund.bottomSheet);
    steuerung.grundWeg(PausenGrund.bottomSheet);
    expect(ziel.pausiert, 1);
    expect(ziel.fortgesetzt, 1);

    steuerung.grundWeg(PausenGrund.bottomSheet);
    expect(ziel.fortgesetzt, 2);
  });

  test('Hintergrund während des Eltern-Bereichs: kein zweites pausieren', () {
    koppelung.koppeln();
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    steuerung.setzeGrund(PausenGrund.hintergrund, true);
    steuerung.setzeGrund(PausenGrund.hintergrund, false);
    expect(ziel.pausiert, 1);
    expect(ziel.fortgesetzt, 1, reason: 'Eltern-Bereich noch offen');

    steuerung.setzeGrund(PausenGrund.elternbereich, false);
    expect(ziel.fortgesetzt, 2);
  });

  test('trennen beendet die Kopplung; erneutes koppeln ist möglich', () {
    koppelung.koppeln();
    koppelung.trennen();
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    expect(ziel.pausiert, 0, reason: 'Nach trennen keine Aufrufe mehr');

    koppelung.koppeln();
    expect(ziel.pausiert, 1, reason: 'Erneutes koppeln gleicht den Stand ab');
    expect(koppelung.pausiert, isTrue);
  });

  test('koppeln ist idempotent', () {
    koppelung.koppeln();
    koppelung.koppeln();
    expect(ziel.fortgesetzt, 1);
    steuerung.setzeGrund(PausenGrund.elternbereich, true);
    expect(ziel.pausiert, 1, reason: 'Nur ein Listener registriert');
  });
}
