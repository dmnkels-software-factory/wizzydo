**Spezifikation – Schatzsuche: verstecktes Zeitlimit**

### 1. Ziel
In der Schatzsuche soll abgelaufene Zeit ohne Antwort nicht mehr als Versuch zählen: kein „Fast!“-Hinweis und kein Sternverlust, nur weil ein Kind lange nachdenkt. Falsche Antworten zählen wie bisher, und das Glühen der Truhe bleibt.

### 2. Umfang
- `lib/games/schatzsuche/runde.dart`, Methode `tick`, Phase `frage`, Zweig `_restZeit <= 0`: `_versuche++` entfernen; das Zeitfenster startet weiter neu.
- Neuer Abnahmetest in `test/abnahme/` (zuerst fehlschlagend), Anpassung bestehender Tests, die den Abzug bei Zeitablauf festschreiben.
- README-Stellen, die den Abzug bei Zeitablauf beschreiben.
- Betroffene Goldens neu erzeugen und sichten.

**Nicht im Umfang:** Sternberechnung ändern; Zeitlimit anzeigen, verlängern oder ganz entfernen; Änderungen an anderen Spielen oder am übrigen Teil der Schatzsuche; neue Pakete (Dependencies); Farben und Maße (hier nicht nötig – falls doch, nur über `lib/app_theme.dart`).

### 3. Anforderungen
1. In `tick`, Phase `frage`, Zweig `_restZeit <= 0` wird kein Versuch mehr gezählt (`_versuche++` entfällt).
2. Der Fehlerhinweis („Fast! Probier es nochmal.“) wird bei Zeitablauf nicht ausgelöst. Hängt er in diesem Zweig an einem eigenen Merker statt am Versuchszähler, darf auch dieser bei Zeitablauf nicht mehr gesetzt werden – Änderung ausschließlich in diesem Zweig, keine weiteren Stellen.
3. Das Zeitfenster startet nach Ablauf weiter neu; das Glühen der Truhe bleibt.
4. Falsche Antworten zählen weiter als Versuch und zeigen weiterhin den Hinweis.
5. Eine Runde mit nur richtigen Antworten ergibt 3 Sterne, unabhängig von der Nachdenkzeit; die Sternberechnung selbst wird nicht geändert.
6. Zuerst ein Test in `test/abnahme/`, der mit dem alten Verhalten fehlschlägt und beides prüft: `tick` mit 100 s ohne Antwort lässt `versuche` auf 0; alles richtig ergibt 3 Sterne.
7. Bestehende Tests nur anpassen, wo sie das alte Verhalten (Abzug bei Zeitablauf) festschreiben – nie abschwächen. Test- und README-Stellen, die den Abzug beschreiben, werden angepasst.
8. Betroffene Goldens neu erzeugen und ansehen.
9. `flutter analyze` und `flutter test` laufen grün.
10. Nur die genannten Stellen ändern; keine neuen Pakete.

### 4. Akzeptanzkriterien
- AK1: In Phase `frage` vergeht ohne Antwort die volle Zeit (100 s): `versuche` bleibt 0. [test]
- AK2: Nach dem Zeitablauf ist kein Fehlerhinweis zu sehen, insbesondere nicht „Fast! Probier es nochmal.“. [test]
- AK3: Nach dem Zeitablauf startet das Zeitfenster neu; das Glühen der Truhe bleibt. [test]
- AK4: `flutter analyze` läuft ohne Befunde. [schritt:flutter analyze]
- AK5: `flutter test` läuft grün; Teststellen, die den Abzug bei Zeitablauf festgeschrieben haben, sind angepasst, und die betroffenen Goldens sind neu erzeugt. [schritt:flutter test]
- AK6: Eine Runde, in der das Kind beliebig lange nachdenkt und nur richtig antwortet, endet mit 3 von 3 Sternen. [test]
- AK7: Falsche Antworten zählen weiter als Versuch und zeigen weiterhin den Fehlerhinweis. [test]
- AK8: README-Stellen, die den Abzug bei Zeitablauf beschreiben, sind angepasst, und die neu erzeugten Goldens sind gesichtet. [manuell]

### 5. Annahmen
- Ich habe in dieser Rolle keinen Codezugriff: Ob der „Fast!“-Hinweis am Versuchszähler oder an einem eigenen Merker im selben Zweig hängt, klärt die Entwicklung beim Lesen von `runde.dart`; Anforderung 2 deckt beide Fälle ab, das Nutzer­verhalten ist identisch.
- Die 100 s sind die Testdauer des neuen Tests; die echte Rundendauer bleibt unverändert.
- Es gibt Golden-Bildvergleiche, die den Fehlerhinweis-Zustand zeigen können; welche konkret betroffen sind, zeigt der Grünlauf von `flutter test`.
- „Keine neuen Pakete“ bezieht sich auf pubspec-Dependencies.

### 6. Offene Punkte (blockieren die Umsetzung nicht)
- Ob das versteckte Zeitlimit künftig ganz entfällt oder sichtbar wird, ist nicht Teil dieses Issues.
- Ob der Hinweistext bei falschen Antworten überarbeitet wird, ist nicht Teil dieses Issues.

### 7. Arbeitspakete
**AP1 – Zeitablauf ohne Antwort kostet keinen Versuch**
- Ziel: In der Schatzsuche zählt abgelaufene Zeit ohne Antwort nicht mehr als Versuch und löst keinen Fehlerhinweis aus.
- Kriterien: AK1–AK5
- braucht: keine

**AP2 – Trotz Nachdenken alle drei Sterne holen**
- Ziel: Eine Runde mit nur richtigen Antworten endet unabhängig von der Nachdenkzeit mit 3 Sternen; falsche Antworten zählen weiter.
- Kriterien: AK6–AK8
- braucht: AP1
