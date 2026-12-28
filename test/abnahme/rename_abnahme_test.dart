import 'package:flutter/widgets.dart' show Semantics;
import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/stickerbuch/stickerbuch_screen.dart';

import 'abnahme_helfer.dart';

/// Abnahme N4 – Spielverhalten nach Umbenennung zu „Wizzydo“ (PR #11).
///
/// Seit AP10 (Issue 37) laufen die APK-Manifest-Prüfungen zu Label und
/// applicationId (früher N4-1/N4-2 mit In-Test-APK-Bau) im Bau-Schritt
/// (`dart run tool/verify_apk.dart`), und die reine README-Textprüfung (N4-4)
/// entfällt. Hier bleibt die echte End-to-End-Prüfung N4-5 auf der App-Wurzel.
void main() {
  testWidgets(
    'N4-5: Spielverhalten ist unverändert – App-Wurzel starten, Puzzle per '
    'Touch lösen, Belohnung „Super gemacht!“ mit Teile-Balken, „Weiter“ lädt '
    'das nächste Puzzle, Fortschritt im Stickerbuch ablesbar',
    (tester) async {
      stellePixelDarstellungEin(tester);
      await starteApp(tester);
      // Seit dem Bilderbuch-Upgrade (AP1) startet die App auf dem
      // Home-Screen 01_home; das Puzzle öffnet die Karte „Puzzeln“.
      await oeffnePuzzle(tester);
      final game = spielVon(tester);

      // Ausgangslage wie seit AP1: Puzzeln offen, Fortschritt 0. Text der
      // Fortschritts-Karte seit AP2 (Entwurf 02_puzzle): „Sticker N · Teil T
      // von 3“.
      expect(game.session, isNotNull, reason: 'Runde muss geladen sein.');
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);

      // Komplette Runde per Touch lösen (9 Züge) – unveränderte Mechanik.
      await lostPuzzleDurchTouch(tester, game);
      await erwarteBelohnungsOverlay(tester, erwartetesTeil: 1);

      // „Weiter“ lädt das nächste Puzzle und es ist sofort weiterspielbar.
      await tippeWeiter(tester);
      final zweites = spielVon(tester);
      expect(zweites.session, isNotNull);
      expect(find.text('Sticker 1 · Teil 1 von 3'), findsOneWidget);
      await lostPuzzleDurchTouch(tester, zweites);
      await erwarteBelohnungsOverlay(tester, erwartetesTeil: 2);

      // Stickerbuch zeigt den Fortschritt unverändert – beide Bereiche
      // bleiben über die kindgerechte Navigation erreichbar. Seit Issue #38 AP3
      // zeigt die App das textfreie 15-Slot-Welt-Stickerbuch; nach 2 Puzzles
      // stehen im Puzzle „Teil 2 von 3“ und im Buch noch 0 von 15 Stickern.
      await tippeWeiter(tester);
      expect(find.text('Sticker 1 · Teil 2 von 3'), findsOneWidget);
      await wechsleReiter(tester, 'Stickerbuch');
      expect(find.byKey(StickerbuchKeys.raster).hitTestable(), findsOneWidget);
      expect(
        tester
            .widget<Semantics>(find.byKey(StickerbuchKeys.fortschrittSterne))
            .properties
            .label,
        '0 von 15 Stickern',
      );
      await wechsleReiter(tester, 'Puzzeln');
      expect(find.text('Sticker 1 · Teil 2 von 3'), findsOneWidget);
      expect(find.byType(StickerRewardOverlay), findsNothing);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
