**[Design] Entwurf für AP1 – Stern-Zähler nach Puzzle erhöhen und Punkte-Badge entfernen**

## 1. Architektur
Minimaler Eingriff in die bestehende Struktur: `ProgressState` bleibt der einzige Halter des Fortschrittszustands, `registerSolvedPuzzle()` die einzige Stelle, die das Lösen registriert. Die Änderung ist eine einzügige Ergänzung im `copyWith` plus das Entfernen eines Widgets – keine neuen Schichten, keine neuen Abhängigkeiten. Das ist bewusst so, weil der Owner die Stellen exakt benannt hat und die Spezifikation keinen Rahmen außerhalb dessen vorsieht.

## 2. Module und Verzeichnisstruktur
- `lib/progress/progress_state.dart` – Zustandslogik: `registerSolvedPuzzle()` ergänzt `xp: xp + 1` im `copyWith`. Kein anderes Feld ändert sein Verhalten.
- `lib/ui/screens/puzzle_done/puzzle_belohnung.dart` – Anzeige des Belohnungsfensters: „+10 Punkte“-Badge wird komplett entfernt, „+1“ mit Stern bleibt.
- `test/abnahme/` – neuer Abnahmetest (Schritt 1, vor der Änderung, muss fehlschlagen).
- Bestehende Tests und Goldens nur anpassen, wo sie das alte Verhalten festlegen.
Keine neuen Verzeichnisse oder Dateien außer dem Abnahmetest.

## 3. Datenmodell und Zustand
Zentraler Typ: `ProgressState` mit Feld `xp: int` (Stern-Zähler oben).`registerSolvedPuzzle()` gibt ein neues `ProgressState` via `copyWith(..., xp: xp + 1)` zurück. Der Zustand lebt im bestehenden `ProgressState`; Persistierung über den vorhandenen Mechanismus (Annahme der Spezifikation: `xp` ist bereits persistiert – wenn nicht, meldet die Entwicklung das, bevor sie den Rahmen erweitert). Ob wiederholtes Lösen desselben Puzzles erneut `+1` gibt, entscheidet die bestehende Logik in `registerSolvedPuzzle()` und bleibt unverändert.

## 4. Screens und Bedienung
**Belohnungsfenster (puzzle_done):** Zweck: sofort verständliche Erfolgsmeldung für Vorschulkinder bis 4. Klasse auf Tablet (Fire HD 10 / Lenovo M10 Plus).
- Elemente: großes „+1“ mit Stern, mittig, wie bisher; das Badge „+10 Punkte“ entfällt vollständig.
- Das Badge-Widget wird samt Container/Platzhalter entfernt – kein leerer `SizedBox`, keine Lücke, keine verschobenen Elemente. Steckte es in einer `Column`/`Row`, rücken verbleibende Elemente auf ihre natürliche Position; ist das Fenster dadurch kleiner, ist das gewollt (mehr Fokus auf Stern und „+1“).
- Animation und Ablauf des Fensters bleiben unverändert; Zielgruppe braucht große, klare Elemente ohne Ablenkung – das Entfernen des Textbadges kommt dem entgegen.

## 5. Gestaltung
Keine neuen Farben, Maße oder Bewegungen. Alles weiterhin aus `lib/app_theme.dart`. Falls beim Entfernen des Badges ein Abstand neu gesetzt werden muss, ausschließlich vorhandene Konstanten aus `app_theme.dart` verwenden, keine hardcodierten Werte. Das Erscheinungsbild von „+1“ mit Stern bleibt pixelidentisch zum bisherigen Zustand.

## 6. Leistung
Keine Auswirkung: eine Integer-Zuweisung und das Entfernen eines Widgets. Die bestehenden Budgets (Startzeit, Bildrate, Speicher auf Fire HD 10 / Lenovo M10 Plus) gelten unverändert weiter; das Belohnungsfenster wird durch ein Widget weniger minimal leichter.

## 7. Tests
- **Unit-/Abnahmetest (`test/abnahme/`):** `registerSolvedPuzzle()` aufrufen → `xp` ist genau um 1 höher; Zustand persistieren, neu laden (frische Instanz aus der Persistierung) → `xp` zeigt weiter den erhöhten Stand. Muss vor der Änderung fehlschlagen (Schritt 1).
- **Widget-Test:** Belohnungsfenster zeigt „+1“ mit Stern; `find.text` auf „+10 Punkte“/„Punkte“ findet nichts.
- **Goldens:** Belohnungsfenster-Golden neu erzeugen und ansehen (deckt A5 visuell ab); Goldens unveränderter Bildschirme bleiben unverändert.
- Bestehende Tests, die Badge oder unverändertes `xp` festlegen, werden auf das neue Verhalten angepasst – nicht abgeschwächt.

## 8. Prüfbarkeit der Akzeptanzkriterien
- **A1 [test]:** Abnahmetest ruft `registerSolvedPuzzle()` und vergleicht `xp` vorher/nachher – prüfbar.
- **A2 [test]:** Abnahmetest persistiert, lädt neu, vergleicht `xp` – prüfbar, sofern die Annahme „`xp` ist persistiert“ hält (sonst Risiko unten).
- **A3 [test]:** Widget-Test auf das Belohnungsfenster: „+1“ mit Stern vorhanden, kein „+10 Punkte“ – prüfbar.
- **A4 [schritt:flutter analyze, schritt:flutter test]:** in den Factory-Läufen abgedeckt – passt.
- **A5 [manuell]:** optische Sauberkeit nach Badge-Entfernung; der Owner wird gefragt, unterstützt durch das neu erzeugte Golden – passt.
Alle Kriterien sind mit den angegebenen Prüfarten in diesem Entwurf prüfbar.

## 9. Zuordnung zu den Arbeitspaketen
**AP1 – Stern-Zähler nach Puzzle erhöhen und Punkte-Badge entfernen** (einziges Paket, Schnitt und Reihenfolge aus der Spezifikation übernommen):
1. Neuer fehlschlagender Abnahmetest in `test/abnahme/` (test-first, Entwicklung legt ihn an).
2. Änderung `lib/progress/progress_state.dart` (`xp: xp + 1` im `copyWith`).
3. Änderung `lib/ui/screens/puzzle_done/puzzle_belohnung.dart` (Badge entfernen).
4. `flutter analyze` und `flutter test`.
5. Betroffene Goldens neu erzeugen und ansehen; bestehende Tests nur anpassen, wo sie das alte Verhalten festlegen.

## 10. Risiken
- **`xp` nicht persistiert:** Hält die Annahme der Spezifikation nicht, scheitert A2. Entwicklung meldet das, bevor sie den Rahmen erweitert.
- **Wiederholtes Lösen:** Falls die bestehende Logik ein erneutes Registrieren verhindert, steigt `xp` beim zweiten Lösen nicht – gewolltes Verhalten laut Annahme, aber der neue Test muss den Erst-Fall prüfen, nicht einen Wiederholungsfall.
- **Issue #1:** Berührt das noch laufende Issue dieselben Dateien, baut AP1 auf dessen Stand auf; Merge-Konflikte sind bei so kleinen Änderungen unwahrscheinlich.
- **Golden-Drift:** Nur das Golden des Belohnungsfensters darf sich ändern; alle anderen Goldens müssen identisch bleiben – Abweichungen wären ein Zeichen unerwünschter Nebenwirkungen.
