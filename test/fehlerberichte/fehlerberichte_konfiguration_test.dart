import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/fehlerberichte_konfiguration.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// AP6 (Kriterium 16): Release-Builds melden nicht unter der Umgebung „test“
/// (oder leer / Platzhalter); mit einer Produktiv-Umgebung und gültigem
/// Schlüssel sind Fehlerberichte aktiv.
void main() {
  const dummyDsn = 'https://public@sentry.invalid/1';

  group('aktiv (reine Konfigurationsfunktion)', () {
    test('Release-Build mit Umgebung „test“ ist aus', () {
      expect(
        aktiv(releaseBuild: true, umgebung: 'test', dsnGesetzt: true),
        isFalse,
      );
    });

    test('Release-Build mit Groß-/Kleinschreibung oder Whitespace um „test“ '
        'ist aus', () {
      expect(
        aktiv(releaseBuild: true, umgebung: 'TEST', dsnGesetzt: true),
        isFalse,
      );
      expect(
        aktiv(releaseBuild: true, umgebung: '  Test  ', dsnGesetzt: true),
        isFalse,
      );
    });

    test('Release-Build mit leerer Umgebung oder Platzhalter ist aus', () {
      expect(
        aktiv(releaseBuild: true, umgebung: '', dsnGesetzt: true),
        isFalse,
      );
      expect(
        aktiv(releaseBuild: true, umgebung: '   ', dsnGesetzt: true),
        isFalse,
      );
      expect(
        aktiv(
          releaseBuild: true,
          umgebung: '{fehlerberichte.umgebung}',
          dsnGesetzt: true,
        ),
        isFalse,
      );
    });

    test('Release-Build mit Produktiv-Umgebung und Schlüssel ist an', () {
      expect(
        aktiv(releaseBuild: true, umgebung: 'produktion', dsnGesetzt: true),
        isTrue,
      );
      expect(
        aktiv(releaseBuild: true, umgebung: 'production', dsnGesetzt: true),
        isTrue,
      );
    });

    test('Ohne Schlüssel immer aus – unabhängig von Build und Umgebung', () {
      expect(
        aktiv(releaseBuild: true, umgebung: 'produktion', dsnGesetzt: false),
        isFalse,
      );
      expect(
        aktiv(releaseBuild: false, umgebung: 'produktion', dsnGesetzt: false),
        isFalse,
      );
      expect(
        aktiv(releaseBuild: false, umgebung: 'test', dsnGesetzt: false),
        isFalse,
      );
    });

    test('Nicht-Release-Build (Debug/Test) darf mit gültigem Schlüssel auch '
        'unter „test“ aktiv sein', () {
      expect(
        aktiv(releaseBuild: false, umgebung: 'test', dsnGesetzt: true),
        isTrue,
      );
      expect(
        aktiv(releaseBuild: false, umgebung: 'produktion', dsnGesetzt: true),
        isTrue,
      );
    });
  });

  group('fehlerberichteAktivFuerBuild', () {
    test('Release-Build + https-DSN + test → aus', () {
      expect(
        fehlerberichteAktivFuerBuild(
          dsn: dummyDsn,
          umgebung: 'test',
          releaseBuild: true,
        ),
        isFalse,
      );
    });

    test('Release-Build + https-DSN + produktion → an', () {
      expect(
        fehlerberichteAktivFuerBuild(
          dsn: dummyDsn,
          umgebung: 'produktion',
          releaseBuild: true,
        ),
        isTrue,
      );
    });

    test('Release-Build + ungültiger/leerer DSN + produktion → aus', () {
      expect(
        fehlerberichteAktivFuerBuild(
          dsn: '',
          umgebung: 'produktion',
          releaseBuild: true,
        ),
        isFalse,
      );
      expect(
        fehlerberichteAktivFuerBuild(
          dsn: '{fehlerberichte.dsn}',
          umgebung: 'produktion',
          releaseBuild: true,
        ),
        isFalse,
      );
      expect(
        fehlerberichteAktivFuerBuild(
          dsn: 'http://public@sentry.invalid/1',
          umgebung: 'produktion',
          releaseBuild: true,
        ),
        isFalse,
      );
    });

    test('berührt das Sentry-SDK nicht', () {
      fehlerberichteAktivFuerBuild(
        dsn: dummyDsn,
        umgebung: 'produktion',
        releaseBuild: true,
      );
      expect(Sentry.isEnabled, isFalse);
    });
  });
}
