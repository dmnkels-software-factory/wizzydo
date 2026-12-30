## Entwurf

Kurzer Status: Alle acht Akzeptanzkriterien sind mit den zugewiesenen Prüfarten prüfbar, keine Rückfrage nötig. Der Entwurf hält sich an den Umfang: nur die genannten Dateien, keine neuen Pakete, Farben und Maße nur über `lib/app_theme.dart`.

### 1. Architektur

Die Änderung bleibt in den drei bestehenden Schichten: Regelwerk (`lib/mathe/lernstand.dart`), Fortschrittszustand (`lib/progress/`) und Eltern-UI (`lib/ui/screens/parents/eltern_sheet.dart`). Die Aufstiegsregel ist eine reine Konstantenänderung mit unveränderter Auswertungslogik; die Stufenwahl ist eine kleine Zustandsmethode am bestehenden Controller plus vier Knöpfe im bestehenden Sheet. Keine neuen Module, Abhängigkeiten oder Screens – das ist die kleinste Änderung, die beide Kriterien erfüllt, und bleibt innerhalb des erlaubten Dateiumfangs.

### 2. Module und Verzeichnisstruktur

- `lib/mathe/lernstand.dart` – Konstanten `fensterLaenge = 20`, `aufstiegsSchwelle = 16`; Abstiegsschwelle und -logik unberührt. Auswertung bleibt strukturell gleich (Zählung der richtigen Antworten im Fenster).
- `lib/progress/progress_state.dart` – Zustand (`klasse`, Antwortfenster, `fehlerInFolge`); bekommt keinen neuen Zustand, nur die Mutation für die Stufenwahl, falls der bestehende Code Mutationen im State kapselt.
- `lib/progress/progress_controller.dart` – öffentliche Methode `waehleStufe(int stufe)`: setzt `klasse`, leert das Antwortfenster, setzt `fehlerInFolge` auf 0 und speichert über den bestehenden Speicherweg. Die Aufteilung State-Mutation/Persistenz übernimmt die Entwicklung analog zur bestehenden Antwort-Verarbeitung.
- `lib/ui/screens/parents/eltern_sheet.dart` – unter der bestehenden Wahl Vorschule/Grundschule: Beschriftung „Stufe“ und vier Knöpfe „Stufe 1“ bis „Stufe 4“, nur bei gewählter Grundschule.
- `lib/app_theme.dart` – ausschließlich Konstanten für Maße/Farben der Stufen-Knöpfe (siehe Abschnitt 5).
- `README.md`, `test/abnahme/`, Goldens unter `build/abnahme-bilder/`.

### 3. Datenmodell und Zustand

- `lernstand.dart`: `fensterLaenge = 20`, `aufstiegsSchwelle = 16`. Aufstieg, wenn die Zahl der richtigen Antworten im Fenster ≥ 16 ist – auch wenn das Fenster noch keine 20 Einträge hat (Spec-Annahme, entspricht dem bisherigen Verhalten bei 8 von 10). Abstieg unverändert.
- `ProgressState` (unveränderte Felder): `klasse` (Grundschulklassen 1–4 neben der Vorschule, so wie heute), Antwortfenster (Liste der letzten ≤ 20 Richtig/Falsch-Einträge), `fehlerInFolge`. Keine neuen Felder.
- Einziger neuer Schreibpfad: `waehleStufe(int stufe)` – `klasse = stufe` (Stufe n = Klasse n, Spec-Annahme; das konkrete Mapping übernimmt die Entwicklung aus dem bestehenden Code), Antwortfenster leeren, `fehlerInFolge = 0`, dann Speichern über den bestehenden Weg. Die bestehende Antwort-Auswertung bleibt unverändert.
- Der Zustand lebt im Controller; der Eltern-Bereich liest `klasse` nur für die Markierung. Da der Aufgaben-Generator bereits heute `klasse` aus dem Zustand liest, rechnet das Spiel nach der Wahl automatisch mit der neuen Klasse – am Generator und an der Duell-Logik ändert sich nichts.

### 4. Screens und Bedienung

**Eltern-Bereich (bestehendes Sheet, unchanged Zugriffsweg):**
- Zweck: Eltern stellen Vorschule/Grundschule und künftig die Stufe ein.
- Elemente: bestehende Wahl Vorschule/Grundschule; darunter bei Grundschule eine Beschriftung „Stufe“ (Entwurfsentscheidung, im bestehenden Beschriftungsstil des Sheets) und vier Knöpfe „Stufe 1“ bis „Stufe 4“ in einer Reihe. Der Eltern-Bereich wird von Erwachsenen bedient: Knopfhöhe 56, kurze eindeutige Texte, keine Erklärtexte nötig – die Knöpfe erklären sich selbst.
- Bedienung: einmaliges Tippen wählt sofort (`waehleStufe(n)`), kein Bestätigungsdialog; die Rückmeldung ist der sofort wechselnde Markierungszustand. Wechsel zwischen Vorschule und Grundschule zeigt/versteckt die Knopfreihe unmittelbar.
- Entwurfsentscheidung: keine eigene Animation (kein Erscheinen-Blenden). Grund: ruhige, deterministische Zustände – gut für die schwächsten Zielgeräte und stabile Goldens; die Ripple-Rückmeldung der App genügt.
- Bei Vorschule erscheinen keine Stufen-Knöpfe; das restliche Verhalten der Vorschule bleibt unverändert.

### 5. Gestaltung

- Die Stufen-Knöpfe übernehmen den Stil der bestehenden Wahl Vorschule/Grundschule (Höhe, Eckenradius, Farben für gewählt/ungewählt) – Konsistenz im Eltern-Bereich, keine neue Formsprache.
- Gewählt (aktuelle Stufe): Hintergrund in der Primärfarbe der App, Beschriftung weiß und halbfett, davor ein kleines Häkchen (`Icons.check`, 18) in weiß. Das Häkchen ist Teil der Markierung (Entwurfsentscheidung): vier nebeneinanderliegende Knöpfe sind sonst nur farblich unterscheidbar, das ist für Farbfehlsichtige und auf Tablets im Freien unzuverlässig, und es macht die Markierung eindeutig prüfbar.
- Ungewählt: transparenter Hintergrund, 2 Rand in der Primärfarbe, Beschriftung in der Primärfarbe.
- Maße als Konstanten in `lib/app_theme.dart`: Höhe 56, Radius 16, Randbreite 2, horizontaler Abstand 8, Textgröße 16. Liegen die Werte der bestehenden Wahl noch nicht als Konstanten vor, werden sie dorthin extrahiert und von beiden Stellen genutzt (nur Farben/Maße, erlaubter Umfang).
- Bewegung: keine eigenen Animationen; Ripple/InkResponse wie bei allen Knöpfen der App.

### 6. Leistung

- Zielhardware (Minimum): Fire HD 10 / Lenovo M10 Plus. Eltern-Bereich öffnet unter 100 ms – vier statische Knöpfe, keine Animation, kein Scroll-Aufwand. Die Spiel-Bildrate bleibt unverändert, da Duell-Logik und Generator nicht berührt werden; die Auswertung pro Antwort bleibt eine Zählung über ≤ 20 statt ≤ 10 Booleans, vernachlässigbar.
- Startzeit unverändert (keine neuen Pakete oder Assets), Speicherplus von 10 Booleans im Fenster ist nicht messbar. Wie eingehalten: keine animierten Widgets, eine einfache Row, unveränderte Auswerte- und Speicherwege.

### 7. Tests

- **Unit-/Abnahmetests (flutter_test, `test/abnahme/`):** Konstanten (`fensterLaenge == 20`, `aufstiegsSchwelle == 16`); 15 richtige in Folge steigen nicht auf, die 16. richtige löst den Aufstieg aus; volles Fenster mit 16 richtig/4 falsch steigt auf; Abstieg mit unveränderter Schwelle im 20er-Fenster; `waehleStufe(3)` setzt Klasse 3, leeres Fenster, `fehlerInFolge` 0, Speichern aufgerufen.
- **Widget-Tests:** Eltern-Bereich bei Grundschule zeigt vier Knöpfe „Stufe 1“ bis „Stufe 4“, der aktuelle trägt das Häkchen; bei Vorschule keine Stufen-Knöpfe; Tippen auf „Stufe 3“ ändert Zustand und Markierung; Neustart-Szenario (drift-In-Memory-Datenbank, Neuaufbau des App-Widgets) zeigt „Stufe 3“ weiterhin mit Häkchen; danach liefert der Aufgaben-Generator Aufgaben der Klasse 3 („das Spiel rechnet mit dieser Klasse“).
- **Goldens/Screenshots:** Eltern-Bereich bei Grundschule (mit markierter Stufe) und bei Vorschule (ohne Stufen-Knöpfe), nach Anleitung mit FontLoader und Tablet-Bildgröße.
- Bestehende Tests nur anpassen, wo sie Fenster 10/Schwelle 8 festschreiben – nie abschwächen.

### 8. Prüfbarkeit der Akzeptanzkriterien

| Kriterium | Prüfart | Nachweis im Entwurf |
|---|---|---|
| 1 Aufstieg erst nach 16 von 20 | test | Abnahmetest: 15× richtig keine Stufe höher, 16. richtige Aufstieg; Konstanten-Assertions |
| 2 Abstieg unverändert | test | Abstiegstest mit bisheriger Schwelle im 20er-Fenster |
| 3 analyze/test grün | schritt:flutter analyze, schritt:flutter test | läuft im Factory-Lauf |
| 4 Knöpfe bei Grundschule, Markierung, keine bei Vorschule | test | Widget-Test + Golden, Markierung über Häkchen-Icon eindeutig |
| 5 Wirkung von Tippen auf „Stufe 3“ | test | Widget-Test: Klasse 3, Fenster leer, `fehlerInFolge` 0, gespeichert; Generator liefert Klasse-3-Aufgaben |
| 6 Stufe überlebt Neustart | test | In-Memory-DB + Widget-Neuaufbau, Eltern-Bereich zeigt „Stufe 3“ mit Häkchen |
| 7 README | manuell | Prosa nur von Hand prüfbar, passt |
| 8 analyze/test inkl. Goldens | schritt:flutter analyze, schritt:flutter test | Golden-Erzeugung nach Anleitung, UI-Vergriff über `build/abnahme-bilder` |

Alle Kriterien sind mit ihrer Prüfart in diesem Entwurf wirklich prüfbar; keine Rückfrage an die Spezifikation nötig.

### 9. Zuordnung zu den Arbeitspaketen

**AP1 – Aufstieg erst nach 16 von 20 (Kriterien 1, 2, 3):**
1. Neuer Abnahmetest in `test/abnahme/`, der heute scheitert (15/16-Regel, volles Fenster, Abstieg, Konstanten).
2. `lib/mathe/lernstand.dart`: nur die zwei Konstanten.
3. `flutter analyze` und `flutter test`; bestehende Tests nur anpassen, wo sie 10/8 festschreiben.
4. Keine Goldens betroffen (reine Logik, keine UI-Änderung).

**AP2 – Eltern wählen die Stufe 1 bis 4 (Kriterien 4, 5, 6, 7, 8):**
1. Neuer Abnahmetest in `test/abnahme/`, der heute scheitert (keine Knöpfe, kein `waehleStufe`).
2. `progress_state.dart`/`progress_controller.dart`: `waehleStufe(int)`.
3. `eltern_sheet.dart`: Beschriftung und Knopfreihe bei Grundschule; `app_theme.dart`: Konstanten für Maße/Farben.
4. README: neue Aufstiegsregel (16 von 20) und Stufenwahl der Eltern.
5. `flutter analyze` und `flutter test`, dann Goldens des Eltern-Bereichs neu erzeugen und ansehen.

### 10. Risiken

- Stil-Extraktion: Liegen die Werte der bestehenden Vorschule/Grundschule-Wahl nicht als Konstanten vor, müssen sie nach `app_theme.dart` gezogen werden – das berührt die bestehende Wahl-Knöpfe in `eltern_sheet.dart`, bleibt aber im erlaubten Umfang (nur Farben/Maße).
- Sheet-Höhe: Die Knopfreihe macht den Eltern-Bereich höher; Scrollverhalten auf Tablet prüfen, das Golden zeigt es.
- Schmale Breiten (Owner testet auf Pixel 7 Pro): Reihe aus vier `Expanded`-Knöpfen darf bei 360 dp nicht überlaufen – golden/testfalls auf Phone-Breite gegenprüfen.
- Goldens: Der Grundschule-Golden ändert sich zwingend, der Vorschule-Golden sollte unverändert bleiben – gute Kontrolle für versehentliche Änderungen.
- Der Abstieg greift durch das 20er-Fenster seltener (offener Punkt der Spezifikation, kein Handlungsbedarf in diesem Umfang).
