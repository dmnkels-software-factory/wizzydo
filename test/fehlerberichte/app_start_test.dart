import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/app_start.dart';
import 'package:lernolino/main.dart' as app;
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Schlüssel nur für Tests: TLD `.invalid` ist reserviert und löst nie auf;
/// eine reale Adresse von Sentry steht in keinem Test.
const dummyDsn = 'https://public@sentry.invalid/1';

/// Nimmt im Test die Rolle von `SentryFlutter.init` ein: erzeugt wie das
/// echte SDK zuerst die Options, ruft dann die Konfiguration und erst danach –
/// wie mit `appRunner` vereinbart – den App-Start. Kein echtes SDK, kein
/// Netzwerk.
class AufzeichnenderStarter {
  AufzeichnenderStarter({required this.protokoll, this.fehlerVorAppStart});

  /// Ablauf-Protokoll des Tests; der Starter trägt `sentry-init` und
  /// `sentry-konfiguriert` ein, der App-Start (im Test) `app`.
  final List<String> protokoll;

  /// Wirft diesen Fehler vor der Konfiguration (Initialisierung scheitert).
  final Object? fehlerVorAppStart;

  /// Die vom Starter erzeugten Options nach der Konfiguration.
  SentryFlutterOptions? optionen;

  /// Wie oft der Starter gerufen wurde.
  int aufrufe = 0;

  Future<void> start(
    FlutterOptionsConfiguration optionsConfiguration, {
    AppRunner? appRunner,
  }) async {
    aufrufe++;
    protokoll.add('sentry-init');
    if (fehlerVorAppStart != null) throw fehlerVorAppStart!;
    optionen = SentryFlutterOptions();
    await optionsConfiguration(optionen!);
    protokoll.add('sentry-konfiguriert');
    await appRunner?.call();
  }
}

/// Akzeptanzkriterien 1 und 2 (Ablauf-Teil): Ohne gültigen Schlüssel startet
/// die App wie bisher und kein Sentry-Aufruf passiert; mit `https://`-
/// Schlüssel läuft die Initialisierung vor dem Start der Oberfläche und
/// trägt Schlüssel und Umgebung in die Options ein. Sentry bleibt in allen
/// Tests inaktiv.
void main() {
  group('starteApp', () {
    late List<String> protokoll;

    setUp(() {
      protokoll = <String>[];
    });

    const faelle = <(String, String)>[
      ('', 'leer'),
      ('   ', 'nur Whitespace'),
      ('{fehlerberichte.dsn}', 'Platzhalter der Registry'),
    ];
    for (final (dsn, name) in faelle) {
      test('ohne gültigen Schlüssel ($name) startet die App wie bisher – '
          'Starter nie gerufen', () async {
        final starter = AufzeichnenderStarter(protokoll: protokoll);
        var appStarts = 0;

        await starteApp(
          dsn: dsn,
          umgebung: 'test',
          sentryStarter: starter.start,
          appStarten: () async {
            appStarts++;
            protokoll.add('app');
          },
        );

        expect(appStarts, 1, reason: 'App genau einmal starten');
        expect(protokoll, ['app']);
        expect(starter.aufrufe, 0, reason: 'ohne Schlüssel kein Sentry-Aufruf');
        expect(Sentry.isEnabled, isFalse);
      });
    }

    test('mit https-Schlüssel: Initialisierung vor dem App-Start, Options '
        'korrekt', () async {
      final starter = AufzeichnenderStarter(protokoll: protokoll);
      var appStarts = 0;

      await starteApp(
        dsn: dummyDsn,
        umgebung: 'produktion',
        sentryStarter: starter.start,
        appStarten: () async {
          appStarts++;
          protokoll.add('app');
        },
      );

      expect(starter.aufrufe, 1);
      expect(appStarts, 1);
      expect(
        protokoll,
        ['sentry-init', 'sentry-konfiguriert', 'app'],
        reason: 'Sentry steht vor dem Start der Oberfläche bereit',
      );

      final optionen = starter.optionen!;
      expect(optionen.dsn, dummyDsn);
      expect(optionen.environment, 'produktion');
      expect(optionen.enableAutoSessionTracking, isFalse);
      expect(optionen.sendDefaultPii, isFalse);
      expect(optionen.attachScreenshot, isFalse);
      expect(optionen.attachViewHierarchy, isFalse);
      expect(optionen.tracesSampleRate, 0);
      expect(optionen.beforeBreadcrumb, isNotNull);
      expect(optionen.beforeSend, isNotNull);
      expect(Sentry.isEnabled, isFalse, reason: 'kein echtes Sentry im Test');
    });

    test('AP6-16: Release-Build unter Umgebung „test“ startet Sentry nicht',
        () async {
      final starter = AufzeichnenderStarter(protokoll: protokoll);
      var appStarts = 0;
      var nativAufrufe = 0;

      await starteApp(
        dsn: dummyDsn,
        umgebung: 'test',
        releaseBuild: true,
        sentryStarter: starter.start,
        nativBereinigen: () async => nativAufrufe++,
        appStarten: () async {
          appStarts++;
          protokoll.add('app');
        },
      );

      expect(appStarts, 1);
      expect(starter.aufrufe, 0);
      expect(nativAufrufe, 0);
      expect(protokoll, ['app']);
      expect(Sentry.isEnabled, isFalse);
    });

    test('AP6-16: Release-Build mit Platzhalter oder leerer Umgebung startet '
        'Sentry nicht', () async {
      for (final umgebung in ['', '  ', 'TEST', '{fehlerberichte.umgebung}']) {
        final lokalProtokoll = <String>[];
        final starter = AufzeichnenderStarter(protokoll: lokalProtokoll);
        await starteApp(
          dsn: dummyDsn,
          umgebung: umgebung,
          releaseBuild: true,
          sentryStarter: starter.start,
          appStarten: () async => lokalProtokoll.add('app'),
        );
        expect(
          starter.aufrufe,
          0,
          reason: 'Umgebung "$umgebung" darf im Release-Build kein Sentry '
              'starten',
        );
        expect(lokalProtokoll, ['app']);
      }
    });

    test('AP6-14/15/16: Release-Build unter „produktion“ startet Sentry ohne '
        'Sitzungen und ruft native Bereinigung vor App-Start', () async {
      final starter = AufzeichnenderStarter(protokoll: protokoll);
      var appStarts = 0;

      await starteApp(
        dsn: dummyDsn,
        umgebung: 'produktion',
        releaseBuild: true,
        sentryStarter: starter.start,
        nativBereinigen: () async => protokoll.add('nativ-bereinigt'),
        appStarten: () async {
          appStarts++;
          protokoll.add('app');
        },
      );

      expect(starter.aufrufe, 1);
      expect(appStarts, 1);
      expect(protokoll, [
        'sentry-init',
        'sentry-konfiguriert',
        'nativ-bereinigt',
        'app',
      ]);
      expect(starter.optionen!.enableAutoSessionTracking, isFalse);
      expect(starter.optionen!.beforeSend, isNotNull);
      expect(starter.optionen!.environment, 'produktion');
      expect(Sentry.isEnabled, isFalse);
    });

    test('AP6-15: Fehler in der nativen Bereinigung blockiert den App-Start '
        'nicht', () async {
      final starter = AufzeichnenderStarter(protokoll: protokoll);
      var appStarts = 0;

      await starteApp(
        dsn: dummyDsn,
        umgebung: 'produktion',
        releaseBuild: true,
        sentryStarter: starter.start,
        nativBereinigen: () async => throw StateError('Kanal-Fehler'),
        appStarten: () async {
          appStarts++;
          protokoll.add('app');
        },
      );

      expect(starter.aufrufe, 1);
      expect(appStarts, 1);
      expect(protokoll, ['sentry-init', 'sentry-konfiguriert', 'app']);
    });

    test('Standard-Umgebung ist test', () async {
      final starter = AufzeichnenderStarter(protokoll: protokoll);
      await starteApp(
        dsn: dummyDsn,
        umgebung: app.fehlerberichteUmgebung,
        sentryStarter: starter.start,
        appStarten: () {},
      );
      expect(app.fehlerberichteUmgebung, 'test');
      expect(starter.optionen!.environment, 'test');
    });

    test('App-Start wird nur innerhalb des appRunner aufgerufen', () async {
      var appStarts = 0;
      await starteApp(
        dsn: dummyDsn,
        umgebung: 'test',
        sentryStarter: (optionsConfiguration, {appRunner}) async {
          // Initialisierung ohne appRunner: so würde die App nicht starten.
          await optionsConfiguration(SentryFlutterOptions());
        },
        appStarten: () async => appStarts++,
      );
      expect(appStarts, 0);
    });

    test('scheitert die Initialisierung, startet die App ohne Sentry', () async {
      final starter = AufzeichnenderStarter(
        protokoll: protokoll,
        fehlerVorAppStart: StateError('ungültiger Schlüssel'),
      );
      var appStarts = 0;

      await starteApp(
        dsn: dummyDsn,
        umgebung: 'test',
        sentryStarter: starter.start,
        appStarten: () async {
          appStarts++;
          protokoll.add('app');
        },
      );

      expect(appStarts, 1);
      expect(protokoll, ['sentry-init', 'app']);
      expect(Sentry.isEnabled, isFalse);
    });

    test('ein Fehler aus dem App-Start selbst wird nicht verschluckt und '
        'startet die App nicht ein zweites Mal', () async {
      final starter = AufzeichnenderStarter(protokoll: protokoll);
      var appStarts = 0;

      await expectLater(
        starteApp(
          dsn: dummyDsn,
          umgebung: 'test',
          sentryStarter: starter.start,
          appStarten: () async {
            appStarts++;
            throw StateError('Fehler im App-Start');
          },
        ),
        throwsA(isA<StateError>()),
      );
      expect(appStarts, 1);
      expect(protokoll, ['sentry-init', 'sentry-konfiguriert']);
    });
  });

  testWidgets('Akzeptanzkriterium 1: das echte main() ohne Schlüssel startet '
      'die gewohnte Startoberfläche, Sentry bleibt inaktiv', (tester) async {
    // Unter `flutter test` ist FEHLERBERICHTE_DSN nicht gesetzt → leer.
    expect(app.fehlerberichteDsn, isEmpty);
    expect(app.fehlerberichteUmgebung, 'test');

    await tester.runAsync(app.main);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Was spielen wir heute?'), findsOneWidget);
    expect(Sentry.isEnabled, isFalse);
  });
}
