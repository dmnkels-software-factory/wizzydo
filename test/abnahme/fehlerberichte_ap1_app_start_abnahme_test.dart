import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/app_start.dart' as start;
import 'package:lernolino/fehlerberichte/fehlerberichte.dart';
import 'package:lernolino/main.dart' as app;
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP1 – „App mit und ohne Fehlerberichte starten“ (Spezifikation
/// „Fehlerberichte an Sentry“, PR #29). Kriterien dieses Pakets:
///
/// 1. „Ohne gültigen Schlüssel startet die App wie bisher, und kein Test
///    startet Sentry: Der Abnahmetest startet die App ohne Schlüssel — die
///    gewohnte Startoberfläche erscheint und Sentry ist nicht aktiv.“
/// 2. „Mit Schlüssel (Bau zur Auslieferung) wird Sentry vor runApp
///    initialisiert, mit den Einstellungen aus dem Auftrag: Ein Test prüft
///    ohne echtes Netzwerk, dass bei https-Schlüssel die Initialisierung vor
///    dem Start der Oberfläche läuft und die Optionen environment aus
///    FEHLERBERICHTE_UMGEBUNG (Standard test), sendDefaultPii = false,
///    attachScreenshot = false, attachViewHierarchy = false,
///    tracesSampleRate = 0, kein Session Replay und kein Nutzerfeedback
///    enthalten.“
/// 3. „Ein Unit-Test belegt: leerer Schlüssel und der Platzhalter
///    {fehlerberichte.dsn} sind aus, eine https-Adresse ist an.“
///
/// („Alle bestehenden Tests bleiben grün“ prüft die Factory per `flutter test`.)
///
/// Ablauf wie ihn ein Nutzer erlebt: Die App öffnen – einmal aus einem Bau
/// ohne Schlüssel (Tests, lokale Bauten: das echte `main()`, unter
/// `flutter test` ist der Schlüssel leer) und einmal aus einem Bau mit
/// Schlüssel (zur Auslieferung), hier über den App-Start von `main()` mit dem
/// echten `runApp`. In beiden Fällen muss die gewohnte Startoberfläche
/// erscheinen und „Puzzeln“ muss das Spiel öffnen.
///
/// Sentry selbst wird nie echt initialisiert: Beim Bau „mit Schlüssel“ nimmt
/// ein aufzeichnender Starter die Rolle von `SentryFlutter.init` ein – er
/// erzeugt wie das SDK die Options, wendet die Konfiguration an und ruft erst
/// danach den App-Start (appRunner). So ist die Reihenfolge „Sentry vor der
/// Oberfläche“ am Protokoll lesbar und die Optionen sind ohne Netzwerk
/// prüfbar. Der Schlüssel im Test ist ein Dummy (TLD `.invalid` ist reserviert
/// und löst nie auf); eine reale Adresse von Sentry steht in keinem Test.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Schlüssel nur für Tests (TLD `.invalid` löst nie auf).
  const dummyDsn = 'https://public@sentry.invalid/1';

  /// Der unaufgelöste Platzhalter der Registry, wenn der Bau-Befehl die
  /// `--dart-define`-Werte nicht füllt.
  const platzhalter = '{fehlerberichte.dsn}';

  /// Lenovo M10 Plus (800×1280 dp, Fire HD 10 ist 600×960 dp) – Tablet-Format
  /// der Zielgeräte für die Bildschirmfotos.
  const tablet = Size(800, 1280);

  void stelleTabletEin(WidgetTester tester) {
    tester.view.physicalSize = tablet * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Lässt die Grafiken dekodieren (Image.asset dekodiert asynchron – in
  /// Tests nur über runAsync + precacheImage), damit Illustrationen und
  /// Hintergrund im Bildschirmfoto sichtbar sind.
  Future<void> ladeBilder(WidgetTester tester) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> bildschirmfoto(
    WidgetTester tester,
    Finder wurzel,
    String name,
  ) async {
    Directory('build/abnahme-bilder').createSync(recursive: true);
    final vorher = autoUpdateGoldenFiles;
    autoUpdateGoldenFiles = true;
    try {
      await expectLater(
        wurzel,
        matchesGoldenFile('../../build/abnahme-bilder/$name.png'),
      );
    } finally {
      autoUpdateGoldenFiles = vorher;
    }
  }

  setUpAll(ladeBilderbuchSchriften);

  // ---- Kriterium 1: ohne Schlüssel startet die App wie bisher -----------

  testWidgets(
    'FB-AP1-1: App ohne Schlüssel öffnen → Startoberfläche erscheint, '
    '„Puzzeln“ öffnet das Spiel, Sentry bleibt inaktiv',
    (tester) async {
      stelleTabletEin(tester);
      // Unter `flutter test` ist FEHLERBERICHTE_DSN nicht gesetzt → leer,
      // die Umgebung hat ihren Standard.
      expect(app.fehlerberichteDsn, isEmpty);
      expect(app.fehlerberichteUmgebung, 'test');
      expect(Sentry.isEnabled, isFalse);

      // Das echte main() der App – wie ein Kind die App öffnet.
      await tester.runAsync(app.main);
      await tester.pump(const Duration(milliseconds: 400));
      await ladeBilder(tester);

      // Die gewohnte Startoberfläche (01_home) ist da, nichts läuft über.
      erwarteHomeScreen(tester);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Der Start ohne Schlüssel darf keinen Fehler werfen.',
      );
      expect(
        Sentry.isEnabled,
        isFalse,
        reason: 'Ohne gültigen Schlüssel darf Sentry nicht aktiv sein.',
      );

      await bildschirmfoto(
        tester,
        find.byType(app.LernolinoApp),
        'fehlerberichte-ap1-start-ohne-schluessel',
      );

      // Wie bisher spielen: Die Karte „Puzzeln“ öffnet das Spiel.
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      expect(
        Sentry.isEnabled,
        isFalse,
        reason: 'Auch beim Spielen bleibt Sentry ohne Schlüssel inaktiv.',
      );

      await bildschirmfoto(
        tester,
        find.byType(app.LernolinoApp),
        'fehlerberichte-ap1-ohne-schluessel-puzzle',
      );
    },
  );

  test(
    'FB-AP1-1b: Kein Test startet Sentry – nirgends unter test/ wird das SDK '
    'echt initialisiert (weder SentryFlutter.init / Sentry.init noch der '
    'produktive Starter aus lib/)',
    () {
      // Jede Testdatei läuft in einem eigenen Isolat; `Sentry.isEnabled` im
      // eigenen Lauf beweist nur den eigenen Start. Deshalb hier der Blick in
      // alle Testdateien: Ein echter SDK-Start wäre `SentryFlutter.init(...)`,
      // `Sentry.init(...)` oder der produktive Starter aus
      // `lib/fehlerberichte/app_start.dart` als `sentryStarter` – Fakes und
      // Mocks brauchen nichts davon. Gescannt wird nur ausführbarer Code
      // (Kommentare und Strings ausgeblendet), und die Namen sind hier
      // zusätzlich zusammengesetzt, damit diese Datei sich nicht selbst findet.
      const produktiverStarter = 'starte' 'SentryFlutter';
      final starterMuster = RegExp('\\b$produktiverStarter\\b');
      final sdkStartMuster = RegExp(r'SentryFlutter\s*\.\s*init\s*\(');
      final kernStartMuster = RegExp(r'\bSentry\s*\.\s*init\s*\(');

      final treffer = <String>[];
      for (final datei in Directory('test')
          .listSync(recursive: true)
          .whereType<File>()) {
        if (!datei.path.endsWith('.dart')) continue;
        // Nur ausführbaren Code scannen: Kommentare und Strings (etwa die
        // Suchmuster eines anderen Tests oder ein `https://…`-Schlüssel)
        // zählen nicht – ein echter Aufruf steht nie in einem String.
        final code = nurCode(datei.readAsStringSync());
        if (sdkStartMuster.hasMatch(code) ||
            kernStartMuster.hasMatch(code) ||
            starterMuster.hasMatch(code)) {
          treffer.add(datei.path);
        }
      }
      expect(
        treffer,
        isEmpty,
        reason: 'Diese Testdateien würden Sentry echt starten: $treffer',
      );
    },
  );

  // ---- Kriterium 2: mit Schlüssel Sentry vor der Oberfläche --------------

  group('FB-AP1-2', () {
    late List<String> protokoll;
    late AufzeichnenderStarter starter;

    setUp(() {
      protokoll = <String>[];
      starter = AufzeichnenderStarter(protokoll);
    });

    testWidgets(
      'Bau mit https-Schlüssel → Sentry wird vor der Oberfläche '
      'initialisiert, die App startet wie gewohnt; Optionen wie im Auftrag',
      (tester) async {
        stelleTabletEin(tester);
        var appStarts = 0;

        // Der App-Start von main() mit dem Schlüssel eines Auslieferungsbaus
        // und der Umgebung aus der Bau-Konstante (unter flutter test: test).
        await tester.runAsync(
          () => start.starteApp(
            dsn: dummyDsn,
            umgebung: app.fehlerberichteUmgebung,
            sentryStarter: starter.start,
            appStarten: () async {
              appStarts++;
              protokoll.add('app');
              await appStartWieInMain();
            },
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await ladeBilder(tester);

        // Initialisierung → konfiguriert → erst dann die Oberfläche.
        expect(starter.aufrufe, 1, reason: 'Mit Schlüssel genau ein Start');
        expect(appStarts, 1, reason: 'App genau einmal gestartet');
        expect(
          protokoll,
          ['sentry-init', 'sentry-konfiguriert', 'app'],
          reason: 'Sentry steht vor dem Start der Oberfläche bereit',
        );

        // Die Oberfläche kommt wie gewohnt hoch – für den Owner zum
        // Vergleich mit dem Start ohne Schlüssel (Entwurf: keine sichtbare
        // Änderung) – und lässt sich spielen.
        erwarteHomeScreen(tester);
        expect(tester.takeException(), isNull);
        await bildschirmfoto(
          tester,
          find.byType(app.LernolinoApp),
          'fehlerberichte-ap1-start-mit-schluessel',
        );
        await oeffnePuzzle(tester);
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

        // Kein echtes Sentry im Test.
        expect(
          Sentry.isEnabled,
          isFalse,
          reason: 'Der Test darf Sentry nicht wirklich starten.',
        );

        // Optionen des aktiven Betriebs wie im Auftrag (Punkt 3).
        final optionen = starter.optionen!;
        expect(optionen.dsn, dummyDsn, reason: 'Schlüssel in den Options');
        expect(
          optionen.environment,
          'test',
          reason: 'environment aus FEHLERBERICHTE_UMGEBUNG (Standard test)',
        );
        expect(optionen.sendDefaultPii, isFalse);
        expect(optionen.attachScreenshot, isFalse);
        expect(optionen.attachViewHierarchy, isFalse);
        expect(
          optionen.tracesSampleRate,
          0,
          reason: 'kein Performance-Tracing (tracesSampleRate = 0)',
        );
        expect(
          optionen.replay.sessionSampleRate,
          isNull,
          reason: 'kein Session Replay (Rate null = aus)',
        );
        expect(
          optionen.replay.onErrorSampleRate,
          isNull,
          reason: 'kein Session Replay bei Fehlern (Rate null = aus)',
        );
        expect(
          optionen.sdk.integrations,
          isNot(contains('MobileFeedbackWidget')),
          reason: 'kein Nutzerfeedback (Feedback-Widget nie eingebunden)',
        );
      },
    );

    testWidgets(
      'Oberfläche erst nach der Initialisierung: ruft der Initialisierer den '
      'App-Start nie, erscheint nichts und runApp läuft nicht',
      (tester) async {
        stelleTabletEin(tester);
        var appStarts = 0;

        await tester.runAsync(
          () => start.starteApp(
            dsn: dummyDsn,
            umgebung: app.fehlerberichteUmgebung,
            sentryStarter: AufzeichnenderStarter(
              protokoll,
              ruftAppRunner: false,
            ).start,
            appStarten: () async {
              appStarts++;
              await appStartWieInMain();
            },
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          appStarts,
          0,
          reason: 'Ohne fertigen appRunner darf runApp nicht laufen.',
        );
        expect(
          find.byType(app.LernolinoApp),
          findsNothing,
          reason: 'Vor der fertigen Initialisierung erscheint keine Oberfläche.',
        );
        expect(find.byType(HomeScreen), findsNothing);
        expect(protokoll, ['sentry-init', 'sentry-konfiguriert']);
        expect(Sentry.isEnabled, isFalse);
      },
    );

    testWidgets(
      'App öffnen, Initialisierung dauert: Während sie läuft ist nichts zu '
      'sehen, erst danach erscheint die Startoberfläche',
      (tester) async {
        stelleTabletEin(tester);
        var appStarts = 0;

        await tester.runAsync(() async {
          // Der App-Start von main() mit Schlüssel; die Initialisierung
          // braucht wie `SentryFlutter.init` auf dem Gerät einen Moment, bevor
          // sie den App-Start (appRunner) freigibt.
          final starten = start.starteApp(
            dsn: dummyDsn,
            umgebung: app.fehlerberichteUmgebung,
            sentryStarter: (optionsConfiguration, {appRunner}) async {
              protokoll.add('sentry-init');
              await optionsConfiguration(SentryFlutterOptions());
              protokoll.add('sentry-konfiguriert');
              await Future<void>.delayed(const Duration(milliseconds: 200));
              await appRunner?.call();
            },
            appStarten: () async {
              appStarts++;
              protokoll.add('app');
              await appStartWieInMain();
            },
          );

          // Während der Initialisierung: kein runApp, keine Oberfläche.
          expect(
            appStarts,
            0,
            reason: 'runApp darf erst nach der fertigen Initialisierung laufen.',
          );
          expect(
            find.byType(app.LernolinoApp),
            findsNothing,
            reason:
                'Während der Initialisierung erscheint keine Oberfläche.',
          );

          // Initialisierung fertig → die App startet.
          await starten;
        });
        await tester.pump(const Duration(milliseconds: 400));
        await ladeBilder(tester);

        expect(appStarts, 1, reason: 'App genau einmal gestartet');
        expect(
          protokoll,
          ['sentry-init', 'sentry-konfiguriert', 'app'],
          reason: 'Sentry steht vor dem Start der Oberfläche bereit',
        );
        erwarteHomeScreen(tester);
        expect(tester.takeException(), isNull);
        expect(Sentry.isEnabled, isFalse);
      },
    );

    test('environment kommt aus FEHLERBERICHTE_UMGEBUNG (hier: produktion)',
        () async {
      await start.starteApp(
        dsn: dummyDsn,
        umgebung: 'produktion',
        sentryStarter: starter.start,
        appStarten: () async {},
      );
      expect(starter.optionen!.environment, 'produktion');
    });

    test(
      'FB-AP1-2b: Der Auslieferungsbau ist so verdrahtet: main() startet '
      'über starteApp mit dem SDK-Starter, runApp läuft nur als appRunner, '
      'und der Starter reicht appRunner an SentryFlutter.init weiter',
      () {
        // Die Ablauf-Tests oben prüfen starteApp mit einem aufzeichnenden
        // Starter. Damit sie dem Bau zur Auslieferung entsprechen, muss das
        // echte main() den produktiven Starter einsetzen und runApp nur im
        // App-Start (appRunner) aufrufen; der produktive Starter muss den
        // appRunner an SentryFlutter.init weitergeben. Ein echtes SDK darf
        // im Test nie laufen (Kriterium 1) – deshalb hier der Blick in den
        // Quelltext des produktiven Pfads.
        final mainDatei = ohneKommentare(
          File('lib/main.dart').readAsStringSync(),
        );
        final startDatei = ohneKommentare(
          File('lib/fehlerberichte/app_start.dart').readAsStringSync(),
        );

        // main(): Schlüssel und Umgebung aus den Bau-Konstanten, der
        // produktive Starter – und runApp genau einmal, im App-Start.
        expect(
          mainDatei,
          contains("String.fromEnvironment('FEHLERBERICHTE_DSN')"),
          reason: 'main() muss den Schlüssel zur Bauzeit lesen',
        );
        expect(
          mainDatei,
          contains('sentryStarter: starteSentryFlutter'),
          reason: 'main() muss den produktiven Starter (SentryFlutter.init) '
              'einsetzen',
        );
        expect(
          RegExp(r'\brunApp\s*\(').allMatches(mainDatei).length,
          1,
          reason: 'runApp steht genau einmal in main() – im App-Start, '
              'damit er als appRunner läuft',
        );
        final starteAppPos = mainDatei.indexOf('starteApp(');
        final appStartenPos = mainDatei.indexOf('appStarten:');
        final runAppPos = mainDatei.indexOf('runApp(');
        expect(starteAppPos, greaterThanOrEqualTo(0));
        expect(
          runAppPos,
          greaterThan(starteAppPos),
          reason: 'runApp darf erst innerhalb von starteApp laufen',
        );
        expect(
          appStartenPos,
          greaterThanOrEqualTo(starteAppPos),
          reason: 'runApp muss im appStarten-Aufruf von starteApp stehen',
        );
        expect(
          appStartenPos,
          lessThanOrEqualTo(runAppPos),
          reason: 'runApp muss im appStarten-Aufruf von starteApp stehen',
        );

        // Der produktive Starter: SentryFlutter.init mit dem appRunner.
        final starterPos = startDatei.indexOf('starteSentryFlutter(');
        expect(starterPos, greaterThanOrEqualTo(0));
        final koerper = startDatei.substring(
          starterPos,
          startDatei.indexOf(';', starterPos),
        );
        expect(
          koerper,
          contains('SentryFlutter.init('),
          reason: 'Der produktive Starter ruft SentryFlutter.init',
        );
        expect(
          koerper,
          contains('appRunner: appRunner'),
          reason: 'SentryFlutter.init muss den appRunner bekommen – sonst '
              'liefe runApp nie (Spec Anforderung 4)',
        );
      },
    );
  });

  // ---- Kriterium 3: leerer Schlüssel und Platzhalter aus, https an -------

  for (final (dsn, name, aktiv) in <(String, String, bool)>[
    ('', 'leerem Schlüssel', false),
    (platzhalter, 'dem Platzhalter {fehlerberichte.dsn}', false),
    (dummyDsn, 'einer https-Adresse', true),
  ]) {
    testWidgets(
      'FB-AP1-3: Bau mit $name → Fehlerberichte ${aktiv ? 'an' : 'aus'}, '
      'die App startet trotzdem',
      (tester) async {
        stelleTabletEin(tester);
        final protokoll = <String>[];
        final starter = AufzeichnenderStarter(protokoll);

        // Die reine Entscheidung (Unit-Teil des Kriteriums).
        expect(
          fehlerberichteAktiv(dsn),
          aktiv,
          reason: 'fehlerberichteAktiv("$dsn") muss ${aktiv ? "an" : "aus"} sein',
        );

        // Und im Ablauf: App-Start von main() mit genau diesem Schlüssel.
        await tester.runAsync(
          () => start.starteApp(
            dsn: dsn,
            umgebung: app.fehlerberichteUmgebung,
            sentryStarter: starter.start,
            appStarten: () async {
              protokoll.add('app');
              await appStartWieInMain();
            },
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        erwarteHomeScreen(tester);
        expect(
          starter.aufrufe,
          aktiv ? 1 : 0,
          reason: aktiv
              ? 'Mit https-Schlüssel wird Sentry initialisiert'
              : 'Ohne gültigen Schlüssel kein Sentry-Aufruf',
        );
        expect(
          protokoll,
          aktiv
              ? ['sentry-init', 'sentry-konfiguriert', 'app']
              : ['app'],
        );
        if (aktiv) expect(starter.optionen!.dsn, dummyDsn);
        expect(Sentry.isEnabled, isFalse);
      },
    );
  }
}

/// Der App-Start wie in `main()`: Portrait festlegen und die echte Wurzel
/// per `runApp` starten.
Future<void> appStartWieInMain() async {
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  runApp(const app.LernolinoApp());
}

/// Nimmt im Test die Rolle von `SentryFlutter.init` ein (kein echtes SDK, kein
/// Netzwerk): erzeugt wie das SDK die Options, wendet die Konfiguration an und
/// ruft erst danach – wie mit `appRunner` vereinbart – den App-Start. Die
/// Reihenfolge wird im [protokoll] festgehalten (`sentry-init` →
/// `sentry-konfiguriert` → `app`).
class AufzeichnenderStarter {
  AufzeichnenderStarter(this.protokoll, {this.ruftAppRunner = true});

  final List<String> protokoll;

  /// Ob der App-Start als appRunner nach der Konfiguration gerufen wird.
  final bool ruftAppRunner;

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
    final neueOptionen = SentryFlutterOptions();
    await optionsConfiguration(neueOptionen);
    optionen = neueOptionen;
    protokoll.add('sentry-konfiguriert');
    if (ruftAppRunner) await appRunner?.call();
  }
}

/// Entfernt `//`-Zeilenkommentare außerhalb von String-Literalen, damit ein
/// Kommentar wie „// SentryFlutter.init(…)“ nicht als Aufruf zählt. Strings
/// bleiben erhalten: Ein `https://…` im Test-Schlüssel darf den Rest der
/// Zeile nicht verdecken (so würde ein echter Aufruf dahinter versteckt).
String ohneKommentare(String code) => _streife(code, stringsBehalten: true);

/// Wie [ohneKommentare], ersetzt zusätzlich String-Literale durch `''` – es
/// bleibt nur ausführbarer Code übrig. So findet ein Scan nach verbotenen
/// Aufrufen nur echte Aufrufe, nicht die Suchmuster eines anderen Tests.
String nurCode(String code) => _streife(code, stringsBehalten: false);

String _streife(String code, {required bool stringsBehalten}) {
  final ausgabe = StringBuffer();
  var stringZeichen = '';
  var escaped = false;
  for (var i = 0; i < code.length; i++) {
    final c = code[i];
    if (stringZeichen.isNotEmpty) {
      if (stringsBehalten) ausgabe.write(c);
      if (escaped) {
        escaped = false;
      } else if (c == r'\') {
        escaped = true;
      } else if (c == stringZeichen) {
        stringZeichen = '';
        if (!stringsBehalten) ausgabe.write("''");
      }
      continue;
    }
    if (c == "'" || c == '"') {
      stringZeichen = c;
      if (stringsBehalten) ausgabe.write(c);
      continue;
    }
    if (c == '/' && i + 1 < code.length && code[i + 1] == '/') {
      while (i < code.length && code[i] != '\n') {
        i++;
      }
      ausgabe.write('\n');
      continue;
    }
    ausgabe.write(c);
  }
  return ausgabe.toString();
}
