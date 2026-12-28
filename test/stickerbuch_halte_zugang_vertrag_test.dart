import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Quell-Vertrag zur ersatzlosen Entfernung des versteckten Entwickler-
/// Zugangs (AP3 zum Auftrag „Puzzle löscht Fortschritt; versteckten
/// Entwickler-Zugang entfernen“).
///
/// Der frühere 5-Sekunden-Haltegriff auf der Buch-Seite füllte das Buch und
/// löste die „Buch voll“-Feier aus. Er ist aus dem Stickerbuch-Screen
/// ersatzlos entfernt – auch nicht hinter `kDebugMode` – und die Shell
/// verdrahtet keinen „Buch voll“-Rückruf des Stickerbuchs mehr (der alte
/// `lib/screens/book/book_screen.dart` ist seit AP11 vollständig entfernt).
/// Die Feier löst nur noch das letzte Puzzle aus (`PuzzleScreen.onCelebration`).
void main() {
  const screens = <String>[
    'lib/ui/screens/sticker_book/stickerbuch_screen.dart',
  ];

  /// Bausteine des früheren Zugangs: Halte-Timer, Pointer-Listener, Gesten-
  /// Erkennung und Debug-Schalter. Wortgenau, damit `addListener(` des
  /// Platzhalter-Listenables im Stickerbuch nicht zählt.
  const zugangBausteine = <String>[
    r'\bTimer\b',
    r'\bListener\(',
    r'\bonPointerDown\b',
    r'\bonPointerUp\b',
    r'\bonPointerCancel\b',
    r'\bGestureDetector\(',
    r'\bonLongPress\b',
    r'\bkDebugMode\b',
    r"dart:async",
  ];

  /// Der Screen darf den Fortschritt nie selbst schreiben oder einen
  /// „Buch voll“-Rückruf nach außen melden.
  const schreibZugriffe = <String>[
    r'\.onPuzzleSolved\(',
    r'\bonBuchVoll\b',
    r'\bonBookFilled\b',
    r'\bresetAll\b',
  ];

  for (final datei in screens) {
    test(
      '$datei: kein Halte-Timer, kein Pointer-Listener, kein Debug-Schalter',
      () {
        final quelltext = File(datei).readAsStringSync();
        for (final muster in zugangBausteine) {
          expect(
            RegExp(muster).hasMatch(quelltext),
            isFalse,
            reason: '$datei: „$muster“ gehört zum entfernten Zugang.',
          );
        }
      },
    );

    test('$datei: der Screen schreibt nie in den Fortschritt und meldet '
        'kein „Buch voll“ mehr nach außen', () {
      final quelltext = File(datei).readAsStringSync();
      for (final muster in schreibZugriffe) {
        expect(
          RegExp(muster).hasMatch(quelltext),
          isFalse,
          reason: '$datei: „$muster“ – Stickerbuch-Screens lesen nur.',
        );
      }
    });
  }

  test('HomeShell: Feier nur noch über das letzte Puzzle, kein Rückruf des '
      'Stickerbuchs', () {
    final quelltext = File('lib/screens/home_shell.dart').readAsStringSync();
    expect(RegExp(r'\bonBuchVoll\b').hasMatch(quelltext), isFalse);
    expect(RegExp(r'\bonBookFilled\b').hasMatch(quelltext), isFalse);
    expect(
      quelltext,
      contains('onCelebration: _startCelebration'),
      reason: 'Der reguläre Weg zur Feier (15. Puzzle → „Weiter“) bleibt.',
    );
  });
}
