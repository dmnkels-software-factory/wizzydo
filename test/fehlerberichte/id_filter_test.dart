import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/id_filter.dart';
import 'package:lernolino/fehlerberichte/sentry_optionen.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Issue #89 AP4: Die Installations-ID steckt in keinem Fehlerbericht.
///
/// Die Regel für Dart-Ereignisse ist hier vollständig geprüft. Der native Teil
/// (`MainActivity.kt`) läuft nur auf einem Gerät; hier ist abgesichert, dass
/// er vor dem Start der Engine steht und zu der Datei passt, die das SDK liest.
void main() {
  const kennung = 'f81d4fae7dec11d0a76500a0c91e6bf6';

  SentryEvent ereignis() => SentryEvent(
    user: SentryUser(id: kennung),
    release: 'wizzydo@1.2.3',
    throwable: StateError('kaputt'),
    contexts: Contexts(
      device: SentryDevice.fromJson({
        'id': kennung,
        'device_unique_identifier': kennung,
        'model': 'KFTRWI',
        'manufacturer': 'Amazon',
      }),
      operatingSystem: SentryOperatingSystem(name: 'Android', version: '9'),
    ),
    // ignore: deprecated_member_use
    extra: {'installation': kennung},
    tags: {'installation': kennung, 'event.origin': 'android'},
  );

  test('entferneKennungen nimmt Nutzer und Geräte-Kennungen heraus und lässt '
      'alles andere stehen', () {
    final event = ereignis();
    entferneKennungen(event);

    expect(event.user, isNull);
    final geraet = event.contexts.device!;
    expect(geraet.toJson().keys, isNot(contains('id')));
    expect(geraet.deviceUniqueIdentifier, isNull);
    expect(geraet.model, 'KFTRWI');
    expect(geraet.manufacturer, 'Amazon');
    expect(event.contexts.operatingSystem?.version, '9');
    expect(event.release, 'wizzydo@1.2.3');
    expect(event.tags, containsPair('event.origin', 'android'));
  });

  test('Ohne Geräte-Kontext und ohne Nutzer passiert nichts', () {
    final event = SentryEvent(release: 'wizzydo@1.2.3');
    entferneKennungen(event);
    expect(event.contexts.device, isNull);
    expect(event.release, 'wizzydo@1.2.3');
  });

  test('Der beforeSend-Filter der App lässt die Kennung an keiner Stelle des '
      'Berichts übrig', () {
    final bericht = bereinigeSentryEvent(ereignis(), Hint())!;
    expect('${bericht.toJson()}', isNot(contains(kennung)));
  });

  group('MainActivity.kt', () {
    final quelle = File(
      'android/app/src/main/kotlin/de/lernolino/lernolino/MainActivity.kt',
    ).readAsStringSync();

    test('ersetzt die Installations-ID vor dem Start der Engine', () {
      final onCreate = quelle.substring(quelle.indexOf('fun onCreate('));
      final ersetzen = onCreate.indexOf('neutralisiereInstallationsId()');
      final engine = onCreate.indexOf('super.onCreate(');
      expect(ersetzen, greaterThan(0));
      expect(engine, greaterThan(ersetzen));
    });

    test('nutzt den Dateinamen des SDK und eine für alle gleiche Kennung', () {
      expect(quelle, contains('SENTRY_INSTALLATIONSDATEI = "INSTALLATION"'));
      expect(quelle, contains('NEUTRALE_KENNUNG = "${'0' * 32}"'));
      expect(quelle, isNot(contains('UUID.random')));
    });

    test('Die Android-Version des SDK ist die geprüfte: Bei einem Wechsel '
        'nachsehen, ob es die Kennung noch aus dieser Datei liest', () {
      final lock = File('pubspec.lock').readAsStringSync();
      final eintrag = lock.substring(lock.indexOf('  sentry_flutter:'));
      expect(
        RegExp(r'version: "([^"]+)"').firstMatch(eintrag)!.group(1),
        '10.7.0',
        reason: 'Installation.java in io.sentry:sentry-android-core ansehen, '
            'dann diese Zahl anheben.',
      );
    });
  });
}
