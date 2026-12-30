## Entwurf AP1 – Vergleich: erst Stapel wählen, dann die Zahl

### 1. Architektur
Keine neue Architektur. Der zweistufige Ablauf wird als lokaler Zustand am bestehenden Vergleichs-Auftrag ergänzt (Schritt-Indikator in `runde.dart`), den `stand_screen.dart` nur darstellt. Begründung: Die Spezifikation verlangt kein neues Layout und keine Strukturänderung; so bleibt die Änderung auf die drei Markt-Dateien plus Theme-Token beschränkt, und alle anderen Auftragsarten bleiben unberührt.

### 2. Module und Verzeichnisstruktur
- `lib/games/markt/szenarien.dart` – liefert bei `MarktAuftragArt.vergleich` den Schritt-1-Text („Welcher Stapel hat mehr {Ware}?“); Schritt 2 nutzt den bisherigen Zahl-Fragetext „Wie viele mehr?“.
- `lib/games/markt/stand_screen.dart` – Darstellung je Schritt (Fragetext, Blasen), macht beide Stapel antippbar (Trefferfläche mindestens 72×72 dp), meldet Stapel-Taps der Rundenlogik, löst bei falschem Stapel den bestehenden Fehlerklang aus.
- `lib/games/markt/runde.dart` – Schritt-Zustand und Regellogik: Start in Schritt 1, Tap-Auswertung, Übergang nach Schritt 2, kein Lernstand-Eintrag bei Stapel-Fehlern, Zählung des Auftrags ausschließlich beim Abschluss in Schritt 2.
- `lib/app_theme.dart` – ein neues Maß-Token für die Mindest-Trefferfläche der Stapel.

### 3. Datenmodell und Zustand
- `enum VergleichsSchritt { stapelwahl, zahlenwahl }` plus Feld `schritt` am Zustand des Vergleichs-Auftrags (nur bei `MarktAuftragArt.vergleich`, Startwert `stapelwahl`).
- Geändert wird der Schritt nur durch Tap auf den größeren Stapel (`stapelwahl → zahlenwahl`); keine Rückkehr zu Schritt 1 (laut Spezifikation außerhalb des Umfangs).
- Stapel-Taps schreiben nirgends sonst hin: kein Versuchs-, Lernstand- oder Auftragszähler.
- Der Auftrag wird genau einmal gezählt – beim Abschluss durch die richtige Zahl in Schritt 2, wie bisher.

### 4. Screens und Bedienung (Markt-Screen, Auftragstyp `vergleich`)
- **Schritt 1:** Fragetext „Welcher Stapel hat mehr Äpfel?“ (Warennamen aus dem Auftrag), beide Stapel tippbar, keine Antwortblasen. Für Vorschulkinder bis 4. Klasse auf Fire HD 10 / Lenovo M10 Plus: 72×72-dp-Trefferflächen sind mit Kinderhänden sicher zu treffen, die kurze Frage entspricht dem bisherigen Textumfang.
- **Falscher Stapel:** nur der bestehende Fehlerklang als unmittelbare Rückmeldung, Anzeige bleibt unverändert, beliebig wiederholbar.
- **Richtiger Stapel:** Wechsel zu Schritt 2 mit „Wie viele mehr?“, die Blasen erscheinen; keine neue Animation (laut Spezifikation nicht Teil des Auftrags), der Wechsel folgt dem bestehenden Verhalten bei Aufgabenwechsel.
- **Ab Schritt 2:** unverändertes Verhalten (richtige/falsche Zahl, Belohnung wie bisher).

### 5. Gestaltung
- Das sichtbare Erscheinungsbild von Stapeln und Blasen bleibt unverändert; keine neuen Farben, Schriften, Sounds.
- Neues Token `marktStapelTrefferflaecheMin = 72.0` (dp) in `lib/app_theme.dart`. Umsetzung: `GestureDetector` in einer `ConstrainedBox` mit `minWidth`/`minHeight` aus dem Token bzw. unsichtbare Polsterfläche um die bestehende Stapelgrafik; das Padding ist nicht sichtbar und verschiebt nichts im Layout.
- Entwurfsentscheidung: Die Antwortblasen werden in Schritt 1 nicht gebaut (nicht nur unsichtbar geschaltet) – eindeutig testbar, keine durchreichende Tap-Fläche, keine Fokus-/Semantikprobleme.

### 6. Leistung
Die Änderung erzeugt keinen zusätzlichen Daueraufwand: In Schritt 1 entfallen sogar die Blasen-Widgets, der Schrittwechsel ist ein einzelner Rebuild. Keine neuen Assets, Listener oder Animationen. Die bestehenden Budgets (flüssige 60 fps, unveränderte Startzeit und Speicher auf Fire HD 10 / Lenovo M10 Plus) bleiben ohne besondere Maßnahmen eingehalten.

### 7. Tests
- **Unit-Tests:** `runde.dart` (Schrittfolge, falscher Stapel ändert weder Schritt noch Zähler, Zählung genau einmal über beide Schritte) und `szenarien.dart` (Fragetext mit Warennamen).
- **Widget-/Abnahmetests in `test/abnahme/`:** voller Ablauf – Text Schritt 1, keine Blasen, Größe der Tap-Widgets (mindestens 72×72 dp), falscher Stapel (Fehlerklang-Nachweis über Fake, bleibt in Schritt 1, kein Lernstand-Eintrag), richtiger Stapel („Wie viele mehr?“, Blasen sichtbar), richtige Zahl, Auftrag genau einmal gezählt.
- **Goldens:** alle Goldens mit Vergleichs-Auftrag (Schritt 1 und Schritt 2) neu erzeugen; das Ansehen erfolgt wie von der Spezifikation vorgesehen manuell durch den Owner.

### 8. Prüfbarkeit der Akzeptanzkriterien
- [AK1] [test] ✓ – Text, Blasenlosigkeit und Tap-Größe sind im Widget-Test prüfbar (`tester.getSize` am Tap-Widget).
- [AK2] [test] ✓ – Voraussetzung: Der Fehlerklang-Aufruf muss im Test beobachtbar sein. Entwurfsentscheidung: Der Klang wird über die bestehende, im Widget-Baum injizierbare Klang-Stelle des Spiels ausgelöst; gibt es keine, bekommt der Stand-Screen einen optionalen Klang-Callback (nur in den erlaubten Dateien, kein neues Paket), damit ein Fake im Test den Aufruf zählt. Die Abwesenheit eines Lernstand-Eintrags ist über den Test-Zustand prüfbar.
- [AK3] [test] ✓ – Textwechsel, Blasen sichtbar, Zahlverhalten wie bisher.
- [AK4] [test] ✓ – Zähler nach Durchlauf mit einem und mehreren falschen Stapeln genau +1.
- [AK5] [schritt:…] ✓ – `flutter analyze`, `flutter test`, `flutter test test/abnahme` laufen in der Factory; Goldens werden neu erzeugt, das Ansehen erfolgt manuell durch den Owner (laut Spezifikation).
Alle Kriterien sind mit ihren Prüfarten in diesem Entwurf prüfbar.

### 9. Zuordnung zu den Arbeitspaketen
**AP1** (einziges Paket) ändert: `szenarien.dart` (Schritt-1-Text), `runde.dart` (Schritt-Zustand und Logik), `stand_screen.dart` (Schrittdarstellung, Tap-Flächen, Fehlerklang), `app_theme.dart` (Token). Reihenfolge wie im Issue: 1. fehlschlagender Abnahmetest, 2. Änderung, 3. `flutter analyze` und `flutter test`, 4. betroffene Goldens neu erzeugen und ansehen. Bestehende Tests nur anpassen, wo sie das alte Verhalten fest schreiben – nie abschwächen.

### 10. Risiken
- **Klang-Prüfbarkeit:** Wird der Fehlerklang heute nicht abfangbar ausgelöst, braucht es die minimale Callback-Stelle aus Abschnitt 8 – ohne sie ist AK2 im Test nicht belegbar.
- **Überlappung:** Die 72-dp-Trefferflächen der beiden Stapel dürfen sich nicht gegenseitig überlappen, sonst sind Treffer mehrdeutig; das Padding wird im Zwischenraum zwischen den Stapeln entsprechend begrenzt.
- **Bestehende Tests/Goldens:** Tests, die „Blasen sofort sichtbar“ fest schreiben, müssen angepasst und alle betroffenen Goldens neu erzeugt werden, sonst schlägt `flutter test` fehl.
- **Feststecken in Schritt 2:** bewusst keine Rückkehr zu Schritt 1 eingebaut (außerhalb des Umfangs); falsche Zahl-Antworten verhalten sich wie bisher.
