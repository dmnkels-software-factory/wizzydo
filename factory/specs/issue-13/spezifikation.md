## Spezifikation: Prüfskript für build-relevante Änderungen

Die vom Intake offengelegten Punkte (Name/Ablageort, Liste der build-relevanten Pfade, saubere Umgebung, Werte der FEHLERBERICHTE-Defines) sind als Annahmen entschieden und begründet, siehe Abschnitt 5.

### 1. Ziel

Das Projekt bekommt ein Prüfskript, das bei build-relevanten Pull-Request-Änderungen den exakten Bau-Befehl der Pipeline in sauberer Umgebung ausführt und danach `tool/verify_apk.dart` sowie die Icon-Prüfung auf dem Release-APK laufen lässt. Damit wird die Fehlerart „build-aenderung-nicht-mit-pipeline-befehl-verifiziert“ künftig vor der Übergabe an Test und Review gefunden statt erst beim Release-Bau.

### 2. Umfang

- Neues Prüfskript `tool/verify_build_change.dart` (Dart): Entscheidung anhand der PR-Änderungsliste, sauberer Prüfbau mit dem Pipeline-Befehl, APK-Prüfungen, Exit-Codes und Ausgaben.
- Prüfmodus zum Prüfen einer vorhandenen APK ohne Bau (ermöglicht Tests des Fehlschlagpfads).
- Tests für Trigger, Nicht-Trigger, Prüfablauf und Sperre.

**Nicht im Umfang:**
- Änderungen an der Deployment-Pipeline oder Registry der Factory; die Artefakt-Prüfungen apk/minsdk und apk/icon laufen beim Deployment unverändert weiter.
- Signierung des APK (übernimmt die Factory beim Ausliefern, Registry deploy.signieren).
- Die MinSdk-Prüfung apk/minsdk im Skript (nicht beauftragt).
- App-Code (lib/), Spielinhalte, Screens.
- Echte Schlüssel oder echte DSN-Werte im Prüfbau.

### 3. Anforderungen

1. Das Skript liegt unter `tool/verify_build_change.dart` und wird mit `dart run tool/verify_build_change.dart --geaendert <datei>` aufgerufen; die Datei enthält die im Pull Request geänderten Pfade, einen pro Zeile.
2. Das Skript stuft den Bau als nötig ein, wenn mindestens ein Pfad unter `android/` liegt, auf `.gradle` endet, `pubspec.yaml` heißt oder unter `tool/` liegt.
3. Ohne build-relevanten Pfad baut das Skript nicht, meldet das Überspringen in der Ausgabe und endet mit Exit-Code 0.
4. Mit build-relevantem Pfad stellt das Skript die saubere Umgebung her: Build-Artefakte entfernen (`flutter clean`), Abhängigkeiten frisch holen (`flutter pub get`); es werden keine lokalen Schlüssel oder Secret-Umgebungsvariablen verwendet.
5. Das Skript führt den exakten Bau-Befehl der Pipeline aus: `flutter build apk --release --target-platform android-arm64 --dart-define=FEHLERBERICHTE_DSN=<platzhalter> --dart-define=FEHLERBERICHTE_UMGEBUNG=<platzhalter>`; die Platzhalterwerte stehen fest im Skript, der ausgeführte Befehl wird in der Ausgabe protokolliert.
6. Auf `build/app/outputs/flutter-apk/app-release.apk` führt das Skript `dart run tool/verify_apk.dart` aus.
7. Das Skript prüft gleichwertig zur Registry-Prüfung apk/icon, dass das Release-APK ein App-Icon enthält und dieses im Paket liegt.
8. Schlägt der Bau, `tool/verify_apk.dart` oder die Icon-Prüfung fehl, endet das Skript mit Exit-Code ≠ 0 und die Ausgabe nennt die gescheiterte Prüfung bzw. den fehlgeschlagenen Schritt namentlich; die Übergabe unterbleibt (der Aufrufer wertet den Exit-Code aus).
9. Das Skript beherrscht einen Prüfmodus `--apk <datei>`, der die APK-Prüfungen (verify_apk, Icon-Prüfung) auf einer vorhandenen Datei ausführt, ohne zu bauen.
10. `flutter analyze` und `flutter test` bleiben grün.

### 4. Akzeptanzkriterien

- AK1: Das Skript erkennt eine Änderungsliste als build-relevant, wenn sie mindestens einen Pfad unter `android/`, eine Datei mit Endung `.gradle`, die Datei `pubspec.yaml` oder einen Pfad unter `tool/` enthält – je Pfadart ein Testfall. [test]
- AK2: Ohne build-relevante Änderung (z. B. nur `lib/`-Dateien, Tests, `README.md`) wird nicht gebaut; das Skript meldet das Überspringen in der Ausgabe und endet mit Exit-Code 0. [test]
- AK3: Bei build-relevanter Änderung stellt das Skript die saubere Umgebung her (Build-Artefakte entfernen, Abhängigkeiten frisch holen, keine lokalen Schlüssel) und führt danach den exakten Bau-Befehl der Pipeline aus; der ausgeführte Befehl steht in der Ausgabe. [test]
- AK4: Auf dem gebauten Release-APK führt das Skript `dart run tool/verify_apk.dart` aus; die Ausgabe nennt diese Prüfung mit ihrem Ergebnis. [test]
- AK5: Auf dem gebauten Release-APK läuft die Icon-Prüfung: Das APK enthält das Launcher-Icon und es liegt im Paket (gleichwertig zur Registry-Prüfung apk/icon); die Ausgabe nennt das Ergebnis. [test]
- AK6: Schlägt eine der Prüfungen fehl (Bau, `tool/verify_apk.dart` oder Icon-Prüfung), endet das Skript mit Exit-Code ≠ 0 und die Ausgabe nennt die gescheiterte Prüfung namentlich; damit ist die Übergabe gesperrt. [test]
- AK7: `flutter analyze` und `flutter test` laufen grün; die Test-Suite enthält die Fälle Trigger bei build-relevanter Änderung, kein Trigger ohne und Sperre bei fehlschlagender Prüfung. [schritt:flutter analyze, schritt:flutter test]

### 5. Annahmen

1. **Name/Ablageort:** `tool/verify_build_change.dart`, direkt neben dem bereits im Projekt verwendeten `tool/verify_apk.dart`, das das Skript aufruft; da `tool/` als build-relevant gilt, prüft sich eine Änderung am Skript selbst.
2. **Eingabe als Pfaddatei statt eigenem GitHub-Zugriff:** Die App hat laut Stack keine Netzverbindung außer Fehlerberichten, und Zugangsdaten gehören nie ins Repo; die Übergabe erzeugt die Liste (z. B. per `git diff --name-only`) und übergibt sie als Datei.
3. **Build-relevante Pfade genau die vier Genannten** (`android/`, `*.gradle`, `pubspec.yaml`, `tool/`): Das Issue nennt sie als Mindestmenge; Dart-Code unter `lib/` wird von jedem Bau und von `flutter test` erfasst und würde den aufwendigen Prüfbau bei jedem Pull Request auslösen.
4. **„Saubere Umgebung ohne lokale Schlüssel“** = `flutter clean` plus `flutter pub get` vor dem Bau und keine Signatur-/Secret-Variablen: Das Projekt signiert nicht im Build, die Factory signiert erst beim Ausliefern, also braucht das Skript keinen Schlüssel.
5. **Platzhalterwerte:** FEHLERBERICHTE_DSN = `https://public@pruefbau.invalid/1`, FEHLERBERICHTE_UMGEBUNG = `pruefbau` (erfundene Werte, kein Secret); verify_apk und die Icon-Prüfung werten nur den APK-Inhalt aus, der DSN steht bloß als Konstante im Code.
6. **apk/icon wird im Skript gleichwertig nachgebildet** (Launcher-Icon-Dateien des Projekts unter `android/app/src/main/res/mipmap-*/` liegen im APK), weil die Registry-Prüfungen kein aufrufbares CLI haben; die Factory prüft apk/icon beim Deployment zusätzlich weiter.
7. **`tool/verify_apk.dart` existiert bereits** und wird unverändert aufgerufen.
8. **Prüfmodus `--apk <datei>`:** nötig, damit der Fehlschlagpfad (AK6) ohne echten Bau getestet werden kann.

### 6. Offene Punkte (blockieren die Umsetzung nicht)

- Ob das Skript ohne übergebene Datei selbst `git diff --name-only` ausführen soll, kann später ergänzt werden.
- Ob `build/` nach dem Prüflauf aufgeräumt wird, ist offen (der nächste Bau überschreibt ohnehin).
- Sollte `tool/verify_apk.dart` im Projekt fehlen, legt Entwicklung eine minimale APK-Inhaltsprüfung unter diesem Namen an.

### 7. Arbeitspakete

**AP1 – Build-relevante Änderungen erkennen und Bau überspringen**
- Ziel: Das Skript entscheidet anhand der übergebenen Änderungsliste, ob der Prüfbau nötig ist, und meldet das Überspringen, wenn nicht.
- Kriterien: AK1, AK2
- braucht: keine

**AP2 – Mit Pipeline-Befehl bauen und Release-APK prüfen**
- Ziel: Bei build-relevanter Änderung baut das Skript in sauberer Umgebung mit dem exakten Pipeline-Befehl und prüft das Release-APK mit verify_apk und Icon-Prüfung.
- Kriterien: AK3, AK4, AK5
- braucht: AP1

**AP3 – Bei Fehlschlag Fehlerstatus setzen und Prüfung nennen**
- Ziel: Jeder Fehlschlag endet mit Exit-Code ≠ 0 und nennt die gescheiterte Prüfung, sodass die Übergabe gesperrt ist.
- Kriterien: AK6, AK7
- braucht: AP2
