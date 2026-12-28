import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/fehlerberichte.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Akzeptanzkriterium 3: Leerer Schlüssel und Platzhalter sind aus, eine
/// `https://`-Adresse ist an (reine Funktion, kein Sentry-Aufruf).
void main() {
  group('fehlerberichteAktiv', () {
    test('leerer Schlüssel ist aus', () {
      expect(fehlerberichteAktiv(''), isFalse);
    });

    test('nur Whitespace ist aus', () {
      expect(fehlerberichteAktiv('   '), isFalse);
      expect(fehlerberichteAktiv('\n\t '), isFalse);
    });

    test('Platzhalter der Registry {fehlerberichte.dsn} ist aus', () {
      expect(fehlerberichteAktiv('{fehlerberichte.dsn}'), isFalse);
    });

    test('http://-Adresse ist aus (sicherer Standard)', () {
      expect(fehlerberichteAktiv('http://public@sentry.invalid/1'), isFalse);
    });

    test('Alles andere ohne https://-Anfang ist aus', () {
      expect(fehlerberichteAktiv('https:/public@sentry.invalid/1'), isFalse);
      expect(fehlerberichteAktiv('HTTPS://public@sentry.invalid/1'), isFalse);
      expect(fehlerberichteAktiv('xhttps://public@sentry.invalid/1'), isFalse);
    });

    test('https://-Adresse ist an', () {
      expect(fehlerberichteAktiv('https://public@sentry.invalid/1'), isTrue);
    });

    test('https://-Adresse mit umgebendem Whitespace ist an (trim)', () {
      expect(
        fehlerberichteAktiv('  https://public@sentry.invalid/1  '),
        isTrue,
      );
    });

    test('die Entscheidung berührt Sentry nicht', () {
      // Die reine Funktion initialisiert das SDK nie – auch nicht mit
      // gültigem Schlüssel (Akzeptanzkriterium 1: kein Test startet Sentry).
      fehlerberichteAktiv('https://public@sentry.invalid/1');
      expect(Sentry.isEnabled, isFalse);
    });
  });
}
