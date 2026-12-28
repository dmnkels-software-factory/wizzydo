import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';

import 'abnahme_helfer.dart';

/// Teilprüfung des Akzeptanzkriteriums der Haupt-Spezifikation (AP1–AP5):
/// „Der Prototyp läuft als APK auf dem Google Pixel 7 Pro und ist auf dessen
/// Display (Portrait, Touch) abgestimmt.“
///
/// Die reale Ausführung des APK auf dem Gerät ist in der Testumgebung „keine“
/// nicht möglich (kein Gerät, kein Emulator, keine APK-Installation). Was der
/// Nutzer am Display erlebt, ist hier automatisiert prüfbar:
/// - Der Portrait-Modus ist doppelt verankert: AndroidManifest sperrt die
///   Activity auf `portrait`, `main.dart` erzwingt zusätzlich `portraitUp`
///   über SystemChrome (Anforderung 2 der Spezifikation).
/// - Die App aus `main.dart` baut in Portrait-Geometrie ohne Layout-Fehler
///   auf; alle Bereiche sind erreichbar – seit dem Bilderbuch-Upgrade (AP1)
///   startet die App auf dem Home-Screen 01_home, die Karte „Puzzeln“ öffnet
///   das Puzzle, der Reiter „Stickerbuch“ das Stickerbuch (Touch-Abläufe
///   decken die übrigen Abnahmetests dieser Suite ab).
/// - Der APK-/Sideload-Vertrag (arm64, minSdk 28) steht in der
///   Build-Konfiguration.
void main() {
  test(
    'Portrait-Lock ist doppelt verankert: AndroidManifest sperrt die Activity '
    'auf portrait, main.dart erzwingt zusätzlich portraitUp',
    () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(
        manifest,
        contains('android:screenOrientation="portrait"'),
        reason:
            'Die Haupt-Activity muss im Manifest auf Portrait gesperrt sein '
            '(Spezifikation Anforderung 2: Rotation wird nicht unterstützt).',
      );

      final mainDart = File('lib/main.dart').readAsStringSync();
      expect(
        mainDart,
        contains('SystemChrome.setPreferredOrientations'),
        reason: 'main.dart muss den Portrait-Lock über SystemChrome setzen.',
      );
      expect(
        mainDart,
        contains('DeviceOrientation.portraitUp'),
        reason: 'Erlaubte Orientation muss auf portraitUp beschränkt sein.',
      );
    },
  );

  testWidgets(
    'App baut in Portrait-Geometrie fehlerfrei auf: Home-Screen, Puzzle über '
    'die Karte „Puzzeln“ mit ablesbarem Fortschritt, Stickerbuch über die '
    'Navigation erreichbar',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);

      // Kein Layout-Fehler (Overflow o. ä.) beim Aufbau des Home-Screens …
      expect(tester.takeException(), isNull);

      // … das Puzzle öffnet sich über die Karte, Fortschritt ablesbar (Text
      // der Fortschritts-Karte nach Entwurf 02_puzzle) …
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Beide Bereiche in Portrait erreichbar, weiterhin ohne Layout-Fehler.
      // Seit Issue #38 AP3 ist das Stickerbuch ein textfreies 15-Slot-Welt-Buch.
      await wechsleReiter(tester, 'Stickerbuch');
      expect(find.byKey(StickerbuchKeys.raster), findsOneWidget);
      expect(tester.takeException(), isNull);

      await wechsleReiter(tester, 'Puzzeln');
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
