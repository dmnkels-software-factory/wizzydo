import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';

/// Helfer für Pixel-Goldens des Bilderbuch-Stils: lädt die Schriften der App
/// (Fredoka, Nunito aus `assets/fonts/`) und die Material-Icons, damit Text
/// und Symbole in Goldens als echte Glyphen statt als Balken erscheinen
/// (Hinweis der Registry „Bildschirmfotos“).
Future<void> ladeBilderbuchSchriften() async {
  Future<ByteData> lade(String pfad) => rootBundle.load(pfad);

  final fredoka = FontLoader('Fredoka');
  for (final datei in const <String>[
    'assets/fonts/Fredoka-500.ttf',
    'assets/fonts/Fredoka-600.ttf',
    'assets/fonts/Fredoka-700.ttf',
  ]) {
    fredoka.addFont(lade(datei));
  }
  final nunito = FontLoader('Nunito');
  for (final datei in const <String>[
    'assets/fonts/Nunito-600.ttf',
    'assets/fonts/Nunito-700.ttf',
    'assets/fonts/Nunito-800.ttf',
  ]) {
    nunito.addFont(lade(datei));
  }
  await Future.wait<void>(<Future<void>>[
    fredoka.load(),
    nunito.load(),
  ]);

  // Material-Icons liefert der Test-Asset-Bundle von `flutter test`.
  final icons = FontLoader('MaterialIcons')
    ..addFont(lade('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

/// Pixel-Goldens laufen wie die übrigen Goldens des Projekts nur mit
/// `GOLDENS=1` (Anti-Aliasing und Schrift-Raster sind plattformabhängig).
bool goldensAktiv() =>
    const bool.fromEnvironment('GOLDENS') ||
    const String.fromEnvironment('GOLDENS') == '1' ||
    Platform.environment['GOLDENS'] == '1';

/// Lässt die gerade im Baum hängenden Grafiken dekodieren (Image.asset
/// dekodiert asynchron – in Tests nur über runAsync + precacheImage), damit
/// sie im Golden sichtbar sind. Nach dem Erscheinen neuer Grafiken (z. B. dem
/// Rundenende) erneut aufrufen.
Future<void> dekodiereBilder(WidgetTester tester) async {
  await tester.pump();
  for (final element in find.byType(Image).evaluate().toList()) {
    final provider = (element.widget as Image).image;
    await tester.runAsync(
      () => precacheImage(provider, element, onError: (_, _) {}),
    );
  }
  await tester.pump(const Duration(milliseconds: 100));
}

/// Bringt das gemeinsame Rundenende (AP9, Entwurf 09_rundenende) in seinen
/// Ruhestand: dekodiert seine Grafiken und lässt das einmalige Konfetti
/// (`BilderbuchMasse.feierKonfettiDauer`) vollständig einfallen – der
/// Maler steht dann auf den Entwurfs-Positionen und der Golden bleibt
/// deterministisch. Pumpen mit fester Dauer, kein pumpAndSettle (die Spiele
/// ticken weiter).
Future<void> rundenEndeZurRuhe(WidgetTester tester) async {
  await dekodiereBilder(tester);
  await tester.pump(BilderbuchMasse.feierKonfettiDauer);
  await tester.pump(const Duration(milliseconds: 400));
  await dekodiereBilder(tester);
}

/// Asset-Pfad eines Bild-Widgets (Image.asset, ggf. in einer ResizeImage);
/// `null` für andere Quellen.
String? assetVon(Image image) {
  final provider = image.image;
  if (provider is AssetImage) return provider.assetName;
  if (provider is ResizeImage && provider.imageProvider is AssetImage) {
    return (provider.imageProvider as AssetImage).assetName;
  }
  return null;
}

/// Findet Bild-Widgets mit dem Asset [asset] (z. B. `BilderbuchAssets.stern`).
Finder bildMitAsset(String asset) =>
    find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

/// Audio-Bereich wie in der App (Lautsprecher-Knopf der Screens sichtbar):
/// der aufzeichnende Doppel des Backends – stumm und deterministisch, Musik
/// und Timer starten nicht. Der Dienst wird mit dem Test entsorgt.
Widget audioBereich(WidgetTester tester, Widget child) {
  final dienst = AudioService(backend: RecordingSoundBackend());
  addTearDown(dienst.dispose);
  return AudioScope(service: dienst, child: child);
}

/// Prüfbare Randleiste der reinen Helfer (ohne Golden, ohne `GOLDENS`): Damit
/// die Datei auch als Testdatei lauffähig ist (Stapelverweise führen hierher)
/// und die Asset-Finder `assetVon`/`bildMitAsset` eine eigene Sicherung haben.
void main() {
  test('assetVon nennt den Asset-Pfad von AssetImage und ResizeImage, sonst '
      'null', () {
    expect(
      assetVon(const Image(image: AssetImage('assets/ui/stern.png'))),
      'assets/ui/stern.png',
    );
    expect(
      assetVon(
        Image(image: ResizeImage(AssetImage('assets/ui/truhe.png'), width: 64)),
      ),
      'assets/ui/truhe.png',
    );
    expect(
      assetVon(Image(image: MemoryImage(Uint8List(0)))),
      isNull,
      reason: 'kein Asset-Pfad bei anderen Bildquellen',
    );
  });

  testWidgets('bildMitAsset findet genau die Image-Widgets mit diesem Asset',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Image(image: AssetImage('assets/ui/stern.png')),
      ),
    );
    expect(bildMitAsset('assets/ui/stern.png'), findsOneWidget);
    expect(bildMitAsset('assets/ui/truhe.png'), findsNothing);
  });
}
