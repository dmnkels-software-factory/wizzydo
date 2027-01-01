## Entwurf – AP1: Stämme reichen in die Kronen

### 1. Architektur
Kein App-Code wird angefasst; die Korrektur läuft ausschließlich durch den bestehenden Design-Quell-Workflow: `docs/design/quellen/art.py` zeichnet die Karte deterministisch und exportiert sie nach `assets/ui/bg_karte.png`, das Flutter unverändert als Asset einbindet. Diese Wahl ist vom Owner vorgegeben („Umsetzung bitte genau so") und für eine reine Bildkorrektur die kleinste, risikoärmste Lösung — kein Dart-Code, kein neuer Testpfad zur Laufzeit. Abweichung zum Stack in einem Satz: Das Editieren eines Python-Skripts statt Dart ist Owner-Vorgabe und Teil des bestehenden `docs/design/quellen`-Workflows; am App-Stack ändert sich nichts.

### 2. Module und Verzeichnisstruktur
- `docs/design/quellen/art.py`, Funktion `bg_karte`: einzige Quelle der Kartengrafik. Änderung: zwei Stamm-Pfad-Kommandos (`M200 470 h22 v24` → `M200 446 h22 v48`, `M610 890 h20 v22` → `M610 866 h20 v46`) und Verschiebung der Stamm-Zeichenbefehle vor die Kronen. Sonst nichts.
- `assets/ui/bg_karte.png`: Exportziel, gleiche Bildmaße wie bisher.
- `test/abnahme/`: ein neuer Abnahmetest (Pixelprüfung des PNG + Golden-Bezug der Schatzsuche).
- `test/bild_pruefwerte.json`: nur anfassen, soweit ein bestehender Test Prüfwerte für dieses Bild verlangt.
- Bestehende Golden-Dateien der Schatzsuche: neu erzeugen.

Zusammenhang: `art.py` erzeugt das PNG → Flutter lädt es als Asset → der Abnahmetest prüft das PNG direkt und die Goldens zeigen das Ergebnis im Screen.

### 3. Datenmodell und Zustand
Es gibt keinen Laufzeitzustand — das PNG ist ein statisches Asset. Im Workflow sind die zentralen „Typen" die zwei Stammrechtecke als Pfad-Kommandos in `bg_karte` sowie die Reihenfolge der Zeichenbefehle. Neue Sollwerte: Stamm 1 x=200–222, y=446–494 (Breite 22, Höhe 48); Stamm 2 x=610–630, y=866–912 (Breite 20, Höhe 46). Unterkanten und Breiten bleiben unverändert; Geändert wird nur die obere Kante (je 24 px nach oben) und die Zeichenreihenfolge (Stämme vor Kronen).

### 4. Screens und Bedienung
Betroffen ist nur die Schatzkarte der Schatzsuche (Hintergrundbild). Nach der Änderung lesen Vorschulkinder bis Viertklässler zwei vollständige Bäume statt freischwebender Kreise über Rechtecken — die Szene wird lesbarer, ohne dass Bedienflächen, Textumfang, Rückmeldungen oder Animationen berührt werden. Zielgeräte Fire HD 10 / Lenovo M10 Plus: das Bild wird wie bisher flächig dargestellt, keine Layout-Änderung, keine Übergänge neu.

### 5. Gestaltung
Farben, Kronenform und alle übrigen Bildelemente bleiben exakt wie bisher (Stamm braun, Krone grün, Töne aus `art.py`). Nur die Geometrie der Stämme ändert sich: Stamm 1 `M200 446 h22 v48`, Stamm 2 `M610 866 h20 v46`; die Stämme werden vor den Kronen gezeichnet, sodass die Kronen die Stamm-Oberenden überdecken und der Übergang Stamm→Krone wie eine natürliche Baumform wirkt. Außerhalb der beiden Verlängerungsflächen (x=200–222, y=446–470 und x=610–630, y=866–890) ist das Bild pixelidentisch.

### 6. Leistung
Kein Einfluss auf die Leistungsbudgets: gleiche Bildmaße, gleicher Dekodierungspfad, kein neuer Laufzeitcode. Bildrate, Startzeit und Speicher auf dem Fire HD 10 (Minimum) bleiben unverändert eingehalten, weil die Texturgröße identisch bleibt und zur Laufzeit nichts hinzukommt.

### 7. Tests
- **Abnahmetest (`test/abnahme/`)**: dekodiert `assets/ui/bg_karte.png` direkt im Test (über `dart:ui`, ohne neue Pakete) und prüft: (a) Bildmaße entsprechen dem bisherigen Stand (Konstante aus dem heutigen PNG), (b) an den früheren Lückenstellen unterhalb der Kronen jetzt Stammfarbe, (c) an den Stamm-Oberenden innerhalb der Kronenflächen Kronenfarbe (Beleg für die Zeichenreihenfolge). Die Rolle Test legt die genauen Prüfpixel anhand der Kronenpositionen in `art.py` fest. Zusätzlich Golden des Schatzsuche-Screens mit geladenen Schriften (laut Abnahme-Anleitung).
- **Nachweis, kein Dauer-Test**: Pixelvergleich Neu-Export vs. git-Stand außerhalb der zwei Rechtecke.
- Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben — nie abschwächen.

### 8. Prüfbarkeit
- **AK1** [test]: Golden des Schatzsuche-Screens (Widget-Test ohne Gerät renderbar, Schriften geladen) plus Pixelprüfung an den Lückenstellen — in `flutter test test/abnahme` prüfbar. ✔
- **AK2** [test]: Pixelprüfung: Stammfarbe von y=446 bis 494 (x=200–222) bzw. y=866 bis 912 (x=610–630) unterhalb der Krone, Kronenfarbe an der Überlappung; Breite und Unterkante unverändert. ✔
- **AK3** [test]: der neue Test selbst; „schlägt mit altem Bild fehl" belegt Schritt 1 (Lauf mit dem Stand vor der Änderung). ✔
- **AK4** [schritt:flutter analyze]: läuft als Factory-Schritt. ✔
- **AK5** [schritt:flutter test]: läuft grün mit den neu erzeugten Goldens. ✔
Keine Prüfart fehlt, kein [manuell] nötig, nichts scheitert erst in der Abnahme.

### 9. Zuordnung zum Arbeitspaket
**AP1** (einziges Paket, Reihenfolge 1:1 aus der Spezifikation):
1. `test/abnahme/`: neuen Abnahmetest anlegen (muss mit aktuellem Stand fehlschlagen).
2. `docs/design/quellen/art.py`, `bg_karte`: Stamm-Pfade und Zeichenreihenfolge ändern.
3. `assets/ui/bg_karte.png` in gleicher Größe neu exportieren; Pixelvergleich mit git-Stand als Nachweis führen.
4. `flutter analyze` und `flutter test`.
5. Betroffene Goldens neu erzeugen und ansehen; `test/bild_pruefwerte.json` falls nötig aktualisieren.

### 10. Risiken
- **Kronenposition**: Falls die Kronen die neuen Stamm-Oberenden (y=446/866) nicht flächig überdecken, ragt ein Stamm oben aus der Krone. Vor dem Export Kronenkreise in `art.py` gegen die neuen Rechtecke prüfen; die AK2-Pixelprüfung (Kronenfarbe an der Überlappung) fängt den Fall sicher ab.
- **Weitere Goldens**: `bg_karte.png` könnte auch in Goldens außerhalb der Schatzsuche sichtbar sein; werden diese übersehen, bleibt `flutter test` an veralteten Goldens rot.
- **`bild_pruefwerte.json`**: Enthält die Datei Prüfwerte für die Lückenstellen, müssen sie auf das neue Verhalten angepasst werden — nur im nötigen Umfang, ohne Abschwächung.
- **Export-Determinismus**: Weicht der Neu-Export außerhalb der zwei Rechtecke ab, verletzt das Anforderung 5; der Pixelvergleich zeigt das sofort, dann Export mit unveränderter Umgebung wiederholen.
- **Prinzessinnen-Welt**: Laut Spezifikation nicht geprüft und eigenes Issue; dieser Entwurf deckt nur die vorhandene Karten-Grafik.
