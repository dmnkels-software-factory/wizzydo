### 1. Architektur

Keine neue Architektur: Der Fehler liegt in einer einzigen Verzweigung von `tick()` in der Rundenlogik der Schatzsuche (`lib/games/schatzsuche/runde.dart`). Die Trennung bleibt: Die Runde ist einzige Quelle für Versuche, Restzeit, Hinweis und Sterne; der bestehende Screen stellt diesen Zustand nur dar. Die Logik wird direkt (ohne Widgets) getestet, die sichtbaren Folgen über Widget-Tests und Goldens. Kein neues Paket, kein Eingriff in `lib/app_theme.dart`.

### 2. Module und Verzeichnisstruktur

- `lib/games/schatzsuche/runde.dart` – Rundenlogik: Phase (`SchatzRundenPhase`, u. a. `frage`), Versuchszähler, Restzeit, Zeitfenster für das Glühen der Truhe, Hinweiszustand, Sterne. `tick()` treibt die Zeit. Einzige Code-Änderung des Entwurfs.
- Bestehender Screen der Schatzsuche – zeigt Aufgabe (z. B. „6 − 1 = ?“), Antwortmöglichkeiten, Truhe mit Glühen und Hinweiszeile; bleibt unverändert.
- `test/abnahme/` – neuer Abnahmetest für Zeitablauf ohne Antwort und 3-Sterne-Runde; bestehende Tests nur anpassen, wo sie den Abzug festschreiben.
- Goldens unter `build/abnahme-bilder` – betroffene Bilder neu erzeugen (Anleitung aus dem Projektprofil).
- `README` – Stellen anpassen, die den Abzug bei Zeitablauf beschreiben.
- `lib/app_theme.dart` – nur falls doch ein Wert nötig wird; laut Spezifikation nicht nötig.

Zusammenhang: `tick()` ändert Restzeit und Zeitfenster, Antworten ändern Versuche und Phase; die Sterne werden wie bisher aus der Runde abgeleitet (Berechnung unverändert). Der Screen liest nur.

### 3. Datenmodell und Zustand

- Zustandsträger ist die Runde in `runde.dart`: Phase (`SchatzRundenPhase`), Versuchszähler (`_versuche` bzw. `versuche`), Restzeit (`_restZeit`), Zeitfenster (Glühen der Truhe), Hinweis für „Fast! Probier es nochmal.“, Sterne (3 von 3).
- `tick()` in Phase `frage`: Restzeit verringern; bei `_restZeit <= 0` **kein** `_versuche++` mehr und kein Hinweis; das Zeitfenster startet weiter neu (unverändert, nur fürs Glühen).
- Falsche Antwort: Versuch zählt, Hinweis erscheint – unverändert. Richtige Antwort: kein Versuch – unverändert.
- Sternberechnung: unverändert; mit 0 Versuchen ergibt eine Runde 3 Sterne.
- Geändert wird der Zustand nur noch durch `tick()` (Restzeit/Zeitfenster) und durch Antworten (Versuche, Phase); Zeitablauf erhöht die Versuche nicht mehr.

Hängt der Hinweis im Zweig `_restZeit <= 0` an einem eigenen Merker statt am Versuchszähler, wird auch dieser im Zweig nicht mehr gesetzt – Änderung ausschließlich dort, keine weiteren Stellen.

### 4. Screens und Bedienung

- Kein neuer Screen, keine neuen Bedienelemente. Zweck des Schatzsuche-Screens bleibt: Aufgabe lösen, Truhe öffnen, Sterne sammeln.
- Neu ist nur das Verhalten bei Zeitablauf ohne Antwort: Für das Kind ändert sich nichts Sichtbares außer dem weiter glühenden Zeitfenster – kein Hinweis, kein Sternverlust.
- Der Fehlerhinweis „Fast! Probier es nochmal.“ erscheint nur noch nach einer falschen Antwort; Text, Platzierung und Dauer bleiben unverändert (Überarbeitung des Texts ist offener Punkt, nicht Teil dieses Issues).
- Zielgruppe (Vorschulkinder bis 4. Klasse) und Zielgeräte (Fire HD 10, Lenovo M10 Plus): Da keine Bedienfläche, kein Text und keine Animation geändert wird, ist nichts neu auszurichten.

### 5. Gestaltung

Unverändert: keine Farben, Maße, Typografie oder Bewegungen geändert. Der Hinweis behält sein bisheriges Aussehen, das Glühen der Truhe bleibt wie es ist. Sollte bei der Umsetzung doch ein Wert nötig werden, nur über `lib/app_theme.dart`.

### 6. Leistung

Dieses Paket setzt kein neues Leistungsbudget, weil es keins beeinflusst: In `tick()` entfällt eine Anweisung, es kommen keine Timer, Widgets, Animationen oder Builds pro Frame hinzu; `tick()` bleibt konstant pro Aufruf. Startzeit, Bildrate und Speicher auf der schwächsten Zielhardware (Fire HD 10, Lenovo M10 Plus) bleiben auf dem bisherigen Niveau; die geltenden Anforderungen des Projekts gelten weiter.

### 7. Tests

- Unit-Tests (Runde direkt getrieben, ohne Widgets): `tick` in Phase `frage` über 100 s ohne Antwort → `versuche` bleibt 0 (AK1); Zeitfenster nach Ablauf neu gestartet (AK3); komplette Runde mit nur richtigen Antworten und langen Pausen → 3 Sterne (AK6); falsche Antwort erhöht `versuche` (AK7).
- Widget-Tests: nach Zeitablauf kein Text „Fast! Probier es nochmal.“ (AK2); nach einer falschen Antwort steht der Hinweis (AK7); das Glühen der Truhe ist nach Ablauf weiterhin sichtbar (AK3).
- Goldens (Screenshot-Tests): betroffene Bilder mit Hinweis-Zustand nach der Anleitung neu erzeugen (`autoUpdateGoldenFiles = true`, Schriften laden, Tablet-Größe); Sichtung durch den Owner (AK8).
- Bestehende Tests nur anpassen, wo sie den Abzug bei Zeitablauf festschreiben; nie abschwächen.
- Reihenfolge: neuer Test zuerst, muss mit dem alten Verhalten fehlschlagen; dann erst ändern.

### 8. Prüfbarkeit

- AK1 [test]: ja – `tick` über 100 s treiben, `versuche` prüfen.
- AK2 [test]: ja – Widget-Test nach gepumptem Zeitablauf, kein Hinweis im Baum.
- AK3 [test]: ja – Zeitfenster-Zustand nach Ablauf und Glühen im Widget prüfen.
- AK4 [schritt:flutter analyze]: in der Befehlsliste, läuft im Factory-Lauf.
- AK5 [schritt:flutter test]: in der Befehlsliste; angepasste Teststellen und neu erzeugte Goldens sind Voraussetzung des Grünlaufs – ein nicht angepasster Test oder veralteter Golden macht den Lauf rot.
- AK6 [test]: ja – komplette Runde, nur richtige Antworten, lange Pausen, 3 Sterne.
- AK7 [test]: ja – falsche Antwort, Versuchszähler und Hinweis prüfen.
- AK8 [manuell]: ja – README-Lektüre und Golden-Sichtung gehen nur von Hand; der Owner wird gefragt.

Alle Kriterien laufen ohne Gerät, Signatur oder Netz in der Testumgebung „keine“.

### 9. Zuordnung zu den Arbeitspaketen

- **AP1 – Zeitablauf ohne Antwort kostet keinen Versuch** (AK1–AK5, braucht keine): legt den neuen Abnahmetest in `test/abnahme/` an (zuerst fehlschlagend; prüft beides: `tick` 100 s ohne Antwort → `versuche` 0, alles richtig → 3 Sterne), entfernt `_versuche++` im Zweig `_restZeit <= 0` in `runde.dart` (und setzt dort keinen eigenen Hinweis-Merker mehr), passt bestehende Tests an, die den Abzug festschreiben, erzeugt betroffene Goldens neu und bringt `flutter analyze` und `flutter test` auf Grün.
- **AP2 – Trotz Nachdenken alle drei Sterne holen** (AK6–AK8, braucht AP1): ergänzt den Test zur kompletten Runde (beliebig lange Nachdenkzeit, nur richtige Antworten → 3 Sterne) und die Prüfung, dass falsche Antworten weiter als Versuch zählen und den Hinweis zeigen; passt die README-Stellen an; Goldens final neu erzeugen und die Sichtung durch den Owner vorbereiten.

Reihenfolge und Schnitt wie in der Spezifikation.

### 10. Risiken

- **Eigener Hinweis-Merker:** Hängt der Hinweis im Zweig an einem eigenen Merker, muss dieser dort entfernt werden – sonst bleibt „Fast!“ und AK2 ist rot.
- **Indirekt festgeschriebene Tests:** Ein bestehender Test könnte den Abzug nur über die Sternzahl nach Zeitablauf festschreiben; nur anpassen, wo altes Verhalten festgeschrieben ist, nie abschwächen.
- **Goldens:** Zeigt ein Golden den Hinweis nach Zeitablauf, ändert sich das Bild; neu erzeugen und sichten (AK8, manuell).
- **Kein Zeitdruck mehr:** Ohne Abzug bei Zeitablauf entsteht kein Druck durch das versteckte Limit; ob es entfällt oder sichtbar wird, bleibt offener Punkt außerhalb dieses Issues.
