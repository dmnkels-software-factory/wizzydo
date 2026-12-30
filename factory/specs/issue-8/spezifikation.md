**Ziel**

Kinder steigen im Duell erst nach 16 richtigen Antworten der letzten 20 in die nächste Stufe auf, damit Aufgaben wie „62 − 35" nicht schon nach wenigen richtigen Antworten auftauchen. Eltern können im Eltern-Bereich bei gewählter Grundschule die Stufe 1 bis 4 selbst wählen; die Wahl gilt sofort und überlebt einen Neustart.

**Umfang**

- `lib/mathe/lernstand.dart`: `fensterLaenge = 20`, `aufstiegsSchwelle = 16`
- `lib/progress/progress_state.dart` und `progress_controller.dart`: neue Methode `waehleStufe(int)`
- `lib/ui/screens/parents/eltern_sheet.dart`: unter der Wahl Vorschule/Grundschule vier Knöpfe „Stufe 1" bis „Stufe 4" mit markierter aktueller Stufe
- Farben und Maße dafür nur in `lib/app_theme.dart`
- Abnahmetests in `test/abnahme/`, betroffene Goldens des Eltern-Bereichs, README

**Nicht im Umfang**

- Abstiegsregel (bleibt unverändert)
- Aufgaben-Generator und Duell-Logik
- Inhalte und Abläufe der Vorschule; die bestehende Wahl Vorschule/Grundschule selbst
- Neue Pakete; andere Dateien als die genannten (außer README, Tests, Goldens und `lib/app_theme.dart` für Farben/Maße)
- Signierung und Auslieferung (macht die Factory)

**Anforderungen**

1. In `lib/mathe/lernstand.dart` sind `fensterLaenge = 20` und `aufstiegsSchwelle = 16`. Ein Aufstieg erfolgt nur, wenn mindestens 16 der letzten (höchstens 20) Antworten richtig sind.
2. Die Abstiegsregel (Schwelle und Logik) wird nicht angefasst.
3. `progress_state.dart`/`progress_controller.dart` erhalten `waehleStufe(int stufe)`: setzt `klasse` auf die gewählte Stufe, leert das Antwortfenster, setzt `fehlerInFolge` auf 0 und speichert über den bestehenden Speicherweg.
4. In `eltern_sheet.dart` erscheinen, sobald Grundschule gewählt ist, darunter vier Knöpfe „Stufe 1" bis „Stufe 4". Ein Tippen ruft `waehleStufe(1…4)` auf, danach ist die gewählte Stufe markiert. Aussehen nach Entwurf; Farben und Maße nur über `lib/app_theme.dart`.
5. Die gewählte Stufe ist nach einem Neustart der App noch aktiv und im Eltern-Bereich markiert.
6. Abnahmetests in `test/abnahme/` belegen: 15 richtige von 20 steigt nicht auf, 16 richtige schon; die Stufenwahl wirkt (Klasse, Fenster, `fehlerInFolge`, gespeichert) und überlebt den Neustart.
7. Je Paket wird zuerst der Abnahmetest geschrieben, der gegen den heutigen Stand scheitert (Aufstieg: 8 von 10; Stufenwahl: keine Knöpfe, kein `waehleStufe`), dann geändert, dann `flutter analyze` und `flutter test`, dann betroffene Goldens neu erzeugt und angesehen.
8. Bestehende Tests werden nur angepasst, wo sie das alte Verhalten (Fenster 10, Schwelle 8) festschreiben, und nicht abgeschwächt.
9. `flutter analyze` und `flutter test` laufen grün.
10. Die README beschreibt die neue Aufstiegsregel (16 von 20) und die Stufenwahl der Eltern.
11. Geändert wird nur an den genannten Stellen (plus README, Tests, Goldens, `lib/app_theme.dart` für Farben/Maße); keine neuen Pakete; `factory/KONVENTIONEN.md` wird vorab gelesen.

**Akzeptanzkriterien**

1. Aufstieg erst nach 16 richtigen der letzten 20: Ein Abnahmetest belegt, dass 15 richtige in Folge (und damit auch 8 von 10 nach alter Regel) nicht aufsteigen und die 16. richtige den Aufstieg auslöst; `fensterLaenge` ist 20, `aufstiegsSchwelle` ist 16. [test]
2. Die Abstiegsregel ist unverändert (Schwelle und Logik wie vor der Änderung): Ein Abnahmetest belegt den Abstieg nach der bisherigen Schwelle im 20er-Fenster. [test]
3. `flutter analyze` und `flutter test` laufen grün. [schritt:flutter analyze, schritt:flutter test]
4. Ist „Grundschule" gewählt, zeigt der Eltern-Bereich darunter vier Knöpfe „Stufe 1" bis „Stufe 4", die aktuelle Stufe ist markiert; bei „Vorschule" erscheinen keine Stufen-Knöpfe. [test]
5. Tippt ein Elternteil auf „Stufe 3", ist die Klasse danach 3, das Antwortfenster leer, `fehlerInFolge` 0, der Stand gespeichert und „Stufe 3" markiert; das Spiel rechnet danach mit dieser Klasse. [test]
6. Nach einem Neustart der App ist die gewählte Stufe noch aktiv und im Eltern-Bereich markiert. [test]
7. Die README beschreibt die Aufstiegsregel (16 von 20) und die Stufenwahl der Eltern. [manuell]
8. `flutter analyze` und `flutter test` laufen grün, einschließlich der neu erzeugten Goldens des Eltern-Bereichs. [schritt:flutter analyze, schritt:flutter test]

**Annahmen**

- „Abstieg unverändert" heißt: Abstiegsschwelle und Abstiegslogik bleiben, wie sie sind, und werden wie bisher auf das Fenster angewandt, das nun 20 statt 10 Einträge hat. Grund: wörtliche Vorgabe; der Owner nennt den Abstieg ausdrücklich im selben Zug mit der neuen Fensterlänge.
- Stufe n steht für Klasse n (1 bis 4); `waehleStufe(n)` setzt `klasse` entsprechend, so wie `klasse` heute die Grundschulklassen neben der Vorschule abbildet. Die genaue Abbildung übernimmt die Entwicklung aus dem bestehenden Code. Grund: Zielgruppe „Vorschulkinder bis 4. Klasse", Vorgabe „klasse setzen".
- Die Stufen-Knöpfe erscheinen nur bei gewählter Grundschule, bei Vorschule nicht. Grund: die Vorgabe bindet sie ausdrücklich an Grundschule.
- Die Aufstiegsregel greift, sobald 16 richtige im Fenster sind, auch wenn es noch keine 20 Einträge hat, so wie bisher bei 8 von 10. Grund: „16 richtige der letzten 20" ohne zusätzliche Wartezeit; entspricht dem bisherigen Verhalten.
- Die bestehende Wahl Vorschule/Grundschule bleibt unverändert. Grund: nicht im Auftrag.

**Offene Punkte** (blockieren nicht)

- Durch das längere Fenster greift eine feste Abstiegsschwelle seltener als zuvor. Will der Owner das anders, ist das ein eigener Nachtrag.
- Der Aufstieg über Stufe 4 hinaus wird vermutlich schon im bestehenden Code gekappt; die Entwicklung prüft das beiläufig. Falls nicht, eigener Nachtrag.

**Arbeitspakete**

AP1 – Aufstieg erst nach 16 von 20
- Ziel: Kinder steigen erst nach 16 richtigen Antworten der letzten 20 auf.
- Akzeptanzkriterien: 1, 2, 3
- braucht: keine

AP2 – Eltern wählen die Stufe 1 bis 4
- Ziel: Eltern wählen im Eltern-Bereich bei Grundschule die Stufe 1 bis 4; die Wahl gilt sofort und überlebt den Neustart.
- Akzeptanzkriterien: 4, 5, 6, 7, 8
- braucht: keine
