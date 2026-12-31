## Entwurf – Rechen-Duell: Drachen-Bedenkzeit (AP1)

### 1. Architektur
Keine Architekturentscheidung nötig – der Auftrag schreibt eine reine Funktionsänderung vor: `drachenVerzoegerung` in `lib/games/duell/runde.dart` bleibt eine seiteneffektfreie Funktion mit unveränderter Signatur; nur der Rückgabeausdruck wird getauscht. Das ist die kleinste mögliche Änderung, direkt testbar, ohne neue Module oder Abhängigkeiten. Alles Weitere sind Test und Doku.

### 2. Module und Verzeichnisstruktur
- `lib/games/duell/runde.dart` – enthält `drachenVerzoegerung`; einziger Code-Eingriff: `return math.max(8.0, const [12.0, 12.0, 14.0, 18.0][stufe - 1] - liga);`. Signatur und `dart:math`-Import bleiben, wie sie sind.
- `test/abnahme/rechen_duell_bedenkzeit_test.dart` (neu) – Abnahmetest zu den Kriterien 1–3: Bedenkzeit-Raster und README-Formelprüfung. [Entwurfsentscheidung: eine Datei mit zwei Gruppen statt zweier Dateien – beides prüft dieselbe Änderung.]
- Bestehende Tests, die das alte Verhalten festschreiben – auffindbar über Suche nach `drachenVerzoegerung`, `9 -`/`9 −`, `0.5`/`0,5` und alten Kurzzzeiten wie `Duration(seconds: 3)`; auf neue Formel bzw. Dauern umstellen.
- `README.md` – Formeltext ersetzen.
- Goldens (`build/abnahme-bilder` bzw. Test-Goldens) – nur neu erzeugen, falls zeitabhängig.

### 3. Datenmodell und Zustand
`drachenVerzoegerung(stufe, liga) → double` – Signatur unverändert, reine Funktion, kein Zustand, keine neuen Typen. Wert: Grundwert [12, 12, 14, 18] je Stufe 1–4, minus `liga`, Boden 8. Bei Liga 0 also 12/12/14/18 s; spätestens ab Liga 10 liegen alle Stufen am Boden 8. Die schwach monotone Reihenfolge bleibt erhalten, weil „minus gleiche Liga" die Ordnung erhält und `max(8.0, …)` sie nicht umkehrt. Ob `liga` int oder double ist, ist unerheblich – das Ergebnis ist immer double.

### 4. Screens und Bedienung
Keine Änderung an Screens, Elementen oder Übergängen. Der Duell-Screen (Aufgabe unten, Drache denkt laut) bleibt identisch; einziger Effekt: die Denkphase dauert 8–18 s statt bisher 3–8,5 s. Für die Zielgruppe (Vorschulkinder bis 4. Klasse) genau der gewünschte Effekt – mehr Zeit für Aufgaben wie 340 × 7, ohne dass ein Bedienelement angefasst wird. Bedienflächen, Textumfang, Rückmeldung und Animationen bleiben unverändert (laut Spezifikation).

### 5. Gestaltung
Unverändert: keine Farben, Maße, Typografie oder Bewegungsänderungen; `lib/app_theme.dart` wird nicht angefasst. Goldens müssen pixelidentisch bleiben, außer sie bilden zeitabhängige Zustände ab (z. B. „Drache hat geantwortet") – dort darf nur der zeitliche Ablauf abweichen, nie Layout oder Optik. Das ist beim Sichten (Kriterium 5) zu prüfen.

### 6. Leistung
Kein Einfluss auf Bildrate, Startzeit oder Speicher: gleiche Timer, gleiche Framezahl, nur ein längerer Dauerwert – die Berechnung bleibt O(1). Auf Fire HD 10 / Lenovo M10 Plus gilt das bisherige Budget unverändert, es muss nichts Neues eingehalten werden. Einzige spürbare Änderung: Duell-Runden dauern länger (gewollt).

### 7. Tests
- **Unit-/Abnahmetest (neu):** Raster Stufe 1–4 × Liga 0–max(20, tatsächlicher Liga-Maximalwert aus dem Code). Geprüft wird: (a) exakter Wert gleich `max(8.0, Grundwert[stufe−1] − liga)` – Erwartungswert unabhängig im Test formuliert, zusätzlich Literal-Stützstellen (z. B. Liga 0, 4, 10) gegen Mitwandern der Formel; (b) nie unter 8; (c) bei fester Liga mit der Stufe nicht abnehmend. Der Test muss mit altem Code fehlschlagen (alte Stufe 4/Liga 0 liefert 5, alte Stufe 1/Liga 0 liefert 8 statt 12).
- **README-Prüfung (gleiche Datei):** `File('README.md').readAsStringSync()` – neue Formel erkennbar (Grundwerte 12/12/14/18 und 8-Sekunden-Boden genannt), alte Formel in keiner Schreibweise mehr vorhanden (u. a. „max(3, 9 − Stufe − 0,5 × Liga)", `9 - stufe`, `0.5 * liga`).
- **Bestehende Tests:** nur anpassen, wo sie alte Werte oder Kurzzzeiten festschreiben – nie löschen, überspringen oder abschwächen.
- **Golden-Tests:** betroffene Goldens mit `autoUpdateGoldenFiles = true` neu erzeugen (Schriften vorher per `FontLoader` laden), Bilder ansehen.
- `flutter analyze` und `flutter test` laufen fehlerfrei.

### 8. Prüfbarkeit
1. [test] ✓ – Funktion ist im Test direkt aufrufbar, alle Werte sind als double exakt darstellbar und vergleichbar.
2. [test] ✓ – Eigenschaften über dasselbe Raster in derselben Testdatei.
3. [test] ✓ – `flutter test` läuft vom Projektroot, `README.md` ist per `File` lesbar; die alte Formel lässt sich als Zeichenkette sicher ausschließen.
4. [schritt:flutter analyze, schritt:flutter test] ✓ – beide Befehle stehen exakt in der Prüfliste der Factory.
5. [manuell] ✓ – Sichten der Goldens nur von Hand; entfällt laut Spezifikation, falls keine Golden betroffen ist.

Alle Kriterien sind prüfbar, keine offene Prüffrage.

### 9. Zuordnung zu den Arbeitspaketen
**AP1** (einziges Paket) erledigt alles in der vorgegebenen Reihenfolge:
1. Neuen, heute fehlschlagenden Test in `test/abnahme/` anlegen (rot).
2. `drachenVerzoegerung` in `lib/games/duell/runde.dart` umstellen (grün).
3. Bestehende Tests und `README.md` anpassen.
4. `flutter analyze` und `flutter test` fehlerfrei.
5. Betroffene Goldens neu erzeugen und sichten.

### 10. Risiken
- **Stufenbereich:** `stufe` außerhalb 1–4 würfe jetzt einen RangeError; die alte Formel tolerierte jede Stufe. [Entwurfsentscheidung] Entwicklung prüft analog zum offenen Punkt 6 (Liga-Maximalwert), dass alle Aufrufstellen 1–4 liefern – kein eigener Clamp, bei Abweichung Rückmeldung an die Spezifikation.
- **Zeitabhängige Tests:** Widget-Tests, die alte Kurzzzeiten pumpen, brechen – auf neue Dauern umstellen, Asserts nicht abschwächen.
- **Denk-Animation vs. Bedenkzeit:** Ist die Denk-Animation kürzer als die neue Bedenkzeit, entsteht eine sichtbare Ruhephase vor der Antwort des Drachen. Laut Spezifikation werden Animationen nicht geändert; falls das beim Sichten (Kriterium 5) stört, ist das ein neues Issue, nicht dieser Auftrag.
- **Liga-Abdeckung:** Deckt der Code höhere Liga-Werte als 20 ab, wird das Test-Raster erweitert (nie eingeschränkt).
