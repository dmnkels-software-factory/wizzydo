## Spezifikation – Rundenende: Sticker-Name passt zum Bild

### 1. Ziel
Am Rundenende soll der neue Sticker in beiden Welten mit Name, Vorlesetext und Bild dasselbe Motiv zeigen – statt „Glücks-Apfel“ neben einem Lastwagen. Dafür bekommt jedes Sticker-Motiv einen Namen je Schlüssel, und das Rundenende nimmt Anzeige und Vorlesetext aus dem Motiv der gewählten Welt.

### 2. Umfang
- `lib/welten/sticker_katalog.dart`: `StickerMotiv` erhält `final String name`; 15 Namen je Welt, zugeordnet über `schluessel`.
- `lib/ui/round_end/runden_ende_screen.dart` und `round_end_view_data.dart`: Bei gewählter Welt kommen Name und Vorlesetext aus `StickerKatalog.stickerFuer(art, index, welt)`; das Bild kommt bereits aus diesem Motiv.
- Neuer Abnahmetest in `test/abnahme/`, betroffene Goldens neu erzeugen, bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben.

**Nicht im Umfang:** Duell-Urkunden (bereits erledigt), der alte Spiel-Katalog selbst, die Sticker-Bilder, die Welt-Auswahl, Farben und Maße, neue Pakete, andere Stellen, die Sticker-Namen zeigen (z. B. eine Sammelübersicht, falls vorhanden).

### 3. Anforderungen
1. `StickerMotiv` in `lib/welten/sticker_katalog.dart` hat `final String name`. Die Signatur von `StickerKatalog.stickerFuer(art, index, welt)` bleibt unverändert; das zurückgegebene Motiv trägt künftig den Namen. → K2
2. Namen je Welt, jeweils dem Motiv mit passendem `schluessel` zugeordnet – nicht über die Position in dieser Liste:
   - Prinzessinnen: Prinzessin, Kutsche, Glasschuh, Zauberspiegel, Fee, Froschkönig, Diadem, Schmuckkästchen, Schwan, Teeparty, Einhorn, Krone, Schloss, Zauberstab, Herz
   - Fahrzeuge: Polizeiauto, Krankenwagen, Traktor, Müllauto, Flugzeug, Hubschrauber, Schiff, Motorrad, Kran, Lastwagen, Bagger, Feuerwehrauto, Rennauto, Zug, Rakete
   → K2
3. Ist eine Welt gewählt, kommen angezeigter Name und Vorlesetext am Rundenende aus dem Motiv von `StickerKatalog.stickerFuer(art, index, welt)`. Name, Vorlesetext und Bild bezeichnen damit dasselbe Motiv. → K1
4. Ist keine Welt gesetzt, bleibt das bisherige Verhalten unverändert: Name und Vorlesetext weiterhin aus dem Spiel-Katalog, kein Fehler. → K3
5. Titel „Runde geschafft!“, Layout, Farben und Maße bleiben unverändert; sollte eine Anpassung nötig sein, nur über `lib/app_theme.dart`. Keine neuen Pakete (Abhängigkeiten). → K4, K5
6. Die Duell-Urkunden werden nicht angefasst; ihre Tests laufen unverändert weiter. → K4
7. Reihenfolge: zuerst `factory/KONVENTIONEN.md` lesen, dann den heute fehlschlagenden Test in `test/abnahme/` schreiben, dann ändern, dann `flutter analyze` und `flutter test`, dann betroffene Goldens neu erzeugen und ansehen. → K4, K5
8. Bestehende Tests werden nur angepasst, wo sie das alte Verhalten (Katalog-Name am Rundenende) festschreiben – nie gelöscht oder abgeschwächt. → K5

### 4. Akzeptanzkriterien
- **K1** (bestätigt, präzisiert): Für Schatz und Markt zeigt das Rundenende in beiden Welten dasselbe Motiv: Der angezeigte Name ist `name` des Motivs aus `StickerKatalog.stickerFuer(art, index, welt)`, der Bild-Asset-Pfad ist der desselben Motivs, und der Vorlesetext enthält diesen Namen. [test]
- **K2**: In beiden Welten trägt jedes der 15 Motive den in Anforderung 2 genannten Namen, und zwar das Motiv mit dem passenden `schluessel` – nicht nach Position in der Namensliste. [test]
- **K3**: Rundenende ohne gewählte Welt: Name und Vorlesetext kommen weiterhin aus dem Spiel-Katalog, es gibt keinen Fehler. [test]
- **K4**: `flutter analyze` und `flutter test` laufen grün – einschließlich des neuen Abnahmetests, der Duell-Urkunden-Tests und der neu erzeugten Goldens. [schritt:flutter analyze, schritt:flutter test]
- **K5**: Von Hand gesichtet: (a) Die neu erzeugten Goldens des Rundenendes zeigen neben dem Bild denselben Motiv-Namen; Layout, Farben und Maße sind unverändert. (b) Angepasste bestehende Tests prüfen weiterhin dasselbe wie zuvor (nur mit Motiv-Namen statt Katalog-Namen); nichts ist gelöscht oder abgeschwächt. [manuell]

### 5. Annahmen
- **A1** Die Vorlage des Vorlesetexts bleibt; nur der Name darin wird durch den Motiv-Namen ersetzt. Grund: Das Issue verlangt nur, dass Name und Vorlesetext „aus dem Motiv“ kommen – eine neue Vorlage wäre erfunden.
- **A2** `welt` kann am Rundenende ungesetzt sein (das Issue sagt „Ist eine Welt gewählt“); ohne Welt bleibt der Katalog-Name als Rückfallebene.
- **A3** Die `schluessel`-Werte stehen bereits im Katalog und bezeichnen das Motiv eindeutig, sodass jeder Name eindeutig einem Schlüssel zugeordnet werden kann. Die Anzeigenamen sind exakt die Wörter aus dem Issue.
- **A4** Das Bild kommt bereits aus dem Motiv der gewählten Welt (Ursachenanalyse im Issue); die Asset-Logik bleibt unverändert.
- **A5** Die längsten neuen Namen passen in die bestehende Sticker-Zeile; Design prüft das auf den Zieltablets.
- **A6** „Keine neuen Pakete“ meint keine neuen Abhängigkeiten in der `pubspec.yaml`.

### 6. Offene Punkte (blockieren nicht)
- Zeigen auch andere Stellen (z. B. eine Sammelübersicht) Sticker-Namen aus dem alten Spiel-Katalog, ist das ein eigenes Issue.
- Nutzt Duell dasselbe Rundenende, muss der Name dort weiterhin stimmen; das deckt K4 über die bestehenden Tests ab. Eine zweite Änderung an den Urkunden gibt es nicht.

### 7. Arbeitspakete
**AP1 – Rundenende: Sticker-Name, Vorlesetext und Bild zeigen dasselbe Motiv**
- Ziel: Am Rundenende zeigt der neue Sticker in beiden Welten einen Namen, einen Vorlesetext und ein Bild, die alle dasselbe Motiv bezeichnen.
- Kriterien: K1–K5
- Braucht: keine
