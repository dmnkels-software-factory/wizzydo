## Entwurf: Prüfskript für build-relevante Änderungen

### 1. Architektur

Ein einzelnes Dart-CLI-Skript `tool/verify_build_change.dart` in drei Schichten: reine Entscheidungs- und Prüflogik (importierbar, ohne Nebenwirkungen beim Import), Prozess-Orchestrierung über einen injizierbaren `ProzessRunner`, CLI-Hülle (`main`) mit Exit-Codes und festen Ausgabe-Tokens. Der Stack gibt Dart/Flutter vor; das Skript läuft außerhalb der App per `dart run` vor der Übergabe, braucht kein Framework und keine App-Abhängigkeiten. Die Trennung macht Trigger-, Ablauf- und Fehlschlaglogik ohne echten Bau testbar (Fake-Runner); nur AK3–AK5 brauchen einen echten Bau. Einzige neue Abhängigkeit: `archive` als dev_dependency zum Lesen des APK-ZIP (reines Dart-Paket, kein Einfluss aufs APK, da dev).

### 2. Module und Verzeichnisstruktur

- `tool/verify_build_change.dart` (neu, AP1–AP3): Konstanten (Platzhalter, Exit-Codes, Ausgabe-Tokens), Trigger-Logik, Ablaufsteuerung, Umgebungsfilter, Icon-Prüfung, CLI.
- `tool/verify_apk.dart` (bestehend): wird aufgerufen; nur falls nötig minimal ergänzt (siehe Risiko 3).
- `pubspec.yaml`: `archive` als dev_dependency (AP2).
- `test/verify_build_change_test.dart` (AP1–AP3): Unit-Tests mit Fake-Runner, Temp-Verzeichnissen und mit `archive` erzeugten Test-ZIPs.
- `test/abnahme/verify_build_change_abnahme_test.dart` (AP1–AP3): Prozess- und Echtlauftests, belegt alle [test]-Kriterien.

Zusammenspiel: Abnahmetests starten das Skript als Prozess (`dart run tool/verify_build_change.dart …`) und werten Exit-Code und Ausgabe-Tokens aus; Unit-Tests importieren das Skript und injizieren den Fake-Runner. Alle Befehle führt das Skript im aktuellen Verzeichnis aus (Aufruf erfolgt vom Projektroot bzw. – im Test – von einer Projektkopie).

### 3. Datenmodell und Zustand

Zentrale Typen (Signaturen):

- `bool istBuildRelevant(Iterable<String> pfade)` und `String? ersterBuildRelevanterPfad(Iterable<String> pfade)` – Pfadnormalisierung: trimmen, `\\` → `/`, führendes `./` entfernen, Leerzeilen ignorieren. Regel: Präfix `android/`, Endung `.gradle` (case-insensitiv), Dateiname `pubspec.yaml` (auch in Unterverzeichnissen), Präfix `tool/`; sonst nicht build-relevant.
- `Map<String, String> filtereUmgebung(Map<String, String> umgebung)` – reine Funktion; entfernt Variablen, deren Name (case-insensitiv) `SECRET`, `KEY`, `TOKEN`, `PASSWORD`, `PASSWORT`, `SIGNING`, `KEYSTORE` oder `DSN` enthält sowie `FEHLERBERICHTE_DSN`/`FEHLERBERICHTE_UMGEBUNG`. `PATH`, `HOME`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PUB_CACHE` bleiben erhalten.
- `PruefErgebnis pruefeLauncherIcon(String apkPfad, {String resWurzel})` – Liste aller Dateien unter `android/app/src/main/res/mipmap-*/` abgleichen gegen die ZIP-Einträge der APK (Match: Pfad beginnt mit `res/`, ein Segment beginnt mit `mipmap`, letztes Segment = Projekt-Dateiname, Größe > 0 – tolerant gegen AAPT2-Umbenennung wie `mipmap-hdpi-v4`). Ok, wenn mindestens ein Projekticon existiert und jedes mindestens einen Match hat; sonst Fehlergrund mit fehlenden Dateinamen.
- `abstract class ProzessRunner { Future<ProzessErgebnis> starten(String programm, List<String> argumente, {Map<String, String>? umgebung}); }` mit `EchterProzessRunner` (ProcessStartMode.inherit, Kindausgabe fließt direkt in die Skript-Ausgabe) und `FakeProzessRunner` (nur im Test).
- `Future<int> skriptMain(List<String> args, {ProzessRunner? runner, StringSink? ausgabe, String? releaseApkPfad})` → Exit-Code; `main` ruft sie und beendet mit `exit(code)`.

Konstanten: Platzhalter `https://public@pruefbau.invalid/1` und `pruefbau` (fest im Skript, keine Secrets), Release-APK `build/app/outputs/flutter-apk/app-release.apk`, Exit-Codes 0/1/2/3/4. Zustand: nichts wird persistentiert; der Ablaufzustand lebt nur im Skript-Lauf (Entscheidung → Schritte → Ergebnis). Dateisystemänderungen (clean, pub get, build) erfolgen ausschließlich durch die gestarteten Prozesse.

### 4. Screens und Bedienung

Nicht anwendbar: kein App-Code, keine UI – Zielgruppe (Vorschulkinder bis 4. Klasse) und Zielgeräte (Fire HD 10, Lenovo M10 Plus) bleiben unberührt. Bedienung ist die CLI mit zwei Modi: `--geaendert <datei>` (Prüfbau-Modus, ein Pfad pro Zeile) und `--apk <datei>` (Prüfmodus, nur APK-Prüfungen ohne Bau). `--apk` hat Vorrang; ohne Argumente: Usage-Ausgabe, Exit 1.

Ablauf Prüfbau-Modus: Entscheidung → `flutter clean` → `flutter pub get` → exakter Bau-Befehl → APK-Existenzprüfung → `dart run tool/verify_apk.dart` → Icon-Prüfung → `ERGEBNIS`-Zeile.
Ablauf Prüfmodus: Datei-Existenz → `dart run tool/verify_apk.dart <datei>` → Icon-Prüfung auf der Datei → `ERGEBNIS`-Zeile.

### 5. Gestaltung

Nicht anwendbar (keine visuelle Gestaltung). Festgelegt ist nur die Textausgabe, damit Tests und Menschen sie auswerten können: UTF-8, deutsche Meldungen, pro Schritt eine Zeile, Kindprozess-Ausgabe unverändert durchgereicht, am Ende genau eine `ERGEBNIS:`-Zeile:

| Situation | Zeile |
|---|---|
| Start Prüfbau | `MODUS: PRUEFBAU` |
| Start Prüfmodus | `MODUS: APK-PRUEFUNG <datei>` |
| Trigger | `BAU-ENTSCHEIDUNG: build-relevant (<erster Pfad>)` |
| kein Trigger | `BAU-ENTSCHEIDUNG: übersprungen (keine build-relevante Änderung)` |
| Vorbereitung | `SCHRITT: flutter clean`, `SCHRITT: flutter pub get` |
| Bau (vor Ausführung protokolliert) | `BAU-BEFEHL: flutter build apk --release --target-platform android-arm64 --dart-define=FEHLERBERICHTE_DSN=https://public@pruefbau.invalid/1 --dart-define=FEHLERBERICHTE_UMGEBUNG=pruefbau` |
| Prüfung ok | `PRUEFUNG: <name> OK` |
| Fehlschlag | `FEHLGESCHLAGEN: <Schritt/Prüfung> – <Grund>` |
| Ende | `ERGEBNIS: OK` oder `ERGEBNIS: FEHLGESCHLAGEN (<Bau|verify_apk|apk-icon>)` |

Exit-Codes: 0 = ok oder übersprungen; 1 = Bedienfehler (Argumente, fehlende Eingabedatei); 2 = Bau (inkl. clean, pub get, fehlende APK); 3 = verify_apk; 4 = apk-icon. Die gescheiterte Prüfung heißt wörtlich `Bau`, `verify_apk` oder `apk-icon`.

### 6. Leistung

Keine Budgets auf Zielhardware: das Skript läuft nicht auf den Tablets, App-Code und APK-Verhalten sind unverändert. Stattdessen Zeitbudgets in der Factory-Umgebung: Skript-Start < 1 s (reine Entscheidungslogik ohne Dateizugriff), Skip-Lauf < 2 s, Prüfmodus < 10 s, Echtlauf (clean + pub get + Release-Bau + Prüfungen) typisch 5–15 min mit Test-Timeout 30 min. Eingehalten durch: genau ein Bau pro Lauf, keine Wiederholungen, Echtlauf nur als ein Test in `test/abnahme`.

### 7. Tests

**Unit-Tests (`test/verify_build_change_test.dart`, Fake-Runner):** `istBuildRelevant` je Pfadart und Negativfälle inkl. Normalisierung (Backslash, `./`, Leerzeilen, `example/pubspec.yaml`); `filtereUmgebung` mit erfundenen Variablen (Secret weg, PATH bleibt); Aufrufreihenfolge clean → pub get → build mit exakten Argumenten und beiden Platzhaltern; kein Trigger → keine Prozessaufrufe, Exit 0; Fehlschlag je Schritt (clean, pub get, build ≠ 0, APK fehlt, verify_apk ≠ 0, Icon fehlt) → korrekter Exit-Code und ERGEBNIS-Name; `pruefeLauncherIcon` mit Temp-ZIPs (mit/ohne `res/mipmap…/ic_launcher.png`, AAPT2-Suffix-Variante); Prüfmodus löst keinen Bau aus.

**Abnahmetests (`test/abnahme/verify_build_change_abnahme_test.dart`, belegt die [test]-Kriterien):** AK1 je Pfadart als Direktaufruf von `istBuildRelevant`; AK2 als Prozesslauf mit Pfaddatei aus `lib/…`, `test/…`, `README.md` → Exit 0 und „übersprungen"; AK3–AK5 als Echtlauf in einer frischen Projektkopie unter `Directory.systemTemp` (ohne `build/`, `.dart_tool/`, `.git`) mit großzügigem Timeout, Auswertung der SCHRITT-/BAU-BEFEHL-/PRUEFUNG-Zeilen und Exit 0; AK6 in drei gezielten Fällen: Bau-Fehlschlag mit Fake-Runner (Exit 2, „Bau"), `--apk` mit einer von `tool/verify_apk.dart` nachweislich abgelehnten Datei (Exit 3, „verify_apk"), `--apk` mit der im Echtlauf entstandenen APK, aus der die `res/mipmap`-Einträge entfernt wurden (Exit 4, „apk-icon"). Keine Golden-/Screenshot-Tests nötig, da keine Screens betroffen sind.

### 8. Prüfbarkeit der Akzeptanzkriterien

| AK | Prüfart | Beleg im Entwurf |
|---|---|---|
| AK1 | test | test/abnahme: je Pfadart ein Fall per Direktaufruf (`android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle`, `build.gradle`, `pubspec.yaml`, `tool/verify_apk.dart`) plus Negativfall; Trigger additionally im Echtlauf belegt |
| AK2 | test | test/abnahme: Prozesslauf des Skripts mit Pfaddatei (nur lib/test/README) → Exit 0, stdout enthält „BAU-ENTSCHEIDUNG: übersprungen" |
| AK3 | test | Echtlauf: stdout enthält „SCHRITT: flutter clean", „SCHRITT: flutter pub get" und die wörtliche BAU-BEFEHL-Zeile mit beiden Platzhaltern, Exit 0; „keine lokalen Schlüssel" zusätzlich per `filtereUmgebung`-Test belegt |
| AK4 | test | Echtlauf: stdout enthält „PRUEFUNG: verify_apk OK" |
| AK5 | test | Echtlauf: „PRUEFUNG: apk-icon OK"; Gegenprobe mit entkernter APK belegt, dass die Prüfung echt prüft |
| AK6 | test | test/abnahme: drei Fehlschlagfälle (Bau via Fake-Runner → Exit 2; verify_apk via `--apk` → Exit 3; apk-icon via `--apk` → Exit 4), jeweils mit Nennung in der ERGEBNIS-Zeile |
| AK7 | schritt:flutter analyze, schritt:flutter test | Läufe grün; die genannten Fälle liegen in test/abnahme |

Alle Kriterien haben eine passende Prüfart und sind mit diesem Entwurf prüfbar; `[manuell]` ist nicht nötig. Kein Kriterium, Test oder Bauschritt braucht einen echten Schlüssel – die Platzhalter stehen fest im Skript, die Signierung übernimmt weiterhin die Factory beim Ausliefern.

### 9. Zuordnung zu den Arbeitspaketen

- **AP1 (AK1, AK2):** Legt `tool/verify_build_change.dart` an mit Konstanten, Argumentparse, `istBuildRelevant`/`ersterBuildRelevanterPfad`, Skip-Meldung und Exit 0. Legt `test/verify_build_change_test.dart` und `test/abnahme/verify_build_change_abnahme_test.dart` mit den AK1-/AK2-Fällen an.
- **AP2 (AK3–AK5, braucht AP1):** Ergänzt im Skript `filtereUmgebung`, clean/pub get, den exakten Bau-Befehl mit Protokollierung, APK-Existenzprüfung, verify_apk-Aufruf und Icon-Prüfung sowie den Prüfmodus `--apk`. Trägt `archive` als dev_dependency in `pubspec.yaml` ein. Prüft die Signatur von `tool/verify_apk.dart` und ergänzt dort falls nötig einen optionalen Positionsparameter für den APK-Pfad (Minimal-Eingriff, Standard bleibt der Release-Pfad). Tests: Echtlauf und Prüfmodus.
- **AP3 (AK6, AK7, braucht AP2):** Ergänzt die Fehler- und Exit-Code-Pfade mit FEHLGESCHLAGEN-/ERGEBNIS-Zeilen für alle drei Prüfnamen. Tests: die drei Fehlschlagfälle in test/abnahme; stellt `flutter analyze` und `flutter test` grün.

### 10. Risiken

1. `flutter clean` im Echtlauf-Test würde einen laufenden `flutter test` beschädigen (löscht `.dart_tool/`, `build/`). Gegenmaßnahme: Echtlauf immer in einer Projektkopie unter `systemTemp` ausführen.
2. Der Echtlauf läuft in beiden Testbefehlen (`flutter test` und `flutter test test/abnahme`) und kostet jeweils Minuten. Angenommen laut Spezifikations-Hinweis an Test; nur ein Echtlauf-Test, Timeout 30 min.
3. Die Signatur von `tool/verify_apk.dart` ist im Entwurf nicht bekannt. Annahme 7 nennt „unverändert aufgerufen"; der Prüfmodus `--apk` braucht aber einen Pfad-Parameter. **Entwurfsentscheidung:** Bau-Modus ruft exakt `dart run tool/verify_apk.dart` ohne Argumente, Prüfmodus mit Pfad; falls das Skript kein Argument kennt, ergänzt AP2 den optionalen Parameter minimal. Da `tool/` build-relevant ist, prüft der nächste Prüfbau diese Änderung selbst.
4. AAPT2 benennt Ressourcen um (`res/mipmap-hdpi-v4/ic_launcher.png`); die tolerante Match-Regel (Segmentpräfix `mipmap`, Dateiname gleich) verhindert Fehlalarme.
5. `archive` als neue dev_dependency ändert `pubspec.yaml` – das löst den Prüfbau aus (gewollt, Selbsttest) und braucht beim `pub get` den Pub-Cache bzw. Netz wie ohnehin.
6. Ob `tool/verify_apk.dart` eine beliebige ungültige Datei ablehnt, hängt vom bestehenden Skript ab; die Test-Rolle wählt die präparierte Datei anhand von `verify_apk.dart`. Der Icon-Fehlschlag ist davon unabhängig präzise über die entkernte echte APK belegt.
7. Der Umgebungsfilter könnte in der Factory-Umgebung eine eigentlich harmlose Variable mit `KEY`/`DSN` im Namen entfernen; beobachten, im Zweifel Sperrliste präzisieren.
