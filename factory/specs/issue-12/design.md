**Entwurf für das Pre-Handover-Gate (AP1 + AP2)** – kein App-Code wird geändert, daher ohne Screens; Bedienung ist Kommandozeile für die Factory-Rollen und den Owner.

**1. Architektur**

Ein eigenständiges Dart-Skript ohne Paketabhängigkeiten (nur `dart:io`) führt `flutter analyze` und danach `flutter test` als Kindprozesse aus, reicht deren Ausgabe unverändert durch (`ProcessStartMode.inheritStdio`) und übernimmt deren Exit-Codes: 0 nur, wenn beide grün sind, sonst der Exit-Code des ersten fehlgeschlagenen Schritts. Prozessbasiert, weil das Gate exakt die Sicht der Auslieferungsprüfung abbildet (gleiche Befehle, gleiche Ausgabe) und keine Testlogik dupliziert wird. Dart statt Shell-Skript, weil Dart/Flutter die einzigen Agent-Programme sind und mit `tools/android_sdk_setup.dart` bereits ein Präzedenz im Repo liegt. Keine Netz- oder Secret-Abhängigkeit: `dart run` nutzt die Paketkonfiguration aus dem Schritt `flutter pub get` (vorbereiten).

**2. Module und Verzeichnisstruktur**

- `tools/pre_handover_check.dart` (neu, AP1): Gate-Skript, von der Projektwurzel aufrufbar mit `dart run tools/pre_handover_check.dart`. Feste Reihenfolge: erst `flutter analyze`, dann `flutter test` ohne Pfadargument (alle Dateien unter `test/`). Setzt für den gestarteten `flutter test` die Umgebungsvariable `PRE_HANDOVER_CHECK=1`. Gibt Freigabe- oder Sperr-Meldung aus und endet wie in Abschnitt 5.
- `test/abnahme/pre_handover_check_abnahme_test.dart` (neu, AP1): Probe-Abnahmetest für die Kriterien 1–4 (Aufbau in Abschnitt 7). Überspringt sich als ganze Datei, wenn `PRE_HANDOVER_CHECK=1` gesetzt ist (Rekursionsschutz).
- `test/abnahme/uebergabepruefung_readme_test.dart` (neu, AP2): liest `README.md` und prüft den Abschnitt „Übergabeprüfung“ (Kriterium 5).
- `README.md` (AP2): neuer Abschnitt `## Übergabeprüfung` mit exaktem Aufruf, Regel für beide Übergabepunkte (Entwicklung → Test, Test → Review), Sperrregel bei roter Suite und dem Sperr-Meldetext in der allgemeinen Form aus Annahme 5.3. Fehlt die Datei, wird sie mit diesem Abschnitt angelegt.
- Transient, nie eingecheckt: `test/zz_pre_handover_probe/` – temporäre Probendateien, nur während des roten Probe-Laufs vorhanden.
- Registry der Factory (außerhalb des Repos): Eintrag von `dart run tools/pre_handover_check.dart` als eigener Pflichtschritt vor jeder Übergabe. Im Repo entsteht dafür keine Datei.

Zusammenhang: Das Skript enthält kein Wissen über einzelne Tests; der Probe-Test prüft es Ende-zu-Ende als Kindprozess, einmal ohne und einmal mit Stördateien.

**3. Datenmodell und Zustand**

Keine persistenten Daten, kein App-Zustand. Zustandsträger: der Exit-Code des Skripts (0 / Exit-Code des ersten fehlgeschlagenen Schritts / 2 bei Startfehler), die Umgebungsvariable `PRE_HANDOVER_CHECK` (nur im vom Skript gestarteten `flutter test`-Prozess und dessen Kindern) sowie die temporären Dateien unter `test/zz_pre_handover_probe/` (vom Probe-Test angelegt und wieder entfernt). Geändert wird der Zustand ausschließlich durch das Skript (Exit-Code), den Probe-Test (Dateien) und den Skript-Aufruf von `flutter test` (Variable).

**4. Screens und Bedienung**

Keine App-Screens – das Issue ändert kein App-Verhalten; die Zielgruppe der App (Vorschulkinder bis 4. Klasse) und die Zielgeräte (Fire HD 10, Lenovo M10 Plus) berührt dieses Tooling nicht. Bedient wird das Gate von der Kommandozeile durch die Factory-Rollen und den Owner: ein Aufruf, Klartext-Ausgabe, Ende. Rückmeldung unverzüglich über Exit-Code und Meldung; keine Interaktion, keine Farbcodes, keine Animation – die Ausgabe wird in Agentenlogs gelesen und von Tests auf Wortlaute geprüft, Abweichungen vom Wortlaut wären sonst schlecht auffindbar.

**5. Gestaltung**

Nüchterner Klartext-Stil, Deutsch, UTF-8, keine ANSI-Farben, keine Emoji, keine Rahmen. Vor jedem Schritt eine kurze Kopfzeile (`[pre_handover_check] flutter analyze` bzw. `[pre_handover_check] flutter test`), damit die durchgereichte Ausgabe zuordenbar bleibt; die Befehlsausgabe selbst bleibt unverändert (Entwurfsentscheidung). Meldungen auf stdout, exakt:
- Freigabe (eine Zeile): `Prüfung vor der Übergabe bestanden (flutter analyze + alle Tests grün) – Übergabe freigegeben.`
- Sperrung (drei Zeilen): `ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen (Schritt: <flutter analyze | flutter test>).` / `Keine Übergabe an die nächste Rolle. Fehler beheben und erneut ausführen:` / `  dart run tools/pre_handover_check.dart` (dritte Zeile mit zwei Leerzeichen eingerückt).

Entwurfsentscheidung: Der Platzhalter aus Annahme 5.3 wird durch den tatsächlich fehlgeschlagenen Schritt ersetzt, weil Kriterium 4 den benannten Schritt verlangt; ist beides rot, wird nur der erste genannt (analyze läuft zuerst, dessen Fehler ist zuerst zu beheben). Exit-Codes: 0 bei Grün, sonst Exit-Code des ersten fehlgeschlagenen Schritts; 2 mit einzeiliger deutscher Meldung, wenn das Skript nicht von der Projektwurzel läuft (kein `pubspec.yaml` im Arbeitsverzeichnis) – Entwurfsentscheidung gegen verwirrende Fehlertexte. Typografie: Terminal-Proportionsschrift; Bewegung: keine.

**6. Leistung**

App-Kennzahlen (Bildrate, Startzeit, Speicher auf Fire HD 10 / Lenovo M10 Plus) sind nicht betroffen, da kein App-Code geändert wird. Budget für das Tooling auf der Factory-Hardware: eigener Overhead des Skripts unter 2 s (Start von `dart run`, keine eigenen Pakete, keine eigene Compile- oder Testarbeit); die Gesamtdauer entspricht der von `flutter analyze` plus voller Suite. Der Probe-Abnahmetest führt zwei verschachtelte Voll-Läufe aus (grün, rot) mit je 20 Minuten Timeout, typische Dauer einige Minuten; Speicherbedarf ein zusätzlicher `flutter test`-Prozess parallel zur äußeren Suite – auf der Factory-Hardware unkritisch. Eingehalten durch: das Skript führt die Schritte strikt sequenziell aus und leistet selbst keine schwere Arbeit.

**7. Tests**

- Unit-Tests: keine eigenen – Schrittfolge, Exit-Code-Weitergabe und Meldetexte sind vollständig durch den Probe-Abnahmetest abgedeckt; eine Zerlegung mit eigenem Unit-Test sichert nichts zusätzlich.
- Probe-Abnahmetest `test/abnahme/pre_handover_check_abnahme_test.dart` (Kriterien 1–4), Reihenfolge innerhalb der Datei:
  1. Grüner Lauf: `Process.run('dart', ['run', 'tools/pre_handover_check.dart'])`, Arbeitsverzeichnis Projektwurzel; erwartet Exit-Code 0 und `Übergabe freigegeben` in der Ausgabe. Timeout 20 Minuten.
  2. Roter Lauf: vorher Reste unter `test/zz_pre_handover_probe/` entfernen, dann zwei analyze-saubere Dateien dort anlegen: einen absichtlich fehlschlagenden Test mit dem Marker `PROBE_ABSICHTLICHER_FEHLSCHLAG` (im Testnamen und im `fail(...)`-Text) sowie einen Golden-Test `PROBE_GOLDEN_OHNE_REFERENZ` mit `matchesGoldenFile` auf eine nicht vorhandene PNG-Datei (autoUpdateGoldenFiles nicht gesetzt; Widget in `MaterialApp`-Hülle, damit ein Golden-Fehler entsteht und kein Build-Fehler). Skript starten; erwartet: Exit-Code ≠ 0, Ausgabe enthält `ÜBERGABE GESPERRT`, `Schritt: flutter test`, `Keine Übergabe an die nächste Rolle`, `dart run tools/pre_handover_check.dart` und beide Marker. `finally`: Probe-Verzeichnis löschen; am Ende prüfen, dass es nicht mehr existiert. Timeout 20 Minuten.
- README-Test `test/abnahme/uebergabepruefung_readme_test.dart` (Kriterium 5): liest `README.md` und prüft: Überschrift `Übergabeprüfung`, exakter Aufruf `dart run tools/pre_handover_check.dart`, `Entwicklung → Test`, `Test → Review`, die Sperrregel und die Sperr-Meldung in der allgemeinen Form (`ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen (Schritt: flutter analyze oder flutter test).` sowie `Keine Übergabe an die nächste Rolle.`).
- Widget-/Screenshot-Tests: keine neuen; die bestehenden App-Goldens laufen unverändert im vom Skript gestarteten Lauf mit und wirken dort als zusätzliche Prüfung.

**8. Prüfbarkeit**

- Kriterium 1 [test]: ✔ – roter Lauf mit absichtlich fehlschlagendem Test; Ausgabe enthält `PROBE_ABSICHTLICHER_FEHLSCHLAG`; die Löschung der Probe-Datei prüft der Probe-Test selbst am Ende.
- Kriterium 2 [test]: ✔ – Golden-Test ohne Referenzdatei im selben roten Lauf; Ausgabe enthält den Golden-Fehlschlag (`PROBE_GOLDEN_OHNE_REFERENZ` bzw. `Golden`), Exit-Code ≠ 0.
- Kriterium 3 [test]: ✔ – grüner Lauf mit Exit-Code 0 und Freigabe-Meldung.
- Kriterium 4 [test]: ✔ – Ausgabe des roten Laufs enthält gesperrte Übergabe, fehlgeschlagenen Schritt und erneuten Aufruf.
- Kriterium 5 [test]: ✔ – README-Test prüft alle geforderten Inhalte.
- Kriterium 6 [manuell]: ✔ – die Registry liegt außerhalb des Repos, kein Abnahmetest kann sie sehen; [manuell] ist daher die passende Prüfart. Manuelle Prüfung: Eintrag `dart run tools/pre_handover_check.dart` als verpflichtender Schritt vor Entwicklung → Test und Test → Review vorhanden; bei rotem Gate kommt keine Übergabe zustande.

**9. Zuordnung zu den Arbeitspaketen**

- AP1 (Kriterien 1–4): legt `tools/pre_handover_check.dart` (Entwicklung) und `test/abnahme/pre_handover_check_abnahme_test.dart` (Rolle Test, gemäß Hinweis der Spezifikation) an.
- AP2 (Kriterien 5–6): benötigt AP1; ergänzt `README.md` um den Abschnitt „Übergabeprüfung“ und legt `test/abnahme/uebergabepruefung_readme_test.dart` an (Test durch Rolle Test). Die Registry-Verankerung (Kriterium 6) geschieht außerhalb des Repos durch die Factory bzw. den Owner; im Repo entsteht keine Registry-Datei.
- Reihenfolge und Schnitt unverändert aus der Spezifikation: AP1 vor AP2.

**10. Risiken**

- Pipeline-Laufzeit: jeder `flutter test`-Gesamtlauf enthält künftig zwei verschachtelte Voll-Läufe (grün + rot) – bekannter offener Punkt der Spezifikation, bei Bedarf später optimieren.
- Analyzer-Strenge: `flutter analyze` ist bei Infos/Warnings fatal. Sind Probe-Test oder Probendateien nicht lint-sauber, scheitert der rote Lauf an analyze statt an flutter test und die Kriterien 1/2 schlagen fehl. Gegenmaßnahme: lint-saubere Vorlagen, keine ungenutzten Imports, const korrekt.
- Verschachtelte flutter-Prozesse: der Startup-Lock wird nur während des Startups gehalten, parallele Läufe warten kurz; Goldens werden nur gelesen, Failure-Bilder schreiben eindeutig benannte Dateien – Konflikte als unwahrscheinlich eingestuft.
- Harte Prozessabbrüche (kill) können Probendateien zurücklassen; der Probe-Test entfernt Reste vor jedem roten Lauf.
- Abweichende Exit-Codes des flutter-Tools (z. B. Tool-Absturz) werden 1:1 durchgereicht – die Sperrung greift in jedem Fall.
- Flaky-Tests sperren nun Übergaben; laut Spezifikation sind sie im jeweiligen Issue zu stabilisieren, nicht durch Umgehen des Gates.
- Windows wird nicht unterstützt (Factory läuft unter Linux, `flutter` liegt im PATH).
