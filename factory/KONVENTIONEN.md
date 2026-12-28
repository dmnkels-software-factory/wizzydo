# Wizzydo – Konventionen für Agenten

Verbindlich für Entwicklung, Review und Test. Bei Widerspruch zu älteren Entwürfen in Issues gilt diese Datei.

## Gestaltung (UI-Upgrade 2026-11)

Vorlage sind die Entwürfe in `docs/design/entwuerfe/` (800×1280, Hochformat). Jeder Screen wird möglichst pixelnah nachgebaut. Die Quellen (`docs/design/quellen/`) zeigen exakte Maße und Farben in `screens.css` und `build.py`.

Stil: helles, verzaubertes Bilderbuch. Weiche Verläufe, runde Formen, „Bonbon-Knöpfe“ mit farbigem Unterrand statt Material-Schatten.

### Design-Tokens (`lib/app_theme.dart`)

| Token | Wert | Verwendung |
| --- | --- | --- |
| ink | `#2A1E5C` | Text, Ziffern |
| ink2 | `#6B6394` | Nebentext |
| lila / lilaDunkel / lilaHell | `#7B5CFF` / `#5B3FE0` / `#EDE8FF` | Primär, aktive Navigation, Unterrand, Flächen |
| mint / mintDunkel | `#2FCB9F` / `#18A47E` | Haupt-Aktion („Weiter“, „Bezahlen“) |
| gelb / gelbDunkel | `#FFC93C` / `#E3A100` | Sterne, Hervorhebung des aktuellen Elements |
| koralle | `#FF6B6B` | Markise, Fortschritt Sticker |
| pink | `#FF6FA5` | Prinzessinnen-Welt |
| kartenRand | `#DCD5F7` | Unterrand weißer Karten |

- Schrift: Überschriften, Zahlen, Knöpfe **Fredoka** (500/600/700), Fließtext **Nunito** (600/700/800). Dateien in `assets/fonts/`, Lizenz OFL.
- Radien: Karte 32, große Karte 40–48, Knopf/Pille = halbe Höhe.
- Knopf: Höhe 96, Schrift Fredoka 700/34, Unterrand 8 dp in der dunklen Variante der Farbe. Varianten mint (Hauptaktion), lila, gelb, weiß.
- Karte: weiß, Radius 32, Unterrand 6 dp `kartenRand` plus weicher Schatten.
- Touch-Ziele mindestens 72 dp, Antworten (Kristalle/Blasen) 128–150 dp hoch.
- Zielgrößen: 800×1280 und 600×960. Nichts darf überlaufen; Abstände skalieren, Touch-Ziele nicht unter 72 dp.

### Grafiken (`assets/ui/`)

- Figuren: `wizzy.png` (Begleiterin, Eule mit Zauberhut), `wizzy_jubel.png`, `drache*.png` (Funki: normal/denkt/freut).
- Hintergründe 1600 px breit, `BoxFit.cover`, unten ausgerichtet: `bg_wiese` (Home, Puzzle, Buch, Rundenende), `bg_karte` (Schatzsuche), `bg_arena` (Duell, Ligen), `bg_markt` (Markt).
- Spielobjekte: `truhe`, `truhe_offen`, `kristall_{lila,mint,gelb,pink}`, `liga_{holz,bronze,silber,gold}`, `stern`, `stern_leer`, `flamme`, `muenze`, `markise`.
- Geld: eigenes Spielgeld (`muenze_e1/e2/c10/c20/c50`, `schein_5/10/20/50/100/200/500`, Quelle `docs/design/quellen/geld.py`) – kein Zeichnen per Painter. Nie Abbilder echter Euro-Scheine oder -Münzen, auch keine angelehnten (Architektur, EU-Flagge, Unterschrift, Landkarte): dafür gelten Regeln der EZB und der EU-Kommission. Beträge in Text und Ansage bleiben Euro und Cent. Einen 1000-€-Schein gibt es nicht.
- Sticker: `sticker_*.png` mit weißem Stanzrand. Puzzle-Buch: stern, herz, blume, krone, ballon. Prinzessinnen: einhorn, krone, schloss, zauberstab. Fahrzeuge: feuerwehr, rennauto, bagger, zug, rakete.
- Bilder nie verzerren (`BoxFit.contain`), `filterQuality: FilterQuality.medium`.

### Wiederkehrende Bausteine

- **Kopfleiste**: runder weißer Zurück-Knopf (72 dp) links, rechts Zähler-Pillen (Stern, Münze) und Lautsprecher-Knopf.
- **Wizzy-Sprechblase**: Wizzy links, weiße Blase mit Lautsprecher-Kreis rechts; Tippen wiederholt die Ansage.
- **Spruch-Band**: weiße Pille 132 dp hoch, Aufgabe in Fredoka 76, Lücke als gestricheltes lila Kästchen.
- **Untere Navigation**: weißes Paneel, oben gerundet; aktiver Reiter lila gefüllt mit Unterrand.
- **Rundenende**: ein gemeinsames Widget für alle Spiele (Sterne 1–3, XP, Münzen, neuer Sticker, „Nochmal“ / „Fertig“).

## Code

- Keine neuen Pakete für Grafik (kein flutter_svg); PNG-Assets.
- Farben, Radien, Schriften nur über `app_theme.dart`, keine Hex-Werte in Screens.
- Bestehende Keys und Tests bleiben stabil; Goldens werden nach dem Umbau neu erzeugt.
- Keine Bestrafungs-Mechanik: falsche Antworten wackeln freundlich orange, kein Rot, kein X.
- Kein stummes `catch`: Jeder catch/on-Block, der weiterläuft, meldet den Fehler mit Stacktrace (`meldeGefangenenFehler`, ein injizierter `fehlerMelder` oder eine `Fehlermeldebremse` aus `lib/fehlerberichte/fehler_melder.dart`); nur technischer Kontext (`FehlerMitKontext`), nie Texte oder Eingaben aus der Oberfläche. Ein bewusster Verzicht trägt `// kein-fehlerbericht: <Grund>` und steht in `docs/fehlerberichte.md` – geprüft vom Wachtest `test/fehlerberichte/catch_stellen_test.dart`.
