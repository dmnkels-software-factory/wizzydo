## 1. Ziel
Der Vergleichs-Auftrag im Mathe-Markt zeigt heute zwei Fragen („Welcher Stapel hat mehr Äpfel? Wie viele mehr?“), bietet aber nur die Antworten auf die zweite. Künftig wählt das Kind zuerst den größeren Stapel und bekommt erst danach die Zahl-Antworten.

## 2. Umfang
- Zweistufiger Ablauf für Aufträge der Art `MarktAuftragArt.vergleich`: Schritt 1 Stapelwahl, Schritt 2 Zahlenwahl
- Antippbare Stapel mit Touch-Ziel mindestens 72 dp
- Fehlerklang bei falschem Stapel, ohne Eintrag in den Lernstand
- Zählung des Auftrags genau einmal pro Runde
- Abnahmetest in `test/abnahme/`, `flutter analyze`/`flutter test` grün, betroffene Goldens neu erzeugt und angesehen

**Nicht im Umfang:** neue Waren oder Szenarien, Änderungen an anderen Auftragsarten, neue Spiele oder Bildschirme, neue Pakete (Dependencies), Änderungen außerhalb von `lib/games/markt/szenarien.dart`, `stand_screen.dart`, `runde.dart` und `lib/app_theme.dart`, neue Sounds, Design-Überarbeitung, Rückkehr von Schritt 2 zu Schritt 1.

## 3. Anforderungen
1. Bei einem Auftrag der Art `MarktAuftragArt.vergleich` startet der Bildschirm in Schritt 1 mit dem Text „Welcher Stapel hat mehr Äpfel?“; die Antwortblasen sind nicht sichtbar.
2. In Schritt 1 sind beide Stapel antippbar; jede Tap-Fläche ist mindestens 72×72 dp groß.
3. Ein Tipp auf den kleineren Stapel spielt den bestehenden Fehlerklang, lässt Text und Anzeige unverändert in Schritt 1 und erzeugt keinen Eintrag im Lernstand.
4. Ein Tipp auf den größeren Stapel wechselt zu Schritt 2: Text „Wie viele mehr?“, die Antwortblasen erscheinen.
5. Ab Schritt 2 gilt das bisherige Verhalten unverändert: richtige Zahl schließt den Auftrag ab (Erfolg, Belohnung wie bisher), falsche Zahl spielt den Fehlerklang wie bisher.
6. Die Runde zählt den Auftrag genau einmal; die Stapelwahl ist kein eigener Auftrag und erzeugt keinen Lernstand-Eintrag.
7. Geändert wird nur in `lib/games/markt/szenarien.dart` (bei `MarktAuftragArt.vergleich`), `lib/games/markt/stand_screen.dart` und `lib/games/markt/runde.dart`; Farben und Maße ausschließlich über `lib/app_theme.dart`; keine neuen Pakete.
8. Reihenfolge: zuerst ein Abnahmetest in `test/abnahme/`, der mit dem heutigen Stand fehlschlägt; dann die Änderung; dann `flutter analyze` und `flutter test`; zum Schluss betroffene Goldens neu erzeugen und ansehen. Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben – nie abschwächen.

## 4. Akzeptanzkriterien
1. [AK1] Öffnet das Kind einen Vergleichs-Auftrag, sieht es den Text „Welcher Stapel hat mehr Äpfel?“, zwei Stapel und keine Antwortblasen; beide Stapel lassen sich antippen, jede Tap-Fläche ist mindestens 72×72 dp groß. [test]
2. [AK2] Ein Tipp auf den kleineren Stapel spielt den Fehlerklang; der Bildschirm bleibt in Schritt 1 (Text unverändert, weiterhin keine Antwortblasen); der Lernstand verzeichnet keinen Fehlversuch. [test]
3. [AK3] Ein Tipp auf den größeren Stapel wechselt den Text zu „Wie viele mehr?“ und zeigt die Antwortblasen; die Zahl-Auswahl funktioniert wie bisher (richtige Zahl schließt den Auftrag ab, falsche Zahl spielt den Fehlerklang). [test]
4. [AK4] Durchläuft das Kind beide Schritte – auch nach einem oder mehreren falschen Stapeln –, zählt die Runde den Auftrag genau einmal. [test]
5. [AK5] `flutter analyze`, `flutter test` und `flutter test test/abnahme` laufen grün; die Abnahmetests spielen beide Schritte durch, und die betroffenen Goldens sind auf den neuen Stand gebracht. [schritt:flutter analyze, schritt:flutter test, schritt:flutter test test/abnahme]

## 5. Annahmen
- Der Fragetext wird mit dem Warennamen des Auftrags gebildet („… mehr Äpfel?“); andere Waren bekommen analog ihren Namen. (Begründung: Das Issue nennt nur Äpfel, die Szenarien liegen in `szenarien.dart` – eine harte Kodierung „Äpfel“ wäre bei anderer Ware falsch.)
- Die 72-dp-Tap-Fläche wird über eine unsichtbare Polsterfläche um die Stapelgrafik sichergestellt (Maß als Token in `app_theme.dart`), damit auch kleine Stapel wie 3 Äpfel groß genug sind; am sichtbaren Layout ändert sich nichts. (Begründung: kleine Stapel allein erreichen 72 dp sonst nicht.)
- Fehlversuche in Schritt 1 sind unbeschränkt wiederholbar und verbrauchen keinen Versuch. (Begründung: Das Issue verlangt nur „zählt nicht in den Lernstand“.)
- Der Fehlerklang ist der bereits vorhandene Klang des Spiels; es kommt kein neuer Sound hinzu. (Begründung: „keine neuen Pakete“, nichts anderes gefordert.)
- Die genannten Dateien `stand_screen.dart` und `runde.dart` liegen unter `lib/games/markt/`. (Begründung: Der Owner nennt sie im Kontext von `lib/games/markt/szenarien.dart`.)

## 6. Offene Punkte (blockieren die Umsetzung nicht)
- Ob Schritt 1 zusätzlich eine kurze visuelle Rückmeldung (z. B. Wackeln des getippten Stapels) bekommen soll, ist nicht entschieden und nicht Teil dieses Auftrags.
- Welche Golden-Dateien den Vergleichs-Auftrag abdecken, ermittelt die Entwicklung im Lauf.

## 7. Arbeitspakete
**AP1 – Vergleich: erst Stapel wählen, dann die Zahl**
- Ziel: Der Vergleichs-Auftrag läuft zweistufig – erst Stapelwahl mit Fehlerklang bei falschem Stapel, dann die bisherige Zahlenwahl – und zählt in der Runde genau einmal.
- Kriterien: AK1, AK2, AK3, AK4, AK5
- braucht: keine
