import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/widgets/untere_navigation.dart';

void main() {
  // Kein pumpAndSettle: das laufende Flame-Game und die animierten Sterne
  // arbeiten frameweise weiter – feste Pumpen reichen für die Findings.
  testWidgets('App startet mit Home-Screen und Navigation; Karte öffnet das Puzzle',
      (WidgetTester tester) async {
    await tester.pumpWidget(const LernolinoApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // Seit dem Bilderbuch-Upgrade (AP1) ist der Home-Screen 01_home der Einstieg.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Was spielen wir heute?'), findsOneWidget);
    expect(find.byType(UntereNavigation), findsOneWidget);
    expect(find.text('Spielen'), findsOneWidget);
    expect(find.text('Stickerbuch'), findsOneWidget);

    // Die Karte „Puzzeln“ öffnet den Spielbereich – ein Flame-Game (AP3) …
    await tester.tap(find.byKey(const ValueKey<String>('home-puzzle')));
    await tester.pump(const Duration(milliseconds: 800));
    expect(
      find.byWidgetPredicate((widget) => widget is GameWidget),
      findsOneWidget,
    );
    // … mit ablesbarem Header-Fortschritt (Anforderung 8).
    expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
  });
}
