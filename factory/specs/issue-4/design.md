## Entwurf – Rundenende: Sticker-Name passt zum Bild

### 1. Architektur
Der Name wird Attribut des Sticker-Motivs im Sticker-Katalog. Das Rundenende bezieht angezeigten Namen, Vorlesetext und Bild aus genau dem Motiv, das `StickerKatalog.stickerFuer(art, index, welt)` liefert – eine Datenquelle für alle drei Ausgaben, damit kann nichts mehr auseinanderlaufen. Die Zuordnung im Katalog (per `schluessel`-Map) statt im Screen folgt dem Issue („Zuordnung über schluessel, nicht über die Reihenfolge“) und hält den Screen darstellungsfrei. Ohne gewählte Welt bleibt der bisherige Spiel-Katalog-Name als Rückfallebene (A2). Keine neuen Pakete.

### 2. Module und Verzeichnisstruktur
- `lib/welten/sticker_katalog.dart`: `StickerMotiv` erhält `final String name`. Je Welt eine `const Map<String, String>` von `schluessel` → Anzeigename (15 Einträge), angewendet beim Aufbau der Motive; die Signatur von `stickerFuer` bleibt unverändert.
- `lib/ui/round_end/round_end_view_data.dart`: zentrale Stelle der Änderung. Ist `welt` gesetzt, stammt das Motiv aus `StickerKatalog.stickerFuer(art, index, welt)`; `name` = `motiv.name`, Vorlesetext = bisherige Vorlage mit `motiv.name` statt dem Katalog-Namen (A1), Asset unverändert vom Motiv (A4). Ohne Welt: bisheriger Katalog-Name und -Text (K3).
- `lib/ui/round_end/runden_ende_screen.dart`: nur Darstellung; liest Name/Text/Asset aus dem View-Data, keine eigene Zuordnungslogik. Falls nötig, Größen/Farben ausschließlich über `lib/app_theme.dart`.
- `test/abnahme/`: neue Abnahmetest-Datei (K1–K3) – entsteht zuerst und schlägt heute fehl.

### 3. Datenmodell und Zustand
`StickerMotiv { ... bestehende Felder ..., final String name }` – unveränderlich. Zuordnung über `schluessel`, Namen exakt die Wörter aus dem Issue:
- Prinzessinnen: Prinzessin, Kutsche, Glasschuh, Zauberspiegel, Fee, Froschkönig, Diadem, Schmuckkästchen, Schwan, Teeparty, Einhorn, Krone, Schloss, Zauberstab, Herz
- Fahrzeuge: Polizeiauto, Krankenwagen, Traktor, Müllauto, Flugzeug, Hubschrauber, Schiff, Motorrad, Kran, Lastwagen, Bagger, Feuerwehrauto, Rennauto, Zug, Rakete

Die exakte `schluessel`-Schreibweise übernimmt die Entwicklung aus dem Katalog; entscheidend ist die Paarung, nicht die Listenposition. Der Zustand am Rundenende ist unverändert: Das View-Data wird aus Spiel-Katalog und gewählter Welt abgeleitet; geändert wird nur, woher Name und Text kommen. Keine neuen Zustände.

### 4. Screens und Bedienung
Nur der Screen „Rundenende“ ändert sich – dort nur der Textinhalt des Sticker-Namens. Zweck, Elemente, Übergänge und Bedienung bleiben unverändert (Titel „Runde geschafft!“, Sticker-Zeile mit Bild und Name, Vorlesetext, Buttons). Zielgruppe Vorschulkinder bis 4. Klasse auf Tablets: Der Name steht einzeilig neben dem Bild, vollständig lesbar, keine Ellipse, kein Umbruch – die Vorlesefunktion und mitlesende Eltern brauchen das ganze Wort. Die neuen Namen sind kurze, bekannte Wörter (längster: „Schmuckkästchen“, 13 Zeichen) und damit kindgerecht. Animationen und Rückmeldung bleiben unverändert.

### 5. Gestaltung
Veränderlich ist nur der Text; Stil, Farben, Typografie und Bewegung bleiben, weil der Screen bis auf den Namen identisch bleibt. Entwurfsentscheidung für den Fall, dass ein Name nicht in die bestehende Sticker-Zeile passt: Schriftgröße der Namenszeile in `lib/app_theme.dart` so weit absenken, dass der längste Name bei 1280×800 logisch einzeilig ohne Überlauf passt; keine Ellipse, kein Umbruch, keine Layout-Umbauten. Schreibweise der Namen exakt wie im Issue.

### 6. Leistung
Keine Laufzeitänderung: Es kommen nur Zeichenketten-Konstanten und ein O(1)-Map-Lookup beim Motiv-Aufbau hinzu. Bildrate (60 fps auf Fire HD 10 / Lenovo M10 Plus), Startzeit und Speicher bleiben unverändert; kein neues Paket, keine zusätzliche I/O.

### 7. Tests
Abnahmetests (`test/abnahme/`, neue Datei):
- **K2:** Für beide Sticker-Arten (Schatz, Markt), beide Welten und alle 15 Indizes: `name` des Motivs aus `stickerFuer` ist der erwartete Name zum jeweiligen `schluessel` – Paarung statt Listenposition.
- **K1:** Für beide Welten und beide Arten rendert ein Widget-Test das Rundenende mit gesetzter Welt und prüft: angezeigter Sticker-Name == `name` des Motivs; Asset-Pfad des angezeigten Bildes == Asset-Pfad desselben Motivs; Vorlesetext enthält den Namen.
- **K3:** Ohne Welt bleiben Name und Vorlesetext beim Spiel-Katalog-Namen, kein Fehler.
- **Layout (unterstützt K5a):** Derselbe Widget-Test rendert die fünf längsten Namen (Schmuckkästchen, Feuerwehrauto, Zauberspiegel, Krankenwagen, Froschkönig) bei Tablet-Größe (`physicalSize 1920×1200`, `devicePixelRatio 1,5` → 1280×800 logisch) und verlangt keinen Layout-Überlauf – Flutter lässt Tests bei Overflow automatisch scheitern.

Screenshot-Tests: Goldens des Rundenendes (beide Welten, Schatz und Markt) mit `FontLoader` neu erzeugen; sie zeigen Bild und Namen im selben Bild.

### 8. Prüfbarkeit
- **K1 [test]:** per Widget-Test am Rundenende prüfbar (Name, Asset-Pfad, Vorlesetext aus einem Motiv) – gegeben.
- **K2 [test]:** rein am Katalog prüfbar – gegeben.
- **K3 [test]:** Widget-Test ohne Welt – gegeben.
- **K4 [schritt:flutter analyze, schritt:flutter test]:** läuft in der Factory; Goldens werden bei `flutter test` mitverglichen – gegeben.
- **K5 [manuell]:** neu erzeugte Goldens liegen vor und lassen sich sichten; angepasste bestehende Tests sind im Diff sichtbar – gegeben.

### 9. Zuordnung zu den Arbeitspaketen
**AP1** (einziges Paket) umfasst: neue Abnahmetest-Datei in `test/abnahme/` (zuerst, schlägt heute fehl), dann `lib/welten/sticker_katalog.dart`, `lib/ui/round_end/round_end_view_data.dart`, `lib/ui/round_end/runden_ende_screen.dart` – in der Reihenfolge des Issues: 1. Test, 2. Ändern, 3. `flutter analyze`/`flutter test`, 4. Goldens neu erzeugen und sichten. `lib/app_theme.dart` nur, falls die längsten Namen nicht in die Sticker-Zeile passen. Duell-Urkunden und ihre Tests bleiben unangetastet.

### 10. Risiken
- Die `schluessel`-Werte im Katalog weichen in der Schreibweise ab (z. B. Trennzeichen): ohne Belang, solange die Paarung stimmt; der K2-Test legt die Paarung fest, die Entwicklung übernimmt die Schreibweise aus dem Katalog.
- Ein längster Name passt bei Tablet-Größe nicht einzeilig: der Overflow-Test scheitert früh; Maßnahme über `lib/app_theme.dart` (A5), sonst nichts am Layout.
- Die Vorlage schreibt den Namen im Satz klein (z. B. „Neuer Sticker Lastwagen“): K1 prüft „enthält Namen“ und bleibt korrekt.
- Andere Stellen mit alten Katalog-Namen (z. B. Sammelübersicht) bleiben außerhalb des Umfangs – eigenes Issue lautoffenem Punkt der Spezifikation.
