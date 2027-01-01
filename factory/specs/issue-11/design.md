## Entwurf: Truhe-Öffnung und Edelsteinflug (Variante B)

Grundlage ist die Spezifikation vom 1.1.2027 mit AP1/AP2. Alle Anforderungen sind technisch festgelegt, der Entwurf entscheidet nur die offenen Umsetzungsdetails und kennzeichnet sie als **Entwurfsentscheidung**.

### 1. Architektur

Die Darstellung bleibt ein deklarativer Flutter-Widget-Baum ohne neue Pakete und ohne CustomPainter: Die fünf Assets werden als Ebenen mit `Transform` und `Opacity` gestapelt. Einzige Zeitquelle ist der Spiel-Loop der Welt (`welt.dart`); Wackeln, Öffnen, Flug, Flammen-Puls und Weiterrücken sind reine Funktionen der Ansichtswerte `offen`, `edelstein`, `r` und `puls`. Das ist durch die Spezifikation vorgegeben (Pause im Eltern-Bereich, kein eigener Timer/Controller) und macht alles mit `tester.pump` deterministisch prüfbar. Widgets bleiben zustandslos, der Zustand lebt ausschließlich in der Welt.

### 2. Module und Verzeichnisstruktur

| Stelle | Verantwortung |
| --- | --- |
| `assets/ui/` | fünf neue PNGs aus `docs/design/quellen/truhe/`, unverändert, Namen beibehalten |
| `lib/app_theme.dart` | `BilderbuchAssets`: fünf Konstanten; `BilderbuchMasse`: Dauern, Maße, Verhältnisse, Maßstab wie bisher |
| `lib/games/schatzsuche/welt.dart` | Spielzustand je Truhe (`offen`, `edelstein`, `puls`), Zeitverläufe in `update(dt)`, `aktualisieren` und Änderungsvergleich, Reduce-Motion-Abkürzung |
| `lib/ui/screens/treasure_hunt/schatz_karte.dart` | `_Truhe`: reines Darstellungs-Widget, Ebenen-Stapel, Wackeln, Größe über `SchatzSlots` |
| `fackel_pille.dart` | `brennend`, ValueKeys je Flamme, GlobalKey je Flamme, einmaliger Puls |
| `schatzsuche_screen.dart` | Overlay für den fliegenden Edelstein im Stack von `_inhalt`, Start-/Ziel-Messung, `brennend`-Übergabe, Konfetti-Zeitpunkt |
| `home_screen.dart` | unverändert, bleibt bei `truhe_offen.png` |
| `test/abnahme/truhe_oeffnen_abnahme_test.dart` | neu, die sieben Fälle aus dem Issue |

Datenfluss: Welt ändert Ansicht → `aktualisieren` meldet Änderung → Screen baut Karte, Pille und Overlay neu. Kein Widget hält eigenen Animationszustand.

### 3. Datenmodell und Zustand

Zentrale Signatur (Standalone-Felder, keine neuen Klassen nötig):

```dart
class SchatzKarteAnsicht {
  // bestehende Felder unverändert
  double offen;      // 0..1, Öffnungsfortschritt dieser Truhe
  double edelstein;  // 0..1, 1 = kein Flug (neu, AP2)
  double puls;       // 0..1, Fortschritt des Flammen-Pulses, 1 = inaktiv (neu, AP2, Entwurfsentscheidung)
}
```

- `offen` läuft weiter linear 0→1 über `truheOeffnenDauer` (800 ms). Bei abgeschalteten Animationen (`MediaQuery.disableAnimationsOf`) springt es sofort auf 1.
- `edelstein`: Initialwert 1. Beim Öffnen einer Truhe auf 0 gesetzt; die Bewegung startet erst, wenn `offen` dieser Truhe 1 ist, und dauert `edelsteinFlugDauer` (700 ms). Bei Ankunft (`edelstein` = 1) wird `puls` dieser Karte auf 0 gesetzt und läuft in 350 ms auf 1.
- Reduce Motion: `offen` und `edelstein` sofort 1, `puls` bleibt 1 (kein Puls, Annahme der Spezifikation), kein Flug.
- In `aktualisieren` und im dortigen Vergleich werden `offen`, `edelstein` und `puls` berücksichtigt, damit jeder Frame der Bewegung neu gezeichnet wird.
- Konfetti: **Entwurfsentscheidung** – der Übergang `offen` 0,4 wird als einmaliges Ereignis aus dem Welt-Update erkannt (alter Wert < 0,4, neuer ≥ 0,4) und nur dann `_konfetti.burst` ausgelöst; der Tip-Handler löst kein Konfetti mehr aus. So bleibt es Pause-sicher und wiederholbar.
- `brennend` leitet der Screen ab: solange `edelstein < 1` an der frisch geöffneten Truhe, `geoeffneteTruhen - 1`, sonst `geoeffneteTruhen`. Bei falscher Antwort bleibt `geoeffneteTruhen` unverändert, es gibt nichts Neues zu entzünden.

**Zeitachse ab richtiger Antwort** (alle Dauern aus `BilderbuchMasse`, Maße im Entwurf 800x1280):

| Zeit | Welt | Sichtbar |
| --- | --- | --- |
| 0–320 ms | `offen` 0→0,4 | Wackeln ±5° um die Mitte, nur `truhe.png` |
| 320 ms | `offen` = 0,4 | Konfetti (einmalig), Öffnen beginnt |
| 320–800 ms | `q` 0→1 | Strahlen auf Deckkraft 0,75; Deckel `scaleY` 0,12→1 mit `easeOutBack`; Schatz blendet ein und kommt von unten; Truhe 180→255 mit `easeOut`, Unterkante fix |
| 800 ms | `offen` = 1, `edelstein` = 0 | Flug startet, Start und Ziel werden gemessen |
| 800–1500 ms | `edelstein` 0→1 | Edelstein auf Bogen (+175 px seitlich), Breite 48→24; Flamme noch grau |
| 1500 ms | `edelstein` = 1 | Flamme brennt, Puls 1→1,5→1 in 350 ms |
| 0,4–0,9 des Weiterschaltens | `r` 0→-1 | Wizzy läuft los; Truhe schrumpft weich 255→200 und bleibt offen |
| 5 s | — | nächste Aufgabe; bei der letzten Truhe erscheint das Rundenende |

Der Flug endet bei 1,5 s, Wizzy startet erst bei 2 s – die Reihenfolge Ursache → Wirkung bleibt für Kinder ablesbar, und alles liegt innerhalb der 5 Sekunden.

### 4. Screens und Bedienung

Betroffen ist nur der Schatzsuche-Screen. Es kommen keine Bedienelemente hinzu, die Änderung ist rein visuelles Feedback auf eine richtige Antwort.

- **Zweck:** Fortschritt sichtbar machen – Truhe geht auf, Schatz kommt raus, ein Edelstein entzündet die nächste Flamme.
- **Elemente:** Karte mit Truhen (geschlossen, am Platz 0 beim Öffnen wachsend), Fackel-Pille oben mit brennenden und grauen Flammen, Wizzy, Konfetti, neu: der fliegende Edelstein als oberste Ebene in `IgnorePointer` (nur bei laufgendem Flug im Baum, Key `schatz-edelstein`).
- **Übergänge:** richtige Antwort → Wackeln → Aufklappen → Konfetti → Flug → Flamme brennt → Wizzy → nächste Aufgabe bzw. Rundenende. Falsche Antwort → Truhe bleibt zu, nichts fliegt, Flamme bleibt grau (bestehendes Feedback sonst unverändert). Karte rückt weiter → offene Truhe schrumpft weich und bleibt offen und voll.
- **Rückmeldung:** mehrstufig und unmittelbar; der Text „Super! Die Truhe ist offen!“ bleibt unverändert. Für Vorschulkinder bis 4. Klasse sind 800 ms Öffnen und 700 ms Flug deutlich wahrnehmbar, ohne die 5-Sekunden-Taktung zu gefährden.
- **Reduce Motion:** Endzustand sofort, keine Bewegung, kein Flug, Flamme brennt sofort – konsistent mit `MediaQuery.disableAnimationsOf`.
- **Bedienflächen:** unverändert groß wie bisher; die Truhe wächst im Entwurf von 180 auf 255 Breite (Fire HD 10 im Hochformat: Maßstab 1,5, also rund 383 px von 1200 px Breite) – gut sichtbar, aber unter Wahrung des Platzes oben (Prüfung 7a).

### 5. Gestaltung

- **Stil und Farben:** unveränderter Bilderbuch-Stil des Themes; die fünf Assets bringen die Farbwelt (Holz, Gold, Schatz, Edelstein) mit. Keine neuen Farb- oder Schriftkonstanten, Texte und Klänge bleiben wie sie sind.
- **Typografie:** unverändert.
- **Bewegung:** Wackeln mit `sin(offen / 0,4 * 4 * pi) * 5` Grad um die Mitte (zwei Schwingungen in 320 ms). Deckel mit `Curves.easeOutBack.transform(q)` – überschwingt kurz rund 10 %, wirkt verspielt wie ein Nachfedern beim Aufklappen. Schatz mit `Curves.easeOut` von unten (Versatz 0,13 × Truhenbreite). Strahlen linear auf Deckkraft 0,75. Flug mit `Curves.easeInOut`, Bogen `sin(e * pi) * 175` px seitlich, Breite 48→24. Flamme pulsiert einmal 1→1,5→1 in 350 ms. Alle Kurven weich, kein Flackern, keine schnellen Wiederholungen – passend für Vorschulkinder auf Tablets.
- **Lage der Ebenen 2–4** (bei Truhenbreite `b`): Breite `b * 160 / 140`, Höhe `b * 168 / 140`, gegenüber der linken oberen Ecke von `truhe.png` um `b * 10 / 140` nach links und `b * 34 / 140` nach oben; der Stapel nutzt `clipBehavior: Clip.none`, damit der Boden genau auf derselben Stelle steht.
- **Glühen:** **Entwurfsentscheidung** – die bisherige Bedingung bleibt, Glühen nur bei vollständig geschlossener Truhe (`offen == 0`); ab dem Wackeln kein Glühen mehr.

### 6. Leistung

Budget auf der schwächsten Zielhardware (Fire HD 10): während Öffnung und Flug mindestens 30 fps, Ziel 60; Startzeit unverändert (die neuen Assets werden wie alle Bilder erst beim ersten Verwenden dekodiert); Bild-Cache zusätzlich unter 3 MB.

Einhaltung:
- Truhen-Ebenen in fester Dekodiergröße laden (Maximum `truheOffenGross` mal Maßstab, Strahlen 1,7×; **Entwurfsentscheidung**) – während Wachstum und Schrumpfen wird nur skaliert, nie neu dekodiert.
- Alle Bewegungen außer der Truhenbreite laufen über `Transform`/`Opacity` (nur Repaint, kein Layout). Der Edelstein liegt in einem `IgnorePointer`, das den Stack füllt, und wird über `Transform.translate`/`Transform.scale` bewegt (**Entwurfsentscheidung**: kein wechselndes `Positioned`, damit kein Layout pro Frame entsteht und `tester.getRect` den transformierten Rahmen liefert).
- `Clip.none` statt Shader-basiertem Beschneiden, keine Schatten- oder Blur-Filter pro Frame.
- Flammen-Puls ebenfalls über `Transform.scale`.

### 7. Tests

- **Unit-Tests:** Konstanten in `BilderbuchMasse` (800 ms, 255, 700 ms, 48, 24, 0,4, 0,9) in `test/ui/theme_bilderbuch_test.dart`; Welt-Logik ohne Widgets: `offen`-Verlauf 0→1 in 800 ms, `edelstein` bleibt 1 bis `offen` = 1 und läuft dann in 700 ms, `puls`-Verlauf, Reduce-Motion-Abkürzung, Änderungsvergleich in `aktualisieren` erkennt `edelstein`-Änderungen. Die Logiktests stehen in `truhe_oeffnen_abnahme_test.dart`, da die Welt dort ohnehin gebraucht wird.
- **Widget-Tests (`test/ui`):** `_Truhe` je Phase – bei `offen` 0,2 nur `truhe.png` mit Rotations-Transform; bei `offen` 0,7 alle vier Ebenen in der Reihenfolge Strahlen, Deckel, Schatz, Körper, Deckel-Scale und Deckkraft-Werte, Unterkante bei wachsender Breite konstant; `FackelPille(brennend: n)` zeigt genau `n` brennende Flammen, Keys `schatz-fackel-<index>` vorhanden, Puls-Skalierung; Bestehende `schatzsuche_bilderbuch_test.dart` und `theme_bilderbuch_test.dart` nur anpassen, wo sie 450 ms und `truhe_offen.png` in der Karte festschreiben.
- **Abnahmetests (`test/abnahme/truhe_oeffnen_abnahme_test.dart`):** die sieben Fälle aus dem Issue mit `pump`-Zeiten (1000/1200/1600/2000 ms), Reduce Motion über `MediaQuery(disableAnimations: true)`, Pause über den Eltern-Bereich, drei Größen über `tester.view.physicalSize`/`devicePixelRatio`.
- **Goldens:** Momentaufnahmen bei 200 ms (Wackeln), 1000 ms (offen), 1200 ms (Flug), 1600 ms (Flamme brennt) in `build/abnahme-bilder/`, Schriften per `FontLoader` laden; außerdem alle durch die Änderung betroffenen bestehenden Goldens (AP5-Test, Bilderbuch-Tests) neu erzeugen und ansehen.

### 8. Prüfbarkeit der Akzeptanzkriterien

Alle Kriterien sind [test] und mit `flutter test test/abnahme` in diesem Entwurf prüfbar; kein Kriterium braucht ein Gerät oder `manuell`.

| Kriterium | Prüfart | Prüfung im Entwurf |
| --- | --- | --- |
| 1 Wackeln, Deckel klappt auf, Schatz sichtbar | test | nach 100 ms Rotations-Transform und nur `truhe.png`; nach 1000 ms `truhe_deckel_offen.png` und `truhe_schatz.png` im Baum, Deckel-Scale ≈ 1; zusätzlich Golden |
| 2 Edelstein fliegt, Flamme brennt erst bei Ankunft (1,5 s) | test | nach 1200 ms `schatz-edelstein` im Baum, neue Flamme grau (`brennend` = `geoeffneteTruhen - 1`); nach 1600 ms Key weg, Flamme brennt |
| 3a falsche Antwort: Truhe bleibt zu | test | nach 2 s keine der vier Ebenen im Baum |
| 3b falsche Antwort: nichts fliegt, keine Flamme neu | test | nach 2 s kein `schatz-edelstein`, `brennend` unverändert |
| 4 Truhe bleibt offen und voll beim Weiterrücken | test | nach dem Weiterschalten weiterhin Deckel und Schatz im Baum, Deckkraft 1, Breite Richtung 200 |
| 5a Reduce Motion: Truhe sofort offen | test | ab dem ersten Pump `offen` = 1, Ebenen im Baum, nie ein Wackel-Transform |
| 5b Reduce Motion: Flamme sofort, ohne Flug | test | `brennend` = `geoeffneteTruhen` ab dem ersten Frame, `schatz-edelstein` nie im Baum |
| 6 innerhalb 5 s, auch letzte Truhe | test | letzte Truhe: Flug endet bei 1500 ms, Rundenende erscheint danach innerhalb von `wechselDauer` |
| 7a kein Overflow, keine Überdeckung Kopfleiste/Wizzy | test | drei Größen: Overflow lässt den Widget-Test fehlschlagen; `tester.getRect` der offenen Truhe gegen Kopfleiste und Wizzy |
| 7b kein Overflow während des Flugs | test | dieselbe Prüfung bei 1200 ms, zusätzlich Edelstein-Rahmen gegen Kopfleiste und Wizzy |

Hinweis für die Umsetzung: Kriterium 6 setzt voraus, dass das Rundenende erst nach `edelstein` = 1 ausgelöst wird (siehe AP2) – bei Reduce Motion ist das deckungsgleich sofort erfüllt.

### 9. Zuordnung zu den Arbeitspaketen

**AP1 – Truhe wackelt und klappt sichtbar auf** (Kriterien 1, 3a, 4, 5a, 7a; Anforderungen 1–8, 10, 14 nur `offen`, 15, 16)
- `assets/ui/`: fünf PNGs aus `docs/design/quellen/truhe/` kopieren
- `lib/app_theme.dart`: fünf Konstanten in `BilderbuchAssets`; `truheOeffnenDauer` 450→800 ms, neu `truheOffenGross = 255`
- `schatz_karte.dart`: `_Truhe` neu aufbauen (Wackeln, Ebenen-Stapel mit `Clip.none`, Größe über `SchatzSlots.breite` an Platz 0, Unterkante fix, Glühen nur bei `offen == 0`)
- Konfetti-Zeitpunkt (Anforderung 10): Auslöser vom Tip-Handler an den `offen`-0,4-Übergang verschieben
- `welt.dart`: Reduce Motion setzt `offen` sofort 1 (Teil von Anforderung 14)
- Tests: `truhe_oeffnen_abnahme_test.dart` neu mit den Fällen 1, 3, 5a, 7a; `ap5_schatzsuche_abnahme_test.dart`, `test/ui/schatzsuche_bilderbuch_test.dart`, `test/ui/theme_bilderbuch_test.dart` anpassen; betroffene Goldens neu
- Reihenfolge je Paket: erst Tests, die heute fehlschlagen, dann ändern, dann `flutter analyze` und `flutter test`, zuletzt Goldens neu erzeugen und ansehen

**AP2 – Edelstein fliegt zur nächsten Flamme und entzündet sie** (Kriterien 2, 3b, 5b, 6, 7b; Anforderungen 9, 11–15)
- `lib/app_theme.dart`: neu `edelsteinFlugDauer = 700 ms`, `edelsteinStart = 48`, `edelsteinZiel = 24`; `wizzyLaufVon` 0,1→0,4, `wizzyLaufBis` 0,7→0,9
- `welt.dart`: Feld `edelstein` (und `puls`), Start bei `offen` = 1, Dauer 700 ms, Aufnahme in `aktualisieren` und Vergleich, Reduce Motion auch für `edelstein` sofort 1; **Entwurfsentscheidung:** Auslöser Rundenende von `offen` = 1 auf `edelstein` = 1 umhängen
- `fackel_pille.dart`: Parameter `brennend`, ValueKeys `schatz-fackel-<index>`, GlobalKey je Flamme (**Entwurfsentscheidung:** Liste, weil der Zielindex erst zur Laufzeit feststeht), einmaliger Puls über das `puls`-Feld
- `schatzsuche_screen.dart`: Edelstein-Overlay im Stack von `_inhalt` in `IgnorePointer`, nur bei laufendem Flug im Baum; Startpunkt Mitte der offenen Truhe etwas oberhalb, Ziel Mitte der neuen Flamme per `GlobalKey`/`RenderBox.localToGlobal`, in den Stack umgerechnet (**Entwurfsentscheidung:** beide Punkte einmalig beim Flugstart messen, der Edelstein löst sich beim Weiterrücken von der Truhe); Bahn und Breite wie in Abschnitt 5
- Tests: Fälle 2, 3b, 4, 5b, 6, 7b in `truhe_oeffnen_abnahme_test.dart` ergänzen; Goldens für Flug und brennende Flamme

### 10. Risiken

- **Platz oben:** Die Truhe wächst auf 255, der Platz oben ist auf 200 ausgelegt. Bei 411x891 könnte die gewachsene Truhe Richtung Kopfleiste reichen; Fall 7a prüft genau das. Falls es scheitert, ist `truheOffenGross` in `lib/app_theme.dart` der einzige Drehpunkt.
- **Überschwingen des Deckels:** `easeOutBack` skaliert kurz über 1 hinaus, der Deckel ragt damit über die Ebene – gewollt, braucht verlässlich `Clip.none` an allen Stellen im Stapel.
- **Zielmessung:** Die neue Flamme muss beim Flugstart bereits im Baum sein (graue Fassung). Falls die Pille Flammen erst beim Brennen einblendet, muss das an der Pille geändert werden; Prüfpunkt für Entwicklung, sonst fliegt der Edelstein ins Leere.
- **GlobalKeys im Listenkontext:** Die Flammen-Keys dürfen nicht zwischen Builds die Identität wechseln; Keys stabil im Screen-State halten.
- **Breite Golden-Änderungen:** Durch die längere Öffnung und die neuen Bilder ändern sich viele bestehende Goldens; alle müssen neu erzeugt und angesehen werden, sonst scheitert der Abnahme-Lauf am ui_vergleich.
- **Alte Tests:** Festgeschriebene 450 ms und `truhe_offen.png` in der Karte nur anpassen, nie abschwächen – sonst verliert die Abnahme Substanz.
- **Wahrnehmung auf dem Gerät:** Tempo und Edelsteingröße auf Fire HD 10 / Lenovo M10 Plus bleiben wie in der Spezifikation offener Punkt für den Owner-Gerätetest; kein Akzeptanzkriterium, keine Automatik nötig.
