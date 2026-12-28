import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/app_start.dart' as start;
import 'package:lernolino/fehlerberichte/fehlerberichte_konfiguration.dart';
import 'package:lernolino/main.dart' as app;
import 'package:sentry_flutter/sentry_flutter.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';

/// Abnahme AP6 (Issue 37 – „Sentry: keine Sitzungen, keine Geräte-ID,
/// Umgebung trennen“, PR #59).
///
/// Geprüfte Akzeptanzkriterien der Spezifikation:
/// 14. „Sentry versendet keine Sitzungsmeldungen mehr.“
/// 15. „Sentry erhält keine Geräte-/Installations-ID als Nutzer-ID, auch nicht
///     aus dem nativen Android-Teil.“
/// 16. „Release-Builds melden nicht unter der Umgebung „test“. “
/// 17. „Die README beschreibt die Fehlerberichte korrekt (nur bei Fehlern,
///     keine Sitzungen, keine Geräte-/Installations-ID).“
///
/// Kein Test startet echtes Sentry oder öffnet das Netzwerk: Der App-Start
/// nutzt den injizierbaren Starter (ohne echtes SDK), und für den echten
/// Ereignis-Durchlauf läuft ein isolierter `SentryClient` gegen einen
/// lokalen Fake-`Transport` mit den aus dem App-Start konfigurierten Optionen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Reserviertes Dummy-Ziel (RFC 2606 `.invalid`), löst nie auf.
  const dummyDsn = 'https://public@sentry.invalid/1';

  /// Zielgröße Lenovo M10 Plus (800×1280 dp) für Bildschirmfotos.
  const tablet = Size(800, 1280);

  void stelleTabletEin(WidgetTester tester) {
    tester.view.physicalSize = tablet * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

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

  // ---- Kriterium 14: keine Sitzungsmeldungen mehr -------------------------

  group('AP6-14: Sentry versendet keine Sitzungsmeldungen mehr', () {
    testWidgets(
      'AP6-14a: Produktiver Release-Start konfiguriert Sentry ohne '
      'Sitzungsverfolgung und ohne automatische Hintergrund-/Replay-Signale',
      (tester) async {
        stelleTabletEin(tester);
        final protokoll = <String>[];
        final starter = _AufzeichnenderStarter(protokoll);

        await tester.runAsync(
          () => start.starteApp(
            dsn: dummyDsn,
            umgebung: 'produktion',
            releaseBuild: true,
            sentryStarter: starter.start,
            nativBereinigen: () async => protokoll.add('nativ-bereinigt'),
            appStarten: () async {
              protokoll.add('app');
              await _appStartWieInMain();
            },
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        erwarteHomeScreen(tester);
        expect(starter.aufrufe, 1);
        final optionen = starter.optionen!;
        expect(
          optionen.enableAutoSessionTracking,
          isFalse,
          reason:
              'Automatische Sitzungsmeldungen müssen für Flutter und das '
              'native Android-SDK ausgeschaltet sein.',
        );
        expect(optionen.replay.sessionSampleRate, isNull);
        expect(optionen.replay.onErrorSampleRate, isNull);
        expect(optionen.tracesSampleRate, 0);
        expect(optionen.enableAutoPerformanceTracing, isFalse);
        expect(optionen.enableAutoNativeBreadcrumbs, isFalse);
        expect(optionen.enableUserInteractionBreadcrumbs, isFalse);
        expect(Sentry.isEnabled, isFalse);
      },
    );

    test(
      'AP6-14b: Echte SentryClient-Pipeline mit den konfigurierten Optionen '
      'versendet beim Fehler nur ein Event-Item – keine Session-Meldung',
      () async {
        final protokoll = <String>[];
        final starter = _AufzeichnenderStarter(protokoll);

        await start.starteApp(
          dsn: dummyDsn,
          umgebung: 'produktion',
          releaseBuild: true,
          sentryStarter: starter.start,
          nativBereinigen: () async {},
          appStarten: () async {},
        );

        final optionen = starter.optionen!;
        final transport = _AufzeichnenderTransport();
        optionen.transport = transport;
        final client = SentryClient(optionen);

        // Nur bei einem echten Fehler geht überhaupt ein Envelope raus.
        expect(transport.envelopes, isEmpty);

        await client.captureEvent(
          SentryEvent(
            message: SentryMessage('Absturz beim Laden'),
            level: SentryLevel.error,
          ),
        );

        expect(transport.envelopes, hasLength(1));
        final itemTypen = transport.envelopes.single.items
            .map((item) => item.header.type)
            .toList();
        expect(itemTypen, contains('event'));
        expect(
          itemTypen,
          isNot(contains('session')),
          reason: 'Es darf kein Session-Item versendet werden.',
        );
        expect(Sentry.isEnabled, isFalse);
      },
    );

    test(
      'AP6-14c: Weder lib/ noch android/ starten manuell Sitzungen oder '
      'aktivieren enableAutoSessionTracking',
      () {
        final verboten = <RegExp>[
          RegExp(r'\bstartSession\s*\('),
          RegExp(r'\bcaptureSession\s*\('),
          RegExp(r'enableAutoSessionTracking\s*=\s*true\b'),
          RegExp(r'isEnableAutoSessionTracking\s*=\s*true\b'),
        ];

        final treffer = _sucheMusterInQuellen(
          const ['lib', 'android/app/src'],
          verboten,
        );
        expect(
          treffer,
          isEmpty,
          reason:
              'Kein Quelltext darf Sitzungen starten oder aktivieren: $treffer',
        );
      },
    );
  });

  // ---- Kriterium 15: keine Geräte-/Installations-ID als Nutzer-ID ---------

  group(
    'AP6-15: Sentry erhält keine Geräte-/Installations-ID als Nutzer-ID '
    '(Dart und nativer Android-Teil)',
    () {
      test(
        'AP6-15a: Echter Event-Durchlauf durch SentryClient entfernt jede '
        'nativ angereicherte Installations-/Geräte-ID und Nutzer-ID aus dem '
        'versendeten Envelope-JSON',
        () async {
          const installUuid = 'android-install-uuid-9f8e7d6c';
          const geraeteUid = 'hardware-device-uid-123456';

          final starter = _AufzeichnenderStarter(<String>[]);
          await start.starteApp(
            dsn: dummyDsn,
            umgebung: 'produktion',
            releaseBuild: true,
            sentryStarter: starter.start,
            nativBereinigen: () async {},
            appStarten: () async {},
          );

          final optionen = starter.optionen!;
          final transport = _AufzeichnenderTransport();
          optionen.transport = transport;
          // Simuliert die Anreicherung durch das native Android-SDK
          // (LoadContextsIntegration / DefaultAndroidEventProcessor) vor
          // beforeSend.
          optionen.addEventProcessor(
            _NativerKontextAnreicherer(
              installUuid: installUuid,
              geraeteUid: geraeteUid,
            ),
          );

          final client = SentryClient(optionen);
          await client.captureEvent(
            SentryEvent(
              message: SentryMessage('Unerwarteter Zustand im Spiel'),
              level: SentryLevel.error,
            ),
          );

          expect(transport.envelopes, hasLength(1));
          final eventItem = transport.envelopes.single.items.singleWhere(
            (item) => item.header.type == 'event',
          );
          final rohJson = utf8.decode(await eventItem.dataFactory());
          final payload = jsonDecode(rohJson) as Map<String, dynamic>;

          // Keine Nutzer-ID / kein User-Objekt im versendeten Event.
          expect(
            payload['user'],
            isNull,
            reason: 'Event-Payload darf keinen user-Block enthalten.',
          );
          // Keine Geräte- oder Installations-ID im Device-Kontext oder
          // irgendwo sonst im gesamten serialisierten Payload.
          final contexts = payload['contexts'] as Map<String, dynamic>?;
          final device = contexts?['device'] as Map<String, dynamic>?;
          expect(device, isNotNull);
          expect(device!.containsKey('id'), isFalse);
          expect(device.containsKey('device_unique_identifier'), isFalse);
          expect(rohJson, isNot(contains(installUuid)));
          expect(rohJson, isNot(contains(geraeteUid)));

          // Technische Diagnosedaten bleiben intakt.
          expect(device['model'], 'Fire HD 10');
          expect(device['brand'], 'Amazon');
          expect(payload['environment'], 'produktion');
          expect(
            (payload['message'] as Map<String, dynamic>)['formatted'],
            'Unerwarteter Zustand im Spiel',
          );
          expect(Sentry.isEnabled, isFalse);
        },
      );

      testWidgets(
        'AP6-15b: Produktiver Release-Start hängt native Bereinigung nach '
        'Sentry-Init und vor der Oberfläche ein; ein Kanal-Fehler blockiert '
        'den Start nicht',
        (tester) async {
          stelleTabletEin(tester);
          final protokoll = <String>[];
          final starter = _AufzeichnenderStarter(protokoll);

          await tester.runAsync(
            () => start.starteApp(
              dsn: dummyDsn,
              umgebung: 'produktion',
              releaseBuild: true,
              sentryStarter: starter.start,
              nativBereinigen: () async => protokoll.add('nativ-bereinigt'),
              appStarten: () async {
                protokoll.add('app');
                await _appStartWieInMain();
              },
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));

          expect(
            protokoll,
            ['sentry-init', 'sentry-konfiguriert', 'nativ-bereinigt', 'app'],
            reason:
                'Native Bereinigung muss unmittelbar nach Sentry-Init und vor '
                'dem Start der Oberfläche laufen.',
          );
          erwarteHomeScreen(tester);

          // Auch wenn die native Bereinigung wirft, startet die App sauber.
          final fehlerProtokoll = <String>[];
          final fehlerStarter = _AufzeichnenderStarter(fehlerProtokoll);
          await tester.runAsync(
            () => start.starteApp(
              dsn: dummyDsn,
              umgebung: 'produktion',
              releaseBuild: true,
              sentryStarter: fehlerStarter.start,
              nativBereinigen: () async => throw StateError('Kanal fehlt'),
              appStarten: () async {
                fehlerProtokoll.add('app');
                await _appStartWieInMain();
              },
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));
          expect(fehlerProtokoll, ['sentry-init', 'sentry-konfiguriert', 'app']);
          erwarteHomeScreen(tester);
        },
      );

      test(
        'AP6-15c: Dart- und nativer Android-Code setzen nirgends Nutzer- oder '
        'Geräte-IDs; MainActivity.kt und app_start.dart verdrahten denselben '
        'MethodChannel für den idempotenten nativen beforeSend-Filter',
        () {
          final verboten = <RegExp>[
            RegExp(r'\bsetUser\s*\('),
            RegExp(r'\bsetUserId\s*\('),
            RegExp(r'\bANDROID_ID\b'),
            RegExp(r'Settings\.Secure'),
            RegExp(r'Installation\.id\s*\('),
            RegExp(r'\bSentryUser\s*\('),
          ];
          final treffer = _sucheMusterInQuellen(
            const ['lib', 'android/app/src'],
            verboten,
          );
          expect(
            treffer,
            isEmpty,
            reason:
                'Weder Dart noch Android dürfen eine Nutzer- oder Geräte-ID '
                'für Sentry setzen: $treffer',
          );

          // Dart-Seite ruft den Standard-Bereiniger über denselben Kanal auf.
          final appStartCode = _ohneKommentare(
            File('lib/fehlerberichte/app_start.dart').readAsStringSync(),
          );
          expect(appStartCode, contains('MethodChannel('));
          expect(appStartCode, contains('fehlerberichteKanalName'));
          expect(appStartCode, contains('methodeBereinigeNativenSentry'));
          expect(
            appStartCode,
            contains('nativBereinigen ?? bereinigeNativenAndroidSentry'),
          );

          // Native Android-Seite registriert denselben Kanal, wickelt ein
          // bestehendes beforeSend idempotent ein und löscht user + device.id.
          final mainActivity = _ohneKommentare(
            File(
              'android/app/src/main/kotlin/de/lernolino/lernolino/'
              'MainActivity.kt',
            ).readAsStringSync(),
          );
          expect(mainActivity, contains('configureFlutterEngine'));
          expect(mainActivity, contains(start.fehlerberichteKanalName));
          expect(mainActivity, contains(start.methodeBereinigeNativenSentry));
          expect(mainActivity, contains('ScopesAdapter.getInstance()'));
          expect(mainActivity, contains('if (!scopes.isEnabled) return'));
          expect(mainActivity, contains('BeforeSendCallback'));
          expect(mainActivity, contains('inneres.execute('));
          expect(mainActivity, contains('.user = null'));
          expect(mainActivity, contains('.contexts.device?.id = null'));

          // Manifest aktiviert kein eigenständiges natives Sentry-Auto-Init.
          final manifest = File(
            'android/app/src/main/AndroidManifest.xml',
          ).readAsStringSync();
          expect(manifest, isNot(contains('io.sentry.dsn')));
          expect(manifest, isNot(contains('SentryInitProvider')));
        },
      );
    },
  );

  // ---- Kriterium 16: Release-Builds melden nicht unter „test“ -------------

  group('AP6-16: Release-Builds melden nicht unter der Umgebung „test“', () {
    testWidgets(
      'AP6-16a: Release-Build mit Umgebung „test“ (und Leer-/Platzhalter-'
      'Varianten) startet Sentry nicht; App startet gewohnt und ist spielbar',
      (tester) async {
        stelleTabletEin(tester);

        for (final umgebung in <String>[
          'test',
          'TEST',
          '  Test  ',
          '',
          '   ',
          '{fehlerberichte.umgebung}',
        ]) {
          final protokoll = <String>[];
          final starter = _AufzeichnenderStarter(protokoll);
          var nativAufrufe = 0;

          await tester.runAsync(
            () => start.starteApp(
              dsn: dummyDsn,
              umgebung: umgebung,
              releaseBuild: true,
              sentryStarter: starter.start,
              nativBereinigen: () async => nativAufrufe++,
              appStarten: () async {
                protokoll.add('app');
                await _appStartWieInMain();
              },
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));

          expect(
            starter.aufrufe,
            0,
            reason:
                'Release-Build mit Umgebung "$umgebung" darf Sentry nicht '
                'starten.',
          );
          expect(nativAufrufe, 0);
          expect(protokoll, ['app']);
          expect(Sentry.isEnabled, isFalse);
          erwarteHomeScreen(tester);
          expect(tester.takeException(), isNull);
        }

        // Sichtbarer Nachweis am Ende des Ablaufs + Spielbarkeit.
        await ladeBilder(tester);
        await bildschirmfoto(
          tester,
          find.byType(app.LernolinoApp),
          'ap6-release-test-home',
        );
        await oeffnePuzzle(tester);
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      },
    );

    testWidgets(
      'AP6-16b: Release-Build mit Produktiv-Umgebung und gültigem Schlüssel '
      'initialisiert Sentry vor dem App-Start; ohne gültigen Schlüssel bleibt '
      'Sentry aus',
      (tester) async {
        stelleTabletEin(tester);
        final protokoll = <String>[];
        final starter = _AufzeichnenderStarter(protokoll);

        await tester.runAsync(
          () => start.starteApp(
            dsn: dummyDsn,
            umgebung: 'produktion',
            releaseBuild: true,
            sentryStarter: starter.start,
            nativBereinigen: () async => protokoll.add('nativ-bereinigt'),
            appStarten: () async {
              protokoll.add('app');
              await _appStartWieInMain();
            },
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await ladeBilder(tester);

        expect(starter.aufrufe, 1);
        expect(protokoll, [
          'sentry-init',
          'sentry-konfiguriert',
          'nativ-bereinigt',
          'app',
        ]);
        expect(starter.optionen!.environment, 'produktion');
        expect(starter.optionen!.dsn, dummyDsn);
        expect(Sentry.isEnabled, isFalse);

        erwarteHomeScreen(tester);
        expect(tester.takeException(), isNull);
        await bildschirmfoto(
          tester,
          find.byType(app.LernolinoApp),
          'ap6-release-produktion-home',
        );
        await oeffnePuzzle(tester);
        expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

        // Ohne gültigen Schlüssel bleibt auch produktion im Release aus.
        for (final ungueltigerDsn in <String>[
          '',
          '{fehlerberichte.dsn}',
          'http://public@sentry.invalid/1',
        ]) {
          final lokalStarter = _AufzeichnenderStarter(<String>[]);
          await start.starteApp(
            dsn: ungueltigerDsn,
            umgebung: 'produktion',
            releaseBuild: true,
            sentryStarter: lokalStarter.start,
            appStarten: () async {},
          );
          expect(lokalStarter.aufrufe, 0);
        }
      },
    );

    test(
      'AP6-16c: Reine Konfigurationsfunktion und produktive Verdrahtung in '
      'main.dart koppeln Release-Builds an kReleaseMode',
      () {
        expect(
          aktiv(releaseBuild: true, umgebung: 'test', dsnGesetzt: true),
          isFalse,
        );
        expect(
          aktiv(releaseBuild: true, umgebung: 'produktion', dsnGesetzt: true),
          isTrue,
        );
        expect(
          aktiv(releaseBuild: true, umgebung: 'produktion', dsnGesetzt: false),
          isFalse,
        );
        expect(
          fehlerberichteAktivFuerBuild(
            dsn: dummyDsn,
            umgebung: standardUmgebung,
            releaseBuild: true,
          ),
          isFalse,
          reason:
              'Die Standard-Umgebung ("test") darf im Release-Build nichts '
              'melden.',
        );
        expect(
          fehlerberichteAktivFuerBuild(
            dsn: dummyDsn,
            umgebung: 'produktion',
            releaseBuild: true,
          ),
          isTrue,
        );

        // main.dart liest beide Bau-Konstanten und übergibt kReleaseMode.
        final mainCode = _ohneKommentare(
          File('lib/main.dart').readAsStringSync(),
        );
        expect(
          mainCode,
          contains("String.fromEnvironment('FEHLERBERICHTE_DSN')"),
        );
        expect(
          mainCode,
          contains("String.fromEnvironment(\n  'FEHLERBERICHTE_UMGEBUNG'"),
        );
        expect(mainCode, contains('releaseBuild: kReleaseMode'));
      },
    );
  });

  // ---- Kriterium 17: README beschreibt Fehlerberichte korrekt -------------

  group('AP6-17: README beschreibt Fehlerberichte korrekt', () {
    test(
      'AP6-17a: README benennt alle Pflichtaussagen (nur bei Fehlern, keine '
      'Sitzungen, keine Geräte-/Installations-ID, keine Meldung im Release '
      'unter test)',
      () {
        final readme = File('README.md').readAsStringSync();
        final standIndex = readme.indexOf('## Stand – umgesetzte Arbeitspakete');
        expect(standIndex, greaterThan(0));

        // Prüfe den aktuellen Hauptteil der README (vor dem historischen
        // Änderungsprotokoll), damit die Aussagen prominent in der Doku stehen.
        final hauptteil = readme.substring(0, standIndex).toLowerCase();

        expect(
          hauptteil,
          contains('nur bei fehlern'),
          reason:
              'README muss klar sagen, dass Fehlerberichte nur bei Fehlern '
              'versendet werden.',
        );
        expect(
          hauptteil,
          allOf(
            contains('keine sitzungen'),
            contains('keine sitzungsmeldungen'),
            contains('enableautosessiontracking = false'),
          ),
          reason:
              'README muss klar sagen, dass keine Sitzungen / '
              'Sitzungsmeldungen gesendet werden.',
        );
        expect(
          hauptteil,
          allOf(
            contains('keine nutzer-id'),
            contains('keine geräte-id'),
            contains('keine installations-id'),
          ),
          reason:
              'README muss klar sagen, dass keine Nutzer-, Geräte- oder '
              'Installations-ID übermittelt wird.',
        );
        expect(
          hauptteil,
          contains('weder aus dart noch aus dem nativen android-teil'),
          reason:
              'README muss den Ausschluss für Dart und den nativen '
              'Android-Teil benennen.',
        );
        expect(
          hauptteil,
          contains('release-builds melden nicht unter der umgebung `test`'),
          reason:
              'README muss klarstellen, dass Release-Builds nicht unter test '
              'melden.',
        );
      },
    );

    test(
      'AP6-17b: Hauptteil der README enthält keine widersprüchlichen Aussagen '
      'zu Sitzungen oder Geräte-IDs',
      () {
        final readme = File('README.md').readAsStringSync();
        final standIndex = readme.indexOf('## Stand – umgesetzte Arbeitspakete');
        final hauptteil = readme.substring(0, standIndex).toLowerCase();

        expect(hauptteil, isNot(contains('enableautosessiontracking = true')));
        expect(hauptteil, isNot(contains('sendet sitzung')));
        expect(hauptteil, isNot(contains('versendet sitzung')));
        expect(hauptteil, isNot(contains('geräten zuordenbar')));
      },
    );
  });
}

Future<void> _appStartWieInMain() async {
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  runApp(const app.LernolinoApp());
}

class _AufzeichnenderStarter {
  _AufzeichnenderStarter(this.protokoll);

  final List<String> protokoll;
  SentryFlutterOptions? optionen;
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
    await appRunner?.call();
  }
}

class _AufzeichnenderTransport implements Transport {
  final List<SentryEnvelope> envelopes = <SentryEnvelope>[];

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    envelopes.add(envelope);
    return envelope.header.eventId;
  }
}

class _NativerKontextAnreicherer implements EventProcessor {
  _NativerKontextAnreicherer({
    required this.installUuid,
    required this.geraeteUid,
  });

  final String installUuid;
  final String geraeteUid;

  @override
  SentryEvent? apply(SentryEvent event, Hint hint) {
    event.user = SentryUser(id: installUuid, ipAddress: '10.0.0.1');
    event.contexts.device = SentryDevice.fromJson(<String, dynamic>{
      'model': 'Fire HD 10',
      'brand': 'Amazon',
      'manufacturer': 'Amazon',
      'orientation': 'portrait',
      'boot_time': '2026-12-11T10:00:00.000Z',
      'id': installUuid,
      'device_unique_identifier': geraeteUid,
    });
    return event;
  }
}

List<String> _sucheMusterInQuellen(
  List<String> wurzeln,
  List<RegExp> verboten,
) {
  final treffer = <String>[];
  for (final wurzel in wurzeln) {
    final ordner = Directory(wurzel);
    if (!ordner.existsSync()) continue;
    for (final datei in ordner.listSync(recursive: true).whereType<File>()) {
      if (!datei.path.endsWith('.dart') &&
          !datei.path.endsWith('.kt') &&
          !datei.path.endsWith('.java')) {
        continue;
      }
      final code = _ohneKommentare(datei.readAsStringSync());
      for (final muster in verboten) {
        if (muster.hasMatch(code)) {
          treffer.add('${datei.path}: ${muster.pattern}');
        }
      }
    }
  }
  return treffer;
}

String _ohneKommentare(String quelle) {
  final ohneBlock = quelle.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  final zeilen = <String>[];
  for (final zeile in ohneBlock.split('\n')) {
    // String-Literale nicht am `://` abschneiden (z. B. https://).
    var schnitt = -1;
    var quote = '';
    var escaped = false;
    for (var i = 0; i < zeile.length; i++) {
      final c = zeile[i];
      if (quote.isNotEmpty) {
        if (escaped) {
          escaped = false;
        } else if (c == r'\') {
          escaped = true;
        } else if (c == quote) {
          quote = '';
        }
        continue;
      }
      if (c == "'" || c == '"') {
        quote = c;
        continue;
      }
      if (c == '/' && i + 1 < zeile.length && zeile[i + 1] == '/') {
        schnitt = i;
        break;
      }
    }
    zeilen.add(schnitt == -1 ? zeile : zeile.substring(0, schnitt));
  }
  return zeilen.join('\n');
}
