## Spezifikation

**Hinweis zur Rolle:** Ich beziehe mich auf die Vorgaben der Intake; Name/Form des Skripts, analyze-Zusatz, Meldetext und Einbindung habe ich wie freigegeben entschieden (siehe Annahmen).

### 1. Ziel

Das Projekt bekommt ein Gate-Skript, das vor jeder Übergabe die statische Analyse und die volle Testsuite ausführt und bei Fehlern mit Exit-Code ≠ 0 die Übergabe sperrt. Veraltete Goldens und alte Abnahmetests fallen damit schon vor der Übergabe auf statt erst beim Deployment.

### 2. Umfang

**Umfang:** Dart-Skript `tools/pre_handover_check.dart` (Aufruf `dart run tools/pre_handover_check.dart`) mit Freigabe- und Sperr-Meldung, ein Probe-Abnahmetest für das Skript, ein README-Abschnitt „Übergabeprüfung“ sowie die Verankerung des Befehls als verpflichtender Schritt vor jeder Übergabe in der Registry der Factory.

**Nicht im Umfang:** Änderungen an App-Verhalten, Spielen oder Screens; Anpassung bestehender Tests oder Goldens der App; Umbau der Pipeline/Deploy-Prüfungen; neue App-Tests.

### 3. Anforderungen

1. Das Projekt enthält das Dart-Skript `tools/pre_handover_check.dart`, aufrufbar von der Projektwurzel mit `dart run tools/pre_handover_check.dart`.
2. Das Skript führt zuerst `flutter analyze`, danach `flutter test` ohne Pfadargument (also über alle Dateien unter `test/`) aus; die Ausgabe beider Befehle wird unverändert durchgereicht.
3. Das Skript endet mit Exit-Code 0, wenn beide Befehle erfolgreich sind; sonst mit dem Exit-Code des ersten fehlgeschlagenen Befehls (jedenfalls ≠ 0).
4. Bei Erfolg gibt das Skript die Freigabe-Meldung aus Annahme 5.3 aus, bei Fehlschlag den Sperr-Hinweis aus Annahme 5.3, jeweils auf Deutsch.
5. Das Skript setzt für den von ihm gestarteten `flutter test`-Lauf die Umgebungsvariable `PRE_HANDOVER_CHECK=1`; der Abnahmetest, der das Skript prüft, überspringt sich bei gesetzter Variable, damit kein verschachtelter Durchlauf entsteht.
6. Ein Abnahmetest unter `test/abnahme` belegt: (a) ohne Störung endet das Skript mit Exit-Code 0; (b) mit einer temporären, absichtlich fehlschlagenden Testdatei und einem temporären Golden-Test mit nicht angepasstem Golden endet es mit Exit-Code ≠ 0, und die Ausgabe macht beide Fehlschläge erkennbar. Die temporären Dateien liegen außerhalb von `test/abnahme` und werden in jedem Fall – auch bei Abbruch des Tests – wieder entfernt.
7. Die `README.md` im Wurzelverzeichnis enthält einen Abschnitt „Übergabeprüfung“ mit: exaktem Aufruf, Regel für beide Übergabepunkte (Entwicklung → Test, Test → Review), Sperrregel bei roter Suite und dem Sperr-Meldetext.
8. `dart run tools/pre_handover_check.dart` ist in der Registry der Factory als eigener, verpflichtender Schritt vor jeder Übergabe (Entwicklung → Test, Test → Review) verankert; bei Exit-Code ≠ 0 kommt keine Übergabe zustande. (Kein Projektcode, keine Secrets.)

### 4. Akzeptanzkriterien

1. Ein Skript des Projekts führt `flutter test` über alle Dateien unter `test/` aus und endet mit Exit-Code ≠ 0, sobald irgendein Test fehlschlägt; belegt durch einen Probelauf mit absichtlich fehlschlagendem Test, dessen Fehlschlag in der Ausgabe erkennbar ist und dessen Probe-Datei danach wieder entfernt ist. [test]
2. Nach einer Verhaltensänderung werden veraltete Goldens und alte Abnahmetests schon vor der Übergabe rot gemeldet; belegt durch eine Probe mit nicht angepasstem Golden (Exit-Code ≠ 0, Golden-Fehlschlag in der Ausgabe). [test]
3. Bei grüner statischer Analyse und grüner voller Suite endet das Skript mit Exit-Code 0 und meldet die Übergabe als freigegeben. [test]
4. Bei fehlgeschlagener Prüfung gibt das Skript einen deutschen Sperr-Hinweis aus, der die gesperrte Übergabe, den fehlgeschlagenen Schritt und den erneuten Aufruf nennt. [test]
5. Im Repo ist die Übergabeprüfung dokumentiert (README-Abschnitt „Übergabeprüfung“): exakter Aufruf, beide Übergabepunkte (Entwicklung → Test, Test → Review), Sperrregel bei roter Suite und der Meldetext. [test]
6. Das Skript ist als verpflichtende Prüfung vor jeder Übergabe eingehängt (Entwicklung → Test, Test → Review); bei roter Suite kommt keine Übergabe zustande. [manuell]

### 5. Annahmen

- **5.1 Skriptname und -form:** `tools/pre_handover_check.dart` als Dart-Skript, analog zum vorhandenen `tools/android_sdk_setup.dart`; Dart/Flutter sind die einzigen verfügbaren Agent-Programme. (Name/Form laut Intake freigestellt.)
- **5.2 `flutter analyze` zusätzlich im Gate:** „Gate grün“ entspricht damit genau der bestehenden Auslieferungsprüfung (analyze + test), und statische Fehler in alten Testdateien fallen ebenfalls vor der Übergabe auf. (Laut Intake freigestellt.)
- **5.3 Meldetexte (Wortlaut frei laut Intake):**
  - Freigabe: `Prüfung vor der Übergabe bestanden (flutter analyze + alle Tests grün) – Übergabe freigegeben.`
  - Sperrung: `ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen (Schritt: flutter analyze oder flutter test).` / `Keine Übergabe an die nächste Rolle. Fehler beheben und erneut ausführen:` / `  dart run tools/pre_handover_check.dart`
- **5.4 Rekursionsschutz:** Die Umgebungsvariable `PRE_HANDOVER_CHECK=1` verhindert, dass der Probe-Abnahmetest im vom Skript gestarteten Lauf erneut das Skript startet.
- **5.5 Doku-Ort:** `README.md` im Wurzelverzeichnis; fehlt sie, wird sie für diesen Abschnitt angelegt.
- **5.6 Registry:** eigener verpflichtender Schritt vor jeder Übergabe statt bloßer Erweiterung der bestehenden `pruefen`-Schritte, weil diese bisher erst beim Deployment liefen – genau das soll das Gate ändern.

### 6. Offene Punkte (blockieren die Umsetzung nicht)

- Ob das Gate auch vor der Übergabe an Deployment (Review → Auslieferung) laufen soll, ist nicht festgelegt; verpflichtend sind die zwei genannten Übergaben.
- Der Probe-Abnahmetest führt zwei verschachtelte Voll-Läufe aus und verlängert jede Abnahme; bei Bedarf später optimieren.
- Flaky-Tests sperren künftig die Übergabe; sie sind im jeweiligen Issue zu stabilisieren, nicht durch Umgehen des Gates.

### 7. Arbeitspakete

- **AP1 – Gate-Skript: volle Testsuite ausführen und bei Rot Übergabe sperren.** Ziel: Ein Dart-Skript führt `flutter analyze` und die volle Testsuite aus und endet zuverlässig mit Exit-Code ≠ 0, wenn irgendein Test fehlschlägt. Kriterien: 1, 2, 3, 4. Benötigt: keine.
- **AP2 – Übergabeprüfung als verpflichtendes Gate verankern.** Ziel: Das Gate ist als verpflichtende Prüfung vor jeder Übergabe eingebunden und im Repo dokumentiert. Kriterien: 5, 6. Benötigt: AP1.
