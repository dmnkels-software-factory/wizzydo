import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/sentry_optionen.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Akzeptanzkriterium 2 (Options-Teil): Ein `https://`-Schlüssel aktiviert
/// die Fehlerberichte mit genau den Einstellungen aus dem Auftrag – geprüft
/// an einem frischen Options-Objekt, ohne Initialisierung, ohne Netzwerk.
///
/// Der Schlüssel hier ist ein Dummy (TLD `.invalid` ist reserviert und löst
/// nie auf); eine reale Adresse steht in keinem Test.
void main() {
  const dummyDsn = 'https://public@sentry.invalid/1';

  SentryFlutterOptions frischeOptionen() => SentryFlutterOptions(dsn: dummyDsn);

  group('konfiguriereSentryOptionen', () {
    late SentryFlutterOptions optionen;

    setUp(() {
      optionen = frischeOptionen();
      konfiguriereSentryOptionen(optionen, umgebung: 'produktion');
    });

    test('environment kommt aus FEHLERBERICHTE_UMGEBUNG', () {
      expect(optionen.environment, 'produktion');
    });

    test('AP6-14: keine Sitzungsmeldungen (enableAutoSessionTracking = false)',
        () {
      expect(optionen.enableAutoSessionTracking, isFalse);
    });

    test('keine personenbezogenen Daten: sendDefaultPii = false', () {
      expect(optionen.sendDefaultPii, isFalse);
    });

    test('AP6-15: beforeSend entfernt Nutzer-ID und Geräte-/Installations-ID',
        () {
      final filter = optionen.beforeSend;
      expect(filter, isNotNull);

      final event = SentryEvent(
        message: SentryMessage('Testfehler'),
        user: SentryUser(id: 'android-install-uuid-1234', ipAddress: '1.2.3.4'),
        contexts: Contexts(
          device: SentryDevice.fromJson(<String, dynamic>{
            'model': 'Fire HD 10',
            'brand': 'Amazon',
            'manufacturer': 'Amazon',
            'id': 'android-install-uuid-1234',
            'device_unique_identifier': 'device-uid-5678',
          }),
        ),
      );

      final bereinigt = filter!(event, Hint()) as SentryEvent?;
      expect(bereinigt, isNotNull);
      expect(bereinigt!.user, isNull);
      expect(bereinigt.contexts.device, isNotNull);
      expect(bereinigt.contexts.device!.deviceUniqueIdentifier, isNull);
      expect(bereinigt.contexts.device!.toJson().containsKey('id'), isFalse);
      expect(
        bereinigt.contexts.device!.toJson().containsKey(
          'device_unique_identifier',
        ),
        isFalse,
      );
      // Technische Diagnosedaten bleiben erhalten.
      expect(bereinigt.contexts.device!.model, 'Fire HD 10');
      expect(bereinigt.contexts.device!.brand, 'Amazon');
      expect(bereinigt.message?.formatted, 'Testfehler');
    });

    test('AP6-15: beforeSend funktioniert auch ohne Device-Kontext und ohne '
        'User', () {
      final event = SentryEvent(message: SentryMessage('Nur Nachricht'));
      final bereinigt = bereinigeSentryEvent(event, Hint());
      expect(bereinigt, same(event));
      expect(bereinigt!.user, isNull);
      expect(bereinigt.contexts.device, isNull);
    });

    test('Issue #38 AP1: beforeSend bereinigt Exception-Texte, Message, '
        'Culprit und Fingerprint gegen Welt- und Geschlechtsbegriffe', () {
      final event = SentryEvent(
        message: SentryMessage(
          'Fehler für prinzessinnen (female/girl) und fahrzeuge (male/boy)',
          template: 'Speichern für %s (%s) fehlgeschlagen',
          params: <dynamic>['prinzessinnen', 'maedchen', 'junge', 42],
        ),
        culprit: 'prinzessinnen_speichern',
        fingerprint: <String>['db-fehler', 'fahrzeuge', 'gender'],
        exceptions: <SentryException>[
          SentryException(
            type: 'SqliteException',
            value:
                'SqliteException(1811): Speicher voll, parameters: 1, '
                'prinzessinnen, fahrzeuge, mädchen, geschlecht',
            mechanism: Mechanism(
              type: 'generic',
              description: 'Fehler bei girl/boy/male',
              data: <String, dynamic>{'welt': 'fahrzeuge'},
            ),
          ),
        ],
      );

      final bereinigt = bereinigeSentryEvent(event, Hint());
      expect(bereinigt, isNotNull);

      final nachricht = bereinigt!.message!;
      expect(nachricht.formatted, isNot(contains('prinzessin')));
      expect(nachricht.formatted, isNot(contains('fahrzeug')));
      expect(nachricht.formatted, isNot(contains('female')));
      expect(nachricht.formatted, isNot(contains('male')));
      expect(nachricht.formatted, isNot(contains('girl')));
      expect(nachricht.formatted, isNot(contains('boy')));
      expect(nachricht.params, <dynamic>[
        sensiblerTextPlatzhalter,
        sensiblerTextPlatzhalter,
        sensiblerTextPlatzhalter,
        42,
      ]);

      final ausnahme = bereinigt.exceptions!.single;
      expect(ausnahme.type, 'SqliteException');
      expect(ausnahme.value, contains('Speicher voll'));
      expect(ausnahme.value, isNot(contains('prinzessin')));
      expect(ausnahme.value, isNot(contains('fahrzeug')));
      expect(ausnahme.value, isNot(contains('mädchen')));
      expect(ausnahme.value, isNot(contains('geschlecht')));
      expect(ausnahme.mechanism!.description, isNot(contains('girl')));
      expect(ausnahme.mechanism!.description, isNot(contains('boy')));
      expect(ausnahme.mechanism!.description, isNot(contains('male')));
      expect(ausnahme.mechanism!.data, isEmpty);

      expect(bereinigt.culprit, isNull);
      expect(bereinigt.fingerprint, <String>[
        'db-fehler',
        sensiblerTextPlatzhalter,
        sensiblerTextPlatzhalter,
      ]);
    });

    test('bereinigeWeltUndGeschlechtsText erhält normale deutsche Wörter und '
        'weltneutrale Routen', () {
      const unveraendert =
          'Minimale und maximale normale Dauer auf weltwahl (code 1811)';
      expect(bereinigeWeltUndGeschlechtsText(unveraendert), unveraendert);
    });

    test('keine Bildschirmfotos und keine View-Hierarchie', () {
      expect(optionen.attachScreenshot, isFalse);
      expect(optionen.attachViewHierarchy, isFalse);
    });

    test('kein Performance-Tracing: tracesSampleRate = 0', () {
      // 0 % Abtastung: Es wird kein Transaction aufgenommen oder gesendet.
      expect(optionen.tracesSampleRate, 0);
      expect(optionen.tracesSampler, isNull);
    });

    test('kein Session Replay', () {
      expect(optionen.replay.sessionSampleRate, isNull);
      expect(optionen.replay.onErrorSampleRate, isNull);
    });

    test('kein Nutzerfeedback (das Feedback-Widget wird nie eingebunden)', () {
      expect(optionen.sdk.integrations, isNot(contains('MobileFeedbackWidget')));
      expect(
        optionen.sdk.integrations,
        isNot(contains('SentryFeedbackWidget')),
      );
    });

    test('Breadcrumbs: alle automatischen Quellen des SDK sind aus', () {
      expect(optionen.enablePrintBreadcrumbs, isFalse);
      expect(optionen.enableAutoNativeBreadcrumbs, isFalse);
      expect(optionen.enableUserInteractionBreadcrumbs, isFalse);
      expect(optionen.enableUserInteractionTracing, isFalse);
    });

    test('Allow-Liste lässt nur navigation und error durch', () {
      final filter = optionen.beforeBreadcrumb;
      expect(filter, isNotNull);
      final hint = Hint();

      final navigation = Breadcrumb(
        category: 'navigation',
        type: 'navigation',
        message: '/home',
      );
      final fehler = Breadcrumb(category: 'error', level: SentryLevel.error);
      expect(filter!(navigation, hint), same(navigation));
      expect(filter(fehler, hint), same(fehler));

      expect(
        filter(Breadcrumb.console(message: 'Geheimer Text'), hint),
        isNull,
      );
      expect(
        filter(
          Breadcrumb.http(
            url: Uri.parse(dummyDsn),
            method: 'POST',
            statusCode: 200,
          ),
          hint,
        ),
        isNull,
      );
      expect(
        filter(
          Breadcrumb(category: 'ui.click', message: 'Tippen auf „Anna“'),
          hint,
        ),
        isNull,
      );
      // Ohne Kategorie oder ohne Breadcrumb gibt es nichts durchzulassen.
      expect(filter(Breadcrumb(message: 'ohne Kategorie'), hint), isNull);
      expect(filter(null, hint), isNull);
    });

    test('der Schlüssel bleibt unverändert (setzt nur starteApp)', () {
      expect(optionen.dsn, dummyDsn);
    });
  });

  test('Standard-Umgebung ist test (wie String.fromEnvironment)', () {
    final optionen = frischeOptionen();
    konfiguriereSentryOptionen(optionen, umgebung: standardUmgebung);
    expect(standardUmgebung, 'test');
    expect(optionen.environment, 'test');
  });

  test('die Konfiguration initialisiert Sentry nicht', () {
    konfiguriereSentryOptionen(frischeOptionen(), umgebung: 'test');
    expect(Sentry.isEnabled, isFalse);
  });
}
