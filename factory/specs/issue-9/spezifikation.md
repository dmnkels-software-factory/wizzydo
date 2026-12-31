## Spezifikation – Rechen-Duell: Drachen-Bedenkzeit

**1. Ziel**
Im Rechen-Duell denkt der Drache in höheren Stufen bislang nur wenige Sekunden nach (bis hinunter zu 3 Sekunden), sodass Kinder bei großen Aufgaben wie 340 × 7 kaum eine Chance haben. Die Bedenkzeit wird auf `max(8.0, [12.0, 12.0, 14.0, 18.0][stufe − 1] − liga)` umgestellt: Sie liegt nie unter 8 Sekunden und sinkt mit der Stufe nie.

**2. Umfang**
- `drachenVerzoegerung` in `lib/games/duell/runde.dart` auf die neue Formel umstellen (exakt wie im Issue vorgegeben).
- Neuer Abnahmetest in `test/abnahme/` für alle Stufen- und Liga-Kombinationen (schlägt mit altem Code fehl, besteht danach).
- Bestehende Tests, die die alte Formel festschreiben, anpassen – nicht abschwächen.
- README-Formel aktualisieren.
- Betroffene Goldens neu erzeugen und sichten.

**Nicht im Umfang**
- Keine neuen Pakete; keine anderen Spiele, Bildschirme oder Abläufe.
- Keine Änderungen an Animation, Farben, Maßen oder Aufgabengenerierung; geändert wird nur der Wert der Bedenkzeit.
- Keine Änderung am Stufen- oder Liga-System.

**3. Anforderungen**
1. `drachenVerzoegerung` in `lib/games/duell/runde.dart` liefert exakt `math.max(8.0, const [12.0, 12.0, 14.0, 18.0][stufe - 1] - liga)`; `liga` wird dabei direkt abgezogen (nicht mehr mit 0,5 multipliziert wie bisher).
2. Die Bedenkzeit liegt für alle Stufen 1–4 und alle im Spiel möglichen Liga-Werte nie unter 8 Sekunden.
3. Bei gleicher Liga nimmt die Bedenkzeit mit der Stufe nicht ab (Grundwerte 12, 12, 14, 18 Sekunden für Stufe 1–4). Der gleiche Grundwert für Stufe 1 und 2 ist vom Owner gewollt; „wächst mit der Stufe“ wird als „nimmt nie ab“ umgesetzt.
4. Ein neuer Abnahmetest in `test/abnahme/` prüft die Bedenkzeit für alle Stufen- und Liga-Kombinationen; er schlägt mit dem alten Code fehl und besteht nach der Änderung. Reihenfolge wie im Issue: erst Test, dann Änderung, dann `flutter analyze`/`flutter test`, dann Goldens.
5. Bestehende Tests, die das alte Verhalten (`max(3, 9 − Stufe − 0,5 × Liga)`) festschreiben, werden auf die neue Formel umgestellt – nicht gelöscht, nicht übersprungen, nicht abgeschwächt.
6. Die README-Formel ist aktualisiert; die alte Formel kommt in der README nicht mehr vor.
7. `flutter analyze` und `flutter test` laufen fehlerfrei; betroffene Goldens sind neu erzeugt und gesichtet.
8. Geändert werden nur die genannten Stellen; Farben und Maße bleiben unangetastet.

**4. Akzeptanzkriterien**
1. `drachenVerzoegerung` in `lib/games/duell/runde.dart` liefert für Stufe 1–4 und Liga 0–20 exakt `math.max(8.0, const [12.0, 12.0, 14.0, 18.0][stufe - 1] - liga)`. [test]
2. Die Bedenkzeit ist für Stufe 1–4 und Liga 0–20 nie unter 8 Sekunden und nimmt bei gleicher Liga mit der Stufe nicht ab. [test]
3. Die README beschreibt die neue Formel; die alte Formel (`max(3, 9 − Stufe − 0,5 × Liga)`) steht nicht mehr in der README. [test]
4. Bestehende Tests, die die alte Formel festschrieben, bestehen mit der neuen Formel; `flutter analyze` und `flutter test` laufen fehlerfrei. [schritt:flutter analyze, schritt:flutter test]
5. Betroffene Goldens sind neu erzeugt und gesichtet: Der Duell-Ablauf mit Drache und Aufgabe bleibt korrekt dargestellt. (Entfällt, falls keine Golden betroffen ist.) [manuell]

**5. Annahmen**
- `stufe` ist eine ganze Zahl von 1 bis 4: Die Tabelle hat vier Einträge und das Issue nennt Stufe 4 als höchste Stufe.
- Getestet wird Liga 0–20: Der echte Liga-Bereich ist für mich nicht einsehbar; 0–20 deckt realistische Werte mit Marge ab, und dank `max(8.0, …)` gilt der 8-Sekunden-Boden für jede Liga.
- „README“ meint `README.md` im Projekthauptverzeichnis.
- Ob Goldens betroffen sind, zeigt der Testlauf nach der Änderung; falls keine, entfällt Kriterium 5.

**6. Offene Punkte** (blockieren die Umsetzung nicht)
- Tatsächlicher Liga-Maximalwert im Spiel: Entwicklung liest ihn im Code und stellt sicher, dass der Test ihn abdeckt (Test darf erweitert, nicht eingeschränkt werden).

**7. Arbeitspakete**
**AP1 – Drachen-Bedenkzeit im Rechen-Duell verlängern**
- Ziel: Der Drache denkt im Duell nie kürzer als 8 Sekunden nach und in höheren Stufen länger als bisher.
- Kriterien: 1–5
- Braucht: keine
