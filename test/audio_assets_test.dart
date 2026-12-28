import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_service.dart';

/// Prüft die Audio-Assets der akustischen Rückmeldung (Nachtrag 3) in jedem
/// Lauf auf Quellseite (N6-3):
/// - alle vier Dateien liegen unter `assets/audio/` und sind deklariert
///   (damit landen sie im Bundle bzw. APK – alles offline, Anforderung 7),
/// - es sind gültige PCM-16-Mono-WAVs mit den entworfenen Abtastraten,
/// - das Sound-Budget ist eingehalten (Entwurf N6/N7, Abschnitt 6:
///   Sound-Delta ≤ 1,5 MB), und
/// - das Quell-Manifest deklariert als einzige Berechtigung INTERNET – nur
///   für die Fehlerberichte an Sentry (Spezifikation „Fehlerberichte an
///   Sentry“, Anforderung 7; löst die alte Offline-Regel „keine INTERNET-
///   Permission“ ab, Owner-Freigabe 1A).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Audio-Assets (Nachtrag 3)', () {
    test('alle vier WAVs existieren und sind gültige PCM-16-Mono-Dateien', () {
      final rates = <String, int>{
        AudioService.bgmAsset: 22050,
        AudioService.snapAsset: 44100,
        AudioService.wrongAsset: 44100,
        AudioService.solvedAsset: 44100,
      };
      for (final asset in AudioService.allAssets) {
        final file = File(asset);
        expect(file.existsSync(), isTrue, reason: '$asset fehlt');
        final bytes = file.readAsBytesSync();
        _expectWav(bytes, asset, channels: 1, bitsPerSample: 16, sampleRate: rates[asset]!);
      }
    });

    test('BGM-Schleife ist 12–16 s lang, Effekte sind kurz', () {
      _expectDuration(
        File(AudioService.bgmAsset),
        sampleRate: 22050,
        minSeconds: 12,
        maxSeconds: 16,
      );
      for (final asset in AudioService.effectAssets) {
        _expectDuration(
          File(asset),
          sampleRate: 44100,
          minSeconds: 0.05,
          maxSeconds: 2,
        );
      }
    });

    test('Sound-Delta bleibt unter dem Budget (≤ 1,5 MB)', () {
      var total = 0;
      for (final asset in AudioService.allAssets) {
        total += File(asset).lengthSync();
      }
      expect(
        total,
        lessThan(1536 * 1024),
        reason: 'Audio gesamt: $total Bytes – Budget ist 1,5 MB '
            '(Entwurf N6/N7, Abschnitt 6).',
      );
    });

    testWidgets('jedes Audio-Asset ist über rootBundle ladbar (Bundle)', (
      tester,
    ) async {
      for (final asset in AudioService.allAssets) {
        final data = await rootBundle.load(asset);
        expect(
          data.lengthInBytes,
          greaterThan(1024),
          reason: '$asset muss im Bundle liegen.',
        );
      }
    });
  });

  group('Berechtigungs-Vertrag (Spezifikation „Fehlerberichte an Sentry“, '
      'Anforderung 7)', () {
    test('das AndroidManifest deklariert genau INTERNET – und keine andere '
        'Berechtigung', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      // Die App braucht das Netz nur für Absturz- und Fehlerberichte an
      // Sentry (nur technische Daten); ohne Netz läuft sie unverändert
      // weiter. Frühere Regel „keine INTERNET-Permission“ (N6-3) ist durch
      // die Owner-Freigabe 1A abgelöst.
      expect(
        _deklarierteBerechtigungen(manifest),
        {'android.permission.INTERNET'},
        reason:
            'Im Quell-Manifest darf nur android.permission.INTERNET stehen '
            '(Fehlerberichte) – keine weiteren Berechtigungen.',
      );
    });
  });
}

/// Im Quell-Manifest deklarierte Berechtigungen (uses-permission-Elemente).
Set<String> _deklarierteBerechtigungen(String manifest) => RegExp(
  r'<uses-permission\s+android:name="([^"]+)"',
).allMatches(manifest).map((m) => m.group(1)!).toSet();

void _expectWav(
  Uint8List bytes,
  String path, {
  required int channels,
  required int bitsPerSample,
  required int sampleRate,
}) {
  expect(bytes.length, greaterThan(44), reason: '$path ist zu kurz für WAV');
  void ascii(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      expect(
        bytes[offset + i],
        text.codeUnitAt(i),
        reason: '$path: Header-Zeichen „${text[i]}“ an Position $i stimmt '
            'nicht (kein RIFF/WAVE).',
      );
    }
  }

  final view = ByteData.sublistView(bytes);
  ascii(0, 'RIFF');
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  ascii(36, 'data');
  expect(view.getUint16(20, Endian.little), 1, reason: '$path: PCM erwartet');
  expect(
    view.getUint16(22, Endian.little),
    channels,
    reason: '$path: Mono erwartet',
  );
  expect(
    view.getUint32(24, Endian.little),
    sampleRate,
    reason: '$path: Abtastrate $sampleRate Hz erwartet',
  );
  expect(
    view.getUint16(34, Endian.little),
    bitsPerSample,
    reason: '$path: 16 bit pro Sample erwartet',
  );
}

void _expectDuration(
  File file, {
  required int sampleRate,
  required double minSeconds,
  required double maxSeconds,
}) {
  final bytes = file.readAsBytesSync();
  final view = ByteData.sublistView(bytes);
  final dataLength = view.getUint32(40, Endian.little);
  final seconds = dataLength / 2 / sampleRate;
  expect(seconds, greaterThanOrEqualTo(minSeconds));
  expect(seconds, lessThanOrEqualTo(maxSeconds));
}
