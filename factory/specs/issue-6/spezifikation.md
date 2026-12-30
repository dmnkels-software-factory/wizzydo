**Spezifikation – Mathe-Markt: Knopf-Texte und Fortschritt**

**1. Ziel**
Im Mathe-Markt zeigen die Knöpfe künftig, was sie bedeuten: Bei Verkäufer-Aufgaben wie „Wie viel Wechselgeld bekomme ich?“ steht auf dem grünen Knopf „Fertig“, bei allen anderen Aufgaben „Bezahlen“, und der irreführende „Zurück“-Knopf verschwindet. Zusätzlich sieht das Kind in der Kopfleiste eine Pille „Kunde x von n“ und weiß immer, der wievielte Kunde der Runde dran ist.

**2. Umfang**
Umfang:
- `lib/ui/screens/market/markt_keys.dart` und `lib/games/markt/stand_screen.dart`: Knopf-Text je Auftragsart, Wegfall von „Zurück“ (Key bleibt), Pille „Kunde x von n“ in der Kopfleiste
- Farben und Maße der Pille ausschließlich über `lib/app_theme.dart`
- Neue Abnahmetests in `test/abnahme/`, Anpassung betroffener Bestandstests, Neu-Erzeugung und Sichtung betroffener Goldens

Nicht im Umfang:
- Neue Pakete oder Abhängigkeiten; andere Spiele, Screens oder Knöpfe
- Änderungen an der Spiel-Logik (Auftragsfolge, Auftragszahl, Bewertung, Geld-Handling) und am Rundenende
- Ein Ersatz für die entfallende „Zurück“-Funktion
- Layout-Überarbeitung der Kopfleiste über das für die Pille nötige Maß hinaus

**3. Anforderungen**
1. `MarktTexte.zuruecklegen` wird entfernt; der zugehörige Key in `markt_keys.dart` bleibt unverändert (Name und Wert).
2. Der grüne Knopf zeigt bei `MarktAuftragArt.verkaeufer` „Fertig“, bei allen anderen Auftragsarten „Bezahlen“.
3. Die Kopfleiste des Marktstands enthält eine Pille „Kunde x von n“; n ist `auftraegeZahl` der laufenden Runde, x die Nummer des aktuellen Auftrags, bei Rundenbeginn „Kunde 1 von n“.
4. Nach jedem abgeschlossenen Auftrag steigt x um 1; nach dem letzten Auftrag verhält sich die Runde wie bisher.
5. Farben und Maße der Pille kommen ausschließlich aus `lib/app_theme.dart`; keine hartkodierten Werte in `stand_screen.dart`.
6. Bei 600x960 gibt es keinen Layout-Überlauf, auch mit der Pille in der Kopfleiste.
7. Je Arbeitspaket in dieser Reihenfolge: neuer Abnahmetest in `test/abnahme/`, der mit dem alten Stand fehlschlägt → Änderung → `flutter analyze` und `flutter test` → betroffene Goldens neu erzeugen und ansehen. Bestehende Tests nur anpassen, wo sie das alte Verhalten festschreiben; nie abschwächen.
8. Produktionscode wird nur in den zwei genannten Dateien geändert; vorher `factory/KONVENTIONEN.md` lesen.

**4. Akzeptanzkriterien**
1. Bei `MarktAuftragArt.verkaeufer` (z. B. Aufgabe „Wie viel Wechselgeld bekomme ich?“) zeigt der grüne Knopf „Fertig“, bei allen anderen Auftragsarten „Bezahlen“. [test]
2. Der Knopf „Zurück“ (`MarktTexte.zuruecklegen`) ist weg; der zugehörige Key in `markt_keys.dart` bleibt unverändert. [test]
3. Die Knopf-Texte je Auftragsart sind durch neue Abnahmetests in `test/abnahme/` abgedeckt; `flutter analyze` und `flutter test` laufen grün; die betroffenen Goldens sind neu erzeugt. [schritt:flutter analyze, schritt:flutter test]
4. Die Kopfleiste zeigt eine Pille „Kunde x von n“ mit n = `auftraegeZahl` der Runde; zu Rundenbeginn „Kunde 1 von n“. [test]
5. x steigt nach jedem abgeschlossenen Auftrag (nach dem ersten „Kunde 2 von n“). [test]
6. Bei 600x960 gibt es keinen Layout-Überlauf. [test]
7. Steigender Zähler und kein Überlauf bei 600x960 sind durch neue Abnahmetests in `test/abnahme/` abgedeckt; `flutter analyze` und `flutter test` laufen grün; die betroffenen Goldens sind neu erzeugt; bestehende Tests nur angepasst, wo sie das alte Verhalten festschreiben. [schritt:flutter analyze, schritt:flutter test]

**5. Annahmen**
- Auftragsart und Auftragsnummer sind in Tests über die bestehende Spiel-Logik steuerbar, ohne Produktionscode außerhalb der genannten Dateien zu ändern. Falls das nicht geht, wählt Entwicklung den kleinsten Eingriff und meldet ihn im Bericht.
- „Abgeschlossen“ heißt: Auftrag mit richtigem Betrag abgeschlossen; die Pille wechselt mit dem nächsten Kunden.
- n ist generisch die Auftragszahl der Runde (Issue-Beispiel: 5); an der Rundenkonfiguration ändert dieses Issue nichts.
- 600x960 ist die logische Prüfgröße (Breite x Höhe), gesetzt über `tester.view.physicalSize` und `devicePixelRatio`.
- Das Aussehen der Pille (Farbe, Abstand, Schrift) legt der Entwurf fest und begründet die Wahl.
- Das „Ansehen“ der neu erzeugten Goldens ist Schritt der Entwicklung; automatisch geprüft wird der grüne Testlauf mit den neu erzeugten Goldens, visuell prüft die Factory die Bildschirmfotos.

**6. Offene Punkte** (blockieren die Umsetzung nicht)
- Ob das Kind falsch gelegtes Geld nach dem Wegfall von „Zurück“ noch anderweitig zurücknehmen kann, ist nicht Teil dieses Issues (vom Owner so festgelegt). Falls es keine andere Korrekturmöglichkeit gibt, empfiehlt sich ein Folge-Issue.
- Falls Runden mit zehn oder mehr Aufträgen konfigurierbar sind, sollte der Überlauf-Test auch zweistellige Werte prüfen (z. B. „Kunde 12 von 15“).

**7. Arbeitspakete**
- **AP1 – Knopf-Texte im Mathe-Markt passen zur Aufgabe** (keine Abhängigkeiten): Kriterien 1–3.
- **AP2 – Fortschritts-Pille „Kunde x von n“ in der Kopfleiste** (braucht AP1, weil beide dieselbe Datei und dieselben Goldens berühren): Kriterien 4–7.
