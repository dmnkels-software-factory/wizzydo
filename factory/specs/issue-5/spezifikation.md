**Ziel**
Nach dem Lösen eines Puzzles steigt der Stern-Zähler oben tatsächlich um 1 und bleibt auch nach dem Neuladen der App erhalten. Das Belohnungsfenster verspricht nur noch, was es gibt: „+1“ mit Stern – das „+10 Punkte“-Badge entfällt, weil es keine Punkte-Anzeige gibt.

**Umfang**
- `registerSolvedPuzzle()` in `lib/progress/progress_state.dart`: `xp: xp + 1` im `copyWith` ergänzen (`xp` ist der Stern-Zähler oben).
- `lib/ui/screens/puzzle_done/puzzle_belohnung.dart`: „+10 Punkte“-Badge entfernen, „+1“ mit Stern bleibt.
- Neuer Abnahmetest in `test/abnahme/` für Zählerstand und Verbleib nach Neuladen.
- Betroffene Goldens neu erzeugen und ansehen; bestehende Tests nur anpassen, wo sie das alte Verhalten festlegen.

**Nicht im Umfang**
- Keine Punkte-Anzeige und kein neues Punktesystem, kein Ersatz für das Badge.
- Keine anderen Bildschirme, Spiele oder Belohnungsmechaniken (z. B. Sticker).
- Keine neuen Pakete; keine Änderungen außerhalb der genannten Dateien samt Tests und Goldens; Farben und Maße nur über `lib/app_theme.dart`.

**Anforderungen**
1. `registerSolvedPuzzle()` in `lib/progress/progress_state.dart` erhöht `xp` bei jedem Aufruf genau um 1 (`xp: xp + 1` im `copyWith`). Kein anderes Feld ändert sein Verhalten.
2. Das Belohnungsfenster in `lib/ui/screens/puzzle_done/puzzle_belohnung.dart` zeigt nur noch „+1“ mit Stern. Das „+10 Punkte“-Badge ist vollständig entfernt, ohne Lücke oder verschobene Elemente.
3. Der erhöhte `xp`-Stand überlebt das Neuladen der App über die vorhandene Persistierung.
4. Test-first gemäß Owner-Vorgabe: Vor der Änderung entsteht ein neuer Abnahmetest in `test/abnahme/`, der „Puzzle lösen → Belohnung → Zähler um 1 höher → Neuladen → Zähler bleibt“ prüft und auf dem aktuellen Code fehlschlägt.
5. Bestehende Tests, die das alte Verhalten festlegen (Badge vorhanden, `xp` unverändert), werden an das neue Verhalten angepasst – nicht abgeschwächt und nicht darüber hinaus entfernt.
6. Betroffene Goldens (Belohnungsfenster) werden neu erzeugt und angesehen; Goldens unveränderter Bildschirme bleiben unverändert.
7. `flutter analyze` und `flutter test` laufen ohne Befunde bzw. grün.

**Akzeptanzkriterien**
- A1: Löscht ein Kind ein Puzzle, ist der Stern-Zähler oben danach genau um 1 höher als vorher. [test]
- A2: Nach Neuladen der App zeigt der Stern-Zähler weiterhin den erhöhten Stand. [test]
- A3: Das Belohnungsfenster zeigt nur „+1“ mit Stern; „+10 Punkte“ kommt nirgends mehr vor. [test]
- A4: Statische Analyse ohne Befunde und Testsuite inklusive Abnahmetests und Goldens grün. [schritt:flutter analyze, schritt:flutter test]
- A5: Das Belohnungsfenster wirkt nach dem Entfernen des Badges sauber: „+1“ mit Stern ordentlich platziert, keine Lücke, nichts verschoben. [manuell]

Damit sind beide Original-Kriterien des Owners abgedeckt: Was die Belohnung nennt, erscheint im Zähler (A1, A3); es wird nichts versprochen, was es nicht gibt (A3).

**Annahmen**
- `xp` ist bereits Teil des persistierten Zustands; das Erhöhen in `registerSolvedPuzzle()` genügt für den Verbleib nach Neuladen. Begründung: Der Owner verlangt den Verbleib bei Änderungen nur in den zwei genannten Dateien. Stellt sich das Gegenteil heraus, meldet die Entwicklung das, bevor sie den Rahmen erweitert.
- `xp` steigt bei jedem Aufruf von `registerSolvedPuzzle()` um genau 1; ob ein wiederholtes Lösen erneut registriert wird, entscheidet die bestehende Logik und bleibt unverändert. Begründung: Der Owner schreibt „ergänze xp: xp + 1“ ohne Bedingung.
- Der Stern-Zähler oben wird direkt aus `xp` gespeist (Aussage des Owners im Issue).
- Abweichung von der üblichen Rollenteilung: Den fehlschlagenden Abnahmetest legt gemäß Owner-Vorgabe die Entwicklung selbst an (Schritt 1), bevor sie ändert; die Rolle Test prüft danach unabhängig mit eigenen Abnahmetests.

**Offene Punkte**
- Keine blockierenden. Sollte das noch laufende Issue #1 dieselben Dateien berühren, baut AP1 auf dessen Stand auf.

**Arbeitspakete**
AP1 – Stern-Zähler nach Puzzle erhöhen und Punkte-Badge entfernen
- Ziel: Nach dem Lösen eines Puzzles steigt der Stern-Zähler oben sichtbar um 1 und bleibt erhalten, und das Belohnungsfenster zeigt nur noch „+1“ mit Stern.
- Kriterien: A1–A5
- Braucht: keine
