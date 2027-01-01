## Spezifikation – Schatzkarte: Stämme reichen in die Kronen

### 1. Ziel
Auf der Schatzkarte schweben die Baumkronen mit sichtbarer Lücke neben ihren Stämmen. Beide Stämme werden nach oben bis in die Kronen verlängert und vor den Kronen geichnet, sodass jeder Stamm sichtbar in seine Krone reicht — außer diesen beiden Stellen ändert sich nichts am Bild.

### 2. Umfang
- `docs/design/quellen/art.py`, Funktion `bg_karte`: Beide Stamm-Pfade beginnen oben bei y=446 (Höhe 48) bzw. y=866 (Höhe 46); Stämme werden vor den Kronen gezeichnet.
- `assets/ui/bg_karte.png`: Neu-Export in gleicher Bildgröße, sonst unverändert.
- Neuer Abnahmetest in `test/abnahme/`, der mit dem alten Bild fehlschlägt; betroffene Goldens der Schatzsuche neu erzeugen; `test/bild_pruefwerte.json` falls nötig aktualisieren.

**Nicht im Umfang:** andere Stellen des Bildes, weitere Assets oder Screens, Änderungen am App-Code (auch an `lib/app_theme.dart`), neue Pakete, eine welt-spezifische Karten-Variante, Versionssprung und Signatur (übernimmt die Factory).

### 3. Anforderungen
1. Vorher `factory/KONVENTIONEN.md` lesen; nur die genannten Stellen ändern; keine neuen Pakete; Farben und Maße im App-Code nur über `lib/app_theme.dart` — wird hier nicht gebraucht, weil kein App-Code geändert wird.
2. Reihenfolge einhalten: (1) Test in `test/abnahme/`, der mit dem aktuellen Stand fehlschlägt; (2) Änderung; (3) `flutter analyze` und `flutter test`; (4) betroffene Goldens neu erzeugen und ansehen, `test/bild_pruefwerte.json` aktualisieren, falls ein Test es verlangt.
3. In `bg_karte` beginnen beide Stämme oben bei y=446 (Höhe 48) bzw. y=866 (Höhe 46); untere Enden (y=494 bzw. y=912) und Breiten (22 bzw. 20) bleiben unverändert.
4. Die Stämme werden vor den Kronen gezeichnet; die Kronen überdecken die Stamm-Oberenden.
5. Das PNG wird in gleicher Größe wie bisher neu exportiert und ist außerhalb der beiden verlängerten Stammflächen (x=200–222, y=446–470 und x=610–630, y=866–890) pixelidentisch zum bisherigen Bild; Nachweis per Pixelvergleich mit dem Stand aus git.
6. Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben — nie abschwächen.
7. Nach dem Paket läuft die App unverändert weiter; alle bestehenden Tests bleiben mit den neu erzeugten Goldens grün.

### 4. Akzeptanzkriterien
- **AK1** – „Jeder Stamm reicht sichtbar in seine Krone“ (Owner-Kriterium): Auf der Schatzkarte der laufenden App stehen beide Bäume mit Stamm und Krone verbunden; zwischen Krone und Stamm ist keine Lücke mehr. [test]
- **AK2** – Die Stämme beginnen oben bei y=446 (Höhe 48) bzw. y=866 (Höhe 46), unten und in der Breite unverändert; wo Stamm und Krone überlappen, ist die Krone zu sehen. [test]
- **AK3** – Ein Abnahmetest in `test/abnahme/` prüft AK1 und AK2 direkt an `assets/ui/bg_karte.png` (Pixelprüfung, gleiche Bildmaße wie bisher) und schlägt mit dem Bildstand vor der Änderung fehl. [test]
- **AK4** – `flutter analyze` läuft ohne Befunde. [schritt:flutter analyze]
- **AK5** – `flutter test` läuft grün — mit den neu erzeugten Goldens der Schatzsuche und, falls ein Test es verlangt, aktualisiertem `test/bild_pruefwerte.json`. [schritt:flutter test]

### 5. Annahmen
- **Testmechanik (AK3):** „Heute fehlschlagen“ geht nur mit einer Prüfung, die das PNG direkt misst (frühere Lückenstellen, neue Stammoberkanten, Bildmaße); ein Golden entsteht immer aus dem aktuellen Bild und kann deshalb nicht der Test sein, der vor der Änderung rot ist. Die Rolle Test legt die Prüfpixel anhand der Kronenpositionen in `art.py` fest.
- **Koordinaten:** „oben beginnen bei y=446 (Höhe 48)“ heißt Stamm 1 künftig von y=446 bis y=494 (bisher 470–494), Stamm 2 von y=866 bis y=912 (bisher 890–912) — beide wachsen um 24 px nach oben; die Werte sind so gewählt, dass die Stammoberkanten in den Kronen liegen.
- **Export:** `art.py` exportiert deterministisch; ohne weitere Änderungen reproduziert der Neu-Export das bisherige Bild außerhalb der Stammverlängerungen.
- **Karte:** `assets/ui/bg_karte.png` ist die einzige Karten-Grafik der Schatzsuche (Bericht: Fahrzeug-Welt); die Korrektur wirkt überall, wo das Bild eingesetzt ist.
- **Werkzeug:** Das Editieren von `art.py` (Python) ist vom Owner vorgegeben und Teil des bestehenden Design-Quell-Workflows unter `docs/design/quellen`; am App-Stack (Dart/Flutter) ändert sich nichts.

### 6. Offene Punkte
- Falls die Prinzessinnen-Welt eine eigene Kartengrafik verwendet, wäre deren Korrektur ein eigenes Issue; das ist nicht geprüft und blockiert dieses Paket nicht.

### 7. Arbeitspakete
**AP1 – Schatzkarte: Stämme reichen in die Kronen**
- Ziel: Auf der Schatzkarte sind beide Baumstämme sichtbar mit ihren Kronen verbunden, ohne Lücke.
- Kriterien: AK1–AK5
- Braucht: keine
