import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/fehlerberichte/app_start.dart';

/// Wachtests für AP6 (Issue 37, Kriterien 15 und 17):
/// - Kriterium 15: Weder `lib/` noch `android/` setzen eine Geräte- oder
///   Installations-ID als Nutzer-ID für Sentry; `MainActivity.kt` hängt den
///   nativen `beforeSend`-Filter ein, der Nutzer- und Geräte-ID entfernt.
/// - Kriterium 17: Die README beschreibt die Fehlerberichte korrekt (nur bei
///   Fehlern, keine Sitzungen, keine Geräte-/Installations-ID).
void main() {
  group('AP6-15: keine Geräte-/Installations-ID als Nutzer-ID (Dart & Android)',
      () {
    test('weder lib/ noch android/ enthalten setUser, setUserId oder '
        'ANDROID_ID-Nutzung', () {
      final verboten = <RegExp>[
        RegExp(r'\bsetUser\s*\('),
        RegExp(r'\bsetUserId\s*\('),
        RegExp(r'\bANDROID_ID\b'),
        RegExp(r'Settings\.Secure'),
        RegExp(r'Installation\.id\s*\('),
      ];

      final treffer = <String>[];
      for (final wurzel in ['lib', 'android/app/src']) {
        final ordner = Directory(wurzel);
        if (!ordner.existsSync()) continue;
        for (final datei
            in ordner.listSync(recursive: true).whereType<File>()) {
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

      expect(
        treffer,
        isEmpty,
        reason: 'Weder Dart noch nativer Android-Code dürfen Nutzer- oder '
            'Geräte-IDs setzen: $treffer',
      );
    });

    test('MainActivity.kt registriert den passenden Kanal und entfernt im '
        'nativen beforeSend user und device.id', () {
      final pfad =
          'android/app/src/main/kotlin/de/lernolino/lernolino/MainActivity.kt';
      final quelle = File(pfad).readAsStringSync();
      final code = _ohneKommentare(quelle);

      expect(code, contains(fehlerberichteKanalName));
      expect(code, contains(methodeBereinigeNativenSentry));
      expect(code, contains('ScopesAdapter.getInstance()'));
      expect(code, contains('BeforeSendCallback'));
      expect(code, contains('.user = null'));
      expect(code, contains('.contexts.device?.id = null'));
    });

    test('main.dart übergibt kReleaseMode an starteApp', () {
      final code = _ohneKommentare(File('lib/main.dart').readAsStringSync());
      expect(code, contains('releaseBuild: kReleaseMode'));
    });
  });

  group('AP6-17: README beschreibt Fehlerberichte korrekt', () {
    test('README nennt: nur bei Fehlern, keine Sitzungen, keine '
        'Geräte-/Installations-ID und keine Meldung im Release-Build unter test',
        () {
      final readme = File('README.md').readAsStringSync();
      final klein = readme.toLowerCase();

      expect(
        klein,
        contains('nur bei fehlern'),
        reason: 'README muss festhalten, dass nur bei Fehlern gemeldet wird.',
      );
      expect(
        klein,
        contains('keine sitzungen'),
        reason: 'README muss festhalten, dass keine Sitzungen gemeldet werden.',
      );
      expect(
        klein,
        contains('enableautosessiontracking = false'),
        reason: 'README muss die ausgeschaltete Sitzungsverfolgung nennen.',
      );
      expect(
        klein,
        allOf(contains('keine geräte-id'), contains('keine installations-id')),
        reason: 'README muss festhalten, dass keine Geräte- oder '
            'Installations-ID gemeldet wird.',
      );
      expect(
        klein,
        contains('release-builds melden nicht unter der umgebung `test`'),
        reason: 'README muss die Umgebungstrennung für Release-Builds nennen.',
      );
    });
  });
}

/// Entfernt `//`-Zeilenkommentare und `/* ... */`-Blockkommentare, damit
/// erklärende Kommentare keinen falschen Treffer im Wachtest auslösen.
String _ohneKommentare(String quelle) {
  final ohneBlock = quelle.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  final zeilen = <String>[];
  for (final zeile in ohneBlock.split('\n')) {
    final pos = zeile.indexOf('//');
    zeilen.add(pos == -1 ? zeile : zeile.substring(0, pos));
  }
  return zeilen.join('\n');
}
