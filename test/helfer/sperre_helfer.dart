import 'package:flutter/widgets.dart' show Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';

/// Helfer für Widget-Tests der Erwachsenen-Sperre (Issue #85): liest die
/// Aufgabe aus dem Text mit Key `sperre_aufgabe` (Format „a × b“,
/// Multiplikationszeichen U+00D7) und bedient den Ziffernblock über die Keys
/// `sperre_ziffer_0` … `sperre_ziffer_9` – so wie es die Abnahmetests tun.
/// Die Faktoren sind zufällig, deshalb vor jeder Antwort neu lesen.

/// Die aktuell gestellte Aufgabe.
typedef SperreAufgabeGelesen = ({int a, int b, int produkt});

/// Liest die sichtbare Aufgabe („a × b“).
SperreAufgabeGelesen liesSperreAufgabe(WidgetTester tester) {
  final text = tester.widget<Text>(find.byKey(SperreKeys.aufgabe)).data!;
  final teile = text.split(' \u00D7 ');
  if (teile.length != 2) {
    fail('Aufgabe hat nicht das Format „a × b“: „$text“');
  }
  final a = int.parse(teile[0]);
  final b = int.parse(teile[1]);
  return (a: a, b: b, produkt: a * b);
}

/// Der angezeigte Antwortwert (getippte Zahl oder „—“).
String sperreAntwort(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(SperreKeys.antwort)).data!;

/// Tippt die Ziffern von [zahl] über den Ziffernblock. Jede Taste wird vorher
/// in den sichtbaren Bereich gescrollt (quer, etwa 960 × 600, reicht der
/// Dialoginhalt nicht auf den Schirm – der Ziffernblock ist scrollbar).
Future<void> tippeSperreZahl(WidgetTester tester, int zahl) async {
  for (final ziffer in zahl.toString().split('')) {
    final taste = find.byKey(SperreKeys.ziffer(int.parse(ziffer)));
    await tester.ensureVisible(taste);
    await tester.tap(taste);
    await tester.pump();
  }
}

/// Tippt „Bestätigen“ (vorher in den sichtbaren Bereich gescrollt – quer
/// liegt der Knopf unterhalb des sichtbaren Dialoginhalts).
Future<void> tippeSperreBestatigen(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(SperreKeys.bestatigen));
  await tester.tap(find.byKey(SperreKeys.bestatigen));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// Löst die Sperre wie ein Erwachsener: Aufgabe lesen, Produkt eintippen,
/// „Bestätigen“ tippen; danach ist der Dialog weg (Route mit `true` beendet).
Future<void> loeseSperre(WidgetTester tester) async {
  final aufgabe = liesSperreAufgabe(tester);
  await tippeSperreZahl(tester, aufgabe.produkt);
  await tippeSperreBestatigen(tester);
}

/// Tippt eine sicher falsche Antwort (Produkt + 1 – kein Produkt der
/// Faktoren 12–19 liegt eins über einem anderen) und lässt das Schütteln
/// (250 ms) verstreichen: Danach steht die neue Aufgabe mit leerer Eingabe.
Future<void> tippeFalscheSperreAntwort(WidgetTester tester) async {
  final aufgabe = liesSperreAufgabe(tester);
  await tippeSperreZahl(tester, aufgabe.produkt + 1);
  await tippeSperreBestatigen(tester);
}
