import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_state.dart';

/// Alle Felder des Fortschritts mit Namen – die einzige Liste dieser Art in
/// den Tests. Kommt ein Feld zu [ProgressState] dazu, ist es hier zu
/// ergänzen, damit [expectErhalten] und [verloreneFelder] es automatisch
/// vergleichen. Die Klassenstufe (`klasse`) ist über das Feld `lernstand`
/// abgedeckt, dessen Wertgleichheit die Klasse einschließt.
final Map<String, Object Function(ProgressState)> fortschrittsFelder =
    <String, Object Function(ProgressState)>{
      'solvedPuzzles': (ProgressState s) => s.solvedPuzzles,
      'xp': (ProgressState s) => s.xp,
      'schatzSticker': (ProgressState s) => s.schatzSticker,
      'marktSticker': (ProgressState s) => s.marktSticker,
      'muenzen': (ProgressState s) => s.muenzen,
      'duellSiege': (ProgressState s) => s.duellSiege,
      'duellLiga': (ProgressState s) => s.duellLiga,
      'duellUrkunden': (ProgressState s) => s.duellUrkunden,
      'lernstand': (ProgressState s) => s.lernstand,
    };

/// Voll vorbelegter Zustand: jedes Feld auf einem Nicht-Default-Wert, damit
/// ein Verfallen auf die Startwerte auffällt.
const ProgressState vollerStand = ProgressState(
  solvedPuzzles: 4,
  xp: 37,
  schatzSticker: 2,
  marktSticker: 3,
  muenzen: 41,
  duellSiege: 1,
  duellLiga: 2,
  duellUrkunden: 2,
  lernstand: Lernstand(klasse: 3),
);

/// Sammelt Mathe-Belohnungen über die Übergänge der drei Mathe-Spiele: Liga
/// und Urkunde aus dem Duell, Schatz- und Markt-Sticker samt XP und Münzen
/// aus je einer Runde, Klasse 2 über 16 von 20 richtigen Antworten (Issue 8).
ProgressState sammleMatheBelohnungen() {
  // Start in Klasse 1 (die bisherige Startstufe, an der AP5 nichts ändert) –
  // der Aufstieg über [Lernstand.aufstiegsSchwelle] richtige Antworten führt
  // auf Klasse 2. Zuerst stehen zwei falsche Antworten im Fenster (drei in
  // Folge wären ein Abstieg, AP5), dann folgen die richtigen.
  var stand = const ProgressState(
    lernstand: Lernstand(klasse: Lernstand.startStufe),
  );
  for (var i = 0; i < DuellLiga.siegeBisAufstieg; i++) {
    stand = stand.belohneDuellRunde(sieg: true);
  }
  stand = stand.belohneSchatzRunde(xp: 8);
  stand = stand.belohneMarktRunde(xp: 5, muenzen: 7);
  for (var i = 0; i < Lernstand.abstiegsSchwelle - 1; i++) {
    stand = stand.erfasseMatheAntwort(false);
  }
  for (var i = 0; i < Lernstand.aufstiegsSchwelle; i++) {
    stand = stand.erfasseMatheAntwort(true);
  }
  return stand;
}

/// Namen aller Felder aus [fortschrittsFelder], die sich von [before] nach
/// [after] geändert haben, obwohl sie nicht in [geaendert] stehen – die
/// „verlorenen“ bzw. veränderten fremden Fortschrittswerte eines Übergangs.
///
/// Die Invariante jedes Übergangs `before → after` lautet: Diese Liste ist
/// leer. [geaendert] nennt die Felder, die der Übergang absichtlich ändert.
List<String> verloreneFelder(
  ProgressState before,
  ProgressState after, {
  required Set<String> geaendert,
}) {
  assert(
    geaendert.every(fortschrittsFelder.containsKey),
    'geaendert nennt unbekannte Felder: $geaendert',
  );
  return <String>[
    for (final eintrag in fortschrittsFelder.entries)
      if (!geaendert.contains(eintrag.key) &&
          eintrag.value(after) != eintrag.value(before))
        eintrag.key,
  ];
}

/// Sichert die Invariante eines Übergangs: Alle Felder aus
/// [fortschrittsFelder] sind von [before] nach [after] gleich geblieben –
/// außer den in [geaendert] genannten. Die beabsichtigte Änderung selbst
/// prüft der aufrufende Test zusätzlich (z. B. `solvedPuzzles` 4 → 5).
void expectErhalten(
  ProgressState before,
  ProgressState after, {
  required Set<String> geaendert,
}) {
  final verloren = verloreneFelder(before, after, geaendert: geaendert);
  expect(
    verloren,
    isEmpty,
    reason:
        'Der Übergang hat fremde Fortschrittswerte verworfen oder '
        'verändert: $verloren',
  );
}
