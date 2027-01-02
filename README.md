# Wizzydo

Spielerische Lernapp mit Sammel-Gamification für Vorschulkinder bis 4. Klasse.
Der Prototyp „Puzzeln & Stickerbuch“ ist ein spielbares Bild-Puzzle (3×3, per
Touch) mit Stickerbuch-Belohnung: Jedes gelöste Puzzle deckt 1 von 3 Teilen
eines Stickers auf, nach 3 Puzzles ist der Sticker komplett – 15 Puzzles füllen
das Buch mit 5 Stickern. Seit N10 gibt es das erste Mathe-Minispiel
„Zahlen-Schatzsuche“ (N10): Auf einer abenteuerlichen Karte öffnen Truhen
erst mit dem richtigen Rechenergebnis – die Aufgabe erscheint als
„Zauberspruch“, beantwortet über große Antwort-Kristalle (Antippen, keine
Tastatur). Bei richtiger Antwort wackelt die Truhe, klappt sichtbar auf und
zeigt Münzen und Edelsteine; ein Edelstein fliegt zur Fackel-Pille oben und
entzündet dort die Flamme der neuen Truhe (1,5 s nach der Antwort, Issue #11).
Seit N11 kommt der „Mathe-Markt“ (N11) dazu: Ein Marktstand mit
Waren und Preisschildern, an dem mit Münzen und Scheinen aus dem
Belohnungsbestand eingekauft wird – zusammenzählen, passend bezahlen,
Wechselgeld herausgeben, Stapel vergleichen und (ab Klasse 3)
Vielfach-Käufe („3 Tüten à 5 €“) sowie Teilen („18 Äpfel gerecht auf
3 Tüten“), komplett ohne Zeitdruck; in Klasse 4 gilt eine
Betrags-Obergrenze von 2.000 €, große Beträge legt das Kind mit mehreren
500-€-Scheinen (einen 1000-€-Schein gibt es nicht), sodass jede Aufgabe mit
höchstens sechs Tipps lösbar ist. Seit N12 rechnet das Kind im
„Blitz-Rechen-Duell“ (N12) gegen einen freundlichen gemalten Drachen um die
Wette: Wer zuerst 5 Sterne hat, gewinnt; Punkte laufen mit Streak-
Multiplikator (×2 ab 3, ×3 ab 5 richtigen in Folge), und drei Siege je Liga
steigen über Holz → Bronze → Silber → Gold und schalten Urkunden-Sticker
frei. Funki denkt je Aufgabe 12, 12, 14 bzw. 18 Sekunden in Stufe 1–4 minus
Liga-Index, nie unter 8 Sekunden (seit Issue #9 AP1 `max(8 s, [12, 12, 14, 18]
je Stufe − Liga)` – genug Zeit für Aufgaben wie „340 · 7“). Seit N13 wählt
das Kind alle vier Spiele über einen Home-Screen
(2×2-Karten, ganze Karte tappbar; seit AP1b im Bilderbuch-Stil mit
Illustration, Sternen und Fortschrittszähler). Falsche Antworten sind in
der Schatzsuche und im Mathe-Markt nur ein freundlicher Anreiz ohne Abzug;
im Rechen-Duell kostet eine falsche Antwort seit AP3 die laufende Aufgabe
(Funki bekommt den Stern, dargestellt wie sein Treffer nach Time-out), damit
Raten nicht zum Sieg führt; holt Funki den Punkt – nach Time-out oder nach
einer falschen Antwort –, steht im Band seit dem Trost-Auftrag (28.12.2026)
„Funki war schneller! Gleich klappt’s.“ statt des Lobs, bei richtiger Antwort
weiter „Super! Weiter geht’s!“; seit AP7 pausiert Funkis Uhr im Hintergrund sowie
bei Zeitsprüngen über 2 Sekunden, und nach der Rückkehr wartet Funki mindestens
2 Sekunden. Seit AP4 ist die richtige Antwort in Klasse 4
nicht mehr am Aussehen zu erkennen: Falsche Antworten enden auf genauso viele
Nullen wie die richtige (vorher war meist nur sie auf „000“) und liegen teils
nah, teils fern daneben; auf den Antwort-Kristallen der Schatzsuche stehen
sechsstellige Zahlen einzeilig und alle gleich groß. Seit AP5 gibt
es unterhalb der Klassen eine Einstiegsstufe für Vorschulkinder („Zählen und
Plus bis 10“); die Schwierigkeit lernt
sich automatisch aus dem Lernfortschritt (Einstiegsstufe, Klasse 1
Zahlenraum 20 bis Klasse 4 Zahlenraum 1.000.000, Entscheidung A): Ein
frischer Start beginnt wie bisher in Klasse 1, bei sechzehn von zwanzig
richtigen Antworten der letzten 20 geht es eine Stufe hoch (seit Issue #8,
vorher acht von zehn), nach drei Fehlern in Folge im selben Spiel
eine Stufe zurück (nie unter die Einstiegsstufe); ein abgelaufenes
Zeitfenster der Schatzsuche zählt nicht als Fehler und seit Issue #2 auch
nicht als Versuch für die Sterne – Nachdenken kostet keine Sterne, der
Hinweis „Fast! Probier es nochmal.“ steht nur nach einer falschen Antwort.
Dass Vorschulkinder von
Anfang an in der Einstiegsstufe beginnen, wählen Eltern im Eltern-Bereich
(langer Druck auf den Lautsprecher, seit Issue #85 hinter der
Erwachsenen-Sperre – einer Rechenaufgabe für Erwachsene; Abschnitt
„Rechen-Start“: Karte „Vorschule“ statt „Grundschule“); die Wahl gilt für alle drei Mathe-Spiele,
wird dauerhaft gespeichert und überlebt Neustart und Taskkill –
„Nochmal von vorn“ setzt auch sie zurück. Seit Issue #8 AP2 steht im
Eltern-Bereich bei gewählter „Grundschule“ darunter die Reihe „Stufe“ mit
vier Knöpfen „Stufe 1“ bis „Stufe 4“ (die aktuelle mit weißem Häkchen): Ein
Tipp stellt die Klasse direkt ein – das Antwortfenster wird geleert, der
Fehlerzähler steht auf 0, die Wahl gilt sofort für alle Mathe-Spiele,
wird dauerhaft gespeichert und überlebt den Neustart („Nochmal von vorn“
stellt wieder Stufe 1 ein); bei „Vorschule“ erscheint die Reihe nicht.
Belohnungen sind XP, Sterne, Münzen und Spiel-Sticker. Die App läuft vollständig
offline; Stickerbuch, Ligen, Urkunden, Lernstand, XP und Münzen werden dauerhaft
lokal in einer versionierten SQLite-Datenbank (`fortschritt.db`, drift,
WAL-Modus, atomare Transaktionen) gespeichert und beim App-Start geladen
(„Nochmal von vorn“ setzt bewusst alles zurück). Akustische Rückmeldung: eine leise
Hintergrundmusik-Schleife läuft ab App-Start durchgehend – im Hintergrund ist sie
stumm und startet bei der Rückkehr neu, auch wenn ihr Start gerade lief (Issue #88
AP3) –, dazu Sounds fürs
Einrasten, die Fehlablage und das gelöste Puzzle – gemeinsam stummschaltbar
über einen kindgerechten Schalter oben rechts (Standard: an, nicht
persistiert). Seit N9 sind Musik und Effekte getrennt balanciert, alle
Übergänge blenden sanft, und ein Lautstärke-Preset („Standard“ oder
„Kindergarten-Modus“ mit leiseren Effekten) ist per langem Druck auf den
Lautsprecher-Schalter einstellbar (seit Issue #85 öffnet der Lange Druck
zuerst die Erwachsenen-Sperre, erst nach gelöster Rechenaufgabe den
Eltern-Bereich) – sofort wirksam und dauerhaft gespeichert.
Seit dem UI-Upgrade (AP1a) entsteht zusätzlich der neue **Bilderbuch-Stil**
(`factory/KONVENTIONEN.md`): helle, verzauberte Optik mit Wizzy der Eule und
Funki dem Drachen, Schriften Fredoka/Nunito, Bonbon-Knöpfe, Kopfleiste mit
Zähler-Pillen, Sprechblase, Spruch-Band und unterer Navigation als gemeinsame
Bausteine in `lib/ui/` sowie der Home-Screen nach Entwurf `01_home`. Seit
AP1b ist dieser Home-Screen der **Start der App**: Wizzy begrüßt („Was spielen
wir heute?“), die 2×2-Karten mit Illustration, Sternen und Fortschritts-
zähler öffnen die Spiele, die untere Navigation führt zum Stickerbuch. Seit
AP2b läuft auch das **Puzzle** im Bilderbuch-Stil (Entwurf `02_puzzle`:
Kopfleiste mit Stern- und Münz-Pille, Fortschritts-Karte „Sticker N · Teil T
von 3“, Brett auf weißer Karte mit gestrichelten Feldern, Ablage-Teile mit
Stanzrand; seit AP8 folgt jedes Teil per Ein-Finger-Regel nur dem führenden
Finger und wird erst abgelegt, wenn der letzte aufliegende Finger losgelassen
wird) und die Belohnung nach einem gelösten Puzzle (Entwurf
`03_puzzle_geschafft`: „Super gemacht!“, großer Sticker, Teile-Balken, Badges,
„Weiter →“). Seit AP3a zeigt auch das **Stickerbuch** den Bilderbuch-Stil
(Entwurf `04_stickerbuch`): Kopfleiste „Mein Stickerbuch“ mit Stern-Pille,
die Reiter Puzzle/Schätze/Markt/Urkunden, die Buch-Seite mit Zähler „2 / 5“,
fünf Stickern in den Zuständen vollständig/aktuell (gelber Ring, Balken,
Play-Knopf)/verborgen (Schloss), Wizys Sprechblase („Noch 2 Puzzles bis zur
Blume!“) und die untere Navigation; die Reiter der Mathe-Spiele zeigen die
bisherigen Sticker-Motive dieser Spiele. Seit AP4 zeigt auch die
**Abschluss-Feier bei vollem Buch** den Bilderbuch-Stil (Entwurf
`10_buch_voll`): lila radialer Hintergrund mit einmalig einfallendem
Konfetti, „Buch voll!“ mit „Du hast alle 5 Sticker gesammelt.“, die Krone
auf Lichtschein mit dem jubelnden Wizzy, die Reihe der fünf Puzzle-Buch-
Sticker und die Knöpfe „Stickerbuch ansehen“ (Gelb) und „Nochmal von vorn“
(Weiß). Seit AP6b zeigt auch der **Mathe-Markt** den Bilderbuch-Stil (Entwurf
`06_mathe_markt`): Markise, Waren als Grafiken mit Preisschildern, Wizzys
Auftrag in der Sprechblase, der Tisch mit eigenem Spielgeld (Münzen und
Scheine mit Euro-Nennwerten, keine Abbilder echten Geldes) aus `assets/ui/`
und der Geld-Schlitten zum Antippen. Seit AP7a zeigt auch
das **Rechen-Duell** den Bilderbuch-Stil (Entwurf `07_rechen_duell`): Arena
mit `bg_arena`, Spielerkarten „Du“/„Funki“ mit Sternen, Funki als Grafik mit
Sprechblase, Spruch-Band und Antwort-Blasen. Seit AP9a beenden die
Schatzsuche, der Mathe-Markt und das Rechen-Duell ihre Runde mit dem
**gemeinsamen Rundenende** (Entwurf `09_rundenende`): „Runde geschafft!“ mit
Sternen, XP- und Münz-Badge, Karte „Neuer Sticker“ und den Knöpfen „Nochmal“ /
„Fertig →“; das Duell zeigt „Duell gewonnen!“/„Knapp!“ mit Spielstand und
Aufstiegs-Karte. In Schatzsuche und Mathe-Markt erscheint die Karte
„Neuer Sticker“ seit Issue #89 AP2 nur, wenn die Runde wirklich ein neues
Motiv freigeschaltet hat (Runden 1–4); ab der 5. Runde bleiben alle vier
Motive im Album und das Rundenende zeigt Sterne, XP und Münzen ohne
Sticker-Karte. Seit Issue #4 (AP1) zeigt die Sticker-Karte in der gewählten
Sammelwelt den Namen des Motivs, das sie auch zeigt – „Froschkönig“ neben dem
Frosch, „Hubschrauber“ neben dem Hubschrauber –, und der Vorlesetext nennt
diesen Namen; ohne gewählte Welt bleibt der Name des Spiel-Katalogs. Seit AP2
werden alle Aufträge, Sprechblasen und Hinweise
beim Anzeigen automatisch vorgelesen – über die Sprachausgabe des Geräts
(deutsche Stimme, ohne Internet): Wizys Begrüßung und Sätze, die Aufgaben
der drei Mathe-Spiele, Funkis Blase im Duell, die Hinweise nach einem Fehler,
das Lob, das Rundenende, Belohnung und Abschluss-Feier. Ein Tipp auf Wizys
Blase oder auf das Spruch-Band wiederholt den Text; in Duell und Schatzsuche
beginnt die Antwortzeit erst, wenn das Vorlesen zu Ende ist. Fehlt auf dem
Gerät eine deutsche Stimme, erscheint einmal pro Sitzung der Hinweis
„Vorlesen geht auf diesem Tablet nicht.“, und die App läuft sonst unverändert.

Seit AP1 der Spezifikation „Sticker-Welten: Prinzessinnen oder Fahrzeuge“
(Issue #38) erscheint beim ersten Start – sowie einmalig bei bestehenden
Spielständen ohne gespeicherte Welt-Wahl – vor dem Home-Screen der
**Weltwahl-Screen** (`lib/ui/weltwahl/weltwahl_screen.dart`) komplett ohne
Lesetext: Zwei große antippbare Bildkarten zeigen Mädchen
(`assets/ui/sticker_prinzessin.png`) und Junge (`assets/ui/sticker_polizei.png`),
geführt über die Offline-Sprachausgabe (automatische Eingangsfrage,
Lautsprecher-Knopf oben rechts zum Wiederholen, Bestätigung nach dem Antippen
mit kurzer Blende ≤ 1,2 s). Die Wahl (`prinzessinnen` oder `fahrzeuge`, nie das
Geschlecht) wird lokal in der Tabelle `welt_wahl` der SQLite-Datenbank
`fortschritt.db` (seit AP2 Schema-Version 3, schrittweise Migration von Version 1
und 2 unter vollständigem Erhalt bestehender Sticker) gespeichert und gelangt über eine
Allowlist und weltneutrale Routennamen in keinen Fehlerbericht.

Seit Issue #87 („Spielstand schützen“, AP1 bis AP3) verwirft der App-Start den
Spielstand nur noch bei einer **echt beschädigten** `fortschritt.db`
(Umbenennung in `fortschritt.db.defekt`, leerer Start – wie bisher; ist schon
eine Sicherung vorhanden, in `fortschritt.db.defekt-2`, `-3` … – eine
vorhandene Sicherung wird nie gelöscht oder überschrieben): Eine
gesperrte Datei oder ein I/O-Fehler wird beim Öffnen bis zu fünfmal wiederholt
(500 ms Abstand); hält die Störung an, startet die App ohne Spielstand, und
die Datei bleibt für den nächsten Start erhalten. Schlägt die Migration der
Datenbank fehl, erscheint über dem Startbildschirm einmalig der kindgerechte
**Hinweis-Dialog „Oh, hoppla!“** (Schatztruhe, ein tröstlicher Satz, Knopf
„Weiter“; der Satz wird vorgelesen, die Zurück-Taste wirkt wie „Weiter“), nach
„Weiter“ ist die App vollständig nutzbar – Weltwahl und Fortschritt laufen
dann wie beim ersten Start, nur im Speicher: `fortschritt.db` bleibt in einer
solchen Sitzung byte-identisch auf der Platte und wird erst wieder
beschrieben, wenn ein Start erfolgreich geladen hat.

Seit AP2 und AP3 derselben Spezifikation haben **beide** Sammelwelten ihr
eigenes 15-Slot-Stickerbuch und ihre eigene „Buch voll“-Feier im Bilderbuch-Stil:
- **Prinzessinnen-Welt (Mädchen, AP2):** 15 Motive (Prinzessin, Kutsche, Schuh,
  Spiegel, Fee, Frosch, Diadem, Schmuckkasten, Schwan, Teeparty, Einhorn, Krone,
  Schloss, Zauberstab, Herz) im 3×5-Raster (Querformat 5×3) auf Rosa-Flieder-
  Verlauf (`#FFE0EE` → `#E5C9F5`) mit goldener Doppellinie (`#E0A83A`) und
  dezenter Eck-Deko (Krone, Herz, Zauberstab), 15 Sternen ohne Ziffern in der
  Kopfzeile sowie eigener Prinzessinnen-Feier (`feier_prinzessinnen`:
  Goldfunken, Herzen, Regenbogenbogen).
- **Fahrzeug-Welt (Jungen, AP3):** 15 Motive (Polizei, Krankenwagen, Traktor,
  Müllauto, Flugzeug, Hubschrauber, Schiff, Motorrad, Kran, Lastwagen, Bagger,
  Feuerwehr, Rennauto, Zug, Rakete) im selben 3×5-/5×3-Raster auf hellblauem
  Verlauf (`#BEE3FA` → `#E8F4FF`) mit marineblauem Rahmen (`#1F4E79`) und
  gelben Diagonalstreifen (`#FFC72C`), Zielfahnen-Karo an den Ecken sowie
  eigener Fahrzeug-Feier (`feier_fahrzeuge`: blau/gelbes Konfetti und wehende
  Zielfahne).

In beiden Welten folgt auch die Sticker-Vergabe nach einem Spiel (Puzzle-
Belohnung, Fortschritts-Karte, Schatz-/Markt-Sticker, Duell-Urkunden) den 15
Slots der gewählten Welt. Der Freischaltstand liegt weltunabhängig in 15 Slots
(Tabelle `sticker_slots`, Schema-Version 3); bestehende Spielstände werden
verlustfrei überführt. Beide Feiern schließen nach etwa 6 Sekunden von selbst
und kehren zum Buch zurück; im vollen Buch öffnet der Feier-Knopf in der
Kopfzeile sie erneut. Fällt der letzte Sticker in einem der Mathe-Spiele,
erscheint die Feier erst nach dem Zurückkehren vom Spiel. Der Vorlagenordner
`design/sticker-welten/` ist nach der 1:1-Übernahme aller 21 PNGs seit AP3 aus
dem Repo entfernt. Seit AP4 schalten Eltern die Sticker-Welt jederzeit im
Eltern-Bereich (langer Druck auf den Lautsprecher-Knopf, Abschnitt
„Sticker-Welt“ mit den Vorschaubildern Prinzessin/Polizeifahrzeug und der
Bestätigungszeile „Die Sticker deines Kindes bleiben erhalten.“) um – die Wahl
speichert sofort in `welt_wahl` (`fortschritt.db`), eine erneute Startauswahl
unterbleibt, und der weltunabhängige 15-Slot-Fortschritt zählt in der neuen
Welt (und bei jedem Wechsel zurück) nahtlos weiter.

Seit Issue #88 AP1 steht das Rechen-Duell still, solange der Eltern-Bereich
geöffnet ist (schon während der Erwachsenen-Sperre bis zum Schließen des
Sheets), ein Bottom-Sheet offen ist oder die App im Hintergrund läuft: Funkis
Uhr und das Feiern werden nicht nachgeholt, Funki kann in der Zeit nicht
gewinnen; nach dem Schließen bzw. der Rückkehr läuft das Duell an gleicher
Stelle mit mindestens 2 s Bedenkzeit weiter. Seit Issue #88 AP2 hängt auch
die **Zahlen-Schatzsuche** an derselben zentralen Pausensteuerung
`lib/core/pause/`: Mit offenem Eltern-Bereich, offenem Bottom-Sheet oder im
Hintergrund steht der Spiel-Loop der Karte still – Spielzeit, das Zeitfenster
der aktuellen Truhe und der Lauf zur nächsten Truhe laufen nicht ab und werden
nicht nachgeholt; nach dem Schließen bleibt ein Fenster genau so lange offen,
wie es beim Öffnen offen war. Seit Issue #88 AP5 hängt auch der **Mathe-Markt**
an dieser Steuerung: Sein Ticker startet mit der Runde, steht bei offenem
Eltern-Bereich, offenem Bottom-Sheet und im Hintergrund still (das Lob läuft
nach dem Schließen an gleicher Stelle weiter) und endet mit dem Rundenende –
ebenso der Duell-Ticker nach „Duell gewonnen!“/„Knapp!“: Nach Rundenende und
im Hintergrund führen Markt und Duell keine Tick-Callbacks mehr aus (Akku und
Wärme auf Fire HD 10 / M10), ein Ticker wird nur bei Bedarf neu gestartet
(Rückkehr ins laufende Spiel, „Nochmal“). Puzzle nutzt diese Steuerung nicht;
die Musik regelt die HomeShell am Lifecycle (Issue #88 AP3).

Seit Issue #88 AP4 hat das Einrichten der Sprachausgabe („Vorlesen“, AP2) eine
Zeitgrenze von 3 Sekunden: Hängt die Engine des Tablets beim Prüfen der
deutschen Stimme oder beim Binden, gilt das Einrichten als gescheitert – die
App läuft ohne Stimme weiter, die Antwort-Timer von Duell und Schatzsuche
(starten sie erst nach dem Vorlesen) laufen nach höchstens 3 s, das Spiel
bleibt bedienbar, und der einmalige Hinweis „Vorlesen geht auf diesem Tablet
nicht.“ erscheint. Eine Spätantwort der Engine ändert nichts mehr; in
derselben Sitzung wird nicht erneut versucht, der nächste Spielstart (Duell,
Schatzsuche, Markt, Puzzeln) erlaubt den nächsten Versuch. Die Spiele starten
das Einrichten beim Öffnen entkoppelt, es blockiert weder Rundenbeginn noch
Start.

Seit AP1 der
Spezifikation „Fehlerberichte an Sentry“ (überarbeitet in AP6) entscheidet die
App zur Bauzeit anhand des Schlüssels `FEHLERBERICHTE_DSN` und der Umgebung
`FEHLERBERICHTE_UMGEBUNG`, ob Abstürze und Fehler an Sentry gemeldet werden:
Nur ein mit `https://` beginnender Schlüssel initialisiert Sentry vor dem
App-Start; ohne Schlüssel (Tests, lokale Bauten) startet die App unverändert
ohne jeden Sentry-Aufruf. Release-Builds melden nicht unter der Umgebung `test`
(oder leer / unaufgelöstem Platzhalter) – erst eine Produktiv-Umgebung (z. B.
`produktion`) zusammen mit einem gültigen Schlüssel aktiviert die
Fehlerberichte. Fehlerberichte werden **nur bei Fehlern und Abstürzen**
versendet – **keine Sitzungen und keine Sitzungsmeldungen** bei App-Start oder
Wechsel in den Hintergrund (`enableAutoSessionTracking = false`). Gemeldet
werden ausschließlich technische Diagnosedaten (Fehlerart, Code-Stellen, App-
und Android-Version, Gerätemodell) – **keine Nutzer-ID, keine Geräte-ID und
keine Installations-ID**, weder aus Dart noch aus dem nativen Android-Teil
(`beforeSend`-Filter in Dart und im nativen Android-SDK in `MainActivity.kt`
entfernen Nutzer- und Geräte-/Installations-Kennungen vor dem Versand; die
Installationsdatei des SDK trägt schon vor dessen Start eine für alle Geräte
gleiche Kennung, darum gilt das auch für Berichte der letzten Sitzung), sowie
keine Namen, Eingaben, Spielstände, Standorte oder Bildschirmfotos. Die
Berechtigung INTERNET bringt das Sentry-SDK (`io.sentry:sentry-android`)
bereits zur Bauzeit ins APK – ein Bau mit Schlüssel sendet damit schon jetzt;
am Artefakt prüft das `test/abnahme/release_apk_abnahme_test.dart`. Seit AP2
ist sie zusätzlich im Quell-Manifest deklariert
(`android/app/src/main/AndroidManifest.xml`, einzige dort deklarierte
Berechtigung) – die vom Owner freigegebene Ausnahme für die sonst offline
laufende App: Das Netz wird nur für Fehlerberichte genutzt, ohne Netz
funktioniert die App unverändert weiter. Seit AP3 meldet jede Stelle, die
einen Fehler bewusst abfängt und weiterläuft (Audio, Datei- und Datenbank-
Ablagen, Motiv-Laden mit Malerei-Fallback, Vorlesen), ihn über den
Fehlerkanal (`lib/fehlerberichte/fehler_melder.dart`, `meldeGefangenenFehler`)
mit Fehler und Stacktrace – nur technische Angaben als Kontext, wiederkehrende
Fehler gebremst; das Inventar aller Fangstellen steht in
`docs/fehlerberichte.md`, ein Wachtest hält es aktuell. Seit AP4 enthält jeder
Fehlerbericht einen **Breadcrumb-Verlauf** nur für Navigation und Fehler: Jeder
Routenwechsel (Spiel, Liga-Übersicht, Eltern-Blatt) hinterlässt Art und
weltneutralen Routennamen, jeder gemeldete Fehler einen Eintrag mit nur der
Fehlerart – nie Argumente, Texte oder Eingaben aus der Oberfläche (alle
automatischen Breadcrumb-Quellen des SDK sind aus, eine Allow-Liste lässt nur
`navigation`/`error` durch).

## Voraussetzungen

- Flutter **stable** (entwickelt und geprüft mit Flutter 3.50.0 / Dart 3.14.0)
- Kein Konto, keine Geheimnisse für den normalen Betrieb – die App läuft
  komplett offline; die einzige Berechtigung des APK mit Netzwirkung ist
  INTERNET, und die braucht nur der Fehlerbericht-Dienst (ohne Schlüssel
  wird dessen SDK nicht initialisiert). Nur der Auslieferungsbau mit
  Fehlerberichten bekommt den Sentry-Schlüssel zur Bauzeit per
  `--dart-define` (siehe „Konfiguration“); im Repo und im Code steht kein
  Schlüssel.
- Für das Vorlesen (AP2): eine **deutsche Stimme in der Sprachausgabe des
  Geräts** (Android-Text-to-Speech, lokal installiert; die App lädt keine
  Stimme und nichts aus dem Netz und braucht dafür keine Berechtigung). Fehlt
  die Stimme, erscheint der Hinweis „Vorlesen geht auf diesem Tablet nicht.“ –
  die App läuft dann ohne Vorlesen weiter. Ob auf dem Fire HD 10 eine deutsche
  Stimme vorhanden ist und ob Tempo und Stimmqualität passen, prüft der Owner
  auf dem Gerät (offener Punkt der Spezifikation).

## Befehle

**Android-SDK:** Die Factory ruft vor jedem Bau `dart run tools/android_sdk_setup.dart` auf. Das Werkzeug lädt fehlende SDK-Komponenten von dl.google.com, überspringt vorhandene und meldet SDK und JDK selbst per `flutter config` an. Kein manueller Schritt nötig.

| Zweck | Befehl |
| --- | --- |
| Vorbereiten (Packages laden) | `flutter pub get` |
| Android-SDK einrichten | `dart run tools/android_sdk_setup.dart` |
| Statische Prüfung | `flutter analyze` |
| Tests (Unit + Widget) | `flutter test` |
| Abnahmetests | `flutter test test/abnahme` |
| Prüfung vor der Übergabe – verpflichtendes Gate vor Entwicklung → Test und Test → Review (siehe „Übergabeprüfung“; `flutter analyze` + `flutter test` über alle Dateien unter `test/` in einem Lauf; Ausgabe unverändert, Exit-Code 0 nur bei beiden grün, sonst Exit-Code des ersten fehlgeschlagenen Schritts) | `dart run tools/pre_handover_check.dart` |
| APK bauen (Zielgeräte arm32 + arm64, minSdk 28, ohne Fehlerberichte) | `flutter build apk --release --target-platform android-arm,android-arm64` |
| APK bauen (aktueller Registry-Befehl, mit Fehlerberichten) | `flutter build apk --release --target-platform android-arm64 --dart-define=FEHLERBERICHTE_DSN={fehlerberichte.dsn} --dart-define=FEHLERBERICHTE_UMGEBUNG={fehlerberichte.umgebung}` |
| APK bauen (Zielgeräte-Auslieferung inkl. 32-Bit, Ziel-Befehl für Registry) | `flutter build apk --release --target-platform android-arm,android-arm64 --dart-define=FEHLERBERICHTE_DSN={fehlerberichte.dsn} --dart-define=FEHLERBERICHTE_UMGEBUNG={fehlerberichte.umgebung}` |
| APK verifizieren (minSdk, Icon, Rename, Sound-Dateien, Assets, ABIs, Signaturzustand) | `dart run tool/verify_apk.dart` |
| APK zusätzlich auf beide Ziel-ABIs (`arm64-v8a` + `armeabi-v7a`) prüfen | `dart run tool/verify_apk.dart --require-arm32` |
| Build-relevante PR-Änderung erkennen – Prüfbau-Entscheidung nach Änderungsliste (ein geänderter Pfad pro Zeile; build-relevant = Pfad unter `android/` oder `tool/`, Endung `.gradle`/`.gradle.kts`, Name `pubspec.yaml`; ohne Treffer `BAU-ENTSCHEIDUNG: übersprungen …` und Exit-Code 0, mit Treffer seit AP1 Sperre `ERGEBNIS: FEHLGESCHLAGEN (Bau)` mit Exit-Code 2, bis der Prüfbau mit dem Pipeline-Befehl folgt) | `dart run tool/verify_build_change.dart --geaendert <datei>` |
| Lokal starten (Gerät/Emulator nötig) | `flutter run` |

Die beiden `--dart-define`s der Fehlerberichte setzt nur die Factory beim Bau
zur Auslieferung (`{fehlerberichte.dsn}` und `{fehlerberichte.umgebung}`
sind Platzhalter aus der Registry, keine Werte). Läuft der Befehl unbelegt
(Platzhalter oder leerer Schlüssel), beginnt der Schlüssel nicht mit `https://`
und die App startet ohne Sentry – wie jeder lokale Bau. Mit Schlüssel
initialisiert `main()` Sentry vor `runApp` (`lib/fehlerberichte/`).

Das Release-APK liegt nach dem Build unter `build/app/outputs/flutter-apk/app-release.apk`.
Seit AP12 sperrt `android/app/build.gradle.kts` 32-Bit-ARM (`armeabi-v7a`) nicht
mehr aus: Die gepackten ABIs folgen den über `--target-platform` angeforderten
Plattformen (`android-arm,android-arm64` liefert `armeabi-v7a` + `arm64-v8a`,
komprimierte `.so`-Bibliotheken via `useLegacyPackaging = true` halten das
Dual-ABI-APK weit unter dem 40-MB-Budget). Hinweis zum aktuellen Stand der
Factory-Registry: Dort steht derzeit noch `--target-platform android-arm64`,
deshalb enthält der aktuelle Vorbau nur `arm64-v8a` (28,4 MB vor
`useLegacyPackaging`); erst nach Ergänzung des Registry-Bau-Befehls um
`android-arm` enthält das ausgelieferte Release-APK auch `lib/armeabi-v7a/`.
Der Bau braucht ein Android SDK (`ANDROID_HOME`);
die SDK-Verfügbarkeit auf den Rollen-Runnern schwankte am 24.11.: Auf einem
Runner mit SDK lief der Release-Build durch und wurde am Artefakt verifiziert,
auf Runnern ohne SDK scheitert er mit „No Android SDK found“ (Umgebung, kein
Codebefund – Quell-Verträge bleiben grün).
Sideload auf dem Gerät: Datei übertragen, antippen und „Unbekannte Apps
installieren“ erlauben; minSdk ist Android 9 (API 28). Signatur (seit
Issue #84): Das Projekt baut das Release-APK ohne jeden Schlüssel – der
`release`-Build-Typ setzt keine Signatur-Konfiguration, kein Gradle-Skript
liest Signier-Geheimnisse, das Bau-Artefakt unter
`build/app/outputs/flutter-apk/app-release.apk` ist unsigniert (kein APK
Signing Block, keine Signaturdateien unter `META-INF`). Die Factory signiert
das fertige Artefakt bei der Auslieferung mit dem Schlüssel aus dem
Environment `wizzydo` (Registry `deploy.signieren`, Voraussetzung PR #148 in
software-factory), damit alle Releases denselben Fingerabdruck tragen. Das
ist ein Signaturwechsel gegenüber allen Releases bis v1.5.0 (Debug-Schlüssel
des Runners): Auf dem Tablet ist einmalig eine Neuinstallation nötig (alte
App deinstallieren, das löscht ein einziges Mal den Spielstand – Entscheidung
des Owners); danach installieren folgende Releases als Update, ohne dass
Spielstand oder Einstellungen verloren gehen. Die unsignierte Bau-APK selbst
ist nicht installierbar. Die App läuft fix im
Portrait-Modus (Manifest + `SystemChrome` in `lib/main.dart`).

Hinweis zu den Tests (seit AP10): `dart_test.yaml` setzt keine
`concurrency: 1`-Einschränkung mehr – `flutter test` läuft parallel mit der
Standard-Parallelität des Runners (`timeout: 3m`). Keine Testdatei baut mehr
das Release-APK innerhalb von `flutter test`; alle APK-Prüfungen (minSdk 28,
Icon inkl. Originalpfade, Rename `Wizzydo` / `de.wizzydo.prototype`,
Sound-Dateien, Offline-Assets, Manifest-Verträge, Signaturzustand und Größenbudget)
laufen im Bau-Schritt über die Factory-Prüfungen (`apk/minsdk`, `apk/icon`)
sowie `dart run tool/verify_apk.dart`. Doppelte Pixel-Goldens desselben Screens
sind zusammengelegt: Jeder Screen hat genau eine kanonische Golden-Suite –
die meisten unter `test/abnahme/goldens/`, das Rundenende seit Issue #4 in
`test/golden/runden_ende_golden_test.dart` (`goldens/rundenende_*`, beide
Welten × Schatz/Markt × beide Größen); dazu liegt in
`test/golden/duell_golden_test.dart` der AP3-Verlustvergleich
(`duell_rundenverlust`). Text-Prüfungen von `README.md`,
`pubspec.yaml` und `build.gradle.kts` sind auf echte Wachtests reduziert
(Datenschutz-Wachtest in `test/fehlerberichte/datenschutz_wachtest_test.dart`,
Testsuite-Wachtest in `test/testsuite_wachtest_test.dart`).
Laufzeit auf einem 2-Kern-Runner (Messung vom 17.12., Issue #44): Die
Standard-Parallelität des Runners arbeitet dort eine Testdatei nach der
anderen ab; das Übersetzen je Datei kostet 2–10 s, der Rest ist Laufzeit.
25 der 49 Testdateien unter `test/abnahme/` brauchten so 23 Minuten
(261 Tests; hochgerechnet rund 45 Minuten für den ganzen Ordner), die volle
Suite entsprechend länger – wer den Befehl mit einer 10-Minuten-Grenze
aufruft, muss ihn in Teilen laufen lassen. Messung vom 18.12.: Parallel
gestartete Teile (drei `flutter test`-Aufrufe mit je etwa einem Drittel der
Dateien) nutzen beide Kerne aus – außerhalb `test/abnahme/` 89 Dateien in
rund 5 Minuten, `test/abnahme/` 49 Dateien in zwei Ladern à rund 8 Minuten.

## Übergabeprüfung

Regel: Vor jeder Übergabe an die nächste Rolle – beide Übergabepunkte
(Entwicklung → Test, Test → Review) – führt die abgebende Rolle aus der
Projektwurzel verpflichtend das Gate aus (nach dem Vorbereitungsschritt
`flutter pub get`, weil `dart run` die Paketkonfiguration braucht):

```
dart run tools/pre_handover_check.dart
```

Das Skript `tools/pre_handover_check.dart` (nur `dart:io`, kein Netz, keine
Secrets) führt erst `flutter analyze`, dann `flutter test` ohne Pfadargument –
also über alle Dateien unter `test/`, nicht nur die des aktuellen
Arbeitspakets – aus, reicht die Ausgabe beider Befehle unverändert durch
(je Schritt die Kopfzeile `[pre_handover_check] <Schritt>`) und endet mit
Exit-Code 0, wenn beide Schritte grün sind, sonst mit dem Exit-Code des ersten
fehlgeschlagenen Schritts (jedenfalls ≠ 0; Startfehler – nicht aus der
Projektwurzel aufgerufen oder `flutter` nicht startbar – enden mit Exit-Code 2).
Bei Erfolg steht am Ende die Freigabe-Meldung
`Prüfung vor der Übergabe bestanden (flutter analyze + alle Tests grün) – Übergabe freigegeben.`,
bei Fehlschlag dieser Sperr-Hinweis (allgemeine Form; das Skript setzt für
den Schritt den tatsächlich fehlgeschlagenen ein und stoppt dort – ist beides
rot, wird nur `flutter analyze` genannt, weil die Analyse zuerst läuft):

```
ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen (Schritt: flutter analyze oder flutter test).
Keine Übergabe an die nächste Rolle. Fehler beheben und erneut ausführen:
  dart run tools/pre_handover_check.dart
```

Sperrregel bei roter Suite: Bei roter Suite – wie bei roter Analyse oder
einem Startfehler, also bei jedem Exit-Code ≠ 0 – kommt keine Übergabe
zustande. Die abgebende Rolle behebt die Fehler (auch veraltete Goldens und
alte Abnahmetests, die durch ihre eigene Änderung ungültig wurden) und ruft
das Skript erneut auf; erst nach Exit-Code 0 mit der Freigabe-Meldung ist die
Übergabe freigegeben. So fallen nicht angepasste Goldens und alte
Abnahmetests schon vor der Übergabe auf statt erst beim Deployment. Die
Einbindung als eigener verpflichtender Schritt vor beiden Übergaben liegt in
der Registry der Factory (außerhalb dieses Repos, kein Projektcode); bei
Exit-Code ≠ 0 kommt dort keine Übergabe zustande.

## Projektstruktur

```
lib/main.dart                  Einstieg: Binding, Bau-Konstanten FEHLERBERICHTE_DSN/-UMGEBUNG, Start
                               über starteApp (mit oder ohne Sentry), Portrait-Lock, Laden des
                               Fortschritts aus DriftProgressStore vor runApp (im Test ohne
                               Dateizugriff) und runApp mit der App-Wurzel; Theme
                               (AppTheme.bilderbuch), Audio-, Progress-, StickerWelt- und (seit
                               AP2) VorleseScope über dem Navigator, seit Issue #88 AP1 außen der
                               PausenScope mit der zentralen PausenSteuerung (App-Wurzel meldet den
                               Hintergrundwechsel über AppLifecycleBeobachter, jedes modale
                               Bottom-Sheet über PausenNavigatorBeobachter), HomeShell als Start
                               (Test-Seams: soundBackend, presetStore, progressController,
                               progressStore, stickerWeltStore, vorleser, pausenSteuerung)
lib/core/pause/                Zentrale Pausensteuerung der Spiele (Issue #88 AP1): pausen_steuerung.dart
                               (`PausenSteuerung` als ChangeNotifier, `PausenGrund` elternbereich/
                               bottomSheet/hintergrund; `pausiert` = mindestens ein Grund aktiv;
                               `setzeGrund` idempotent, `grundHinzu`/`grundWeg` Tiefenzähler,
                               Benachrichtigung nur bei echter Änderung), pausierbar.dart
                               (`Pausierbar` mit pausieren/fortsetzen, `PausenKoppelung` ruft bei
                               jedem Wechsel von `pausiert` genau einmal), pausen_scope.dart
                               (`PausenScope.maybeOf`), app_lifecycle_beobachter.dart
                               (`AppLifecycleBeobachter`: alles außer `resumed` setzt den Grund
                               Hintergrund), app_bottom_sheet.dart (`AppBottomSheet.zeigen` als
                               Einstieg für modale Bottom-Sheets mit Pausenmeldung im try/finally;
                               `PausenNavigatorBeobachter` zählt jedes `ModalBottomSheetRoute`),
                               tick_zaehler.dart (seit Issue #88 AP5: Schnittstelle `TickZaehler`
                               mit `tickAufrufe`/`tickerAktiv`, Test-Seam – Duell- und Markt-Screen
                               zählen ihre Ticker-Callbacks)
lib/vorlesen/                  Vorlesen (AP2): vorleser.dart (Schnittstelle `Vorleser` +
                               stummer Test-Vorleser; seit Issue #88 AP4 `VorleserStatus`
                               ungeprueft/bereit/fehlgeschlagen und die Schnittstelle
                               `SprachAusgabe`: `initialisieren`, `sitzungBeginn`,
                               `einrichtenZeitgrenze`), geraete_vorleser.dart (Geräte-Sprachausgabe
                               über flutter_tts, de-DE, lazy oder vom Spielstart entkoppelt;
                               Issue #88 AP4: Das gesamte Einrichten endet nach 3 s
                               (Konstruktorparameter `einrichtenZeitgrenze`) – hängt die
                               Engine, Status fehlgeschlagen, kein speak, die Timer der
                               Spiele laufen weiter; Spätantwort zählt nicht, in der Sitzung
                               kein zweiter Versuch, `sitzungBeginn` erlaubt ihn; wählt nur
                               deutsche Offline-Stimmen – keine Netzwerk-Stimmen; Wachhund:
                               eine Wiedergabe ohne Ende-Meldung der Engine endet nach 5 s +
                               150 ms je Zeichen; Fehler beim Einrichten, Sprechen und Stoppen
                               höchstens dreimal je Vorleser gemeldet), vorlese_steuerung.dart (zentrale Steuerung:
                               melden mit Vorrang, Wiederholen, Stopp, Hinweis bei fehlender
                               Stimme; `spielStart`: startet das Einrichten einer `SprachAusgabe`
                               entkoppelt und erlaubt nach einem Fehlschlag den nächsten Versuch
                               (Issue #88 AP4); `vergessen`: Ein Text, der vom Bildschirm
                               verschwindet, gilt nicht mehr als vorgelesen – kommt er wieder,
                               liest die Steuerung ihn erneut),
                               vorlese_scope.dart (Scope + `vorleseSichtbar`: nicht unter
                               TickerMode-aus/verdeckter Route), vorlese_meldung.dart (Meldung
                               eigener Texte; Sprechblase, Spruch-Band und Meldung rufen beim
                               Verschwinden `vergessen`), vorlese_texte.dart (gesprochene Formen)
lib/fehlerberichte/            Fehlerberichte (AP1/AP6; Issue #38 AP1): fehlerberichte_konfiguration.dart
                               (reine Entscheidung `aktiv`/`fehlerberichteAktivFuerBuild`: Release-Builds
                               melden nicht unter `test`, leer oder Platzhalter),
                               fehlerberichte.dart (`fehlerberichteAktiv`: Schlüssel beginnt mit
                               https://), app_start.dart (`starteApp` – ohne aktiven Betrieb App wie
                               bisher, sonst `SentryFlutter.init` mit `appRunner` und anschließendem
                               nativen Android-Filter vor `runApp`; Starter und Bereiniger
                               injizierbar), sentry_optionen.dart (`konfiguriereSentryOptionen`: nur
                               bei Fehlern, `enableAutoSessionTracking = false`, keine Sitzungen,
                               `beforeSend = bereinigeSentryEvent` entfernt Nutzer- und
                               Geräte-/Installations-ID sowie nicht erlaubte Tags/Kontexte/Extra und
                               Welt-/Geschlechtshinweise, `WeltNeutraleRouten`, keine Screenshots/
                               View-Hierarchie/Tracing/Replay/Feedback, Breadcrumb-Allow-Liste
                               navigation/error), fehler_kanal.dart (AP3: schmale Schnittstelle
                               `Fehlerkanal`, produktiv `SentryFehlerkanal` → `Sentry.captureException`
                               nur bei aktivem SDK, für Tests tauschbar; AP4: `fuegeBreadcrumbHinzu`
                               → `Sentry.addBreadcrumb`, Datentyp `FehlerBreadcrumb` mit Kategorie
                               navigation/error, Art push/pop/replace/remove/fehler und Name =
                               Routenname bzw. Fehlerart, Abbildung `sentryBreadcrumb`),
                               fehler_melder.dart (AP3: `meldeGefangenenFehler` als Einstieg aller
                               Fangstellen – seit AP4 vorher ein Fehler-Breadcrumb über denselben Kanal,
                               `FehlerMitKontext` für technischen Kontext, `Fehlermeldebremse`
                               gegen das Fluten der Berichte), navigations_breadcrumbs.dart (AP4:
                               `NavigationsBreadcrumbObserver` am Wurzel-Navigator, nur Routenname
                               und Wechselart; unbenannte Routen und der Start ohne Eintrag)
lib/sperre/                    Erwachsenen-Sperre (Issue #85 AP1): sperre_aufgabe.dart (`SperreAufgabe` a × b mit
                               a, b aus 12–19, a ≠ b, Text exakt „a × b“ mit U+00D7; `erzeugeSperreAufgabe`),
                               sperre_logik.dart (reine Dart-Logik `SperreLogik`: Ziffern bis 3, Löschen,
                               Anzeige als Zahl oder „—“, `bestatigen` → richtig/falsch mit neuer Aufgabe/
                               abgebrochen nach drei Fehlern), sperre_dialog.dart (`ErwachsenenSperreDialog`,
                               `zeigeErwachsenenSperre(context, hinweis:, rng:)` → `true` nur bei bestandener
                               Aufgabe; `SperreKeys` sperre_dialog/sperre_aufgabe/sperre_antwort/sperre_ziffer_N/
                               sperre_zurueck/sperre_bestatigen/sperre_schliessen, `SperreTexte`) – seit Issue #85 AP1 vor
                               „Nochmal von vorn“ in der Feier (home_shell.dart) und seit AP2 vor dem Eltern-Bereich
                               (eltern_sheet.dart: `showElternBereich` zeigt zuerst die Sperre)
lib/welten/                    Sticker-Welten-Kern (Issue #38 AP1/AP4): sticker_welt.dart (`StickerWelt`,
                               `StickerWeltStore`, `InMemoryStickerWeltStore`), sticker_katalog.dart
                               (`StickerMotiv`, `StickerKatalog` mit je 15 Motiven in Slot-Reihenfolge
                               0–14 für Prinzessinnen und Fahrzeuge sowie Wahl-Vorschaubildern; seit
                               Issue #4 trägt jedes Motiv einen Anzeigenamen `name`, je Welt aus
                               `prinzessinnenNamen`/`fahrzeugeNamen` seinem `schluessel` zugeordnet;
                               seit Issue #89 AP1 `freigeschalteterSlotFuerDuellUrkunde`: der Slot, den eine
                               Duell-Urkunde bei gegebenem Stand wirklich freischaltet – feste Slots
                               13/14, sonst der nächste fehlende),
                               welt_zustand.dart (`WeltZustand` als `ChangeNotifier` für Start-Laden,
                               geordnete Schreibkette `ausstehendeSpeicherungen` und sofortiges Speichern)
lib/data/welt_wahl.dart        SQLite-Anbindung der Welt-Wahl (Issue #38 AP1): `WeltWahlDao`
                               (`liesWahl`/`speichereWahl` auf Singleton-Zeile `id = 1` in `welt_wahl`,
                               ohne Geschlechtsfeld) und `DriftStickerWeltStore` (teilt sich die
                               `FortschrittDb`-Verbindung mit `DriftProgressStore`)
lib/stickerbuch/               Stickerbuch-Design je Welt (Issue #38 AP2/AP3): stickerbuch_design.dart
                               (`StickerBuchDesign` mit Hintergrund, Rahmen, Deko-Stil, Slot-Farben
                               und Feier-Stil; `designsFuer(welt)` für `prinzessinnen` und
                               `fahrzeuge`, Referenz `einheitsDesign`),
                               stickerbuch_keys.dart (`StickerbuchKeys`: Raster, Slots, Deko,
                               Sterne, Feier-Knopf), stickerbuch_screen.dart (Weiterleitung auf den
                               kanonischen Screen in lib/ui/screens/sticker_book)
lib/feier/                      Weiterleitung auf die kanonische „Buch voll“-Feier (Issue #38 AP2):
                               buch_voll_feier.dart → lib/ui/screens/book_complete/
lib/ui/screens/home/           Home-Screen (01_home, home_screen.dart) und seit Issue #87 AP2 der
                               Hinweis-Dialog beim Start (spielstand_hinweis_dialog.dart:
                               `SpielstandHinweisDialog`, `SpielstandHinweisRoute`, `zeigeSpielstandHinweis`,
                               `SpielstandHinweisBeimStart`, `SpielstandHinweisKeys`, `SpielstandHinweisTexte`)
lib/ui/weltwahl/               Auswahlbildschirm beim ersten Start (Issue #38 AP1):
                               weltwahl_screen.dart (`WeltwahlScreen`, `WeltwahlKeys`, `WeltwahlTexte`)
                               ohne Lesetext mit Prinzessin-/Polizeifahrzeug-Karten (Hoch- &
                               Querformat, Schwebe-Puls, `cacheWidth <= 512`), Lautsprecher-Knopf
                               oben rechts, Sprachausgabe für Frage & Bestätigung und 1,1-s-Blende
lib/ui/widgets/welt_buch_kopfzeile.dart
                               Kopfzeile des Welt-Stickerbuchs (Issue #38 AP2): `WeltBuchKopfzeile`
                               mit Zurück-Knopf, 15 Sternen ohne Ziffern, Gold-Knopf zum erneuten
                               Ansehen der Feier (nur bei 15/15) und Lautsprecher – Außenabstand und
                               Knopfposition wie die `Kopfleiste` der anderen Bereiche; der
                               Lautsprecher trägt seit Issue #85 AP2 den Schloss-Hinweis
                               (Langdruck → Sperre → Eltern-Bereich)
lib/app_theme.dart             Design-Tokens (Candy-Farben, Radien, Schatten, Bewegung, Typo) – seit
                               AP1a zusätzlich die Bilderbuch-Tokens (BilderbuchFarben/Radien/Masse/
                               Schatten/Schrift, Asset-Pfade, AppTheme.bilderbuch)
lib/art/icon_art.dart          Launcher-Icon-Vorgaben (Android-Maße 48/108 dp je Dichte, sichere Zone
                               66/108, inset 18 dp, Hintergrund #3A2490); die Icon-PNGs selbst sind seit
                               Issue #44 Owner-Bilder und werden nicht mehr aus der App generiert – die
                               Candy-Maler der Datei haben keine Verwendung mehr (Rest des alten N2-Icons)
lib/progress/                  UI-unabhängige Fortschrittslogik (`progress_state.dart`: Stickerbuch,
                               Lernstand, XP, Münzen, Schatz-/Markt-Sticker, Duell-Liga/Siege/
                               Urkunden; alle Übergänge laufen über `copyWith`), dauerhafte
                               SQLite-Persistenz per drift (`fortschritt_db.dart` + generiertes
                               `fortschritt_db.g.dart` mit Tabellen meta/kinder/sticker/ligen/
                               urkunden/lernstand/welt_wahl/sticker_slots, `schemaVersion = 3`, WAL,
                               MigrationStrategy v1→v2 (welt_wahl) und v2→v3 (sticker_slots 0..14,
                               aus den Spielständen abgeleitet); `progress_store.dart` mit `ProgressStore` und
                               `InMemoryProgressStore`;
                               `drift_progress_store.dart` mit atomarer Transaktion, Klassifikation der
                               Ladefehler und Rückfall auf `fortschritt.db.defekt` nur bei echter
                               Beschädigung (bei vorhandener Sicherung niedrigste freie Nummer
                               `.defekt-2`, `-3` … über `sicherungZiel()`, nie löschen – Issue #87 AP3) –
                               vorübergehende Fehler (`SQLITE_BUSY`, I/O) werden bis zu
                               5 × 500 ms wiederholt, erschöpfte Wiederholungen und sonstige Fehler
                               wie eine fehlgeschlagene Migration laufen die Sitzung auf einer
                               In-Memory-DB, ohne die Datei anzufassen (Issue #87 AP1; Test-Seams
                               `oeffner`/`warte`, `ladeErgebnis`/`sitzungsModus`), `ladefehler.dart`
                               (`LadeFehlerKlasse`, `SitzungsModus`, `LadeErgebnis`, reine Funktion
                               `klassifiziereLadeFehler`: Whitelist 11/26 + „file is not a database“),
                               `ProgressController`
                               (geordnete Schreib-Kette, `ladenAusStore`, Reset, seit AP5b
                               `waehleRechenStart`/`rechenStart` für den Eltern-Bereich) und `ProgressScope`
lib/audio/                     Audio-Dienst (BGM + Effekte) auf dem AudioBus (Kanäle Musik/Effekte,
                               sanfte Blenden, N9), Presets + Preset-Persistenz, Backend-Schnittstelle, Scope;
                               seit Issue #88 AP3 musik_player.dart (roher Schleifen-Spieler hinter dem
                               AudioplayersBackend, Test-Seam der Abbruchlogik) und die Generationsnummer
                               in Dienst, Bus und Backend (Hintergrund pausiert die Musik, ein laufender
                               Musikstart wird abgebrochen)
lib/mathe/                     Gemeinsamer Mathe-Aufgabengenerator aller drei Mathe-Spiele (N10):
                               aufgabe.dart (Modell, seit N11 mit Operanden `zahlen` der Geld-/
                               Vergleichsfamilien, seit AP5 Familie `zaehlen`), generator.dart
                               (Rezepte Einstiegsstufe und Klasse 1–4, Distraktoren; seit AP5 in der
                               Einstiegsstufe `einstiegsStufe` nur Plus bis 10, Zählen und Geld-Summe
                               bis 10 €, alles andere fällt auf Plus zurück; seit AP4 in Klasse 4
                               falsche Antworten mit gleicher Rundung und aus den Distanz-Klassen
                               nah/fern – Helfer `endendeNullen`, `rundungsEinheit`, `distanzKlasse`,
                               Konstanten `nahBisEinheiten`/`fernBisEinheiten`; seit AP9 Markt-
                               Obergrenze `marktObergrenzeKlasse4 = 2000` für `geldSumme` und höchstens
                               6 Waren bei `vielfache` in Klasse 4),
                               lernstand.dart (Stufen Einstiegsstufe 0 und Klasse 1–4, Aufstieg
                               ≥ 16/20 seit Issue #8 – vorher ≥ 8/10 –, seit AP5 Abstieg nach drei Fehlern in Folge im selben Spiel
                               über `erfasse(richtig, spiel: MatheSpiel.…)`; seit AP5b der
                               Rechen-Start `RechenStart` vorschule/grundschule mit
                               `rechenStart` (Zeiger der Eltern-Auswahl) und `fuerRechenStart`;
                               `copyWith` erzeugt den neuen Stand), fehlerzaehlung.dart (seit
                               Issue #86 AP1: `RundenFehlerzaehler` – Merkliste der gezählten falschen
                               Antworten einer Runde; `melde(antwort)` meldet nur eine neue Antwort an
                               den Lernstand, eine Instanz je Auftrag)
lib/games/game_registry.dart   Zentrale Spieleregistrierung (N13): die vier Spiele mit Titel, Icon,
                               Akzentfarbe, Vorschau-Motiv und Sprachvariante (DE: alle vier,
                               RU-Filter: nur das sprachneutrale Puzzle)
lib/home/spiele_auswahl.dart   Bisherige Home-Spieleauswahl (N13) mit Piktogramm und 4-Frame-Vorschau –
                               seit AP1b nicht mehr in der Shell verbaut (die Karten `home-<id>`
                               trägt jetzt lib/ui/screens/home), Abriss mit AP2/AP3
lib/games/schatzsuche/         Spiel 1 „Zahlen-Schatzsuche“ (N10): runde.dart (reine Rundenlogik mit
                               Zeitfenster-Formel; seit Issue #86 AP2 `RundenFehlerzaehler` je Truhe,
                               `AntwortErgebnis.wiederholt` für wiederholte Tipps), welt.dart (Flame-Spiel-Loop: Rundenlogik, Öffnen,
                               Lauf, Nachrücken über SchatzKarteAnsicht, Konfetti – seit AP5a ohne
                               eigenes Malen; seit Issue #88 AP2 wird der Loop vom Screen bei Pause
                               gestoppt und nach dem Fortsetzen an gleicher Stelle neu gestartet; seit
                               Issue #11 AP1 öffnet die Truhe in 800 ms, das Konfetti bricht erst beim
                               Aufklappen (0,4) heraus und `animationenAus` lässt sie bei
                               abgeschalteten Animationen sofort offen stehen; seit Issue #11 AP2
                               treibt der Loop auch den Edelsteinflug zur Flamme der neuen Truhe
                               (`SchatzKarteAnsicht.edelstein`, 700 ms, erst wenn die Truhe offen
                               ist) und den Puls der neu entzündeten Flamme (`puls`, 350 ms) – als
                               Zeitwerte ohne eigene Timer, pausensicher; `brennendeFlammen` für
                               `FackelPille.brennend`: bei Reduce Motion sofort),
                               screen.dart (Weiterleitung auf den Bilderbuch-Screen in
                               lib/ui/screens/treasure_hunt), schatz_sticker.dart (4 Motive + Malerei)
lib/games/markt/               Spiel 2 „Mathe-Markt“ (N11): runde.dart (reine Rundenlogik, nur
                               Lob-Phase, kein Zeitdruck), szenarien.dart (Kunden-/Verkäufer-/
                               Vergleichs-/Vielfach-/Teilen-Aufträge um den gemeinsamen Generator,
                               Warenkatalog Apfel/Ball/Buch, beim Kunden drei Waren im Regal; seit
                               Issue #7 `VergleichsSchritt` und die Schritt-Fragen
                               `frageStapelwahl`/`frageZahlenwahl` am Vergleichs-Auftrag),
                               kasse.dart (Geldschlitten bis 500 €, Summen, Ziel-Prüfung,
                               `gierigeTipps`), stand_screen.dart
                               (Marktstand mit Preisschildern, Tisch, Kasse, Rundenende; seit
                               Issue #86 AP1 Reaktionsauswahl: Fehlerreaktion nur bei neuem Fehler,
                               sonst Hinweis-Banner; seit Issue #88 AP4 `spielStart` der
                               VorleseSteuerung beim Erzeugen der Runde; seit Issue #88 AP5 hängt der
                               Screen an der zentralen PausenSteuerung wie Duell und Schatzsuche
                               (ohne PausenScope mit eigener Steuerung und Lifecycle-Beobachter),
                               und der Ticker läuft genau, solange die Runde läuft und nicht
                               pausiert ist: Stopp mit dem Rundenende, bei Eltern-Bereich,
                               Bottom-Sheet und Hintergrund, Neustart nur bei Bedarf – „Nochmal“
                               startet ihn für die neue Runde; `TickZaehler` als Test-Seam; seit
                               Issue #89 AP2 „Neuer Sticker“ im Rundenende nur, wenn die
                               Belohnung den Markt-Sticker-Zähler wirklich wachsen ließ
                               (`_marktStickerVor` vor dem Schreiben; ab der 5. Runde keine
                               Sticker-Karte); seit Issue #7 zweistufiger Stapel-Vergleich: in
                               Schritt 1 nur die Frage nach dem Stapel und die antippbaren Stapel
                               (`_StapelRegal`, Tap-Fläche ≥ `marktStapelTrefferflaecheMin`), ohne
                               Antwort-Blasen; falscher Stapel nur Fehlerklang),
                               runde.dart seit Issue #86 mit
                               `MarktAntwortErgebnis.wiederholt/leererTisch` und dem
                               `RundenFehlerzaehler` je Auftrag, seit Issue #7 `stapelWaehlen`
                               (`MarktStapelErgebnis`), `vergleichsSchritt` und `stapelwahlOffen`,
                               markt_sticker.dart (4 Waren-Motive + Malerei + Markt-Farben)
lib/games/duell/               Spiel 3 „Blitz-Rechen-Duell“ (N12): runde.dart (reine Duell-Logik,
                               Drachen-Timer/Treffer-/Streak-Formeln, tick-getrieben; seit
                               Issue #9 AP1 `drachenVerzoegerung` =
                               `max(8 s, [12, 12, 14, 18] s je Stufe 1–4 − Liga)` – nie unter
                               8 Sekunden; seit AP3
                               kostet eine falsche Antwort die Aufgabe – Funki holt den Stern wie
                               nach einem Time-out; seit AP5 zieht das Duell eine Aufgabe, die
                               der vorigen gleicht, neu – nie dieselbe Aufgabe zweimal
                               hintereinander; seit AP7 `sichereMindestWartezeit` für die
                               Schonfrist nach Pause/Hintergrund), liga.dart
                               (Ligen Holz→Gold, 3 Siege je Aufstieg), drache.dart (gemalter
                               KI-Drache mit Stimmungen, seit AP7a nicht mehr im Screen), duell_sticker.dart
                               (4 Urkunden + Malerei + Duell-Farben), duell_screen.dart (Screen
                               07_rechen_duell im Bilderbuch-Stil, seit AP7a mit Bausteinen aus
                               lib/ui/screens/duel/; das Rundenende ist seit AP9a das gemeinsame
                               lib/ui/round_end; seit AP7 Ticker-Stopp im Hintergrund,
                               Zeitsprung-Klemmung über `zeitsprungSchwelle` = 2 s und mindestens
                               `mindestWartezeitNachRueckkehr` = 2 s Wartezeit für Funki; seit
                               Issue #88 AP1 hängt der Screen an der zentralen PausenSteuerung
                               (`PausenKoppelung`, ohne PausenScope mit eigener Steuerung und
                               eigenem Lifecycle-Beobachter): Stillstand bei offenem Eltern-Bereich,
                               offenem Bottom-Sheet und im Hintergrund, Fortsetzen an gleicher
                               Stelle mit Schonfrist; seit Issue #88 AP4 meldet der Screen beim
                               Erzeugen der Runde den Spielstart an die VorleseSteuerung
                               (`spielStart`: Einrichten der Sprachausgabe entkoppelt, Zeitgrenze);
                               seit Issue #88 AP5 endet der Ticker mit dem Rundenende – nach „Duell
                               gewonnen!“/„Knapp!“ kein Tick-Callback mehr, auch nicht nach dem
                               Schließen eines Eltern-Bereichs/Bottom-Sheets; `TickZaehler` als
                               Test-Seam),
                               liga_screen.dart
                               (Liga-Übersicht 08_ligen im Bilderbuch-Stil, AP8)
lib/ui/round_end/              Gemeinsames Rundenende 09_rundenende (AP9a): round_end_view_data.dart
                               (reines Anzeige-Modell mit Fabriken für Schatzsuche, Markt, Duell und
                               den bestehenden Keys; seit Issue #89 AP1 trägt `RundenEndeSticker.slot`
                               den wirklich freigeschalteten Welt-Slot der Duell-Urkunde, berechnet
                               aus `freigeschaltetVor`; seit Issue #89 AP2 entscheiden die Fabriken
                               `schatzsuche`/`markt` über `neuerSticker`, ob es eine Sticker-Karte
                               gibt – `false` lässt sie weg und nennt keinen Sticker im
                               Vorlese-Text; seit Issue #4 liefert `inWelt(welt)` Name und
                               Vorlesetext des neuen Stickers aus dem Motiv der gewählten Welt, ohne
                               Welt unverändert), runden_ende_screen.dart (RundenEndeScreen:
                               bg_wiese, Konfetti, Kopfleiste, jubelnder Wizzy, Karte mit Sternen,
                               XP-/Münz-Badge, Sticker- bzw. Aufstiegs-Karte, „Nochmal“/„Fertig →“;
                               liest die Welt aus dem `StickerWeltScope`)
lib/ui/screens/duel/           Rechen-Duell 07_rechen_duell (AP7a): duell_keys.dart (bestehende Keys
                               + Texte, seit dem Trost-Auftrag `funkiSchneller` als Text und Key
                               `duell-funki-schneller`), liga_badge.dart, spieler_karte.dart,
                               serie_badge.dart, drache_arena.dart (Funki + Sprechblase),
                               duell_frage_block.dart (Spruch-Band, Lob-/Trost-Band über
                               `drachePunkt` + Antwort-Blasen)
lib/screens/home_shell.dart    App-Gerüst seit AP1b: IndexedStack mit Home (01_home), Puzzeln und
                               Stickerbuch (04_stickerbuch, seit AP3a) über dem Bilderbuch-Hintergrund;
                               Karten/Reiter wechseln den Bereich, Mathe-Spiele laufen als Routen;
                               Feier bei vollem Buch (10_buch_voll, seit AP4) als Overlay; seit
                               Issue #3 AP1 PopScope: Zurück-Geste nur auf der Startseite = App Ende,
                               in Puzzeln/Stickerbuch = Startseite
lib/screens/puzzle/            Flame-Puzzle im Bilderbuch-Stil (seit AP2b): puzzle_screen.dart (Screen
                               02_puzzle mit Kopfleiste, Fortschritts-Karte, Navigation, Belohnungs-
                               kette), puzzle_game.dart (Layout Brett/Ablage nach BilderbuchMasse,
                               Skalierung), board_card.dart (weiße Karte), board_slot.dart (gestrichelte
                               Felder), puzzle_piece.dart (Teile mit Stanzrand, Anker Mitte, seit AP8
                               Ein-Finger-Regel über Pointer-IDs: nur führender Finger bewegt, Ablegen
                               erst beim letzten Finger), confetti.dart,
                               motive_cache.dart (MotiveAssets.load: auf dem Gerät Engine-
                               Dekodierung aus dem Bundle mit LRU-Cache „aktuelles + nächstes
                               Motiv“; unter `flutter test` synchroner Test-Modus über
                               motive_png.dart), motive_png.dart (seit Issue #44 AP2b: PNG in Dart
                               entpacken – zlib + Zeilen-Filter – und pixelgenau über einen
                               Picture rastern; `ladePngSync`), motive_art.dart (Kunst-Malerei der
                               15 Motive, seit Issue #44 nur noch Not-Fallback, wenn ein Asset
                               nicht ladbar ist), puzzle_repository.dart (15 Motiv-Specs, Ablage-
                               Reihenfolge).
lib/screens/book/              Sticker-Katalog und Sticker-Malerei (`sticker_repository.dart`,
                               `sticker_art.dart` – Quelle der generierten PNGs unter
                               `assets/stickers/`). Die Alt-Screens `book_screen.dart`,
                               `celebration_screen.dart` und `sticker_slot.dart` sind seit AP11
                               entfernt (Kanonische Screens: `lib/ui/screens/sticker_book/` und
                               `lib/ui/screens/book_complete/`)
lib/widgets/                   Ton-Einstellungen (`sound_settings.dart`, bisheriger Name, den die
                               Mathe-Spiele am Lautsprecher aufrufen: Weiterleitung auf
                               `showElternBereich` – seit Issue #85 AP2 inklusive Erwachsenen-Sperre) und
                               Lautsprecher-Knopf (`sound_toggle.dart`); seit Issue #86 AP1 das
                               gemeinsame Hinweis-Banner der Mathe-Spiele (`hinweis_banner.dart`:
                               `HinweisBanner`, Key `hinweis_banner`, `IgnorePointer`, Text wird
                               vorgelesen; `HinweisBannerSteuerung` – ein AnimationController für
                               Einblenden 200 ms, Halt 3 s, Ausblenden 200 ms, dann still); die
                               Alt-Widgets `star_progress.dart` und `kid_nav_bar.dart` sind seit AP11
                               entfernt
lib/ui/widgets/                Bausteine des Bilderbuch-Stils (AP1a): skala.dart (Skalierung 800×1280 →
                               Zielgröße, Touch-Ziele ≥ 72 dp, Key-Präfix `touch-`), hintergrund.dart
                               (Hintergrund-Bild + auflösungsgerechte Bilder), bonbon_knopf.dart
                               (Symbol vor und/oder hinter dem Text), ink_flaeche.dart (InkWell
                               mit Material nur ohne äußeres Material), fortschritts_balken.dart
                               (sichtbare Gelb-Füllung), karte.dart (Karte, Zähler-Pille, runder
                               Knopf – seit Issue #85 AP2 mit optionalem Schloss-Hinweis `schlossHinweis`
                               in der Ecke oben rechts, Deko ohne Semantik und ohne eigene Trefferfläche),
                               kopfleiste.dart, wizzy_sprechblase.dart, spruch_band.dart,
                               untere_navigation.dart, sterne_reihe.dart
lib/ui/screens/home/           Home-Screen 01_home (AP1a) als Widget und seit AP1b Start der App:
                               Kopfleiste, Wizzy-Sprechblase, 2×2-Spielkarten mit Illustration/
                               Sternen/Fortschritt, untere Navigation; liest den Fortschritt aus
                               dem ProgressScope
lib/ui/screens/puzzle/         Fortschritts-Karte des Puzzles (AP2b, „Sticker N · Teil T von 3“
                               mit Sticker aus assets/ui und Fortschritts-Balken)
lib/ui/screens/puzzle_done/    Belohnung nach gelöstem Puzzle (AP2b, Entwurf 03_puzzle_geschafft):
                               PuzzleBelohnung mit Titel, Sticker-Bühne, Teile-Balken, Badges,
                               Mint-Knopf „Weiter →“
lib/ui/screens/sticker_book/   Stickerbuch 04_stickerbuch (AP3a): StickerbuchScreen mit Kopfleiste,
                               Reiter-Leiste, Buch-Seite (Slot-Zustände vollständig/aktuell/
                               verborgen, Zähler-Pille), Wizzy-Sprechblase, untere Navigation;
                               liest nur den Fortschritt – Halten auf der Buch-Seite (Key
                               `buch-seite`) hat keinerlei Wirkung (kein Entwickler-Zugang).
                               Seit Issue #38 AP2/AP3 zeigt der Screen in beiden Welten (Prinzessinnen
                               und Fahrzeuge) das 15-Slot-Welt-Buch (Keys `buch-raster`, `buch-deko`,
                               `buch-fortschritt-sterne`, `sticker-slot-<n>`, `touch-buch-feier`) mit
                               weltabhängigem Hintergrund, Rahmen (Gold-Doppellinie / marineblauer
                               Diagonalstreifen-Rahmen) und Eck-Deko (Bilder / Zielfahnen-Karo)
lib/ui/screens/book_complete/ Abschluss-Feier 10_buch_voll (AP4; Issue #38 AP2/AP3): CelebrationScreen
                               (Name unverändert) mit eigener Welt-Feier je Sticker-Welt
                               (`Key('feier_prinzessinnen')`: Rosa/Violett, Regenbogenbogen,
                               Goldfunken & Herzen; `Key('feier_fahrzeuge')`: Blau-Verlauf,
                               blau/gelbes Konfetti & wehende Zielfahne; je ≤ 40 Partikel, 15-Slot-
                               Raster, 6-s-Auto-Schließen) sowie der bisherigen Einheits-Feier als
                               Fallback ohne Welt-Scope; Knöpfe `touch-stickerbuch-ansehen` (Gelb)
                               und `touch-nochmal-von-vorn` (Weiß); Texte in BuchVollTexte
lib/ui/screens/parents/     Eltern-Bereich 11_eltern (AP10; Issue #38 AP4): eltern_sheet.dart (showElternBereich
                               öffnet seit Issue #85 AP2 zuerst die Erwachsenen-Sperre
                               (`zeigeErwachsenenSperre` mit `SperreTexte.hinweisElternBereich`; X,
                               Zurück-Taste oder drei falsche Antworten → nichts passiert) und erst
                               nach bestandener Aufgabe das Sheet über dem Screen mit weltneutralem
                               Routenname `elternbereich` – derselbe Weg für alle Lautsprecher-Knöpfe
                               (Shell-Bereiche und Mathe-Spiele über `showSoundSettings`); seit
                               Issue #88 AP1 öffnet `showElternBereich` das Sheet über
                               `AppBottomSheet.zeigen` und meldet vom Aufruf bis zum Schließen den
                               Pausengrund Eltern-Bereich (das Duell dahinter steht still):
                               Griff, „Für Eltern“ mit Badge „langer Druck auf 🔊“, Preset-Segmente
                               Standard/Kindergarten, Regler Musik/Effekte, Abschnitt „Sticker-Welt“ mit
                               den Vorschaubildern Prinzessin/Polizeifahrzeug aus `StickerKatalog.wahlBildFuer`,
                               sofortiger SQLite-Speicherung über `WeltZustand` und Bestätigungszeile
                               „Die Sticker deines Kindes bleiben erhalten.“ sowie Touch-Mindesthöhe 72 dp
                               in Hoch- und Querformat; seit AP5b der Abschnitt „Rechen-Start“ mit den
                               Karten Vorschule/Grundschule (`ElternStartKarte`); seit Issue #8 AP2
                               darunter bei „Grundschule“ die Stufen-Zeile „Stufe 1“ bis „Stufe 4“
                               (`ElternStufeKnopf`, Keys `ElternStufeKeys`, auf schmalen Bildschirmen
                               Beschriftung über der Reihe); seit dem Review zu PR #26 fester Kopf
                               `ElternKopfZeile` – Griff und Titelzeile stehen außerhalb der
                               Scroll-Ansicht `ElternKeys.sheet` (Griff 20 unter der Sheet-Oberkante,
                               die Scroll-Ansicht behält den Innenabstand 20/44/54), ein Zug am
                               Griff oder an der Titelzeile schließt das Sheet, ein Zug am Inhalt
                               scrollt),
                               eltern_regler.dart (Bilderbuch-Regler, 72 dp hohe Touch-Fläche, `Clip.none`
                               am Stack gegen Abschneiden des Daumens an den Bahn-Enden), eltern_keys.dart
                               (u. a. `ElternKeys.weltTouch`, `ElternKeys.weltBestaetigung`,
                               `touch-eltern-start-<vorschule|grundschule>`)
lib/ui/screens/treasure_hunt/ Schatzsuche 05_schatzsuche (AP5a): schatzsuche_screen.dart (Screen mit
                               Kopfleiste, Fackel-Pille, Karte, Fragen-Block, Rundenende; seit
                               Issue #88 AP2 `Pausierbar` an der zentralen PausenSteuerung –
                               Eltern-Bereich, Bottom-Sheet und Hintergrund stoppen den Spiel-Loop
                               der Welt, Restdauern bleiben; seit Issue #88 AP4 `spielStart` der
                               VorleseSteuerung beim Erzeugen der Runde; seit Issue #89 AP2
                               „Neuer Sticker“ im Rundenende nur, wenn die Belohnung den
                               Schatz-Sticker-Zähler wirklich wachsen ließ (`_schatzStickerVor`
                               vor dem Schreiben; ab der 5. Runde keine Sticker-Karte); seit
                               Issue #11 AP2 der fliegende Edelstein als oberste Ebene des
                               Inhalts-Stacks – nur im Baum, solange der Flug läuft, Start und Ziel
                               einmal beim Flugstart gemessen, `brennend`/`pulsIndex` an die Pille),
                               schatz_karte.dart (Truhen und Wizzy auf der Karte, Glühen der
                               aktuellen Truhe; seit Issue #11 AP1 wackelt die Truhe nach richtiger
                               Antwort, klappt über vier Bildebenen auf – `truhe_strahlen`,
                               `truhe_deckel_offen`, `truhe_schatz`, `truhe_koerper` – und wächst
                               nach oben auf 255), schatz_slots.dart (Plätze der Truhen/Wizzys nach
                               Entwurf, Lauf/Hüpfen (seit Issue #11 AP2 zwischen 40 % und 90 % des
                               Wechsels, nach der Ankunft des Edelsteins); seit Issue #11 AP1
                               `truhe(r, offen)` für
                               Wachsen mit fester Unterkante und Wizzy am Rand der Bildfläche sowie
                               `platz(r, kopfUnten:)`: offene Truhe am oberen Platz auf kleinen
                               Bildschirmen so weit unter der Kopfleiste, dass der Deckel frei bleibt;
                               seit Issue #11 AP2 `edelsteinStart()`, `edelstein(start, ziel, t)`
                               (Bahn mit easeInOut, Bogen 175 nach rechts, 48 → 24) und
                               `fackelPuls(puls)`),
                               schatz_frage_block.dart (Badge-Zeile,
                               Spruch-Band mit ZauberSpruchText, Lob-Band, Kristalle),
                               antwort_kristall.dart (Kristall mit Zahl, Wobble; seit dem
                               Review zu AP4 lange Zahlen einzeilig und gemeinsam verkleinert:
                               `zahlSkala`, `gemeinsameZahlSkala`; seit Issue #86 AP2 sanftes
                               Hinweis-Wackeln ohne Orange bei wiederholtem Tipp), fackel_pille.dart
                               (seit Issue #11 AP2 Parameter `brennend` – die Flamme der neuen Truhe
                               brennt erst, wenn der Edelstein angekommen ist –, Keys
                               `schatz-fackel-<index>` und GlobalKeys je Flamme, Puls der neu
                               entzündeten Flamme 1 → 1,5 → 1),
                               schatz_keys.dart (bestehende Keys, Texte; seit AP2
                               `SchatzTexte.hinweisWiederholt` für das Hinweis-Banner über der
                               Badge-Zeile des Fragen-Blocks; seit Issue #11 AP1
                               `SchatzKeys.truheGeschlossen/-Gluehen/-Strahlen/-Deckel/-Schatz/-Koerper`
                               je Truhe der Karte für die Abnahme; seit Issue #11 AP2
                               `SchatzKeys.fackel(index)` und `SchatzKeys.edelstein`)
lib/ui/screens/market/       Mathe-Markt 06_mathe_markt – Bausteine des Bilderbuch-Screens (seit
                               AP6b vom MarktScreen in lib/games/markt/stand_screen.dart benutzt):
                               markt_keys.dart
                               (bestehende Keys, Texte, MarktSatz – Wizzys Satz je Szenario; seit AP9
                               Vielfach-Stückzahl aus den Aufgaben-Operanden; seit Issue #86 AP1 die
                               Hinweis-Texte `hinweisLeererTisch`, `hinweisWiederholt`,
                               `hinweisWiederholtBlase`),
                               geld_stueck.dart (EuroGeld: Spielgeld-Grafik je Nennwert, 5 € bis 500 €
                               als PNG, EuroMuenze – eine der fünf Münzen nach der zentralen
                               Münz-Größenregel seit Issue #44 AP3, GeldStueckBild, GeldStueckKnopf,
                               Fallback-Schein 50–500 €),
                               waren_regal.dart (Ware mit Preisschild inkl. `FittedBox` für vierstellige
                               Beträge seit AP9, StapelKarte mit StapelRaster – gerechnetes Apfel-Raster,
                               das immer in die Bildfläche passt, WarenRegal), tisch_karte.dart (Tisch-Karte
                               mit Geld, Summe, Hinweis, TischGeldLayout; nur der Hinweis nach
                               einem falschen Betrag wird vorgelesen), geld_schlitten.dart
                               (Geld-Schlitten in Reihen, ab Klasse 3 zwei Reihen mit fünf und vier
                               Stücken bis 500 €), antwort_blase.dart (Antwort-Blase mit
                               Wobble), markt_layout.dart (Höhen des Screens, reine Rechnung)
lib/ui/muenz_groesse.dart       Zentrale Münz-Größenregel (Issue #44 AP3, reine Dart-Datei): die fünf
                               Münzen `Muenzwert` c10/c20/c50/e1/e2 mit Asset-Pfad und Pixelbreite
                               ihrer PNG (`muenzBild`, 345 … 438 px) und `muenzGroesse(w, basis)` –
                               linear in der Pixelbreite, die größte Münze (2 €) erhält die Basisgröße;
                               Schlitten, Tisch-Karte und EuroMuenze beziehen ihre Münzgröße nur hieraus
lib/ui/widgets/buch_reiter.dart Reiter-Leiste Puzzle/Schätze/Markt/Urkunden (AP3a): Pille mit Grafik
                               aus assets/ui, 64 dp im Entwurf, Touch-Ziel ≥ 72 dp, Keys
                               `touch-buch-<reiter>`; dazu seit AP3a: ZaehlerPille mit eigenen Maßen
                               und WizzySprechblase mit Wizzy-Höhe, Kopfleiste-Titel füllt den Platz
                               bis zu den Zählern
lib/ui/sticker/                Puzzle-Buch-Sticker-Katalog (AP2a): ordnet die fünf Sticker aus
                               assets/ui den Sticker-Nummern 1–5 zu; seit AP3a mit Namen und
                               Zielform für die Ansage („bis zur Blume“). Seit AP11 außerdem
                               die Sticker-Welt: sticker_welt.dart (StickerWelt, Ablage
                               InMemoryStickerWeltStore/FileStickerWeltStore, StickerWeltController,
                               StickerWeltScope), sticker_katalog.dart (zwei Mengen Prinzessinnen/
                               Fahrzeuge, Zuordnung zu den Spiel-Stickern), spiel_sticker_bild.dart
                               (SpielStickerBild: Sticker-Bild der Spiele folgt der Welt)
lib/ui/screens/sticker_worlds/ Vorgänger-Auswahlbildschirm aus v1.5.0 (Entwurf 12_sticker_welten:
                               sticker_welten_screen.dart, sticker_welten_keys.dart); seit Issue #38
                               AP1 beim App-Start durch `lib/ui/weltwahl/weltwahl_screen.dart` ohne
                               Lesetext ersetzt (verbleibt bis zur Anpassung der Alt-Tests)
assets/ui/                     Fertige Grafiken des Bilderbuch-Stils (Wizzy, Funki, Hintergründe
                               1600 px, Truhen, Kristalle, eigenes Spielgeld – die fünf Münzen
                               `muenze_c10/c20/c50/e1/e2.png` und die Scheine
                               `schein_5/10/20/50/100/200/500.png`, erzeugt von
                               `docs/design/quellen/geld.py` –, Sticker)
assets/fonts/                  Fredoka (500/600/700) und Nunito (600/700/800), Lizenz OFL
assets/motives/                15 Puzzle-Motive (PNG, 1024 px, Owner-Bilder seit Issue #44)
assets/stickers/               5 Sticker (PNG, 512 px, generiert)
assets/audio/                  Hintergrundmusik-Schleife + 3 Soundeffekte (WAV, generiert)
android/app/build.gradle.kts   Android-Build-Konfiguration: `applicationId = de.wizzydo.prototype`,
                               `minSdk = 28` (Android 9), `noCompress += "xml"` (`apk/minsdk`), seit
                               AP12 ohne 64-Bit-Sperre (Ziel-ABIs folgen `--target-platform`,
                               standardmäßig `armeabi-v7a` + `arm64-v8a`; `ndk.abiFilters` und
                               `packaging`-Ausschlüsse halten Fremd-ABIs ohne `libflutter.so` sowie
                               unnötige Build-/Compiler-Metadaten wie `META-INF/*.version`,
                               `DebugProbesKt.bin`, `kotlin/*.kotlin_builtins` (auch `**/`),
                               `META-INF/SENTRY_THIRD_PARTY_NOTICES.md`, `META-INF/io/sentry/**` und
                               `META-INF/native-image/**` fern; `jniLibs.useLegacyPackaging = true`
                               komprimiert `.so`-Dateien für ein kompaktes Dual-ABI-APK unter 40 MB;
                               seit Issue #84 baut der `release`-Typ ohne Signatur-Konfiguration und
                               ohne Signier-Geheimnisse (APK unsigniert, Signatur bei der Auslieferung);
                               `assembleRelease` ruft am Ende `tool/apk_icon_zuerst.dart` auf;
                               scheitert das Umstellen, wird der Bau rot, der Erfolg steht auf
                               quiet-Stufe im Bau-Log)
android/app/src/main/kotlin/…/MainActivity.kt  Android-Einstieg (AP6): MethodChannel
                               `de.wizzydo.prototype/fehlerberichte` (`bereinigeNativenSentry`),
                               hängt einen idempotenten nativen `beforeSend`-Filter ein, der
                               Nutzer- und Geräte-/Installations-ID (`user`, `device.id`) auch für
                               native Android-Ereignisse entfernt; ersetzt vor dem Start der
                               Engine die Installations-ID des SDK (`INSTALLATION`) durch eine
                               für alle Geräte gleiche Kennung (Issue #89 AP4)
android/app/src/main/res/      Launcher-Icon: Owner-Bilder (Wizzy auf dunkellilam Grund) als PNGs je
                               Dichte, Adaptive-Icon-XMLs in mipmap-anydpi-v26/ (Farbfläche
                               `#3A2490` aus values/colors.xml, Vordergrund per inset 18 dp)
android/app/src/main/          AndroidManifest.xml: App-Name, Icon, Portrait-Lock und seit AP2 die
AndroidManifest.xml            einzige deklarierte Berechtigung android.permission.INTERNET (nur
                               Fehlerberichte; minSdk steht allein im Gradle-DSL)
docs/fehlerberichte.md         Inventar der Fangstellen (AP3): jede try/catch- und `on …`-Stelle unter
                               lib/ mit ihrem Weg zur Meldung, die zwei gekennzeichneten Verzichte
                               (`kein-fehlerbericht`) und die Stellen ohne catch; der Wachtest
                               `test/fehlerberichte/catch_stellen_test.dart` hält die Liste aktuell
tool/generate_audio.dart       Generator der Audio-WAVs (deterministisch, Outputs werden committet)
tool/apk_icon_zuerst.dart      APK-Nachbearbeitung am Ende von `assembleRelease` (Build-Reparatur
                               `apk/icon`, Issue #38): stellt nur `res/mipmap-anydpi-v26/ic_launcher*.xml`
                               bytegleich und 4-Byte-aligniert direkt hinter `AndroidManifest.xml` (wie
                               AGP sie packt, ohne die davor einsortierten Sentry-Drawables), sodass das
                               Icon im letzten 4-KB-Block der `unzip -l`-Liste steht – die Werksprüfung
                               (`unzip -l | grep -q` unter pipefail) scheitert sonst unter Last an
                               SIGPIPE; signiert nicht (Issue #84): ein vorhandener Signaturblock fällt
                               beim Umschichten weg, das Ergebnis ist unsigniert, das Werkzeug braucht
                               weder SDK noch Java noch Schlüssel (unit-getestet in
                               `test/apk_icon_zuerst_test.dart`). Bis 17.12. stellte es die Einträge an
                               den Anfang – der Deployment-Lauf vom 17.12. widerlegte das
tool/verify_apk.dart           Artefakt-Prüfung des Release-APK im Bau-Schritt (seit AP10 eigenständig
                               ohne Abhängigkeit auf `test/abnahme/`, seit AP12 mit `--require-arm32`
                               und ABI-Detailbericht): minSdk 28, App-Icon (aapt2-Badging,
                               Originalpfade, PNG-Familie, Icon-Einträge direkt hinter dem Manifest –
                               sonst Exit 1 mit Positions-Hinweis), Rename (Wizzydo / de.wizzydo.prototype),
                               alle 4 Sound-Dateien, Offline-Assets, versionName, INTERNET,
                               TTS_SERVICE, ABI-Vollständigkeit & -Symmetrie (`arm64-v8a` /
                               `armeabi-v7a`), Signaturzustand (unsigniert erwartet, gemeldet – keine
                               Fehlermeldung) und Größenbudget (< 40 MB)
tool/apk_zip.dart              ZIP-/AXML-/PNG-/Badging-Leser (`nativeCodesAusBadging`,
                               `nativeBibliothekenJeAbi`, `rohInhalt`, `eintraege`, Kompressions-/
                               Größen-Metadaten) und `pruefeApkArtefakt` (mit `erforderlicheAbis` und
                               ABI-Konsistenzprüfung seit AP12) für `tool/verify_apk.dart` und
                               `tool/apk_icon_zuerst.dart` (unit-getestet in
                               `test/apk_icon_pfad_contract_test.dart` und
                               `test/apk_icon_zuerst_test.dart`)
tool/verify_build_change.dart  Prüfskript für build-relevante Änderungen (Issue „Prüfung ergänzen:
                               build-aenderung-nicht-mit-pipeline-befehl-verifiziert“, Stand AP1;
                               Aufruf aus der Projektwurzel: `dart run tool/verify_build_change.dart
                               --geaendert <datei>`): liest die Änderungsliste (ein Pfad pro Zeile),
                               normalisiert die Pfade (trimmen, `\` → `/`, führendes `./`) und meldet
                               `BAU-ENTSCHEIDUNG: build-relevant (<erster Pfad>)`, wenn ein Pfad unter
                               `android/` oder `tool/` liegt, auf `.gradle`/`.gradle.kts` endet oder
                               `pubspec.yaml` heißt, sonst `BAU-ENTSCHEIDUNG: übersprungen (keine
                               build-relevante Änderung)` mit `ERGEBNIS: OK` (Exit-Code 0). Bei
                               build-relevanter Änderung sperrt der Stand AP1 mit `FEHLGESCHLAGEN: Bau – …`
                               und `ERGEBNIS: FEHLGESCHLAGEN (Bau)` (Exit-Code 2), bis der Prüfbau mit dem
                               exakten Pipeline-Befehl und die APK-Prüfungen folgen (AP2/AP3); Bedienfehler
                               (Argumente, fehlende Eingabedatei) enden mit Nutzungshinweis und Exit-Code 1.
                               Fest im Skript liegen bereits die Platzhalter-Defines des Prüfbaus, der
                               exakte Bau-Befehl der Pipeline (`bauBefehl`), der Release-APK-Pfad, die
                               Exit-Codes 0/1/2/3/4 und die Prüfnamen `Bau`/`verify_apk`/`apk-icon`. Nur
                               `dart:io`/`dart:convert`, keine Secrets, beim Import ohne Nebenwirkung
                               (unit-getestet in `test/verify_build_change_test.dart`, inkl. einem
                               Prozesslauf des Skip-Falls)
tools/android_sdk_setup.dart    Android-SDK-Bootstrap für den Build-Runner (lädt fehlende
                               SDK-Komponenten von dl.google.com, überspringt vorhandene, meldet
                               SDK und JDK per `flutter config` an; nur Werkzeug, nicht in der APK)
tools/pre_handover_check.dart   Prüfung vor der Übergabe (Aufruf aus der Projektwurzel: `dart run
                               tools/pre_handover_check.dart`): führt erst `flutter analyze`, dann
                               `flutter test` ohne Pfadargument – also über alle Dateien unter
                               `test/` – aus, reicht die Ausgabe beider Befehle unverändert durch
                               (`ProcessStartMode.inheritStdio`) und übernimmt den Exit-Code des
                               ersten fehlgeschlagenen Schritts (0 nur, wenn beide grün sind; 2,
                               wenn nicht aus der Projektwurzel gestartet oder `flutter` nicht
                               startbar). Kopfzeile je Schritt `[pre_handover_check] <Schritt>`;
                               bei Erfolg die Freigabe-Meldung, sonst den Sperr-Hinweis
                               `ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen
                               (Schritt: <flutter analyze | flutter test>).` mit der Aufforderung,
                               den Fehler zu beheben und das Skript erneut aufzurufen. Der
                               gestartete `flutter test`-Lauf bekommt `PRE_HANDOVER_CHECK=1`
                               (alle übrigen Variablen bleiben), damit der Probe-Abnahmetest des
                               Skripts sich im verschachtelten Lauf überspringt. Nur `dart:io`,
                               kein Netz, keine Secrets; belegt durch
                               `test/abnahme/pre_handover_check_abnahme_test.dart` (siehe
                               Änderungen)
test/                          Unit- und Widget-Tests (u. a. icon_assets, assets, puzzle,
                               mathe, schatzsuche, markt, duell, home); seit Issue #44 AP2b
                               `test/motive_png_test.dart` (synchroner PNG-Dekoder und Rasterung
                               gegen die Engine-Dekodierung, Filter, Farbtypen, Fehlerfälle) und
                               `test/motive_test_modus_test.dart` (Test-Modus von `MotiveAssets`:
                               echtes PNG ohne `runAsync`, Fallback bei fehlendem Asset, Geräte-
                               Cache unberührt);
                               `test/altbestand_entfernt_test.dart` prüft seit AP11 die Abwesenheit
                               der fünf entfernten Alt-Dateien samt ihrer Alt-Tests sowie App-Start
                               und Erreichbarkeit aller vier Spiele, des Stickerbuchs und der
                               Abschluss-Feier in 600×960 und 800×1280 dp;
                               `test/testsuite_wachtest_test.dart` prüft seit AP10: `dart_test.yaml`
                               ohne `concurrency: 1`, kein In-Test-APK-Bau, eindeutige Golden-
                               Zuordnung je Screen über ganz `test/` sowie Whitelist für Text-
                               Prüfungen von README/pubspec/build.gradle;
                               `test/apk_icon_pfad_contract_test.dart` testet `tool/apk_zip.dart`
                               mit synthetischen ZIP-/AXML-Daten (ohne `app-release.apk` im Test);
                               `test/verify_build_change_test.dart` testet seit AP1 (Issue
                               „build-aenderung-nicht-mit-pipeline-befehl-verifiziert“) das
                               Prüfskript `tool/verify_build_change.dart` ohne Bau: je Pfadart ein
                               Trigger-Fall, Negativfälle und Normalisierung, die festen Konstanten,
                               Skip-Lauf (Exit 0) und Sperre (Exit 2) im Direktaufruf, Bedienfehler
                               und ein Prozesslauf des Skip-Falls (19 Tests);
                               test/markt/klasse4_markt_test.dart prüft AP9 (Property-Test über 600
                               Seeds/3.000 Aufgaben ≤ 2.000 € und ≤ 6 Tipps, kein 1000-€-Schein,
                               1000 € und 2000 € aus 500ern im MarktScreen und echte App-Runde in
                               600×960/800×1280 dp);
                               test/puzzle_piece_test.dart prüft AP8 (Ein-Finger-Regel auf Puzzle-Teilen:
                               keine doppelte Bewegung mit zwei/drei Fingern, kein Ablegen beim ersten
                               Loslassen, Umgreifen, Cancel, unabhängige Teile, Motivwechsel);
                               test/mathe/generator_runde_antworten_test.dart prüft AP4 (Klasse 4:
                               gleiche Rundung, nah und fern, kein Rückschluss durch Raten nach Wert,
                               Klassen 1–3 per Prüfsumme unverändert); test/markt/stand_screen_test.dart
                               prüft seit AP6b den Bilderbuch-Markt (Ablauf, Keys, Layout in beiden
                               Zielgrößen, Touch-Ziele ≥ 72 dp; seit Issue #7 die Gruppe „Issue #7“:
                               zweistufiger Stapel-Vergleich AK1–AK4); test/markt/vergleich_zweistufig_test.dart
                               prüft seit Issue #7 die Rundenlogik und Fragetexte des zweistufigen
                               Vergleichs; test/home_shell_test.dart prüft die
                               Shell (Bereiche, Feier nur vom letzten Puzzle, wirkungsloses Halten im
                               Stickerbuch); stickerbuch_halte_zugang_vertrag_test.dart hält als
                               Quell-Vertrag fest, dass `StickerbuchScreen` keinen Halte-Timer,
                               Pointer-Listener oder `kDebugMode`-Schalter mehr trägt
test/bild_pruefwerte.json      Prüfsummenliste (Issue #44 AP4, Annahme A1): SHA-256 je Zieldatei der
                               übernommenen Owner-Bilder (15 Icon-PNGs, 15 Motive) und des Spielgelds
                               (5 Münzen, 7 Scheine) – Prüfgrundlage der Bytegleichheit, seit
                               der Lieferordner entfernt ist; `test/bild_pruefwerte_test.dart` hält
                               die Liste vollständig und stimmig, die Abnahmetests icon_, motive_
                               und muenzen_abnahme_test prüfen die Dateien dagegen
test/audio/                    Audio-Dienst (N6/N9/AP10, Issue #88 AP3): `audio_service_test.dart`
                               (Schalter, Effekte, Lifecycle – Hintergrund pausiert, Rückkehr startet
                               neu –, Presets, Ton-Einstellungen), `audio_bus_test.dart` (Rampen als
                               reine Funktion, Kanäle, Abbruch eines Musikstarts bei Pause/Stopp
                               während des Ladens), `musik_hintergrund_test.dart` (Issue #88 AP3:
                               Dienst, echtes Backend mit Fake-Player und App-Wurzel mit
                               Lifecycle-Kette – Protokoll `[startLoop, pauseLoop]`),
                               `tone_settings_test.dart` (Modell, Speicherform, Store),
                               `audio_test_doubles.dart` (`RecordingSoundBackend` mit `istAktiv`
                               und `loopProtokoll`)
test/ui/                       Tests des Bilderbuch-Stils (AP1a/AP2b/AP3a/AP4): Tokens/Schriften/Assets, Bausteine,
                               Home-Screen (Aufbau, Zähler-Bindung, Rückrufe, Touch-Ziele ≥ 72 dp),
                               Puzzle-Screen 02 und Belohnung 03 (puzzle_bilderbuch_test: Texte,
                               Aufbau bei 520×915/600×960/800×1280, Touch-Ziele, Kette „Weiter“),
                               Stickerbuch 04 (stickerbuch_bilderbuch_test: Aufbau in den drei
                               Größen, Slot-Zustände am Fortschritt, Reiterwechsel, Rückrufe,
                               wirkungsloses 10-s-Halten auf der Buch-Seite, Texte, Tokens),
                               Abschluss-Feier 10
                               (buch_voll_feier_test: Aufbau in den drei Größen, Entwurfsmaße,
                               Rückrufe, Konfetti ohne Loop, Tokens), Schatzsuche 05
                               (schatzsuche_bilderbuch_test: Truhen-Plätze, Fackel-Pille,
                               Zauberspruch-Text, Aufbau in der echten App in den drei Größen,
                               Entwurfsmaße, Touch-Ziele ≥ 72 dp; seit Issue #2 AP2
                               issue2_ap2_schatzsuche_bilderbuch_test: die echte App in beiden
                               Zielgrößen mit Zeitablauf an jeder Truhe – Rundenende mit drei
                               vollen Sternen, Hinweis nach einer falschen Antwort, zwei Sterne
                               mit einem Fehler; schreibt die Bildschirmfotos
                               `build/abnahme-bilder/issue2-ap2-*.png`; seit Issue #11 AP1
                               truhe_oeffnen_bilderbuch_test: Öffnen der Truhe – SchatzSlots
                               (Breitenverlauf 180 → 255 → 200, feste Unterkante, oberer Platz
                               unter der Kopfleiste), Phasen im
                               Karten-Widget (Wackeln ±5°, vier Ebenen, offen, Weiterrücken),
                               Zeitverlauf in der Welt (800 ms, Konfetti bei 0,4),
                               `disableAnimations`, echte App in 800×1280/600×960/411×891 ohne
                               Überlauf und ohne Überdeckung von Kopfleiste/Wizzy, auch nach dem
                               Lauf; schreibt
                               `build/abnahme-bilder/issue11-ap1-*.png`; seit Issue #11 AP2
                               edelsteinflug_bilderbuch_test: Maße (700 ms, 48 → 24, Bogen 175,
                               Puls 350 ms), Bahn und Puls in SchatzSlots, FackelPille mit
                               `brennend`/Keys/Puls, Flug und Puls im Spiel-Loop der Welt (erst
                               bei offener Truhe, Zeitsprünge 1000/1200/1600 ms, Reduce Motion,
                               falsche Antwort, zweite und letzte Truhe), Edelstein im Screen mit
                               Bahn, Pause im Eltern-Bereich, Reduce Motion, falsche Antwort,
                               letzter Truhe und kein Overflow bei 800×1280/600×960/411×891,
                               echte App bei 800×1280 und 411×891 mit Bildschirmfotos
                               `build/abnahme-bilder/issue11-ap2-edelstein-*.png`), Antwort-Kristalle der
                               Schatzsuche (antwort_kristall_test: sechsstellige Zahlen in
                               beiden Zielgrößen einzeilig, gleich groß und innerhalb des
                               Kristalls; Zahlen der Klassen 1–3 unverändert;
                               `gemeinsameZahlSkala`), Stapel-Karten des Markts
                               (markt_stapel_raster_test: Raster-Regeln, Raster passt in Breite
                               und Höhe, Karte ohne Überlauf in beiden Zielgrößen), Waren-Reihe
                               des Markts (markt_regal_test: drei verschiedene Waren mit
                               Preisschild in beiden Zielgrößen, Satz nennt zwei davon,
                               Verkäufer mit einer Ware), Geld-Schlitten des Markts
                               (geld_schlitten_test: Reihen aufsteigend wie im Entwurf –
                               Klasse 1: 1/2/5 € über 10/20/50 €, Klasse 3: fünf je Reihe –
                               am Bildschirm in beiden Zielgrößen, Touch-Flächen ≥ 72 dp),
                               Münz-Größenregel (muenz_groesse_test, Issue #44 AP3: eingetragene
                               Pixelbreite == PNG-IHDR je Münz-Datei, `muenzGroesse` linear in der
                               Pixelbreite, größte Münze = Basisgröße, kleinste ≥ 48 dp, 2 € zu 1 €
                               wie 25,75 zu 23,25 mm; am Bildschirm die fünf Münzen, Geld-Schlitten
                               und Tisch-Karte im Pixelverhältnis, Scheine unverändert; schreibt die
                               Bildschirmfotos `build/abnahme-bilder/ap3-muenzen-*.png`),
                               Rechen-Start im Eltern-Bereich (eltern_rechen_start_test, AP5b:
                               Karten „Vorschule“/„Grundschule“ in beiden Zielgrößen, Wahl mit
                               Ringwechsel und Stufen-Pille auf dem Home, erster Start, Neustart;
                               seit Issue #8 AP2 die Gruppe der Stufen-Knöpfe „Stufe 1“ bis
                               „Stufe 4“: vier Knöpfe unter „Grundschule“ in beiden Zielgrößen
                               und auf Phone-Breite (412×915, 360×800), Häkchen auf der aktuellen
                               Stufe, jede Fläche ≥ 72 dp, Texte einzeilig, kein Überlauf, nach
                               Scrollen treffbar; „Stufe 3“ tippen, „Vorschule“ ohne Knöpfe,
                               Darstellung ohne Rückruf), Sheet-Höhe des Eltern-Bereichs
                               (eltern_sheet_hoehe_test, Issue #8 AP2: freier Raum unter Wizzys
                               Begrüßung, auf 600×960 und 800×1280 unter der Begrüßung und unter
                               80 % der Höhe, „Stufe 3“ nach Scrollen bedienbar, im Stickerbuch
                               so hoch wie der Inhalt; seit dem Review zu PR #26 der feste Kopf – Griff 20
                               unter der Sheet-Oberkante, Scroll-Ansicht erst unter der Titelzeile,
                               Zug am Griff oder an der Titelzeile schließt das Sheet über dem
                               Home, Zug am Inhalt scrollt),
                               Eltern-Bereich hinter der Erwachsenen-Sperre (eltern_sperre_test,
                               Issue #85 AP2: langer Druck 0,5 s auf den Lautsprecher öffnet die
                               Sperre statt des Sheets – auf dem Home, im Stickerbuch, im Puzzle und
                               in der Schatzsuche; bestanden → Sheet, nicht gespeichert; falsche
                               Antwort, X, Zurück-Taste und drei falsche Antworten lassen es zu;
                               kurzer Tipp schaltet nur den Ton; Schloss-Hinweis 16 dp/50 % oben
                               rechts auf dem Knopf, keine tote Ecke), „Neuer Sticker“ ab Runde 5
                               (runden_ende_neuer_sticker_test, Issue #89 AP2: Regression durch
                               den echten Markt- und Schatzsuche-Screen – bei 4/4 Motiven kein
                               Hinweis, Sterne/XP/Münzen und kein neuer Welt-Slot; 4. und 1. Runde
                               zeigen den Hinweis mit dem neuen Motiv), Motiv-Name am Rundenende
                               (runden_ende_in_welt_test, Issue #4: Namen je Schlüssel im Katalog,
                               Name/Bild/Vorlesetext aus einem Motiv in beiden Welten, ohne Welt
                               der Katalog-Name, längste Namen einzeilig in drei Größen; schreibt
                               die Bildschirmfotos `build/abnahme-bilder/issue4-rundenende-*.png`)
test/golden/                   Gemeinsamer Golden-Helfer (`golden_helfer.dart`: Schriften laden,
                               Bilder dekodieren, Konfetti zur Ruhe bringen), der AP3-Verlustvergleich
                               (`duell_golden_test.dart` / `goldens/duell_rundenverlust_*.png`:
                               Time-out vs. falsche Antwort pixelgleich) und seit Issue #4 die
                               kanonische Rundenende-Suite (`runden_ende_golden_test.dart` /
                               `goldens/rundenende_<welt>_<spiel>_<größe>.png`: Motiv-Name neben
                               genau seiner Grafik, 8 Bilder; Inhaltsprüfungen immer, Pixel-Vergleich
                               nur mit GOLDENS=1). Alle doppelten Screen-Goldens wurden entfernt;
                               jeder Screen hat genau eine kanonische Golden-Suite
test/fehlerberichte/           Tests der Fehlerberichte (AP1/AP6): Entscheidungsfunktion
                               (`fehlerberichte_test.dart`, `fehlerberichte_konfiguration_test.dart`
                               inkl. Release-Trennung `test` vs. `produktion`), Optionskonfiguration
                               (`sentry_optionen_test.dart`: `enableAutoSessionTracking = false`,
                               `beforeSend` entfernt Nutzer- und Geräte-/Installations-ID),
                               App-Start-Ablauf (`app_start_test.dart` mit aufzeichnendem Starter
                               und nativem Bereiniger, kein Netzwerk, echtes `main()` ohne Schlüssel)
                               sowie Datenschutz-Wachtest (`datenschutz_wachtest_test.dart`: kein
                               `setUser`/`setUserId`/`ANDROID_ID` in `lib/` und `android/`,
                               nativer Filter in `MainActivity.kt`, README-Aussagen); seit AP2
                               `manifest_berechtigungen_test.dart` (Quell-Manifest deklariert
                               genau INTERNET, Auswertung ohne Kommentar-Texte); seit AP3
                               `fehler_melder_test.dart` (Kriterium 6: Fehler und Stacktrace über
                               den Fake-Kanal an echten Fangstellen – Puzzle-Fallback, Audio-
                               Backend, Vorladen, Fortschritt, Ton-Einstellungen – die App läuft
                               weiter; Bremse) und `catch_stellen_test.dart` (Wachtest: jeder
                               catch/on-Block unter lib/ meldet oder trägt `kein-fehlerbericht`);
                               seit AP4 `navigations_breadcrumbs_test.dart` (Kriterium 7: push/pop/
                               replace/remove mit Routenname ohne Argumente, unbenannte Route ohne
                               Eintrag, Fehler-Breadcrumb vor der Meldung, sichtbare Texte in keinem
                               Eintrag, SDK-Abbildung samt Allow-Liste, echte App-Wurzel)
test/helfer/                   Gemeinsame Test-Fakes und Test-Helfer: `aufzeichnender_fehlerkanal.dart`
                               (`AufzeichnenderFehlerkanal` zeichnet Meldungen auf – seit AP4 auch
                               Breadcrumbs (`breadcrumbs`) und beides gemeinsam im `protokoll`;
                               `verwendeAufzeichnendenFehlerkanal()` tauscht den aktiven
                               Fehlerkanal für einen Test und stellt ihn danach zurück – kein
                               Test startet Sentry), `sperre_helfer.dart` (Issue #85 AP1:
                               `liesSperreAufgabe` liest „a × b“ aus dem Text mit Key
                               `sperre_aufgabe`, `tippeSperreZahl` bedient den Ziffernblock,
                               `loeseSperre`/`tippeFalscheSperreAntwort` lösen bzw. verfehlen
                               die Sperre wie ein Erwachsener bzw. ein Kind; seit AP2 scrollt der
                               Helfer Tasten und „Bestätigen“ vorher in den sichtbaren Bereich –
                               quer (960×600) reicht der Dialoginhalt nicht auf den Schirm)
test/vorlesen/                 Vorlesen (AP2): gesprochene Texte, Steuerung (melden, Vorrang,
                               Wiederholen, Hinweis, Stopp), Offline-Stimmenwahl des Geräte-
                               Vorlesers (reine Auswahl und über den nachgebildeten flutter_tts-
                               Kanal), Sichtbarkeit von VorleseMeldung (TickerMode/IndexedStack),
                               App-Shell (erster Start unter der Welt-Auswahl, Feier) und Markt-
                               Rundenende; Teil 2: Satzformen (Rundenende, Belohnung, Feier),
                               Funkis Blase, Tisch-Karten-Hinweis, Antwort-Timer von Duell und
                               Schatzsuche, Stopp bei Screenwechsel; Abschluss: `vergessen`
                               (Steuerung, Meldung) und der Hinweis der Tisch-Karte im Markt –
                               die Zeile „Auf dem Tisch“ schweigt, der zurückkehrende Hinweis
                               wird erneut vorgelesen; Härtung des Geräte-Vorlesers über den
                               nachgebildeten Kanal (Wachhund, Fehlerdeckel); Issue #88 AP4:
                               `sprachausgabe_zeitgrenze_test.dart` (Zeitgrenze des Einrichtens
                               bei hängender Sprachprüfung und hängender Bindung, Spätantwort
                               zählt nicht, kein Wiederholen in der Sitzung, nächster Versuch
                               nach `sitzungBeginn`, entkoppeltes `initialisieren`, Stopp
                               während des Einrichtens, Fehlerdeckel; `spielStart` der Steuerung;
                               echte App-Wurzel: Rechen-Duell mit hängender Sprachausgabe –
                               nach 4 s Hinweis, Aufgabe lösbar, Feiern läuft ab, Funki tippt)
test/sperre/                   Erwachsenen-Sperre (Issue #85 AP1): sperre_aufgabe_test.dart
                               (1000 Aufgaben: Faktoren 12–19, verschieden, Produkt 156–342,
                               Text exakt „a × b“ mit U+00D7), sperre_logik_test.dart (Ziffern
                               bis 3, Löschen, Anzeige, richtig/falsch/abgebrochen nach drei Fehlern),
                               sperre_dialog_test.dart (alle Keys, richtige Eingabe → `true`, drei
                               falsche → `false`, X und Zurück-Taste → `false`, Barriere hält,
                               Eingabe, Shake 250 ms mit alter Aufgabe, Maße 800×1280 und quer)
test/welten/                   Tests der Sticker-Welten (Issue #38 AP1–AP4): `weltwahl_ap1_test.dart`
                               (15-Motiv-Katalog, unveränderte AP1-PNGs per Prüfsumme, SQLite
                               `welt_wahl` + v1→v2-Migration mit Sticker-Erhalt, Erststart ohne
                               Lesetext + Sprachausgabe inkl. flutter_tts-Kanal-Mock, Bestätigung &
                               Neustart, Sentry-Datenschutztest mit Test-Transport, Touch-Ziele
                               ≥ 72 dp / Überlappungsfreiheit in Hoch- und Querformat),
                               `prinzessinnen_welt_ap2_test.dart` (11 PNGs per Prüfsumme,
                               Design-Unterschiede zum Einheitsbuch, Schema v3 inkl. Migration alter
                               v1-/v2-Spielstände, 15 Motive im Stickerbuch in vier Formaten,
                               Sticker-Vergabe aller Spiele, Prinzessinnen-Feier bei 15/15),
                               `fahrzeug_welt_ap3_test.dart` (10 neue Fahrzeug-PNGs per Prüfsumme +
                               Git-Blob-SHA-1 + Entfernung von `design/sticker-welten/`,
                               Design-Unterschiede zu Einheitsbuch und Prinzessinnen, 15 Fahrzeug-
                               Motive im Stickerbuch in vier Formaten, Sticker-Vergabe aller Spiele,
                               Fahrzeug-Feier bei 15/15 inkl. Zielfahnen-Grenzen & Querformat-Raster),
                               `eltern_weltwechsel_ap4_test.dart` (geordnete `WeltZustand`-Schreibkette,
                               Umschalten im Eltern-Bereich inkl. SQLite-Neustart ohne erneute
                               Auswahl, Fortschrittserhalt 7/15 hin & zurück + Weiterzählen + 15/15-
                               Feierwechsel, Design-Regeln in 4 Formaten, Offline & Sentry-Datenschutz)
test/abnahme/                  Abnahmetests (Rolle Test – nicht ändern); aus Issue #11:
                               truhe_oeffnen_abnahme_test.dart (15 Tests mit echter App:
                               AP1 – Truhe wackelt und klappt auf, 7 Tests, u. a. falsche
                               Antwort bleibt zu, offen beim Nachrücken, disableAnimations,
                               kein Overflow bei 800×1280/600×960/411×891; AP2 – Edelstein
                               fliegt zur nächsten Flamme und entzündet sie, 8 Tests: Flug
                               in 1,5 s, Pause im Eltern-Bereich während des Flugs, falsche
                               Antwort ohne Flug, disableAnimations ohne Flug, letzte Truhe
                               mit Rundenende nach dem Flug, kein Overflow bei
                               800×1280/600×960/411×891 während des Flugs; Bilder
                               `build/abnahme-bilder/issue11-ap1-*.png` und
                               `issue11-ap2-*.png`); aus Issue #10:
                               issue10_ap1_schatzkarte_staemme_abnahme_test.dart (AP1:
                               Pixelprüfung der Schatzkarte – Stämme reichen in die Kronen,
                               7 Tests; Bilder `build/abnahme-bilder/issue10-ap1-*.png`);
                               aus Issue #8:
                               issue8_ap1_aufstieg_abnahme_test.dart (AP1: 15/16 richtige, volles
                               Fenster, Abstieg; Bilder `build/abnahme-bilder/issue8-ap1-*.png`),
                               issue8_ap2_stufenwahl_abnahme_test.dart (AP2, 5 Tests mit echter
                               App-Wurzel und Fortschritt aus der SQLite-Datei: AP2-4 je
                               Zielgerät – vier Knöpfe unter „Grundschule“, Häkchen genau einmal,
                               bei „Vorschule“ keine; AP2-5 je Zielgerät – „Stufe 3“ tippen →
                               Klasse 3, Fenster leer, fehlerInFolge 0, gespeichert, Duell mit
                               Klasse 3; AP2-6 auf 800×1280 – Wahl überlebt den Neustart; 8 Bilder
                               `build/abnahme-bilder/issue8-ap2-*.png`); ap10_eltern_abnahme_test.dart
                               (AP10, Eltern-Bereich inkl. Stufen-Zeile; Stand im Changelog);
                               aus dem Issue „Prüfung ergänzen: bestehende-tests-nach-
                               verhaltensaenderung-nicht-angepasst“: pre_handover_check_abnahme_test.dart
                               (AP1 – Gate-Skript: 3 Tests, jedes Mal das echte Skript als
                               Kindprozess – grüner Lauf, roter Lauf mit Test- und Golden-Fehlschlag
                               über Probendateien in `test/zz_pre_handover_probe/`, analyse-roter
                               Lauf; überspringt sich bei `PRE_HANDOVER_CHECK=1`; keine Bilder),
                               uebergabepruefung_readme_test.dart (AP2: 1 Test mit fünf
                               Schritten – README-Abschnitt „Übergabeprüfung“ mit exaktem Aufruf,
                               beiden Übergabepunkten, Sperrregel bei roter Suite und
                               Sperr-Meldetext; steht auf der `readmeWhitelist` von AP10-24b)
test/spielstand_hinweis_dialog_test.dart  Hinweis-Dialog beim Start (Issue #87 AP2): Aufbau und Maße,
                               keine Unterstreichung (Material in der Route), Bedienung (Weiter, Tipp
                               außen, Zurück-Taste), Bewegung, Startfluss nur bei
                               `mitHinweis` (einmalig, aus `ladeErgebnis` oder dem Controller), Vorlesen,
                               Breadcrumb, echter Ablauf mit werfender Migration (SHA-256 der Datei),
                               Screenshots nach build/abnahme-bilder/ap87-ap2-spielstand-hinweis-*.png
test/ladefehler_test.dart,     Ladefehler des Spielstands (Issue #87 AP1): Klassifikation (11/26/267/523/779
test/fortschritt_store_laden_test.dart  und Meldung → beschädigt; 5/6/10 + extended IOERR/BUSY/LOCKED und
                               dart:io → vorübergehend; alles andere → sonstig; Hüllen aufgebrochen;
                               echter SQLITE_NOTADB von einer Datei mit ungültigen Bytes) und
                               `DriftProgressStore.laden()`: Umbenennen nur bei Beschädigung, BUSY
                               zweimal/einmal dann Erfolg, echte Sperre über eine zweite Verbindung
                               (`locking_mode = EXCLUSIVE`), erschöpfte Wiederholungen → Datei und WAL
                               byte-identisch (SHA-256) nach speichern/zuruecksetzen/Welt-Wahl, nächster
                               Start lädt; Schreib-Gate für sonstige Fehler (werfende Migration) →
                               `mitHinweis`; gescheitertes Umbenennen lässt die Datei unangetastet;
                               inMemory-/externe Ablage; `sicherungZiel` (`.defekt`, `-2`, `-3`,
                               niedrigste freie Nummer, Verzeichnis zählt als vergeben) und K5
                               (Issue #87 AP3): erneute Beschädigung bei vorhandener `.defekt` →
                               `.defekt-2`, dann `-3`, alte Sicherungen byte-identisch (SHA-256);
                               Verzeichnis unter `.defekt` bleibt, Sicherung unter `-2`
test/progress/                 Fortschritt ohne Verlust (AP1/AP2 „Puzzle löscht Fortschritt“):
                               fortschritt_helfer.dart (Feldliste aller Fortschritts-Werte,
                               expectErhalten/verloreneFelder, vollerStand,
                               sammleMatheBelohnungen), progress_state_fortschritt_test.dart
                               (registerSolvedPuzzle/copyWith auf Logik- und Controller-Ebene,
                               Ablauf Mathe-Belohnungen → Puzzle), progress_state_uebergaenge_test.dart
                               (AP2-Audit: je Übergang – Klasse, Schatz-, Markt-, Duell-Runde – nur
                               eigene Felder geändert, copyWith je Feld vollständig, Quell-Vertrag
                               „nur copyWith“, Controller-Pfad, Lernstand.copyWith),
                               puzzle_screen_fortschritt_test.dart (echter PuzzleScreen mit neun
                               Touch-Drags: Zustand und Kopfleisten-Zähler behalten die Werte),
                               issue5_stern_zaehler_test.dart (Issue 5: Puzzle gibt genau +1 Stern
                               und der Stern überlebt Speichern und Neuladen aus der SQLite-Datei),
                               rechen_start_test.dart (AP5b: Rechen-Start „Vorschule“/
                               „Grundschule“ auf Lernstand-, State-, Controller- und SQLite-Ebene),
                               stufen_wahl_test.dart (Issue #8 AP2: `waehleStufe(n)` auf State-,
                               Controller- und SQLite-Ebene – Klasse n, leeres Fenster,
                               fehlerInFolge 0, alles andere unverändert, danach 16 von 20 und
                               Abstieg wie bisher, 0/5/negativ sind kein Argument, Speichern,
                               Neustart)
test/tool/                     Opt-in-Werkzeuge: `generate_assets_test.dart` erzeugt nur noch die
                               5 Sticker-PNGs aus der Malerei (die Puzzle-Motive sind seit Issue #44
                               Owner-Bilder und werden nicht mehr geschrieben),
                               `contact_sheet_test.dart` baut Kontaktbögen (Motive aus den
                               committeten PNGs, Sticker aus der Malerei) nach `build/art_review/`
dart_test.yaml                 Test-Runner-Konfiguration (seit AP10): parallele Ausführung ohne
                               `concurrency: 1`, Standard-Timeout 3m
```

## Konfiguration

Keine Konfigurationsdateien, Umgebungsvariablen oder Geheimnisse nötig. Die App
legt ihre lokalen Daten im App-Support-Verzeichnis ab:

- `fortschritt.db` – lokale drift/SQLite-Datenbank (Schema-Version 3, WAL-Modus)
  für Stickerbuch, Ligen, Urkunden, Lernstand, XP, Münzen, die weltunabhängig
  freigeschalteten Sticker-Slots 0–14 (`sticker_slots`, Issue #38 AP2) sowie die lokal
  gewählte Sticker-Welt (`welt_wahl`, ausschließlich `prinzessinnen`/`fahrzeuge`,
  nie das Geschlecht); jeder Schreibvorgang läuft in einer Transaktion. Ist die
  Datei echt beschädigt, wird sie nach `fortschritt.db.defekt` umbenannt (ist
  dieser Name vergeben, nach `fortschritt.db.defekt-2`, `-3` … – vorhandene
  Sicherungen werden nie gelöscht oder überschrieben), der Fehler an Sentry
  (falls aktiv) gemeldet und mit leerem Stand neu gestartet. Vorübergehende
  Fehler und fehlgeschlagene Migrationen lassen die Datei unangetastet.
- `audio_einstellungen.json` – speichert die Ton-Einstellungen (Musik-/Effekt-
  Regler und Preset „standard“/„kindergarten“), korrupte Inhalte fallen auf
  den Standard (der Fehler wird gemeldet). Fehlt die Datei (erster Start),
  gelten seit Issue #89 AP3 die Standard-Einstellungen ohne Fehler und ohne
  Fehlerbericht – der Store prüft die Existenz, bevor er liest.
- `sticker_welt.json` – Alt-Ablage aus v1.5.0 (`FileStickerWeltStore`); seit
  Issue #38 AP1 liegt die Welt-Wahl in `fortschritt.db` (`welt_wahl`).

Fehlerberichte (Sentry) – nur zur Bauzeit per `--dart-define`, gesetzt vom
Bau-Befehl der Factory; im Repo steht keinerlei Wert:

- `FEHLERBERICHTE_DSN` – Schlüssel (DSN) des Sentry-Projekts. Beginnt er nicht
  mit `https://` (leer, Tests, lokale Bauten, Platzhalter `{fehlerberichte.dsn}`),
  startet die App ohne Sentry und meldet nichts.
- `FEHLERBERICHTE_UMGEBUNG` – Umgebungskennzeichnung der Berichte, Standard
  `test`, wenn nicht gesetzt. Release-Builds melden nicht unter `test` (sowie
  leerem Wert oder unaufgelöstem Platzhalter) – erst eine Produktiv-Umgebung
  (z. B. `produktion`) aktiviert Fehlerberichte im Release-Build.

Signierschlüssel (Issue #84) – liegt nicht im Projekt und wird vom Projekt
nicht gelesen: Keine Keystore-Datei im Repo, keine Gradle-Datei greift auf
Signier-Geheimnisse zu, der `release`-Build-Typ hat keine
Signatur-Konfiguration. Die Factory signiert die gebaute APK bei der
Auslieferung (Registry `deploy.signieren`) mit dem Schlüssel aus dem
Environment `wizzydo`: `SIGNIER_SCHLUESSEL` (Schlüsselspeicher),
`SIGNIER_PASSWORT` (Passwort des Schlüsselspeichers) und `SIGNIER_ALIAS`
(Alias des Schlüssels) – vom Owner eingetragen, nur der Factory bekannt.

Die folgenden `--dart-define`s sind reine Entwicklungs-Schalter (optional):

- `GENERATE_ASSETS` – Sticker-PNGs neu erzeugen; die Puzzle-Motive sind
  Owner-Bilder und werden nicht generiert (siehe unten)
- `GOLDENS` – opt-in Pixel-Goldens (seit AP10 zusammengelegt: je genau eine
  kanonische Golden-Suite je Screen, meist unter `test/abnahme/goldens/`, in
  beiden Zielgrößen 600×960/800×1280 dp; dazu `test/golden/duell_golden_test.dart`
  für den AP3-Rundenverlust-Vergleich und `test/golden/runden_ende_golden_test.dart`
  für das Rundenende in beiden Welten; lokal, plattformabhängig). Ohne Opt-in
  laufen nur die immer aktiven Struktur-, Layout- und Pixelgleichheits-Checks.
  Nach einer gewollten Bild-Änderung neu erzeugen:
  `flutter test --dart-define=GOLDENS=1 --update-goldens <testdatei>` – ohne
  `GOLDENS=1` schreibt `--update-goldens` nichts, weil der Vergleich dann
  übersprungen wird. Die Goldens liegen unter `test/abnahme/` und gehören der
  Rolle Test: Änderungen der Entwicklung an Dateien in diesem Verzeichnis
  verwirft die Factory nach jedem Lauf, deshalb muss die Rolle Test die neu
  erzeugten Goldens ablegen (bei den Puzzle-Goldens zu AP2b geschehen, siehe
  Abschnitt „Stand“).
- `CONTACT_SHEET` – Kontaktbogen zum visuellen Review der Motive/Sticker

## Assets und Launcher-Icon

Die 15 Puzzle-Motive unter `assets/motives/` sind seit Issue #44 die vom
Owner gelieferten PNGs (1024 × 1024, bytegleich aus der Owner-Lieferung zu
Issue #44 übernommen) und werden **nicht** mehr generiert – der Asset-Generator
`test/tool/generate_assets_test.dart` schreibt nur noch die 5 Sticker. Die
Malerei in `lib/screens/puzzle/motive_art.dart` dient nur noch als Not-Fallback,
wenn ein Motiv nicht ladbar ist. Auf dem Gerät dekodiert die Engine die PNGs
(`MotiveAssets.load`); unter `flutter test` lädt der Test-Modus dieselben PNGs
synchron in Dart (`lib/screens/puzzle/motive_png.dart`: zlib entpacken,
Zeilen-Filter lösen, pixelgenau rastern – die Engine-Dekodierung kommt unter
Fake-Async nicht an), sodass Goldens und Abnahme-Bildschirmfotos die echten
Bilder zeigen. Nur die 5 Sticker werden aus der Kunst-Malerei
(`lib/screens/book/sticker_art.dart`) generiert. Nur bei Bedarf:

```sh
# Sticker (schreibt nur assets/stickers/*.png)
flutter test --dart-define=GENERATE_ASSETS=true test/tool/generate_assets_test.dart
# Spielgeld (schreibt assets/ui/schein_*.png und muenze_{c,e}*.png; braucht Chrome)
python3 docs/design/quellen/geld.py
```

Danach die erzeugten Dateien sichten und bewusst mitcommitten; die Assets
prüft `test/assets_test.dart` in jedem Lauf.

Das Launcher-Icon wird **nicht** generiert: Seit Issue #44 sind die PNGs unter
`android/app/src/main/res/mipmap-*/` (`ic_launcher.png`,
`ic_launcher_round.png` 48 dp und `ic_launcher_foreground.png` 108 dp je
Dichte mdpi–xxxhdpi) die vom Owner freigegebenen Wizzy-Bilder (dunkellila
Grund, gelber Sternenhimmel), bytegleich aus derselben Owner-Lieferung
übernommen – nicht gezeichnet, skaliert, umgefärbt oder neu kodiert. Das
Adaptive Icon
(`mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_round.xml`) setzt sich aus
der Farbressource `ic_launcher_background` = `#3A2490`
(`android/app/src/main/res/values/colors.xml`) und dem Vordergrund-PNG zusammen,
das per `inset` um 18 dp je Seite verkleinert wird: Wizzy reicht im Bild über
die sichtbaren 72 dp hinaus, nach dem inset liegt die Figur komplett in der
sicheren Zone (⌀ 66 dp), bei jeder Launcher-Form (rund, Squircle, abgerundetes
Quadrat). Pixelmaße je Dichte, Bytegleichheit (vor AP4 gegen die Vorlage, seit
AP4 gegen die Prüfsummenliste `test/bild_pruefwerte.json`), Farbressource,
inset und den exakten res/-Bestand prüft `test/icon_assets_test.dart` in
jedem Lauf; ob das inset für das gelieferte Bild reicht, prüft er an Hutspitze
und Füßen des Vordergrunds (äußerste Punkte von Wizzy) gegen den 66-dp-Kreis.

Das Geld des Mathe-Markts ist seit dem 26.12.2026 **eigenes Spielgeld**: fünf
Münzen (`muenze_c10/c20/c50/e1/e2.png`) und sieben Scheine
(`schein_5/10/20/50/100/200/500.png`) unter `assets/ui/`, gezeichnet von
`docs/design/quellen/geld.py` aus den Figuren und Farben der App (Scheine mit
Zahl, Motiv und dem Wort „Spielgeld“, Münzen mit Wellenrand). Es zeigt bewusst
nichts von echten Euro-Scheinen oder -Münzen, denn für deren Abbildung gelten
Regeln der EZB und der EU-Kommission. Die Nennwerte und die Beträge in Text und
Ansage bleiben Euro und Cent. Einen 1000-€-Schein gibt es nicht (Issue #111).

Die offene Truhe der Schatzkarte ist seit Issue #11 AP1 ein Stapel aus vier
fertigen PNGs unter `assets/ui/` – `truhe_strahlen.png` (720 × 720, Lichtstrahlen
hinter der Truhe), `truhe_deckel_offen.png`, `truhe_schatz.png` und
`truhe_koerper.png` (je 640 × 672: Deckel, Münzen mit Edelsteinen, Kiste vorne)
– sowie `edelstein.png` (256 × 256, der fliegende Edelstein des Issue #11
AP2: fliegt nach dem Öffnen zur Flamme der neuen Truhe in der Fackel-Pille
und entzündet sie), bytegleich
aus `docs/design/quellen/truhe/` übernommen (PNG neben der SVG-Quelle) und
nichts wird zur Laufzeit gezeichnet (`truhe.png` bleibt die geschlossene
Truhe, `truhe_offen.png` nur noch auf der Startseite).

Die Pixelmaße sind die der früheren Bilder; die Münzen stehen damit weiter im
Größenverhältnis der echten Münzen (345/384/415/399/438 px, rund 17 px je
Millimeter). Die Anzeigegröße kommt zentral aus
`lib/ui/muenz_groesse.dart`: `muenzGroesse(w, basis)` teilt die Basisgröße
der größten Münze (2 €) linear nach Pixelbreite zu – im Geld-Schlitten
2 € 110 / 1 € ≈ 100 dp, auf der Tisch-Karte 2 € 88 / 1 € ≈ 80 dp wie im
Entwurf 06; `EuroMuenze` (`lib/ui/screens/market/geld_stueck.dart`) zeigt eine
der fünf Münzen in genau dieser Größe. `BilderbuchBild` dekodiert die Bilder
anzeigegerecht (`cacheWidth`). Pixelmaße, Regel und Größenverhältnis am
Bildschirm prüft `test/ui/muenz_groesse_test.dart`; dass kein früheres Abbild
zurückkommt, prüft `test/abnahme/muenzen_abnahme_test.dart`.

Der Lieferordner der Owner-Bilder ist seit Issue #44 AP4 entfernt. Die
Bytegleichheit aller übernommenen Bilder (15 Icon-PNGs, 15 Motive) und den
Stand des Spielgelds (5 Münzen, 7 Scheine) belegt
seitdem die Prüfsummenliste `test/bild_pruefwerte.json` (SHA-256 je
Zieldatei, Annahme A1 der Spezifikation): `test/bild_pruefwerte_test.dart`
hält die Liste in jedem Lauf vollständig und stimmig (jeder Eintrag eine
vorhandene PNG-Datei mit genau dieser Prüfsumme, kein Lieferordner mehr im
Repo), `test/icon_assets_test.dart` prüft die 15 Icon-PNGs dagegen, und die
Abnahmetests `icon_`, `motive_` und `muenzen_abnahme_test` lesen dieselbe
Liste. Kommen künftig Bilder hinzu oder zeichnet `geld.py` das Spielgeld neu,
wird die Liste um deren Zielpfad und SHA-256 ergänzt.

Die Audio-Assets (Hintergrundmusik-Schleife 13 s, Einrast-Ton, Fehl-Klang,
Erfolgs-Fanfare; PCM-16-Mono-WAV) werden deterministisch synthetisiert –
lizenzneutral, ohne Encoder-Abhängigkeit:

```sh
dart run tool/generate_audio.dart
```

Vollständigkeit, Format, Sound-Budget (≤ 1,5 MB) und den Berechtigungs-Vertrag
des Quell-Manifests (genau `android.permission.INTERNET` für die Fehlerberichte,
keine weitere Berechtigung) prüft `test/audio_assets_test.dart` in jedem Lauf.

## Deployment

- Art: Datei-Upload, Anbieter: GitHub Release des Repos
- Artefakt: `build/app/outputs/flutter-apk/app-release.apk` (minSdk 28; Ziel-ABIs
  `arm64-v8a` + `armeabi-v7a` mit `--target-platform android-arm,android-arm64`)
- Signatur (Issue #84): Das Projekt baut das Artefakt **unsigniert** – ohne
  Keystore, ohne Signatur-Konfiguration im `release`-Typ, ohne Zugriff auf
  Signier-Geheimnisse (auch kein Fallback auf den Debug-Schlüssel des Runners).
  Die Factory signiert die fertige APK beim Auslieferung in einem Schritt ohne
  Projektcode (Registry `deploy.signieren`) mit dem Schlüssel aus dem
  Environment `wizzydo` (Secrets `SIGNIER_SCHLUESSEL`, `SIGNIER_PASSWORT`,
  `SIGNIER_ALIAS` – nur Namen, vom Owner eingetragen). Voraussetzung dafür ist
  die Registry-Änderung in software-factory (PR #148); bis dahin ist die
  unsignierte APK nicht installierbar und darf nicht ausgeliefert werden. Der
  Fingerabdruck des Schlüssels kommt in die Registry, sobald der Owner ihn
  nennt. Prüfung ohne Schlüssel, dass der Bau unsigniert ist:
  `apksigner verify --verbose build/app/outputs/flutter-apk/app-release.apk`
  meldet „DOES NOT VERIFY“, und die APK enthält keine `META-INF/*.SF`,
  `*.RSA`, `*.DSA`, `*.EC`; `dart run tool/verify_apk.dart` meldet
  „Signatur: unsigniert“. Am Tablet: einmalige Neuinstallation (alte App
  deinstallieren, Spielstand geht dabei ein einziges Mal verloren –
  Entscheidung des Owners), danach Updates ohne Datenverlust.
- Zielgeräte-Architektur (AP12):
  - **Amazon Fire HD 10:** 9. Gen. (2019, Fire OS 7 / Android 9, API 28) und
    11. Gen. (2021, Fire OS 7 / Android 9, API 28) betreiben einen
    **32-Bit-Android-Userspace (`armeabi-v7a`)** auf 64-Bit-CPU – ein reines
    `arm64-v8a`-APK lässt sich dort nicht installieren; 13. Gen. (2023,
    Fire OS 8 / Android 11, API 30) unterstützt `arm64-v8a` und `armeabi-v7a`.
  - **Lenovo Tab M10 Plus:** 2. Gen. (Android 9/10) und 3. Gen. (Android 12/13)
    unterstützen `arm64-v8a` und `armeabi-v7a` (einzelne 32-Bit-Varianten
    profitieren ebenfalls von `armeabi-v7a`).
  - **Plugin-Kompatibilität:** Alle nativen und Android-Abhängigkeiten
    (`audioplayers_android` minSdk 19, `flutter_tts` minSdk 24, `jni` minSdk 21,
    `jni_flutter` minSdk 21, `package_info_plus` minSdk 19,
    `path_provider_android`, `sentry_flutter` minSdk 24 mit `armeabi-v7a` +
    `arm64-v8a`, `sqlite3` 3.9.3 mit vorgebauten `libsqlite3.arm.android.so`
    und `libsqlite3.arm64.android.so`) unterstützen `armeabi-v7a` und
    `arm64-v8a`, erfüllen `minSdk 28` und benötigen weder Google Play Services
    noch verpflichtende Hardware-Features (`<uses-feature android:required="true">`).
  - **Build-Konfiguration (`android/app/build.gradle.kts`):** Keine 64-Bit-
    Einschränkung mehr (alter Ausschluss `lib/*eabi*/**` entfernt). Ziel-ABIs
    folgen dynamisch `--target-platform`, sodass weder bei einem Dual-ABI-Lauf
    (`android-arm,android-arm64`) noch bei einem reinen `android-arm64`-Lauf
    verwaiste Plugin-`.so`-Dateien ohne `libflutter.so`/`libapp.so` ins APK
    gelangen. `packaging.jniLibs.useLegacyPackaging = true` komprimiert die
    `.so`-Bibliotheken (sonst wöge das Dual-ABI-APK unkomprimiert ~44 MB über
    dem 40-MB-Budget; komprimiert ~24 MB).
  - **Hinweis für die Factory-Registry (`werkzeuge.bauen`):** Der aktuelle
    Registry-Bau-Befehl übergibt noch `--target-platform android-arm64`; für
    Kriterium 29 (`lib/armeabi-v7a` im Auslieferungs-APK) muss dort
    `--target-platform android-arm,android-arm64` stehen (optional ergänzt um
    `dart run tool/verify_apk.dart --require-arm32`).
- Release-/Asset-Schema: Tag `v<version>`, Asset `wizzydo-<version>.apk`
- Build-Konfiguration `android/gradle.properties`: Gradle ohne dauerhaften
  Daemon (`org.gradle.daemon=false`, Kotlin in-process, Heap 4 G) plus lokaler
  Gradle-Build-Cache (`org.gradle.caching=true`), damit unveränderte
  Android-Aufgaben aus `~/.gradle/caches/build-cache-1` kommen. Ohne
  Ressourcen-Optimierung (`android.enableResourceOptimizations=false`): Die
  Dateien unter `res/` behalten im Release-APK ihre Originalpfade, statt von
  aapt2 auf wechselnde Hash-Namen (`res/BW.xml`) gekürzt zu werden – die
  Artefakt-Prüfung `apk/icon` der Factory meldete sonst „Icon-Datei res/BW.xml
  fehlt im Paket“. XML-Dateien bleiben unkomprimiert gepackt (`noCompress`, für
  `apk/minsdk`).
- Artefakt-Prüfungen im Bau-Schritt (seit AP10 keine In-Test-APK-Builds mehr):
  Die Factory prüft `apk/minsdk` (minSdk 28) und `apk/icon` (Icon-Dateien aus
  dem aapt2-Badging im Paket). Ergänzend verifiziert `dart run tool/verify_apk.dart`
  das gebaute APK komplett im Bau-Schritt: minSdk 28, App-Icon (aapt2-Badging,
  Originalpfade, PNG-Familie), Rename (`Wizzydo` / `de.wizzydo.prototype`),
  alle vier Sound-Dateien (`assets/audio/`), Offline-Assets (15 Motive,
  5 Sticker), `versionName` aus `pubspec.yaml`, `INTERNET`, `TTS_SERVICE`,
  Signaturzustand (unsigniert) und Größenbudget (< 40 MB). Hinweis für die
  Factory-Konfiguration: `dart run tool/verify_apk.dart` kann im Bau-Schritt
  zusätzlich zu `apk/minsdk`/`apk/icon` ausgeführt werden, damit auch Rename
  und Sound-Dateien im Auslieferungs-Bau automatisch geprüft sind.
- Aktuelles Release: **v1.4.0-1** mit Asset `wizzydo-1.4.0-1.apk` (18,8 MB
  dezimal) – Release dieses Pakets (N13: Home-Spieleauswahl +
  Querschnitts-Politur). Release-Build mit dem Registry-Befehl lokal
  verifiziert: ausschließlich arm64-v8a, versionName 1.4.0-1 und minSdk 28 im
  binären Manifest, komplette Icon-Familie aus N2, alle Assets offline im
  Paket, signiert (≤ 40-MB-Budget). Upload und Artefakt-Prüfungen
  (apk/minsdk, apk/icon) übernimmt der Deployment-Lauf der Factory.
  Zusätzlich per `dart run tool/verify_apk.dart` am Badging verifiziert:
  `minSdkVersion:'28'`, application-icon-Einträge für alle sechs Dichten
  (inkl. anydpi-Adaptive-Icon), native-code arm64-v8a. Hinweis für
  Badging-Leser: build-tools 36 druckt die minSdk-Angabe als
  `minSdkVersion:'…'`, ältere build-tools als `sdkVersion:'…'`.
- Vorheriges Release: **v1.3.0-1** mit Asset `wizzydo-1.3.0-1.apk` (18,2 MB
  dezimal) – lieferte die akustische Rückmeldung (N6: Hintergrundmusik &
  Stummschalter, N7: Soundeffekte) erstmals auf die Geräte
- Version steht in `pubspec.yaml` (`version:`), Muster `^version:\s*(…)`;
  aktuell `1.5.0` (Issue #24 „Bilderbuch-Stil“, AP11) – das Release v1.5.0 mit
  Asset `wizzydo-1.5.0.apk` wird mit dem Deployment-Lauf zu diesem Paket
  gebaut und geprüft; bis dahin ist v1.4.0-1 das ausgelieferte Release. Das
  lokal mit dem Registry-Befehl gebaute Release-APK
  (`build/app/outputs/flutter-apk/app-release.apk`, 25,9 MB) trägt bereits
  1.5.0.
- Frühere Wizzydo-Releases: **v1.2.0-1** (`wizzydo-1.2.0-1.apk`, 17,1 MB
  dezimal) – Umbenennung zu „Wizzydo“ (N4) inklusive Geräte-Bugfix vom 20.11.
  (Puzzleteile ließen sich nicht ablegen); die akustische Rückmeldung war dort
  noch nicht enthalten
- App-Name auf dem Gerät: „Wizzydo“ (Manifest-Label), Paketname
  `de.wizzydo.prototype` – installiert sich als eigenständige neue App neben
  der vorherigen Installation (siehe „Frühere Releases“)

## Frühere Releases (Lernolino)

Vor der Umbenennung zu Wizzydo (N4) wurde der Prototyp unter dem Namen
„Lernolino“ ausgeliefert – Paketname `de.lernolino.prototype`, Asset-Schema
`lernolino-<version>.apk`:

- [v1.1.0-1](https://github.com/dmnkels-software-factory/lernolino/releases/tag/v1.1.0-1)
  (APK `lernolino-1.1.0-1.apk`, 16.3 MB): N1 (Puzzle-Abschluss), N2
  (Launcher-Icon), N3 (Versionserhöhung). Enthält den Bugfix vom 20.11.
  (Puzzleteile ließen sich auf dem Gerät nicht ablegen) noch nicht.
- [v1.0.0-1](https://github.com/dmnkels-software-factory/lernolino/releases/tag/v1.0.0-1)
  (APK `lernolino-1.0.0-1.apk`, 16.2 MB): erster Prototyp (AP1–AP5).

Die Wizzydo-App (Paketname `de.wizzydo.prototype`) installiert sich bewusst
als eigenständige neue App neben der alten Lernolino-App. Die alte App kann
einfach gelöscht werden – es geht nichts verloren, der Prototyp speichert
keinen Fortschritt. Das GitHub-Repo heißt weiterhin „lernolino“, bis der
Owner es umbenennt (bestehende Links leiten um).

## Stand – umgesetzte Arbeitspakete

Änderungen (neueste oben):

- **AP1 – Build-relevante Änderungen erkennen und Bau überspringen**
  (02.01.2027, Issue „Prüfung ergänzen: build-aenderung-nicht-mit-
  pipeline-befehl-verifiziert“): Neu `tool/verify_build_change.dart`
  (Aufruf aus der Projektwurzel: `dart run tool/verify_build_change.dart
  --geaendert <datei>`, Datei mit den geänderten Pfaden, ein Pfad pro Zeile;
  nur `dart:io`/`dart:convert`, keine Secrets, beim Import ohne
  Nebenwirkung). Das Skript normalisiert die Pfade (trimmen, `\` → `/`,
  führendes `./`) und stuft einen Pfad als build-relevant ein, wenn er unter
  `android/` oder `tool/` liegt, auf `.gradle` oder `.gradle.kts` endet
  (Groß-/Kleinschreibung egal) oder `pubspec.yaml` heißt (auch in
  Unterverzeichnissen). Entscheidung ohne Treffer: `MODUS: PRUEFBAU`,
  `BAU-ENTSCHEIDUNG: übersprungen (keine build-relevante Änderung)`,
  `ERGEBNIS: OK`, Exit-Code 0 – es wird nichts gebaut. Mit Treffer:
  `BAU-ENTSCHEIDUNG: build-relevant (<erster Pfad>)` und – bis der Prüfbau
  mit dem exakten Pipeline-Befehl und die APK-Prüfungen mit AP2/AP3 folgen –
  die Sperre `FEHLGESCHLAGEN: Bau – …`, `ERGEBNIS: FEHLGESCHLAGEN (Bau)`,
  Exit-Code 2, damit kein Prüfbau als bestanden gilt, ohne gelaufen zu sein.
  Bedienfehler (keine Argumente, `--geaendert` ohne Datei, doppeltes
  `--geaendert`, unbekannte Option, fehlende Eingabedatei) enden mit
  deutscher Meldung, Nutzungshinweis und Exit-Code 1. Die Konstanten für
  AP2 liegen bereits fest im Skript: Platzhalter `https://public@pruefbau.invalid/1`
  und `pruefbau` (erfundene Werte, keine Secrets), Argumentliste und Text
  des exakten Bau-Befehls der Pipeline mit beiden `--dart-define`s
  (`bauBefehlArgumente`, `bauBefehl`), Release-APK-Pfad, Exit-Codes 0/1/2/3/4
  und die Prüfnamen `Bau`/`verify_apk`/`apk-icon`. Neu
  `test/verify_build_change_test.dart` (19 Tests ohne Bau: je Pfadart ein
  Trigger-Fall, Negativfälle inkl. ähnlicher Namen, Normalisierung, feste
  Konstanten, Skip-Lauf und Sperre im Direktaufruf, Bedienfehler, ein
  Prozesslauf des Skip-Falls). Tabellenzeile in „Befehle“ und Einträge in der
  Projektstruktur ergänzt. Keine Änderung an App, Gradle, Manifest, Goldens
  oder Abnahmetests, keine neuen Pakete. Offen: AP2 (`flutter clean`,
  `flutter pub get`, exakter Bau-Befehl mit Protokollierung, verify_apk- und
  Icon-Prüfung, Prüfmodus `--apk`) und AP3 (Fehlschlagspfade mit
  FEHLGESCHLAGEN-/ERGEBNIS-Zeilen); der Abnahmetest der Rolle Test für AK1/AK2
  steht noch aus. Geprüft: `flutter analyze` ohne Befunde; die volle Suite am
  finalen Stand in zwei Teilen (alle 121 Testdateien außerhalb `test/abnahme/`
  mit 1472 bestandenen Tests und die 80 Abnahmetestdateien außer dem
  Gate-Probetest `pre_handover_check_abnahme_test.dart` mit 546 bestandenen
  Tests; der Probetest startet je Lauf einen verschachtelten Volllauf und
  läuft von der Factory) grün, darunter der Testsuite-Wachtest und die
  AP10-Wachteste, die auch die neue Testdatei ohne Befund prüfen.
- **AP2 – Übergabeprüfung als verpflichtendes Gate verankern**
  (02.01.2027, Issue „Prüfung ergänzen: bestehende-tests-nach-
  verhaltensaenderung-nicht-angepasst“): Neuer README-Abschnitt
  „Übergabeprüfung“ (direkt nach „Befehle“): exakter Aufruf
  `dart run tools/pre_handover_check.dart` aus der Projektwurzel (nach
  `flutter pub get`), Regel für beide Übergabepunkte (Entwicklung → Test,
  Test → Review), Sperrregel bei roter Suite (jeder Exit-Code ≠ 0 – rote
  Suite, rote Analyse oder Startfehler – sperrt die Übergabe; Fehler beheben
  und erneut aufrufen, Übergabe erst nach Exit-Code 0 mit der
  Freigabe-Meldung), Freigabe-Meldung und Sperr-Hinweis in der allgemeinen
  Form `(Schritt: flutter analyze oder flutter test)` mit dem Hinweis, dass
  das Skript den tatsächlich fehlgeschlagenen Schritt einsetzt und beim
  ersten roten Schritt stoppt. Die Tabellenzeile „Prüfung vor der Übergabe“
  in „Befehle“ nennt beide Übergabepunkte und verweist auf den Abschnitt;
  die Projektstruktur nennt den Abnahmentest. Keine Änderung an App, Skript
  oder Goldens, keine neuen Pakete. Neu der Abnahmetest der Rolle Test
  `test/abnahme/uebergabepruefung_readme_test.dart` (Kriterium 5; 1 Test mit
  fünf Schritten eines Lesers, der die README als Text prüft: genau ein
  Abschnitt „Übergabeprüfung“, exakter Aufruf auf eigener Zeile und Skript
  vorhanden, beide Übergabepunkte, Sperrregel bei roter Suite in einem Satz,
  Sperr-Meldetext in der allgemeinen Form als drei Zeilen; keine Bilder).
  Dazu der Wachtest AP10-24b in
  `test/abnahme/ap37_ap10_testsuite_abnahme_test.dart` (verbietet das Lesen
  von `README.md` in allen Testdateien außerhalb seiner `readmeWhitelist`)
  um die neue Datei ergänzt, mit Nutzwert-Kommentar – ohne den Eintrag wäre
  die Gesamtsuite wegen des neuen README-Lesers rot. Die Verankerung als
  eigener verpflichtender Schritt vor beiden Übergaben (Kriterium 6, manuell)
  liegt in der Registry der Factory außerhalb des Repos – im Repo entsteht
  dafür keine Datei. Geprüft: `flutter analyze` ohne Befunde; die volle
  Suite am finalen Stand in drei Teilen über alle Testdateien außer dem
  Gate-Probetest `pre_handover_check_abnahme_test.dart` grün, darunter die
  fünf README-Lesetests (Datenschutz-Wachtest, AP6-Abnahme,
  Bedenkzeit-Abnahme, AP10-24b, Übergabeprüfung-Abnahme) und der
  Testsuite-Wachtest; der Probetest ist seit AP1 unverändert, liest die
  README nicht und startet je Lauf einen verschachtelten Volllauf über die
  Befehlsgrenze hinaus – ihn läuft die Factory nach der Übergabe.
- **AP1 – Gate-Skript: volle Testsuite ausführen und bei Rot Übergabe sperren**
  (02.01.2027, Issue „Prüfung ergänzen: bestehende-tests-nach-
  verhaltensaenderung-nicht-angepasst“): Neu `tools/pre_handover_check.dart`
  (Aufruf aus der Projektwurzel: `dart run tools/pre_handover_check.dart`,
  nur `dart:io`). Das Skript führt erst `flutter analyze`, dann `flutter test`
  ohne Pfadargument – also über alle Dateien unter `test/`, nicht nur die des
  aktuellen Arbeitspakets – aus, reicht die Ausgabe beider Befehle unverändert
  durch (`ProcessStartMode.inheritStdio`; je Schritt die Kopfzeile
  `[pre_handover_check] <Schritt>`) und stoppt beim ersten roten Schritt mit
  dessen Exit-Code (0 nur, wenn beide grün sind; ist beides rot, wird nur der
  erste genannt). Exit-Code 2 mit einzeiliger Meldung, wenn das Skript nicht
  aus der Projektwurzel läuft (keine `pubspec.yaml` im Arbeitsverzeichnis)
  oder `flutter` nicht startbar ist. Für den gestarteten `flutter test`-Lauf
  setzt es `PRE_HANDOVER_CHECK=1` (alle übrigen Variablen bleiben), damit der
  Abnahmetest des Skripts sich im verschachtelten Lauf überspringt.
  Meldungen auf stdout – Freigabe: `Prüfung vor der Übergabe bestanden
  (flutter analyze + alle Tests grün) – Übergabe freigegeben.`; Sperrung:
  `ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen (Schritt:
  <flutter analyze | flutter test>).` / `Keine Übergabe an die nächste Rolle.
  Fehler beheben und erneut ausführen:` / `  dart run tools/pre_handover_check.dart`.
  Keine neuen Pakete, keine Änderung an App oder Goldens. Neu der
  Abnahmentest der Rolle Test `test/abnahme/pre_handover_check_abnahme_test.dart`
  (3 Tests; jeder startet das echte Skript als Kindprozess von der
  Projektwurzel, ohne Timeout je Lauf, weil jeder Lauf ein Volllauf ist):
  grüner Lauf → Exit-Code 0, Freigabe-Meldung, Analysemeldung vor der
  Testmeldung, beide Ausgaben durchgereicht; roter Lauf mit zwei
  Probendateien außerhalb von `test/abnahme/` (`test/zz_pre_handover_probe/`:
  absichtlich fehlschlagender Test `PROBE_ABSICHTLICHER_FEHLSCHLAG` und
  Golden-Test ohne Referenzdatei `PROBE_GOLDEN_OHNE_REFERENZ`) → Exit-Code
  ≠ 0, beide Fehlschläge als `[E]` in der Ausgabe, Sperr-Hinweis mit
  `Schritt: flutter test`, Probendateien danach entfernt; analyse-roter Lauf
  (Probendatei mit `PROBE_ANALYSE_FEHLER`) → Exit-Code ≠ 0, Analyzer-Zeile
  in der Ausgabe, Sperr-Hinweis mit `Schritt: flutter analyze`. Die Tests
  überspringen sich bei `PRE_HANDOVER_CHECK=1`, damit der vom Skript
  gestartete Lauf nicht erneut das Skript startet.
  Geprüft vor dem Anlegen des Abnahmetests: Szenarien gegen einen gefälschten
  `flutter` auf PATH (grün → Exit 0 und Freigabe; analyze rot → dessen
  Exit-Code und Sperr-Hinweis mit Schritt `flutter analyze`, `flutter test`
  nicht gestartet; test rot → Exit-Code und Schritt `flutter test`,
  Prozessausgabe auf stdout und stderr unverändert; `PRE_HANDOVER_CHECK=1`
  nur im `flutter test`-Lauf; nicht aus der Projektwurzel → Exit 2;
  `flutter` nicht startbar → Exit 2 mit Sperr-Hinweis); echte Probe mit
  Analyse-Fehler in einer Testdatei unter `test/` über das Skript → Exit 1,
  Analyzer-Zeile durchgereicht, Schritt `flutter analyze`; echte Probe mit
  absichtlich fehlschlagendem Test und Golden-Test ohne Referenzbild unter
  `flutter test` → Exit 1, beide Fehlschläge in der Ausgabe; Probendateien
  danach jeweils entfernt. `flutter analyze` ohne Befunde; den grünen Lauf
  über die volle Suite (Freigabe-Meldung, Exit 0) und beide roten Läufe
  belegt der Abnahmetest. Suite-Zahlen stehen hier nicht – sie ändern sich
  mit jeder Test-Runde.
- **AP2 – Edelstein fliegt zur nächsten Flamme und entzündet sie**
  (01.01.2027, Issue #11 „Schatzsuche: Truhe klappt bei richtiger Antwort
  sichtbar auf, Edelstein entzündet die Flamme“, Variante B): Ist die Truhe
  offen (800 ms nach der Antwort), fliegt ein Edelstein (`edelstein.png`) in
  700 ms von der offenen Truhe zur Flamme der neuen Truhe in der Fackel-Pille
  und entzündet sie dort – die Flamme brennt erst, wenn er ankommt (1,5 s nach
  der Antwort), und wird einmal kurz größer (1 → 1,5 → 1 in 350 ms).
  `BilderbuchMasse`: neu `edelsteinFlugDauer` 700 ms, `edelsteinStart` 48 und
  `edelsteinZiel` 24 (Breiten im Entwurf 800 × 1280), `edelsteinBogen` 175
  (Bogen nach rechts), `edelsteinStartUeber` 0,12 (Start über der
  Truhemitte), `fackelPulsDauer` 350 ms, `fackelPulsSkala` 1,5;
  `wizzyLaufVon` 0,1 → 0,4 und `wizzyLaufBis` 0,7 → 0,9 – Wizzy läuft erst
  los (2,0 s), nachdem der Edelstein angekommen ist (1,5 s); alles liegt
  innerhalb der 5 s bis zur nächsten Aufgabe.
  `lib/games/schatzsuche/welt.dart`: `SchatzKarteAnsicht.edelstein` (0 = Flug
  gestartet, 1 = angekommen bzw. kein Flug), `puls` (0 = eben entzündet,
  1 = inaktiv), `edelsteinTruhe`, `fliegtZu(truhe)` (Edelstein nur im Baum,
  solange die Truhe offen und der Flug läuft) und `edelsteinUnterwegs(offen)`
  (Flamme der neuesten Truhe brennt noch nicht – auch im Frame der Antwort,
  bevor der Loop den Flug gestartet hat); `aktualisieren` vergleicht zusätzlich
  `edelstein` und `puls`, damit jeder Schritt des Flugs neu gezeichnet wird.
  `SchatzWelt._edelsteinUndPuls` im Spiel-Loop (kein Timer, kein
  AnimationController – pause-sicher): Mit jeder neu geöffneten Truhe startet
  der Flug (`edelstein` 0), er bewegt sich aber erst, wenn diese Truhe
  vollständig offen ist; wird sie im selben Frame offen, zählt für den Flug
  nur die Restzeit des Frames, so endet er auch bei groben Zeitsprüngen
  1,5 s nach der Antwort. Bei der Ankunft pulsiert die neu entzündete Flamme
  (`puls` 0 → 1). `animationenAus`: `edelstein` und `puls` sofort 1 – kein
  Flug, die Flamme brennt sofort, ohne Puls. Eine injizierte Runde mit schon
  offenen Truhen startet keinen Flug (Flammen brennen). Rundenlogik, Sterne,
  XP, `wechselDauer` (5 s), Texte, Klänge und Konfetti unverändert; das
  Rundenende nach der letzten Truhe erscheint damit nach dem Flug.
  `fackel_pille.dart`: Parameter `brennend` (Zahl der brennenden Flammen,
  Standard `offen`; der Screen übergibt `SchatzWelt.brennendeFlammen`:
  `offen − 1`, solange der Edelstein zur neuen Flamme unterwegs oder noch
  nicht gestartet ist, bei abgeschalteten Animationen `offen` schon im Frame
  der Antwort), `fackelKeys`
  (GlobalKey je Flamme), `pulsIndex`/`puls`; jede Flamme trägt den Key
  `SchatzKeys.fackel(index)` (`schatz-fackel-<index>`, das `Transform.scale`
  der Flamme, Puls-Skalierung 1 → 1,5 → 1 um die Mitte); das Semantik-Label
  liest weiter `offen` („Truhe 2 von 6“).
  `schatzsuche_screen.dart`: Der fliegende Edelstein (Key `SchatzKeys.edelstein`
  = `schatz-edelstein` auf der Bildfläche unter dem `Transform`, Bild
  `edelstein.png`) liegt als oberste Ebene im Stack des Inhalts (`Positioned` +
  `IgnorePointer` + `AnimatedBuilder`) und ist nur bei laufendem Flug im Baum;
  Start ist die Mitte der offenen Truhe, 12 % ihrer Breite darüber
  (`SchatzSlots.edelsteinStart()`), Ziel die Mitte der neuen Flamme per
  GlobalKey und `RenderBox.localToGlobal`, in den Stack umgerechnet und durch
  den Maßstab geteilt – einmal pro Flug gemessen (`_flug`, bei „Nochmal“
  verworfen). Bahn `SchatzSlots.edelstein(start, ziel, t)` mit
  `e = Curves.easeInOut.transform(t)`:
  `x = lerp(startX, zielX, e) + sin(e · π) · 175`, `y = lerp(startY, zielY, e)`,
  Breite 48 → 24 (alles × Maßstab); das Bild ist auf 48 × Maßstab dekodiert
  und wird nur per `Transform` verschoben und skaliert (kein Layout pro
  Frame). `schatz_slots.dart`: `edelsteinStart()`, `edelstein(start, ziel, t)`,
  `fackelPuls(puls)`; `lauf` jetzt 0,4 … 0,9. `schatz_keys.dart`:
  `SchatzKeys.fackel(index)`, `SchatzKeys.edelstein`. Keine neuen Pakete,
  nichts gezeichnet, kein `CustomPainter`.
  Tests: neu `test/ui/edelsteinflug_bilderbuch_test.dart` (32 Tests: Maße im
  Theme und Zeitachse 1,5 s vor Wizzy-Start vor 5 s; Bahn und Puls in
  `SchatzSlots`; `FackelPille` mit `brennend`, Keys je Flamme und Puls; Welt –
  `aktualisieren` meldet Flug und Puls allein, `edelsteinUnterwegs`,
  `brennendeFlammen` (wartet auf die Ankunft, bei Reduce Motion sofort),
  injizierte
  Runde mit offener Truhe, Flug erst bei offener Truhe und 700 ms, Ankunft →
  Puls 350 ms, Zeitsprünge 1000/1200/1600 ms, Reduce Motion, falsche Antwort,
  zweite Truhe, letzte Truhe mit Rundenende nach dem Flug; Screen – kein
  Edelstein beim Öffnen, bei 1 s auf der Bahn (Breite, Mitte, `IgnorePointer`)
  und Flamme grau, bei 1,2 s noch unterwegs, bei 1,6 s weg und Flamme brennt
  und pulsiert, im Frame der Antwort bleibt die Flamme grau, Pause im
  Eltern-Bereich (Position bleibt, danach fertig), Reduce Motion (Flamme
  brennt ab dem Frame der Antwort, kein Edelstein, kein Puls), falsche
  Antwort, letzte Truhe, kein Overflow bei 800 × 1280, 600 × 960 und
  411 × 891; echte App bei 800 × 1280 und 411 × 891 mit den Bildschirmfotos
  `build/abnahme-bilder/issue11-ap2-edelstein-flug-<größe>.png` und
  `issue11-ap2-edelstein-flamme-<größe>.png`);
  `test/ui/theme_bilderbuch_test.dart` (ein Test für die Maße des Öffnens
  und des Flugs). Abnahmetests der Rolle Test in
  `test/abnahme/truhe_oeffnen_abnahme_test.dart` (8 Tests mit echter App,
  Seed 42): AP2-2 (nach der richtigen Antwort startet der Edelstein 48 breit
  über dem Schatz der offenen Truhe, fliegt in einem Bogen nach rechts zur
  neuen Flamme und wird 24 breit; bei 1,2 s und 1,45 s ist die Flamme noch
  grau, bei 1,6 s ist er weg und sie brennt orange mit Puls), AP2-2 (Pause)
  (Eltern-Bereich mitten im Flug – langer Druck auf den Lautsprecher, Sperre,
  Sheet: der Edelstein steht 4 s auf derselben Stelle, die Flamme bleibt
  grau, keine neue Aufgabe; nach dem Schließen fliegt er weiter, kommt an,
  die Flamme brennt), AP2-3b (falsche Antwort: 2 s kein Edelstein, alle 6
  Flammen grau, kein Puls; erst die richtige Antwort startet den Flug),
  AP2-5b (disableAnimations: Flamme brennt ab dem ersten Frame, nie ein
  Edelstein, kein Puls), AP2-6 (sechs Truhen: Flug je nach 1,6 s fertig und
  Flamme brennt, bevor nach 5 s die nächste Aufgabe steht; letzte Truhe:
  Flug läuft fertig, alle 6 Flammen brennen, Rundenende erst nach dem Lauf –
  4,9 s nein, 5,2 s ja) und AP2-7b (bei 800 × 1280, 600 × 960 und 411 × 891
  kein Overflow während des Flugs – Start, Bogen, kurz vor der Flamme,
  Ankunft mit Puls; Edelstein im Bild, überdeckt Wizzy nicht); Bildschirmfotos
  `build/abnahme-bilder/issue11-ap2-*.png` (Flug bei 1,2 s auf allen drei
  Größen, Flamme brennt, falsche Antwort, ohne Animation, letzte Truhe,
  Pause). Die Rolle Test hat `test/abnahme/ap5_schatzsuche_abnahme_test.dart`
  AP5-1b (600 × 960 und 800 × 1280) auf die Ankunft des Edelsteins umgestellt,
  nichts entfernt: 950 ms nach der Antwort ist der Edelstein unterwegs und
  alle Flammen noch grau, nach `edelsteinFlugDauer` ist er weg und die erste
  Flamme brennt. Die Pixel-Goldens `ap5_schatzsuche_*.png` (vier offene
  Truhen, vier brennende Flammen, kein Flug) sind unverändert und mit
  `GOLDENS=1` grün. `flutter analyze` ohne Befunde; `flutter test` am finalen
  Dateistand: 1998 bestanden, 2 übersprungen, 0 fehlgeschlagen
  (`flutter test test/abnahme`: 545 bestanden, 0 fehlgeschlagen).
- **AP1 – Truhe wackelt und klappt bei richtiger Antwort sichtbar auf**
  (01.01.2027, Issue #11 „Schatzsuche: Truhe klappt bei richtiger Antwort
  sichtbar auf, Edelstein entzündet die Flamme“, Variante B): Fünf PNGs
  bytegleich aus `docs/design/quellen/truhe/` nach `assets/ui/` kopiert
  (`truhe_deckel_offen`, `truhe_schatz`, `truhe_koerper` je 640 × 672,
  `truhe_strahlen` 720 × 720, `edelstein` 256 × 256 – der Edelstein wird erst
  AP2 benutzt) und als `BilderbuchAssets.truheStrahlen/truheDeckelOffen/
  truheSchatz/truheKoerper/edelstein` benannt; `truhe.png` bleibt die
  geschlossene Truhe, `truhe_offen.png` nur noch auf der Startseite.
  `BilderbuchMasse`: `truheOeffnenDauer` 450 → 800 ms, neu `truheWackelnBis`
  0,4, `truheOffenGross` 255 (`truheOffen` 200 bleibt der Platz oben),
  `truheWackelnGrad` 5, `truheStrahlenFaktor` 1,7, `truheStrahlenDeckkraft`
  0,75, `truheSchatzVersatz` 0,13, `truheDeckelMinScale` 0,12;
  `wizzyLaufVon/-Bis` und die Flammen-Logik bleiben bis AP2 unverändert.
  `SchatzKarte`/`_Truhe` (`lib/ui/screens/treasure_hunt/schatz_karte.dart`):
  `offen` < 0,4 zeigt nur `truhe.png`, gedreht um `sin(offen / 0,4 · 4π) · 5°`
  um die Mitte (zwei Schwingungen); ab 0,4 stapelt sie vier Ebenen von hinten
  nach vorne – Strahlen (Mitte auf der Truhe, 1,7 × Breite, Deckkraft
  0,75 · q), Deckel (`Transform.scale(scaleY: max(0,12, easeOutBack(q)))` um
  die Scharnierlinie bei 58,3 % der Bildhöhe), Schatz (Deckkraft
  `min(1, q · 2)`, aus der Kiste von unten: Versatz 0,13 · b · (1 −
  easeOut(q))), Kiste – in der Lage 160/140 × 168/140 der Truhenbreite, 10/140
  nach links und 34/140 nach oben gegenüber der Ecke von `truhe.png`
  (`Stack` mit `Clip.none`). Die Truhe wächst an Platz 0 mit `Curves.easeOut`
  über q von 180 auf 255, die Unterkante bleibt stehen (`SchatzSlots.truhe`,
  `schatz_slots.dart`); Rückt die Karte weiter (r 0 → −1), schrumpft sie weich
  auf 200 und bleibt offen und voll. Das Glühen gibt es nur bei vollständig
  geschlossener Truhe; der Weichzeichner ist um `truheOffenGross/truheOffen`
  gegengerechnet, damit das Glühen der aktuellen Truhe auf dem Bildschirm
  unverändert bleibt. Wizzy steht an der rechten Kante der Truhe – bei der
  offenen an ihrer Bildfläche (`SchatzSlots.truheBildUeberhang`, 10/140 · 255),
  beim Lauf (0 → 1) gleiten Mitte und Breite auf einer Strecke vom Rand der
  offenen Truhe zum Rand der nächsten, ohne den linken Rand über die offene
  Truhe zu bewegen (vorher Sprung bei der Mitte des Laufs). Oberer Platz
  unter der Kopfleiste: Die Bildfläche des Deckels ragt 34/140 · 200 über
  den Rahmen der offenen Truhe, auf dem Entwurf (Kopfleiste 100 hoch) steht
  sie frei; auf kleinen Bildschirmen ist die Kopfleiste relativ höher
  (Touch-Ziel 72 dp – bei 411 × 891 rund 168 Entwurfs-Einheiten), dort
  ragte der Deckel hinter die Leiste und wurde abgeschnitten. Deshalb
  bekommt `SchatzSlots.platz(r, kopfUnten:)` die Unterkante der Kopfleiste
  in Entwurfs-Koordinaten (übergibt `SchatzKarte` aus `ursprung` an jede
  Truhe) und schiebt die offene Truhe am oberen Platz – und mit ihr die
  Plätze darüber und das Weiterrücken – nur so weit nach unten, dass der
  Deckel `BilderbuchMasse.truheKopfAbstand` (8) unter der Leiste steht
  (411 × 891: rund 19 Einheiten, 800 × 1280 und 600 × 960: unverändert,
  Entwurfsposition (400, 300)). `SchatzWelt`
  (`lib/games/schatzsuche/welt.dart`): Das Konfetti bricht nicht mehr beim
  Tippen aus, sondern einmalig, wenn `offen` die Schwelle 0,4 überschreitet
  (320 ms nach der Antwort, im Spiel-Loop, pause-sicher);
  `SchatzKarteAnsicht.aktualisieren` vergleicht zusätzlich `offen`, damit
  das Karten-Widget jeden Schritt des Wackelns und Aufklappens neu zeichnet,
  auch wenn die übrigen Werte stillstehen; neu
  `SchatzWelt.animationenAus` – meldet der Screen aus
  `MediaQuery.disableAnimations`, dann springt die Truhe sofort auf 1 (kein
  Wackeln, kein Aufklappen, kein Konfetti). Keine neuen Pakete, nichts
  gezeichnet, kein `CustomPainter`; Texte, Klänge, Rundenlogik, Sterne, XP
  und `wechselDauer` (5 s) unverändert. Für die Abnahme trägt jede Ebene
  einer Truhe einen Key (`SchatzKeys.truheGeschlossen/-Gluehen/-Strahlen/
  -Deckel/-Schatz/-Koerper(index)`, `schatz-truhe-<ebene>-<index>`, in
  `schatz_keys.dart`) – nur im Baum, wenn die Ebene sichtbar ist;
  `tester.getRect` liefert den Anzeige-Rahmen der Ebene, die Widget-Art ist
  die der Ebene (`Transform.rotate` geschlossen, `Opacity` Glühen/Strahlen,
  `Transform.scale` Deckel, `Transform.translate` Schatz, Bild Kiste). Tests:
  neu `test/ui/truhe_oeffnen_bilderbuch_test.dart` (26 Tests: `SchatzSlots` –
  Öffnungs-Anteil, Maße, Breitenverlauf, feste Unterkante, Weiterrücken,
  oberer Platz unter der Kopfleiste, Glühen, Wizzy, Ebenen-Verhältnisse;
  Truhe im Karten-Widget – geschlossen, Wackeln ±5° bei offen 0,05/0,15,
  Aufklappen bei 0,7 mit Ebenen-Reihenfolge, Deckel-Skalierung,
  Schatz-Versatz, Lage der Kiste, offen bei 1, Weiterrücken bei r = −1,
  Keys je Truhe (geschlossen nur Grafik und Glühen, offen vier Ebenen,
  Rahmen wie die Bild-Finder);
  Welt – 800 ms linear, Konfetti erst ab 0,4 und genau einmal,
  `aktualisieren` meldet `offen` allein, abgeschaltete Animationen sofort
  offen; Screen – `MediaQuery.disableAnimations` sofort offen, ohne Drehung,
  mit Animationen erst Wackeln, falsche Antwort: Truhe nach 2 s zu (kein
  Deckel, kein Schatz, keine Drehung, kein Konfetti, Glühen bleibt, Hinweis
  statt Lob); echte App bei 800 × 1280, 600 × 960 und
  411 × 891 dp: Wackeln bei 200 ms, Aufklappen bei 560 ms, offen bei
  1000 ms, kein Überlauf, Deckel/Schatz/Kiste unter der Kopfleiste und nicht
  über Wizzy, Wizzy im Bild; nach dem Lauf (5 s) und Nachrücken steht die
  Truhe oben offen und voll (200 breit, Rahmen an der gerechneten Stelle
  unter der Kopfleiste), Wizzy an der neuen Truhe, kein Überlauf;
  Bildschirmfotos `build/abnahme-bilder/issue11-ap1-truhe-<moment>-<größe>.png`
  mit moment = wackeln, klappauf, offen, nachgerueckt);
  `test/ui/schatzsuche_bilderbuch_test.dart`
  (Breitenverlauf und Glühen ab dem Wackeln auf das neue Verhalten umgestellt)
  und `test/ui/theme_bilderbuch_test.dart` (fünf neue Assets in der
  Datei-Prüfung). Abnahmetest der Rolle Test (Issue #11, AP1):
  `test/abnahme/truhe_oeffnen_abnahme_test.dart` – sieben Tests über die
  echte App (Seed 42): AP1-1 Wackeln nur mit `truhe.png` (−3,5°/+5°/−3,5°
  um die Mitte), ab 320 ms vier Ebenen, Deckel um die Scharnierlinie, nach
  800 ms offen, 255 breit mit stehender Unterkante, Münzen, lila und mint
  Edelstein, Stern und Deckel-Innenraum per Farbpunkt am Bild; AP1-3a
  falsche Antwort: nach 2 s keine Ebene, geschlossen mit Glühen und braunem
  Holz; AP1-4 beim Nachrücken und am oberen Platz offen und voll, zweite
  Truhe ebenso; AP1-5a `disableAnimations` vom ersten Frame an offen; AP1-7a
  bei 800 × 1280, 600 × 960 und 411 × 891 dp kein Overflow, offene Truhe
  überdeckt weder Kopfleiste noch Wizzy; acht Bildschirmfotos
  `build/abnahme-bilder/issue11-ap1-<moment>[-<größe>].png` (moment =
  wackeln, aufklappen, offen, falsche-antwort, oben-nachgerueckt,
  ohne-animation, offen-600x960, offen-411x891).
  `flutter analyze` ohne Befunde; `flutter test` komplett am finalen
  Dateistand dieses Pull Requests: 1957 bestanden, 2 übersprungen, 0
  fehlgeschlagen. Die beiden Abnahmetests der Rolle Test stehen auf dem
  Ebenen-Stapel (beide bleiben im Baum – `ap5_schatzsuche_abnahme_test.dart`
  ist die einzige Golden-Suite der Schatzsuche, AP10-24a):
  `test/abnahme/ap5_schatzsuche_abnahme_test.dart` findet die Truhen über
  `SchatzKeys.truhe*` statt über Index-Zählung: `truhe.png` je Truhe
  2 · Truhenzahl − offen (Glühen-Silhouette immer, geschlossene Grafik nur
  bei geschlossener Truhe), `truhe_offen.png` auf der Karte `findsNothing`
  (nur noch Startseite); je offener Truhe vier Ebenen (Strahlen, Deckel,
  Schatz, Kiste) mit Deckel-Skala 1 und Schatz-Deckkraft 1, Lage der
  Bildfläche (160/140 · 200 breit, 168/140 · 200 hoch, 10/140 · 200 links
  und 34/140 · 200 über dem Rahmen); Münzen per Farbpunkt in der
  Bildfläche (Bildpunkte (340, 357) und (220, 357) der Quelle
  `truhe_schatz.png`, 640 × 672); das Öffnen mit
  `BilderbuchMasse.truheOeffnenDauer` (800 ms) statt fester 600 ms; dazu
  Deckel, Schatz und Kiste der offenen Truhe unter der Kopfleiste und frei
  von Wizzy. Die Pixel-Goldens `test/abnahme/goldens/ap5_schatzsuche_600x960.png`
  (1200 × 1920) und `ap5_schatzsuche_800x1280.png` (1600 × 2560) sind mit
  `flutter test --dart-define=GOLDENS=1 --update-goldens
  test/abnahme/ap5_schatzsuche_abnahme_test.dart` neu erzeugt und
  gesichtet (Entwurfs-Stand nach vier Truhen: vier brennende Flammen,
  offene Truhe oben); der Vergleich mit `GOLDENS=1` ist grün. In
  `truhe_oeffnen_abnahme_test.dart` prüft AP1-1 die Strahlen-Deckkraft bei
  560 ms als genau `truheStrahlenDeckkraft · SchatzSlots.oeffnenQ(offen)`
  (0,75 · q aus dem tatsächlichen `offen`; vorher Schwellwert > 0,4, bei
  q = 0,5 aber 0,375), die Kalibrier-`debugPrint`-Zeile ist entfernt; AP1-4
  prüft das weiche Schrumpfen beim Nachrücken Schritt für Schritt (fünf
  Proben alle 50 ms: erste zwischen 200 und 255, nie breiter, mindestens
  zwei Zwischenwerte, letzte 200).

- **AP1 – Schatzkarte: Stämme reichen in die Kronen** (01.01.2027, Issue #10
  „Schatzkarte: Baumkronen schweben neben den Stämmen“): In
  `docs/design/quellen/art.py`, Funktion `bg_karte`, beginnen beide Stämme
  oben bei y=446 (Höhe 48) bzw. y=866 (Höhe 46) – `M200 446 h22 v48 h-22z`
  und `M610 866 h20 v46 h-20z` statt `M200 470 h22 v24` und `M610 890 h20
  v22` – und werden vor den Kronen gezeichnet; Unterkanten (y=494 bzw. 912)
  und Breiten (22 bzw. 20) sind unverändert, die Kronen überdecken die
  Stamm-Oberenden. `assets/ui/bg_karte.png` ist weiterhin 1600 × 2560 px und
  außerhalb der beiden Stamm-Verlängerungen pixelidentisch mit dem bisherigen
  Bild (PNG-Pixel x 400–443, y 892–939 und x 1220–1259, y 1732–1779; Nachweis
  per Pixelvergleich mit dem Stand aus git: 2796 geänderte Pixel, alle in
  diesen Rechtecken). Zur Erzeugung: Ein Neu-Rendern des SVG über Chrome
  159 diente als Referenz und ändert gegenüber dem abgelegten Bild außerhalb
  der Rechtecke ±1 in den Verläufen (Dithering) und bis etwa 20 an
  Anti-Aliasing-Kanten – deshalb wurden nur die beiden Rechtecke in das
  vorhandene Bild übernommen, die Kronenkante über dem neuen Stamm mit der
  Deckung, die das Bild selbst an jeder Stelle zeigt. Keine weiteren Stellen
  des Bildes, kein App-Code, keine neuen Pakete; `test/bild_pruefwerte.json`
  unverändert (führt nur Icons, Motive, Münzen, Scheine). Tests: neu
  `test/abnahme/issue10_ap1_schatzkarte_staemme_abnahme_test.dart` (7 Tests,
  von der Rolle Test geschrieben: 1 × Bildmaße 1600 × 2560 aus PNG-Kopf und
  dekodiertem Bild; 2 × PNG-Pixelprüfung je Baum – Stamm `#A0662E` von
  y=446 bis 494 bzw. y=866 bis 912 ohne Lücke, die Krone `#7FD98C` überdeckt
  die Stamm-Spitze, die früheren Lückenstellen (y=454–470 bzw. 874–890) sind
  durchgehend Stamm, Randspalten Stamm und Nachbarspalten Sand (Breite
  unverändert), unter der Unterkante Sand; 1 × Gegenprobe: dieselbe Prüfung
  erkennt den rekonstruierten alten Stand (Sand in den Stamm-Verlängerungen)
  als Lücke; 1 × Quellprüfung in `art.py`: beide Pfad-Kommandos wörtlich
  vorhanden, die alten entfernt, Stämme vor der Kronen-Gruppe; 2 × App-Ablauf
  Home → „Schatzsuche“ bei 600 × 960 und 800 × 1280 dp: Farbe auf dem
  Bildschirm an den früheren Lückenstellen beider Bäume ist Stamm, Krone
  über dem Stamm grün, neben dem Stamm Sand, keine Lücke auf der
  Stamm-Senkrechten; Bilder `build/abnahme-bilder/issue10-ap1-schatzkarte-
  baeume-600x960.png` und `-800x1280.png` sowie die zweifach vergrößerten
  Ausschnitte `issue10-ap1-baum1-ausschnitt-800x1280.png` und
  `issue10-ap1-baum2-ausschnitt-800x1280.png`). Die Goldens der Schatzsuche
  `test/abnahme/goldens/ap5_schatzsuche_600x960.png` und `_800x1280.png`
  sind neu erzeugt (`flutter test --dart-define=GOLDENS=1 --update-goldens
  test/abnahme/ap5_schatzsuche_abnahme_test.dart`) und gesichtet: Sie
  weichen von den bisherigen nur an den beiden Bäumen ab (im byteweisen
  Vergleich 1603 bzw. 2796 Pixel, mit Farbtoleranz 1582 bzw. 2781 – Zählung
  der Rolle Test; außerhalb der Baumregionen 0); kein anderes Golden zeigt
  die Karte (alle übrigen Screens und das Rundenende nutzen `bg_wiese`).
  `flutter analyze` ohne Befunde; `flutter test` komplett am finalen
  Dateistand: 1924 bestanden, 2 übersprungen, 0 fehlgeschlagen.
- **AP1 – Drachen-Bedenkzeit im Rechen-Duell verlängern** (31.12.2026, Issue #9
  „Rechen-Duell: in höheren Stufen zu wenig Zeit“; Code, Unit-/Widget-Tests
  und README sind vollständig – der Zusatz „Teil 1“ im Titel von PR #28 stammt
  aus dem Zwischenstand des ersten Laufs): `DuellRunde.drachenVerzoegerung`
  in `lib/games/duell/runde.dart` liefert jetzt
  `math.max(8.0, const [12.0, 12.0, 14.0, 18.0][stufe - 1] - ligaIndex)` –
  je Stufe 1–4 der Grundwert 12/12/14/18 s minus Liga-Index (0–3), nie unter
  8 s; in der Gold-Liga 9/9/11/15 s (vorher 3 bis 8,5 s, in Stufe 4 der
  Gold-Liga 3,5 s). Die Stufe wird wie bisher auf 1–4 begrenzt (Einstiegsstufe
  0 rechnet wie Stufe 1); der Liga-Index wird direkt abgezogen, der bisherige
  Clamp auf 0–3 entfällt (die einzige Aufrufstelle übergibt immer
  `liga.index` aus 0–3, im Spiel ändert sich dadurch nichts). Keine neuen
  Pakete, keine Farben/Maße. Die Duell-Goldens
  (`test/golden/duell_golden_test.dart`, Rundenverlust in beiden Zielgrößen)
  bestehen unverändert – ohne Neu-Erzeugung grün und gesichtet: Der Screen
  zeigt keine Restzeit, Layout und Optik sind gleich. Tests: neu
  `test/abnahme/rechen_duell_bedenkzeit_test.dart` (12 Tests: Raster
  Stufe 1–4 × Liga 0–20 exakt, Stützwerte Liga 0/3/4/10/20 als Literale, nie
  unter 8 s, mit Stufe nie kürzer, länger als bisher, README nennt die neue
  Formel und keine alte Schreibweise; dazu vier Bildschirm-Abläufe in
  600×960 und 800×1280 – Funki denkt nach 8 s noch und antwortet nach 12 s
  in Klasse 1/Holz-Liga bzw. nach 15 s in Klasse 4/Gold-Liga – mit
  Bildschirmfotos `build/abnahme-bilder/issue9-ap1-*.png`; in der
  README-Whitelist des Wachtests AP10-24b eingetragen). Angepasst, nicht
  abgeschwächt (sie schrieben die alte Bedenkzeit fest):
  `test/duell/runde_test.dart`, `test/duell/duell_screen_test.dart`,
  `test/duell/duell_pause_test.dart`, `test/duell/duell_tick_stopp_test.dart`,
  `test/duell/duell_drache_punkt_band_test.dart` (Obergrenze der
  Warteschleife bis Funkis Tippen: Bedenkzeit aus der Formel statt fest 8 s,
  Puffer 4 s wie bisher), `test/golden/duell_golden_test.dart`,
  `test/vorlesen/vorlesen_test.dart`,
  `test/vorlesen/sprachausgabe_zeitgrenze_test.dart` – die Zeiten werden aus
  der Formel abgelesen statt fest eingeschrieben. Ebenfalls auf die Formel
  umgestellt, die Prüfungen selbst unverändert:
  `test/abnahme/ap37_ap7_duell_hintergrund_abnahme_test.dart` (AP7-18c/18e:
  Obergrenzen der Warteschleifen und der Vorlauf aus `drachenVerzoegerung`
  statt fest 12 s bzw. 5 s; Kontrolle in AP7-18c Teil 2 jetzt „mindestens
  13 s“ für den stärksten Drachen mit 15 s statt „höchstens 4 s“ für den
  schnellsten; die 2-s-Schonfrist-Prüfungen sind unverändert),
  `test/abnahme/ap88_ap4_sprachausgabe_zeitgrenze_abnahme_test.dart`
  (AP4-1a/1b/1c: `funkiAntwortzeit` statt fest 8 s aus
  `DuellRunde.drachenVerzoegerung(klasse: 1, ligaIndex: 0)` abgeleitet,
  also 12 s; Antwortfenster weiter relativ −0,5 s … +1 s, Texte angepasst,
  dazu ein Plausibilitätstest „nie unter 8 s“) und
  `test/abnahme/ap9_rundenende_abnahme_test.dart` (AP9-3b: Obergrenze der
  Warteschleife statt fest 60 s jetzt 5 × (Bedenkzeit + Feiern) + 10 s
  Marge = 77 s, aus der Formel abgeleitet; die Rundenende-Prüfungen sind
  unverändert). `flutter analyze` ohne Befunde; `flutter test` komplett am
  finalen Dateistand: 1917 bestanden, 2 übersprungen, 0 fehlgeschlagen.
- **AP2 – Eltern wählen die Stufe 1 bis 4** (31.12.2026, Issue #8
  „Schwierigkeit springt schnell – Eltern können die Stufe nicht wählen“;
  vollständig, PR #26 ist gemergt – der Zusatz „Teil 1“ im Titel stammte aus
  einem Zwischenstand, weitere Teile folgten nicht):
  Eltern stellen im Eltern-Bereich bei gewählter „Grundschule“ die Klasse
  direkt ein. `ProgressState.waehleStufe(int)`
  (`lib/progress/progress_state.dart`) setzt den Lernstand auf Stufe n =
  Klasse n (1..4, sonst `RangeError`), leert das Antwortfenster, setzt
  `fehlerInFolge` auf 0 und lässt alles andere (Stickerbuch, Ligen,
  Urkunden, XP, Münzen) unverändert; `ProgressController.waehleStufe(int)`
  (`lib/progress/progress_controller.dart`) benachrichtigt und speichert über
  den bestehenden Weg (`_apply`), bei schon passendem Stand passiert nichts.
  `lib/ui/screens/parents/eltern_sheet.dart`: `ElternBereichInhalt` erhält
  `klasse` und `onStufe`; bei „Grundschule“ steht 13 dp unter den Karten des
  Rechen-Starts die Zeile „Stufe“ (Beschriftung wie bei den Reglerzeilen
  „Musik“/„Effekte“ links neben der Reihe, 150 breit und 18 Lücke, damit das
  Sheet nur um die 72-dp-Zeile wächst) mit vier gleich breiten Knöpfen
  `ElternStufeKnopf` „Stufe 1“ bis „Stufe 4“: Touch-Zeile 72 dp mit mittiger
  Pille 56 hoch, Radius 16, Rand 2; gewählt Lila mit weißem Häkchen
  (`Icons.check`, 18) und Fredoka 600/16 in Weiß, ungewählt durchsichtiger
  Grund mit Lila-Rand und -Schrift; bei „Vorschule“ erscheint die Reihe
  nicht (ihr Platz bleibt reserviert, damit das Sheet beim Wechsel
  Vorschule/Grundschule nicht springt). Auf schmalen Bildschirmen (Phone-
  Breite ab etwa 412 dp, z. B. Pixel 7 Pro) rückt die Beschriftung über die
  Reihe, damit die vier Knöpfe mindestens 72 dp breit bleiben
  (`LayoutBuilder` in `_stufeZeile`). Keys `ElternStufeKeys` (in
  `eltern_sheet.dart`): `eltern-stufe-<n>`, `touch-eltern-stufe-<n>`,
  `eltern-stufe-haekchen-<n>`. `lib/app_theme.dart`: Farben
  `elternStufeAktiv/AktivText/Rand/Text/Aus`, Radius `elternStufe`, Maße
  `elternStufeOben/Hoehe/Rand/Gap/Icon/IconGap`, Schrift `elternStufe`.
  Keine neuen Pakete. Das Sheet bleibt dabei unter Wizzys Begrüßung des
  Home (AP10-Regel „Kopfleiste und Begrüßung frei über dem Sheet“):
  `ElternBereichSheet.freierRaumUnterBegruessung(context)` misst die
  Unterkante der sichtbaren Wizzy-Sprechblase, wenn sie im Kopfbereich endet
  (bis `BilderbuchMasse.elternBegruessungBisAnteil`, 0,4 der Bildschirmhöhe;
  verdeckte Blasen im `IndexedStack` der Shell und Blasen weiter unten –
  Stickerbuch, Mathe-Markt, Ligen – zählen nicht, der Systemrand unten kommt
  dazu), `showElternBereich` reicht den Wert als `maxHoehe` ans Sheet. Passt
  der Inhalt nicht hinein, scrollt das Sheet innen: Auf 800×1280 ist alles
  sichtbar (10,5 dp Scrollbereich), auf 600×960 ist das Sheet 717 dp hoch
  und die Stufen-Zeile zu 33 von 72 dp sichtbar – durch Scrollen vollständig
  sichtbar und bedienbar; im Stickerbuch und in den Spielen bleibt das Sheet
  so hoch wie sein Inhalt. Seit dem Review zu PR #26 hat das Sheet einen
  festen Kopf (`ElternKopfZeile`: Griff und Titelzeile „Für Eltern“ mit
  Badge) außerhalb der Scroll-Ansicht `ElternKeys.sheet`: Der Kopf trägt den
  oberen Rand 20 (Griff 20 unter der Sheet-Oberkante), die Scroll-Ansicht der
  Abschnitte (`ElternBereichInhalt`) behält den Innenabstand des Sheets
  (20 oben, 44 seitlich, 54 unten + Systemrand – AP10-Vertrag; die 20 oben
  sind der erste Teil des 30-Abstands unter der Titelzeile, die übrigen 10
  stehen im Inhalt) und bekommt den Rest der Höhe, wann immer die Spalte eine
  Höhe-Grenze hat (`LayoutBuilder`: Höchstmaß oder Bildschirm –
  `showModalBottomSheet` begrenzt auch ohne `maxHoehe` auf die
  Bildschirmhöhe, sonst liefe der Inhalt etwa auf 600 dp hohen Bildschirmen
  über), nur wirklich unbegrenzt steht sie ohne Flex in der Spalte). Grund:
  Seit dem inneren Scrollen gewann die Scroll-Ansicht den Vertikal-Zug gegen
  das Bottom-Sheet – Ziehen am Griff schloss den Eltern-Bereich über dem
  Home nicht mehr (600×960 und 800×1280). Jetzt schließt ein Zug am Griff
  oder an der Titelzeile das Sheet wieder, ein Zug am Inhalt scrollt, und
  der Titel bleibt beim Scrollen sichtbar; im unscrolten Zustand ist das
  Layout pixelgleich (die vier Pixel-Goldens `ap10_eltern_*.png`
  unverändert). Tests im Repo: neu
  `test/progress/stufen_wahl_test.dart`
  (8 Tests: Übergang lässt alles andere unverändert, Stufe n = Klasse n
  1..4, dasselbe Klasse mit vollem Fenster leert es, danach gelten weiter
  16 von 20 und drei Fehler in Folge, 0/5/- sind kein Argument; Controller
  benachrichtigt genau einmal, speichert, überlebt den Neustart, ohne
  Store; drift-Roundtrip), neu `test/ui/eltern_sheet_hoehe_test.dart`
  (12 Tests: Messung der Begrüßung inkl. IndexedStack und Systemrand; das
  Sheet der echten App auf 600×960 und 800×1280 unter der Begrüßung und
  unter 80 % der Höhe mit festem Kopf – Griff 20 unter der Oberkante, die
  Scroll-Ansicht beginnt erst unter der Titelzeile und reicht bis zum
  unteren Rand, „Stufe 3“ nach Scrollen bedienbar, das Sheet springt nicht;
  800×1280 alles ohne Scrollen sichtbar; Zug am Griff und an der Titelzeile
  schließt das Sheet über dem Home, Zug am Inhalt scrollt und lässt Sheet
  und Kopf stehen; im Stickerbuch so hoch wie der Inhalt) und in
  `test/ui/eltern_rechen_start_test.dart`
  die Gruppe „Issue #8 AP2“ (6 Tests: vier Knöpfe unter „Grundschule“ in
  beiden Zielgrößen mit Häkchen auf der aktuellen Stufe, jede Fläche
  ≥ 72 dp, die Reihe im Scroll-Inhalt und nach dem Scrollen vollständig
  sichtbar und treffbar, kein Überlauf; „Stufe 3“ tippen → Häkchen wandert,
  Klasse 3, Home „Stufe 3“, „Vorschule“ → keine Knöpfe, das Sheet springt
  beim Wechsel nicht; Darstellung ohne Rückruf; auf Phone-Breite 412×915
  und 360×800 dp steht „Stufe“ über der Reihe, die vier Knöpfe teilen sich
  die Breite, je ≥ 72 dp, Texte einzeilig, nach Scrollen treffbar – dazu
  verkleinert `FittedBox(scaleDown)` in `ElternStufeKnopf` den Pille-Inhalt
  ab etwa 360 dp etwas, statt die Beschriftung abzuschneiden; auf den
  Zielgrößen bleibt alles in Originalgröße).
  Angepasst, nicht abgeschwächt (sie schrieben den Eltern-Bereich ohne
  Stufen-Knöpfe fest): `test/ui/eltern_bereich_test.dart` (AP10-4: das
  Sheet beginnt unter der Kopfleiste des Home und bleibt unter 85 % der
  Höhe; die vier Stufen-Flächen kommen in die 72-dp- und
  Überlappungsprüfung) und `test/welten/eltern_weltwechsel_ap4_test.dart`
  (Kriterium 18 analog, dazu die vier Stufen-Flächen in der 72-dp- und
  Überlappungsprüfung; die ursprüngliche Prüfung „Sheet überdeckt Wizzys
  Sprechblase nicht“ – `sheetRect.top >= blaseRect.bottom` – besteht wieder,
  das Sheet steht unter der Begrüßung).
  `test/abnahme/ap38_ap4_eltern_weltwechsel_abnahme_test.dart` (AP4-18a:
  Sheet unter Wizzys Sprechblase) besteht unverändert. Abnahmetests der
  Rolle Test: neu `test/abnahme/issue8_ap2_stufenwahl_abnahme_test.dart`
  (5 Tests mit echter App-Wurzel, Fortschritt aus der SQLite-Datei,
  Erwachsenen-Sperre per Bildschirm): AP2-4 auf 600×960 und 800×1280 –
  frischer Start, Lautsprecher lange drücken, Eltern-Bereich: unter der
  gewählten Karte „Grundschule“ vier Knöpfe „Stufe 1“ bis „Stufe 4“ (je
  ≥ 72 dp, auf 600×960 nach dem Ziehen vollständig sichtbar und antippbar),
  Häkchen genau einmal auf „Stufe 1“, Lila/Weiß am Pixel; „Vorschule“
  tippen → keine Stufen-Knöpfe, kein Häkchen, Home „Zählen bis 10“;
  „Grundschule“ tippen → Knöpfe wieder da, Häkchen auf „Stufe 1“; AP2-5 auf
  600×960 und 800×1280 – Kind in „Stufe 2“ (aus der Datei geladen) tippt im
  Duell zweimal daneben (Fenster [falsch, falsch], 2 Fehler in Folge,
  gespeichert), Elternteil tippt „Stufe 3“ → Häkchen und Home „Stufe 3“,
  Klasse 3, Fenster leer, 0 Fehler in Folge, eine frische Verbindung liest
  Klasse 3 aus der Datei, das Duell stellt danach Aufgaben der Klasse 3;
  AP2-6 auf 800×1280 – „Stufe 3“ gewählt, App geschlossen (Widget-Baum weg,
  Datenbank zu), neu gestartet → Home „Stufe 3“, Eltern-Bereich zeigt
  „Stufe 3“ mit Häkchen, das Duell rechnet mit Klasse 3. Acht
  Bildschirmfotos `build/abnahme-bilder/issue8-ap2-*.png`: Eltern-Bereich
  mit „Grundschule“/„Stufe 1“ und mit „Vorschule“ ohne Stufen je auf
  600×960 und 800×1280, Eltern-Bereich „Stufe 3“ gewählt, Home „Stufe 3“,
  Duell Klasse 3 und Eltern-Bereich „Stufe 3“ nach dem Neustart je auf
  800×1280. `test/abnahme/ap10_eltern_abnahme_test.dart` ist an die
  Stufen-Zeile angepasst (AP10-1a/1b prüfen den Vertrag der Stufen-Zeile
  statt „54 unter den Karten“ und das Zieh-Scrollen auf 600×960; 12 Tests,
  vier Pixel-Goldens `test/abnahme/goldens/ap10_eltern_*.png` neu erzeugt)
  und besteht mit dem festen Kopf vollständig (12/12, mit GOLDENS=1): Die
  Scroll-Ansicht trägt weiter den Innenabstand 20 oben / 44 seitlich / 54
  unten, die vier Pixel-Goldens sind unverändert. Keine Abnahme-Datei ist
  als überholt geführt. `flutter analyze` ohne Befunde; `flutter test`
  komplett am Dateistand: 1904 bestanden, 2 übersprungen, 0 fehlgeschlagen.
  Am gemergten Stand (Hauptzweig nach PR #26) nochmals geprüft, gleiches
  Ergebnis: `flutter analyze` ohne Befunde, 1904 bestanden, 2 übersprungen,
  0 fehlgeschlagen – die vier automatisch geprüften Kriterien des Pakets
  sind erfüllt (Knöpfe bei „Grundschule“, Wirkung von „Stufe 3“, Neustart,
  grüne Prüfungen); das fünfte Kriterium (diese README) prüft der Owner
  von Hand.
- **AP1 – Aufstieg erst nach 16 von 20** (31.12.2026, Issue #8
  „Schwierigkeit springt schnell (bis ‚62 − 35') …“): Kinder steigen im
  gemeinsamen Lernstand von Schatzsuche, Mathe-Markt und Rechen-Duell erst
  nach 16 richtigen Antworten der letzten 20 in die nächste Stufe auf –
  vorher nach 8 von 10, weshalb im Duell schon nach wenigen richtigen
  Aufgaben wie „62 − 35“ kamen. Umsetzung in `lib/mathe/lernstand.dart`:
  `fensterLaenge = 20`, `aufstiegsSchwelle = 16`; `erfasse` steigt auf,
  sobald 16 richtige Antworten im Fenster stehen – auch wenn es noch keine
  20 Einträge hat (15 richtige in Folge, und damit auch 8 von 10 nach alter
  Regel, steigen nicht; die 16. richtige löst den Aufstieg aus; im vollen
  Fenster steigen 16 von 20 auf, 15 von 20 nicht) – und leert das Fenster
  wie bisher. Die Abstiegsregel ist unverändert (drei Fehler in Folge im
  selben Spiel, `abstiegsSchwelle = 3`, eine Stufe hinunter, Fenster leer,
  Zähler 0). Keine neuen Pakete, kein Schema-Wechsel: Das Fenster wird
  weiter als `1`/`0`-Folge gespeichert, `DriftProgressStore.dekodiereFenster`
  klemmt auf `Lernstand.fensterLaenge` (jetzt 20). Tests der Entwicklung:
  `test/mathe/lernstand_test.dart` mit der
  neuen Gruppe „Aufstieg erst nach 16 von 20 (Issue 8, AP1)“ (11 Tests:
  Konstanten 20/16/3; 15 richtige in Folge steigen nicht, auch 10 von 10
  nach alter Regel nicht; die 16. richtige steigt auf; volles Fenster mit
  16 richtigen und 4 falschen steigt auf, 15/5 nicht; Fenster gleitet nach
  20 Antworten; Gleiten macht den Aufstieg frei; nach einem Aufstieg sind
  wieder 16 nötig; Abstieg im vollen 20er-Fenster nach der bisherigen
  Schwelle; Maximum Klasse 4; der bestehende Abstieg-Test „Vier Fehler in
  Folge steigen nie, sondern steigen ab“ unverändert), dazu die
  bestehenden Aufstiegs-Tests auf
  16/20 umgestellt (aus der Einstiegsstufe, Fenster gleitet und leert sich,
  nach dem Abstieg wieder auf). Angepasst, nicht abgeschwächt:
  `test/progress/fortschritt_helfer.dart` (`sammleMatheBelohnungen`: zwei
  falsche, dann 16 richtige → Klasse 2), `test/progress/
  progress_persistence_app_test.dart` und
  `test/progress/drift_progress_store_test.dart` (Aufstieg mit 16 richtigen;
  Fenster-Dekodierung klemmt auf 20),
  `test/progress/progress_state_uebergaenge_test.dart` (Aufstieg mit der
  16. richtigen, kein Aufstieg bei 6 von 20), `test/progress/rechen_start_test.dart`,
  `test/schatzsuche/runde_test.dart` (10 richtige steigen nicht mehr, 16
  schon), `test/schatzsuche/schatzsuche_screen_test.dart` (Kommentar).
  `flutter analyze` ohne Befunde; `flutter test` komplett am Dateistand:
  1873 bestanden, 2 übersprungen, 0 fehlgeschlagen. Abnahmetests der Rolle
  Test: neu `test/abnahme/issue8_ap1_aufstieg_abnahme_test.dart` (4 Tests
  durch die echte App-Wurzel bei 800x1280, fester Startwert, Zeit fake):
  AP1-0 prüft die Konstanten 20/16/3; AP1-1 spielt drei gewonnene Duelle
  (15 richtige in Folge, auch 10 von 10 nach alter Regel) – Home zeigt nach
  jedem Duell „Stufe 1“, das vierte Duell rechnet weiter im Zahlenraum 20,
  seine erste richtige Antwort (die 16.) → „Stufe 2“, das fünfte Duell
  rechnet im Zahlenraum 100, nach fünf weiteren richtigen bleibt „Stufe 2“;
  AP1-2 füllt das Fenster in der Schatzsuche (12 richtig, 5 falsch, dann
  drei Truhen: 15 von 20 → „Stufe 1“; die 21. Antwort richtig lässt die
  älteste falsche heraus, 16 von 20 → „Stufe 2“); AP1-3 spielt den Abstieg
  im 20er-Fenster (Kind in „Stufe 3“ mit 19 Antworten vorbelegt: drei
  falsche Tipps im Duell → „Stufe 2“, Fenster leer, Zähler 0; zwei weitere
  falsche → „Stufe 2“; erst der dritte neue → „Stufe 1“). Sieben
  Bildschirmfotos `build/abnahme-bilder/issue8-ap1-*.png` (je 800x1280:
  Home „Stufe 1“ nach 15 richtigen, viertes Duell im Zahlenraum 20, Home
  „Stufe 2“ nach der 16. richtigen, fünftes Duell im Zahlenraum 100, Home
  „Stufe 1“ bei 15 von 20, Home „Stufe 2“ bei 16 von 20, Home „Stufe 2“
  nach dem Abstieg). Angepasst, nicht abgeschwächt (Rolle Test):
  `ap37_ap1_fortschritt_persistenz_abnahme_test.dart` (nach drei Duellen
  und einem Puzzle „Stufe 1“; im Taskkill-Test ist der gelöste Markt-Auftrag
  die 16. richtige → „Stufe 2“ überlebt den Neustart);
  `ap37_ap5_lernstand_abnahme_test.dart` (AP5-12e: drei Schatzsuche-Runden,
  „Stufe 1“ erst mit der 16. richtigen; AP5-13e: „Stufe 2“ erst nach der
  dritten Runde, die drei abgelaufenen Zeitfenster zählen weiter nicht als
  Fehler); `ap37_ap9_markt_klasse4_abnahme_test.dart` (AP9-22b legt 15
  richtige Antworten in Klasse 3 vor, die erste richtige der Marktrunde ist
  die 16. → Klasse 4); `n10_schatzsuche_abnahme_test.dart` (N10-3 leitet
  die Klasse je Runde aus der Fensterregel ab, zehn Runden bis zwei
  Klasse-4-Runden); `n11_markt_abnahme_test.dart` (N11-2 Fensterregel, neun
  Runden bis zwei Klasse-3-Runden); `n12_duell_abnahme_test.dart` (N12-2
  14 Duelle, Klasse 4 ab Duell 11); `progress_uebergaenge_abnahme_test.dart`
  („Klasse wählen (Aufstieg)“ legt 15 richtige vor, „Liga-Aufstieg“ erwartet
  nach zehn richtigen Klasse 3 und zehn richtige im Fenster);
  `puzzle_fortschrittserhalt_abnahme_test.dart` (AP1-2 erwartet nach 26
  richtigen Klasse 2 statt 3, Erhalt über das Puzzle unverändert).
- **AP1 – Vergleich: erst Stapel wählen, dann die Zahl** (30.12.2026, Issue #7
  „Mathe-Markt Vergleich: zwei Fragen, aber nur Antworten für eine“): Der
  Vergleichs-Auftrag des Mathe-Markts ist zweistufig. Schritt 1 zeigt in
  Wizzys Blase nur „Welcher Stapel hat mehr Äpfel?“ und die beiden
  Apfel-Stapel – die Antwort-Blasen werden in diesem Schritt nicht gebaut;
  jede Stapel-Karte liegt in einer Tap-Fläche von mindestens 72 × 72 dp
  (`BilderbuchMasse.marktStapelTrefferflaecheMin` in `lib/app_theme.dart`),
  die auch zwischen den Äpfeln trifft und die andere Fläche nie überlappt.
  Ein falscher Stapel spielt nur den bestehenden Fehlerklang, bleibt in
  Schritt 1 und erzeugt weder Versuch noch Lernstand-Eintrag (beliebig oft);
  der größere Stapel wechselt zu Schritt 2 („Wie viele mehr?“), erst jetzt
  stehen die Antwort-Blasen – ab hier wie bisher (falsche Zahl: Fehlerklang
  und Versuch wie zuvor, richtige Zahl: Lob). Der Auftrag zählt genau einmal,
  mit der richtigen Zahl. Umsetzung: `enum VergleichsSchritt` und die Texte
  bei `MarktAuftrag` in `lib/games/markt/szenarien.dart`;
  `MarktRunde.stapelWaehlen`, `vergleichsSchritt`, `stapelwahlOffen` in
  `lib/games/markt/runde.dart` (`antworten` zählt in Schritt 1 nicht,
  `debugLoeseAuftrag` geht beide Schritte); der Screen zeigt den Satz je
  Schritt und nimmt die Stapel-Tipps über `_StapelRegal`
  (`lib/games/markt/stand_screen.dart`, Keys `markt-stapel-a/-b` auf der
  Tap-Fläche, `touch-stapel-markt-a/-b` am GestureDetector). Keine neuen
  Pakete. Tests der Entwicklung: neu
  `test/markt/vergleich_zweistufig_test.dart`
  (16 Unit-Tests zu Schrittfolge, folgenlosem falschem Stapel und Zählung
  genau einmal) und die Gruppe „Issue #7“ in
  `test/markt/stand_screen_test.dart`
  (4 Widget-Tests AK1–AK4 auf dem Markt-Screen: beide Schritte, Blasen in
  Schritt 1 nicht im Baum, Tap-Flächen ≥ 72 dp ohne Überlappung in beiden
  Zielgrößen, Fehlerklang über ein aufzeichnendes Backend, Lernstand
  unverändert, Runde 5/5 mit drei Sternen); angepasst
  `test/markt/runde_test.dart`, `test/markt/klasse4_markt_test.dart`,
  `test/vorlesen/vorlesen_test.dart`. Abnahmetests der Rolle Test: neu
  `test/abnahme/issue7_markt_vergleich_zweistufig_abnahme_test.dart` (4 Tests
  durch die echte App-Wurzel `LernolinoApp` mit aufzeichnendem Ton-Backend und
  injiziertem `ProgressController`, Seed wie AP6, je 600x960 und 800x1280;
  AP1-1 spielt AK1–AK4 in einem Zug: Home → Karte „Mathe-Markt“ → zwei
  Aufträge an der Kasse → dritter Auftrag in Schritt 1 mit nur dem Satz
  „Welcher Stapel hat mehr Äpfel?“, zwei Stapel-Karten mit Äpfeln und
  Preisschild, keine Blasen, keine Kasse, Tap-Flächen `touch-stapel-markt-a/-b`
  mit Tipp-Handler, ≥ 72 × 72 dp, überlappen nicht → zweimal der kleinere
  Stapel: jeweils genau `AudioService.wrongAsset`, Satz und Blasenlosigkeit
  bleiben, kein Lob, kein Hinweis, Lernstand unverändert (Stufe, Fenster,
  Fehler in Folge, letztes Spiel) → größerer Stapel: „Wie viele mehr?“, 3–4
  Blasen mit dem Ergebnis, kein Klang, Lernstand unverändert, Stapel ab jetzt
  ohne Reaktion → richtige Zahl: Lob, Erfolgsklang, genau eine richtige
  Antwort im Lernstand → Aufträge 4 und 5 → „Runde geschafft!“, „+5 XP“,
  „+7“, drei volle Sterne, genau fünf richtige Antworten → „Fertig“ → Home;
  AP1-2 prüft AK3: größerer Stapel → „Wie viele mehr?“ mit Blasen, falsche
  Zahl → Fehlerklang, Frage und Blasen bleiben, richtige Zahl → Lob →
  nächster Auftrag). Die übrigen Abnahmetests der Rolle Test stehen auf dem
  zweistufigen Ablauf (angepasst, nicht abgeschwächt, teils strenger):
  `test/abnahme/spiel_ablauf_helfer.dart` (`vergleichSatz` jetzt
  „Wie viele mehr?“, neu `vergleichStapelwahlSatz` und `istVergleichsSatz`;
  `loeseMarktAuftragBisLob`/`loeseMarktAuftrag` wählen über den neuen
  Helfer `waehleGroesserenMarktStapel` erst den größeren Stapel – beide
  Preisschilder lesen, Karte des größeren Stapels tippen, danach „Wie viele
  mehr?“ und Blasen prüfen –, dadurch spielen auch
  `progress_uebergaenge_abnahme_test.dart`,
  `issue4_ap1_rundenende_motiv_abnahme_test.dart`,
  `markt_mehrfach_tipps_test.dart`, `ap88_ap5_ticker_stopp_abnahme_test.dart`,
  `ap89_ap2_neuer_sticker_abnahme_test.dart`,
  `ap38_ap2_prinzessinnen_welt_abnahme_test.dart`,
  `ap38_ap3_fahrzeug_welt_abnahme_test.dart` und
  `ap37_ap1_fortschritt_persistenz_abnahme_test.dart` den Vergleich
  zweistufig, ohne eigene Änderung);
  `test/abnahme/ap6_mathe_markt_abnahme_test.dart` (AP6-1b/3b/4 durch die
  echte App in beiden Zielgrößen: der dritte Auftrag startet in Schritt 1 –
  nur die Stapel-Frage, keine Antwort-Blasen, keine Kasse, beide
  Stapel-Karten –, `waehleGroesserenStapel` wählt den größeren Stapel, die
  Stapelwahl allein löst den Auftrag nicht, danach falsche Blase bleibt und
  richtige Blase löst; AP6-4 prüft in Schritt 1 die Tap-Flächen
  `touch-stapel-markt-a/-b` und `markt-stapel-a/-b` auf ≥ 72 dp und in
  Schritt 2 die Blasen); `ap9_rundenende_abnahme_test.dart`,
  `n11_markt_abnahme_test.dart` (`zielBetragVon` kennt Schritt 1) und
  `puzzle_fortschrittserhalt_abnahme_test.dart` (eigene
  `loeseMarktAuftrag`-Kopie) mit Schritt-1/2-Regexen und lokalen Helfern;
  `ap37_ap2_vorlesen_abnahme_test.dart` (nach dem Verkäufer-Auftrag wird der
  Schritt-1-Satz vorgelesen, keine Blasen);
  `ap37_ap4_klasse4_antworten_abnahme_test.dart` (`spieleMarkt` wählt erst
  den Stapel, liest dann die Blasen-Aufgabe);
  `ap37_ap9_markt_klasse4_abnahme_test.dart` (`liesAuftragVomBildschirm` kennt
  Schritt 1, neuer `tippeMarktBlasenAuftrag`, Vergleich zählt 2 Tipps ≤ 6).
  Goldens: Kein Golden im Repo zeigt den Vergleichs-Auftrag (das Markt-Golden
  `ap6_mathe_markt_<größe>.png` zeigt den ersten Kunden-Auftrag), es musste
  nichts neu erzeugt werden. Für die Sichtprüfung schreiben
  `ap6_mathe_markt_abnahme_test.dart` und
  `issue7_markt_vergleich_zweistufig_abnahme_test.dart` bei jedem Lauf zehn
  Bilder des Vergleichs-Auftrags nach `build/abnahme-bilder/`:
  `ap6-markt-vergleich-schritt1-<größe>.png` (Schritt 1: „Welcher Stapel hat
  mehr Äpfel?“, Stapel 10 und 3, keine Blasen) und
  `ap6-markt-vergleich-<größe>.png` (Schritt 2: „Wie viele mehr?“, Blasen
  7/6/8), je 600x960 und 800x1280; dazu aus dem neuen Test
  `ap1-markt-vergleich-schritt1-<größe>.png` (Schritt 1: „Welcher Stapel hat
  mehr Äpfel?“, Stapel 10 und 3, keine Blasen) und
  `ap1-markt-vergleich-schritt2-<größe>.png` (Schritt 2: „Wie viele mehr?“,
  Blasen 7/6/8), je 600x960 und 800x1280, sowie nur als 800x1280
  `ap1-markt-vergleich-falscher-stapel-800x1280.png` (nach dem Tipp auf den
  kleineren Stapel: Anzeige unverändert in Schritt 1) und
  `ap1-markt-vergleich-rundenende-800x1280.png` („Runde geschafft!“, drei
  volle Sterne, „+5 XP“, „+7“, neuer Sticker Lastwagen) – alle angesehen,
  nichts läuft über. In Schritt 1 bleibt die untere Bildschirmhälfte leer,
  weil dort weder Blasen noch Kasse gezeigt werden (Layout laut Spezifikation
  unverändert).
  `flutter analyze` ohne Befund, `flutter test` über die ganze Suite
  1864/1864 grün (2 übersprungen).

- **AP1 – Stern-Zähler nach Puzzle erhöhen und Punkte-Badge entfernen**
  (30.12.2026, Issue #5 „Puzzle-Belohnung verspricht ‚+1 Stern, +10 Punkte’,
  die Zähler bleiben gleich“): Was die Belohnung nennt, erscheint jetzt im
  Zähler oben. `ProgressState.registerSolvedPuzzle()`
  (`lib/progress/progress_state.dart`) ergänzt im `copyWith` `xp: xp + 1` –
  `xp` ist der Stern-Zähler der Kopfleiste; bei vollem Buch bleibt alles
  unverändert, alle übrigen Felder ändern sich nicht. Das Badge „+10 Punkte“
  ist aus `PuzzleBelohnung`
  (`lib/ui/screens/puzzle_done/puzzle_belohnung.dart`) vollständig entfernt
  (mit seiner Row und dem Lücken-Abstand); „+1“ mit Stern steht allein und
  mittig, alles andere am Fenster ist unverändert. Keine neuen Pakete, keine
  Änderung an `lib/app_theme.dart` (die Konstante `belohnungBadgeGap` ist
  dadurch ungenutzt). Tests auf das neue Verhalten umgestellt:
  `test/progress/progress_state_fortschritt_test.dart`,
  `test/progress/puzzle_screen_fortschritt_test.dart`,
  `test/progress/progress_state_uebergaenge_test.dart`,
  `test/progress_state_test.dart` (zusätzlich „1 Stern je Lösung“),
  `test/ui/puzzle_bilderbuch_test.dart`, `test/ui/home_screen_test.dart`.
  Neu `test/progress/issue5_stern_zaehler_test.dart` (zuerst gegen den alten
  Stand rot): `registerSolvedPuzzle()` gibt genau +1 Stern (0 → 1, mit
  gesammelten Sternen 24 → 25, bei vollem Buch unverändert), und der Stern
  überlebt das Neuladen – nach `ProgressController.onPuzzleSolved()` mit
  `DriftProgressStore.datei(...)` zeigt ein frischer Store und Controller auf
  derselben Datei weiter 1 bzw. 25, alle übrigen Felder (Münzen, Liga, Klasse)
  ebenfalls. Die Abnahmetests der Rolle Test stehen auf dem neuen Verhalten
  (angepasst, nicht abgeschwächt):
  `test/abnahme/ap2_puzzle_abnahme_test.dart` („+10 Punkte“ → `findsNothing`,
  dafür genau ein `BilderbuchBadge` „+1“ mit Stern und die Stern-Pille mit dem
  neuen Stand in der Belohnung – 0 → 1 im frischen Start, 24 → 25 im
  Entwurfs-Stand –, nach „Weiter“ bleibt der Stern),
  `test/abnahme/puzzle_fortschrittserhalt_abnahme_test.dart` (XP je Puzzle
  genau +1: 22 → 23, 37 → 38, übrige Felder unverändert),
  `test/abnahme/progress_uebergaenge_abnahme_test.dart` (XP-Summe um den
  Stern des Puzzles ergänzt),
  `test/abnahme/ap87_ap1_k4_beschaedigte_datei_abnahme_test.dart` (Stern-Pille
  nach Neustart 1 statt 0),
  `test/abnahme/ap87_ap3_k5_zweite_sicherung_abnahme_test.dart` (nach drei
  Puzzles Stern-Pille 3 statt 0) und
  `test/abnahme/ap37_ap1_fortschritt_persistenz_abnahme_test.dart` (je 1 Stern
  pro Puzzle, gespeicherter `xp` 10 nach Neustart und Taskkill). Neu von der
  Rolle Test `test/abnahme/issue5_ap1_stern_zaehler_abnahme_test.dart` (6
  Tests auf der echten App-Wurzel, Start wie auf dem Gerät aus der
  SQLite-Datei): A1 – Puzzle per Touch gelöst → Stern-Pille 0 → 1 schon im
  Erfolgsmoment, in der Belohnung und nach „Weiter“, zweites Puzzle → 2, am
  Home 2, Münzen unverändert, roh aus der Datei 2 (600x960 und 800x1280); A2 –
  zwei Puzzles → App schließen und mit frischem Store neu laden → 2, drittes
  Puzzle → 3, Taskkill und Neuladen → 3; A3 – genau ein `BilderbuchBadge` „+1“
  mit Stern, kein „+10“/„Punkte“ im Fenster, auf dem Bildschirm und im
  Vorlese-Satz, Badge mittig mit den Abständen `belohnungBadgeOben`/`Unten`
  aus `app_theme` (beide Größen, auch bei „Sticker komplett!“), dazu ein
  Wachtest, dass in keiner Dart-Datei unter `lib/` „10 Punkte“ steht; das
  ruhende Belohnungsfenster beider Größen schreibt es als
  `build/abnahme-bilder/ap1-00a-puzzle-geschafft-<größe>.png`. Die beiden
  Goldens `test/abnahme/goldens/ap2_puzzle_geschafft_600x960.png` und
  `…_800x1280.png` neu erzeugt und angesehen (nur „+1“ mittig, Stern-Pille 25,
  keine Lücke), `ap2_puzzle_*.png` byte-identisch. Für die Sichtprüfung (A5)
  schreibt `ap2_puzzle_abnahme_test.dart` (AP2-2a, echte App, frischer Start)
  das ruhende Belohnungsfenster nach `build/abnahme-bilder/
  ap1-00-puzzle-geschafft-600x960.png` und `…-800x1280.png` – angesehen:
  „+1“ mit Stern steht allein und mittig zwischen Zeile und „Weiter“, keine
  Lücke, nichts verschoben, Stern-Pille 0 → 1. Die Schritt-Nummer 00 stellt
  die Bilder vor die `ap1-0*`-Bilder der früheren Pakete, weil die
  Sichtprüfung nur die alphabetisch ersten `ap1-*`-Bilder zeigt (die bisherige
  Aufnahme `ap2-belohnung-*` kam dort aus diesem Grund nie an).
  `flutter analyze` ohne Befund, `flutter test` über die ganze Suite
  1840/1840 grün (2 übersprungen).

- **AP1 – Rundenende: Sticker-Name, Vorlesetext und Bild zeigen dasselbe
  Motiv** (29.12.2026, Issue #4 „Rundenende: Sticker-Name passt nicht zum
  Bild (‚Glücks-Apfel‘ zeigt einen Lastwagen)“): Am Rundenende von
  Schatzsuche und Mathe-Markt kommt der Name des neuen Stickers nicht mehr aus
  dem alten Spiel-Katalog, sondern aus dem Motiv der gewählten Sammelwelt, das
  die Karte ohnehin zeigt. `StickerMotiv` (`lib/welten/sticker_katalog.dart`)
  trägt dafür `final String name`; je Welt steht eine `const Map<String,
  String>` von `schluessel` → Anzeigename (`StickerKatalog.prinzessinnenNamen`,
  `fahrzeugeNamen`, 15 Einträge, Paarung über den Schlüssel, nicht über die
  Listenposition – `schuh` → „Glasschuh“, `frosch` → „Froschkönig“,
  `feuerwehr` → „Feuerwehrauto“ …), aus der die Motiv-Listen beim Aufbau
  benannt werden. `RundenEndeViewData.inWelt(welt)` (`lib/ui/round_end/
  round_end_view_data.dart`) liefert Name und Vorlesetext aus dem Motiv, dessen
  Grafik `StickerKatalog.stickerFuer(art, index, welt)` liefert – dieselbe
  Quelle wie das Bild (`SpielStickerBild`); `runden_ende_screen.dart` liest
  die Welt dazu aus dem `StickerWeltScope`. Ohne gewählte Welt bleibt alles
  beim Spiel-Katalog-Namen (K3); die Duell-Urkunden des Aufstiegs sind
  unverändert (Issue #89 AP1). Einzige Maß-Änderung, über `lib/app_theme.dart`
  wie vom Entwurf vorgesehen: `BilderbuchSchrift.rundenEndeStickerName` von
  Fredoka 700/32 auf 700/28, weil „Schmuckkästchen“ bei 32 neben dem 110 breiten
  Bild in der 420 breiten Sticker-Karte umbricht (zwei Zeilen auf 1280×800,
  800×1280 und 600×960); bei 28 passt es einzeilig. Keine neuen Pakete. Test
  zuerst (rot gegen den alten Stand), nach der Änderung grün: neu
  `test/ui/runden_ende_in_welt_test.dart` (68 Tests: K2 – alle 15 Motive je
  Welt mit dem Namen ihres Schlüssels (Paarung, nicht Listenposition), Schatz-
  und Markt-Sticker 1–4 und die Namens-Maps; K1 – beide Welten × Schatz/Markt ×
  Sticker 1–4 im Screen: angezeigter Name = `name` des Motivs der
  `stickerFuer`-Grafik, Bild-Asset = der desselben Motivs, Vorlesetext enthält
  den Namen und keinen alten Katalog-Namen, dazu Weltwechsel im selben Baum,
  der Fall „Glücks-Apfel zeigt einen Lastwagen“ und dieselbe Prüfung am Modell
  `inWelt`; K3 – ohne Scope und im Scope ohne Welt Katalog-Name und -Text mit
  gemaltem Emblem, `inWelt(null)` unverändert, Duell-Aufstieg mit Welt
  unverändert (Urkunde „Bronze-Urkunde“, Slot 14); Layout – Schmuckkästchen,
  Feuerwehrauto, Zauberspiegel, Krankenwagen und Froschkönig einzeilig ohne
  Überlauf auf 1280×800 (1920×1200 @1,5), 800×1280 und 600×960; sechs
  Bildschirmfotos nach `build/abnahme-bilder/issue4-rundenende-*.png`, mit
  Fredoka/Nunito geladen – gesichtet: „Lastwagen“ neben dem Lastwagen,
  „Schmuckkästchen“ einzeilig, Karte sonst wie zuvor). Kanonische Goldens des
  Rundenendes seit Issue #4 in `test/golden/runden_ende_golden_test.dart`
  (8 Tests, beide Welten × Schatz/Markt × 800×1280/600×960;
  `goldens/rundenende_<welt>_<spiel>_<größe>.png`: Name, Asset und kein
  Überlauf werden immer geprüft, der Pixel-Vergleich nur mit
  `--dart-define=GOLDENS=1`; neu erzeugt und gesichtet – „Hubschrauber“ neben
  dem Hubschrauber, „Teeparty“ neben der Teekanne, „Lastwagen“ neben dem
  Lastwagen, Aufbau wie zuvor) – damit die einzige Golden-Suite des
  Rundenendes: Die Rolle Test hat die alte ap9-Golden-Prüfung (AP9-4) und ihre
  zwei Bilder (`ap9_rundenende_*.png`, noch „Funkel-Juwel“ neben dem
  Hubschrauber) entfernt; AP10-24a und Testsuite-Wachtest sind grün. Abnahme
  der Rolle Test: neu `test/abnahme/issue4_ap1_rundenende_motiv_abnahme_test.dart`
  (31 Tests über die echte App – Erster Start → Weltwahl → Schatzsuche →
  Rundenende → „Fertig“ → Mathe-Markt in beiden Welten, dazu alle acht
  Schatz-/Markt-Sticker am Screen: Name = `name` des Motivs, Bild-Asset = das
  desselben Motivs, aufgezeichneter Vorlesetext enthält den Namen, kein
  Katalog-Name; ohne Welt Katalog-Name; 6 Bildschirmfotos
  `build/abnahme-bilder/issue4-ap1-*.png`); an die Motiv-Namen angepasst:
  `ap9_rundenende_abnahme_test.dart` (mit `ap9_rundenende_helfer.dart`:
  Schriftgröße 28, Parameter `stickerAsset` für die Name↔Bild-Prüfung) und
  `ap11_sticker_welt_abnahme_test.dart` (zusammen 15 Tests grün) sowie
  `ap89_ap2_neuer_sticker_abnahme_test.dart` (12 Tests; vierter Sticker
  „Schwan“/„Kran“ bzw. „Schloss“/„Rennauto“). Ebenfalls auf die Motiv-Namen
  gestellt – unter `flutter test` gilt in der echten App die Welt Fahrzeuge –
  sind `n10_schatzsuche_abnahme_test.dart` (N10-4: die zweite Schatz-Runde
  zeigt „Schiff“, Slot 6, statt „Sternen-Krone“) und
  `n11_markt_abnahme_test.dart` (N11-4: „Lastwagen“ und „Bagger“, Slot 9 und
  10, statt „Glücks-Apfel“/„Karotten-Bund“); beide prüfen zusätzlich, dass am
  zweiten Rundenende weder der Name der ersten Runde noch der alte
  Spiel-Katalog-Name steht. `flutter analyze` ohne Befund, `flutter test` über
  die ganze Suite 1828/1828 grün (2 übersprungen).
- **AP1 – Zurück-Geste führt zur Startseite** (29.12.2026, Issue #3 „Puzzle:
  Zurück-Geste beendet die App“): Die Android-Zurück-Geste beendet die App nur
  noch auf der Startseite; im Puzzle und im Stickerbuch führt sie zur
  Startseite – wie der Reiter „Spielen“. Umsetzung wie vom Owner vorgegeben:
  `lib/screens/home_shell.dart` legt den in `build()` zurückgegebenen Baum in
  `PopScope(canPop: _bereich == ShellBereich.home)`; `onPopInvokedWithResult`
  ruft bei `!didPop` `_zeig(ShellBereich.home)`, darüber stoppt die laufende
  Wiedergabe, das Flame-Game pausiert und der Home-Screen meldet seinen Text
  wie bei jedem Bereichswechsel. Auf der Startseite gilt `canPop: true`, die
  Geste beendet die App wie bisher. Nicht geändert: das Zurück-Verhalten
  unterhalb der Shell (Mathe-Spiele, Liga-Übersicht, Sperren-Dialog,
  Eltern-Sheet) – dort schließt die Geste weiterhin die oberste Route. Keine
  visuelle Änderung (`PopScope` zeichnet nichts), keine Farben oder Maße, keine
  neuen Pakete, kein Golden betroffen. Test zuerst, rot gegen den alten Stand
  (ohne das PopScope scheitern A1 und A2, A3 besteht schon), nach der Änderung
  grün: neu `test/abnahme/issue3_ap1_zurueck_geste_abnahme_test.dart`
  (6 Tests: A1, A2 und A3 je auf 600×960 und 800×1280, jeder über die echte
  App-Wurzel `LernolinoApp` mit `tester.binding.handlePopRoute()` als
  System-Zurück-Geste und mit Fredoka/Nunito geladen; ein Mock auf
  `SystemChannels.platform` (`VerlassenZaehler`) zählt die
  `SystemNavigator.pop`-Anfragen, mit denen die App das System um das
  Schließen bittet – im Widget-Test bleibt der Baum danach stehen, der Zähler
  macht das Schließen sichtbar. Geprüft wird am Sichtbaren: A1 – Karte
  „Puzzeln“, Geste → Home-Screen mit Begrüßung und vier antippbaren Karten,
  Spielfläche und „Sticker 1 · Teil 0 von 3“ weg, kein Stickerbuch, keine
  Schließen-Anfrage, kein Fehler, das Puzzle lässt sich erneut öffnen; A2 –
  wie im Foto des Issues erst Puzzle, dann Reiter „Stickerbuch“, Geste →
  Startseite sichtbar, Stickerbuch-Screen und Raster `buch-raster` weg, kein
  Puzzle, keine Schließen-Anfrage, kein Fehler, der Reiter öffnet das Buch
  erneut; A3 – auf der Startseite, Geste → Startseite bleibt, weder
  Spielfläche noch Stickerbuch, genau eine Schließen-Anfrage, kein Fehler,
  danach öffnen Puzzle und Stickerbuch weiter). Auf 800×1280 schreibt der
  Test sechs Bildschirmfotos nach `build/abnahme-bilder/`:
  `issue3-ap1-startseite`, `issue3-ap1-puzzle`,
  `issue3-ap1-puzzle-zurueck-startseite`, `issue3-ap1-stickerbuch`,
  `issue3-ap1-stickerbuch-zurueck-startseite` und
  `issue3-ap1-startseite-zurueck-geste` (je `.png`). `flutter analyze` ohne
  Befunde, `flutter test` über die ganze Suite 1723/1723 grün (2 übersprungen); die
  Shell-Goldens (`ap1_home`, `ap2_puzzle`, `ap38_*_stickerbuch`,
  `ap38_ap1_weltwahl`) vergleichen mit `GOLDENS=1` unverändert.
- **AP2 – Trotz Nachdenken alle drei Sterne holen** (29.12.2026, Issue #2
  „Schatzsuche: verstecktes Zeitlimit, langsame Kinder sehen ‚Fast!‘ und
  verlieren Sterne“): Zweiter Teil nach AP1 (Eintrag darunter) – eine Runde,
  in der das Kind beliebig lange nachdenkt und nur richtig antwortet, endet
  mit 3 von 3 Sternen; falsche Antworten zählen weiter als Versuch und zeigen
  weiterhin den Hinweis „Fast! Probier es nochmal.“. An der Anwendung war
  nichts mehr zu ändern: Seit AP1 zählt `SchatzRunde.tick` den Zeitablauf
  nicht mehr als Versuch, das Rundenende leitet die Sterne unverändert aus
  `ergebnis.versuche` ab (`sterneFuerQuote`), und der Screen zeigt den
  Hinweis allein über `runde.versuche > _versucheBeiLetztemErfolg`. Neu sind
  die Prüfungen auf dem Weg über die Oberfläche (AK6/AK7), die README-Stellen
  (AK8: dieser Eintrag, Einleitung, N10-Eintrag, Projektstruktur `test/ui/`)
  und die Bildschirmfotos für die Sichtprüfung (AK8). Tests:
  `test/schatzsuche/schatzsuche_screen_test.dart` (+4 Widget-Tests in der
  Gruppe „Issue #2 AP2: Trotz Nachdenken alle drei Sterne holen“, je
  800×1280 und 600×960 dp, die Zeit vergeht Sekunde für Sekunde über den
  Spiel-Loop der Welt: AK6 – an jeder Truhe laufen zwei Zeitfenster ab, nach
  jeder Sekunde steht kein Hinweis, sondern die „Zauberspruch“-Badge,
  `versuche` bleibt, dieselbe Aufgabe, das Glühen der Truhe springt beim
  Neustart auf voll; dann tippt das Kind den richtigen Kristall → „Runde
  geschafft!“, drei `stern`-Grafiken, kein `stern_leer`, `ergebnis.versuche`
  == Truhen, XP 1 je Truhe + 2, Rundenzeit länger als der Plan, Sticker und
  XP im Controller wie bei einer schnellen Runde; AK7 – nach dem Zeitablauf
  getippte falsche Option → `versuche` 1, Hinweis-Badge `schatz-hinweis` und
  Text „Fast! Probier es nochmal.“ statt „Zauberspruch“, ein Fehler im
  Lernstand, Truhe zu, Aufgabe gleich; der Hinweis bleibt über einen weiteren
  Zeitablauf stehen, ohne dass `versuche` wächst; die richtige Antwort öffnet
  die Truhe und beendet den Hinweis; am Ende 6/7 → 2 Sterne, zwei volle und
  ein leerer Stern, XP unverändert). Mutationsprobe: Mit zurückgesetztem
  `_versuche++` im Zweig `_restZeit <= 0` von `tick` scheitern alle vier
  Tests an „Sekunde 26 ohne Tipp: kein Versuch (Issue #2)“ (Erwartet 0,
  Ist 1) – Probe zurückgenommen, `lib/` unverändert. Neu
  `test/ui/issue2_ap2_schatzsuche_bilderbuch_test.dart` (4 Tests: die echte
  App vom Home über die Karte „Schatzsuche“, beide Zielgrößen, Schriften
  geladen; prüft vor dem Foto drei volle Sterne bzw. den Hinweis und zwei
  Sterne und schreibt die Bildschirmfotos nach `build/abnahme-bilder/`:
  `issue2-ap2-01-rundenende-drei-sterne-nach-nachdenken`,
  `issue2-ap2-02-falsche-antwort-hinweis-nach-zeitablauf` und
  `issue2-ap2-03-rundenende-zwei-sterne-nach-fehler`, je als `-800x1280.png`
  und `-600x960.png`). Alle sechs Bilder angesehen: Im Rundenende nach dem
  Nachdenken drei volle Sterne, „+8 XP“, „Neuer Sticker Funkel-Juwel“
  (Hubschrauber der Fahrzeug-Welt); nach der falschen Antwort der weiße
  Hinweis-Badge mit oranger Schrift über dem Spruch-Band, Truhe zu, Kristalle
  bedienbar; mit einem Fehler zwei volle und ein leerer Stern – nichts läuft
  über, Schriften lesbar. Kein Pixel-Golden betroffen: `ap5_schatzsuche_*`
  zeigt den Normalzustand mit „Zauberspruch“-Badge (4 von 6 Truhen offen),
  `ap9_rundenende_*` eine fehlerfreie Runde; die Vergleiche laufen ohnehin nur
  mit `GOLDENS=1`. Keine neuen Pakete, keine Farben oder Maße. Abnahme
  (Rolle Test) neu `test/abnahme/issue2_ap2_drei_sterne_abnahme_test.dart`
  (4 Tests: AK6 und AK7 je 800×1280 und 600×960 dp, die echte App vom Home
  über die Karte „Schatzsuche“, jede gepumpte Sekunde eine erlebte
  Spielsekunde, den Zauberspruch vom Band selbst gerechnet und die Kristall-
  Zahl vom Bildschirm gelesen; AK6 – an jeder Truhe laufen zwei Zeitfenster
  ab, nach jeder Sekunde kein Hinweis, `versuche` unverändert, dann über den
  Kristall richtig getippt → „Runde geschafft!“ mit drei vollen Sternen,
  kein leerer Stern, XP 1 je Truhe + 2, „Neuer Sticker“,
  `ergebnis.versuche` == Truhen, Rundenzeit länger als der Plan, „Fertig“ →
  Home zeigt die Sterne und „1“ auf der Schatzsuche-Karte; AK7 – erst läuft
  ein Zeitfenster ab (kein Hinweis), dann falsch getippt → „Fast! Probier es
  nochmal.“ steht in der Badge-Zeile statt „Zauberspruch“, `versuche` 1,
  Truhe zu, gleiche Aufgabe, Kristalle bedienbar; über einen weiteren
  Zeitablauf bleiben Hinweis und `versuche` stehen; richtig getippt → Lob,
  Hinweis weg; am Ende zwei volle und ein leerer Stern,
  `ergebnis.versuche` == Truhen + 1, XP unverändert; Mutationsprobe wie
  oben: Mit zurückgesetztem `_versuche++` scheitern alle vier Tests an
  „Sekunde 26 ohne Tipp: kein Versuch (Issue #2)“ – Probe zurückgenommen,
  `lib/` unverändert) – alle grün; der Abnahmetest schreibt dieselben drei
  Bildschirmfotos unter denselben Namen nach `build/abnahme-bilder/`.
  `flutter analyze` ohne Befunde, `flutter test` über die ganze Suite
  1717/1717 grün (2 übersprungen).
- **AP1 – Zeitablauf ohne Antwort kostet keinen Versuch** (28.12.2026, Issue
  #2 „Schatzsuche: verstecktes Zeitlimit, langsame Kinder sehen ‚Fast!‘ und
  verlieren Sterne“): Läuft das Zeitfenster einer Truhe ab, ohne dass das
  Kind tippt, zählt das in `SchatzRunde.tick` (`lib/games/schatzsuche/
  runde.dart`, Phase `frage`, Zweig `_restZeit <= 0`) nicht mehr als Versuch
  (`_versuche++` entfernt); das Fenster startet weiter neu (`_restZeit` auf
  das volle Fenster, nur fürs Glühen der Truhe) und die gleiche Aufgabe bleibt.
  Damit erscheint „Fast! Probier es nochmal.“ (Badge `schatz-hinweis`) nur
  noch nach einer falschen Antwort – der Screen leitet den Hinweis aus
  `runde.versuche` her –, und eine Runde mit nur richtigen Antworten endet
  mit 3 Sternen, egal wie lange das Kind nachdenkt. Falsche Antworten zählen
  wie bisher (richtige Antwort, neue falsche Option, Wiederholungen nicht,
  Issue 86); Zeitablauf meldet weiter nichts an den Lernstand (AP5). Keine
  neuen Pakete, keine Farben oder Maße. Die Doc-Kommentare in
  `lib/ui/screens/treasure_hunt/schatz_keys.dart`, `schatz_frage_block.dart`
  und `schatzsuche_screen.dart` beschreiben den Hinweis jetzt ebenfalls nur
  nach einer falschen Antwort. Tests: `test/schatzsuche/
  runde_test.dart` (+4 Unit-Tests in der Gruppe „Zeitablauf ohne Antwort
  kostet keinen Versuch“: `tick(100)` → `versuche` 0, Fenster neu, Aufgabe
  gleich; 100 einsekündige Ticks → 3–4 Erneuerungen, `versuche` 0; komplette
  Runde mit Ablauf vor jeder Antwort → 3 Sterne, `versuche` == Truhen, keine
  Lernstand-Meldung; falsche Antwort nach Ablauf zählt → `falsch`,
  Wiederholung → `wiederholt`; drei bestehende Stellen erwarten jetzt 0 statt
  der Zeitfenster-Versuche), `test/schatzsuche/schatzsuche_pause_test.dart`
  (der Ablauf wird an der auf das volle Fenster zurückspringenden Restzeit
  erkannt, kein Hinweis nach Ablauf, `versuche` 0) und
  `test/vorlesen/vorlesen_test.dart` (nach dem Vorlesen läuft das Fenster ab
  und startet neu, `versuche` 0) angepasst – alle grün. Keine Goldens
  betroffen (`ap5_schatzsuche_*` zeigt den Normalzustand nach vier richtigen
  Antworten mit „Zauberspruch“-Badge, `ap9_rundenende_*` eine fehlerfreie
  Runde). Abnahme (Rolle Test)
  auf den neuen Weg gestellt – der Ablauf ist jetzt am Glühen der Truhe
  erkennbar, das beim Neustart des Fensters auf voll zurückspringt (Helfer
  `schatzGluehen`/`warteBisZeitfensterNeu` in
  `test/abnahme/spiel_ablauf_helfer.dart`): neu
  `test/abnahme/issue2_ap1_zeitablauf_abnahme_test.dart` (2: je 800×1280 und
  600×960 die echte App vom Home über die Karte „Schatzsuche“ – 100 Sekunden
  ohne Tipp, nach jeder Sekunde kein Hinweis „Fast! Probier es nochmal.“
  (Key und Text) und `versuche` 0, die Rundenzeit genau 100 s weiter; das
  26-s-Fenster startet 3–4-mal neu, Restzeit und Glühen der Truhe springen
  dabei auf voll, die gleiche Aufgabe bleibt; danach jede Truhe richtig →
  „Runde geschafft!“ mit 3 Sternen, kein leerer Stern, `ergebnis.versuche`
  == Truhen), `test/abnahme/n10_schatzsuche_abnahme_test.dart` (N10-1:
  Zeitfenster an allen Truhen ohne Antwort ablaufen lassen, kein Hinweis,
  3 Sterne statt 1), `test/abnahme/ap88_ap2_schatzsuche_pause_abnahme_test.dart`
  (AP2-1a/1b/1c, 2a: Ablauf am Glühen, nach dem Fortsetzen kein Hinweis),
  `test/abnahme/ap37_ap2_vorlesen_abnahme_test.dart` (AP2-4: Fenster läuft ab,
  gleiche Aufgabe, kein Hinweis, nichts vorgelesen, Glühen startet neu) und
  `test/abnahme/ap37_ap5_lernstand_abnahme_test.dart` (AP5-13: der Helfer
  `warteBisFackelAus` wartet jetzt über `warteBisZeitfensterNeu` auf den
  Neustart des Fensters und prüft keinen Hinweis mehr; AP5-13a/13e zählen
  drei Neustarts an der ersten Truhe, erwarten keinen Hinweis und im
  Rundenende 3 Sterne statt weniger als 3; AP5-13c erwartet nach dem Ablauf
  keinen Hinweis und erst nach dem falschen Tipp den Hinweis; AP5-13d läuft
  nur über den Helfer, AP5-13b hat nur den Meldetext angepasst bekommen) –
  alle grün. Bildschirmfotos für die Sichtprüfung schreibt der neue
  Abnahmetest bei jedem Lauf nach `build/abnahme-bilder/`:
  `issue2-ap1-01-zeitablauf-kein-hinweis` und
  `issue2-ap1-02-rundenende-drei-sterne`, je als `-800x1280.png` und
  `-600x960.png` – angesehen (800×1280): nach 100 s steht die Aufgabe ohne
  Hinweis über der weiter glühenden Truhe, im Rundenende drei volle Sterne.
  `flutter analyze` ohne Befunde, `flutter test` über die ganze Suite
  1705/1705 grün (2 übersprungen). Damit ist das Paket vollständig umgesetzt
  (der Eintrag hieß bis zum Abschluss „AP1a“: Die im ersten Lauf von PR #16
  noch ausstehende Anpassung der Abnahmetests und der README lag am Ende
  bereits im selben Pull Request; der Prüflauf am gemergten Stand blieb ohne
  weitere Code-Änderung grün – analyze ohne Befunde, Suite 1705 bestanden,
  2 übersprungen).
- **AP1 – Punkt an Funki verlieren und freundlichen Trost statt Lob sehen**
  (28.12.2026, Auftrag „Rechen-Duell: ‚Super! Weiter geht’s!‘ auch dann, wenn
  der Drache den Punkt holt“): Im Rechen-Duell stand auch nach Funkis Treffer
  (Time-out oder falsche Antwort des Kindes) das Lob „Super! Weiter geht’s!“
  im Band. Jetzt zeigt das Band in diesem Fall den Trost „Funki war schneller!
  Gleich klappt’s.“ (`DuellTexte.funkiSchneller`, typographischer Apostroph wie
  im Lob); bei richtiger Antwort des Kindes bleibt das Lob unverändert.
  `DuellFrageBlock` erhält `drachePunkt` (der Screen übergibt
  `duell.phase == DuellPhase.drache`) und wählt damit den Text des Bands
  (`lib/ui/screens/duel/duell_frage_block.dart`,
  `lib/games/duell/duell_screen.dart`, `duell_keys.dart`). Das Band ist
  dieselbe Pille wie vorher: Key `duell-lob`, Höhe 132, Verlauf, Schrift
  Fredoka 700/52 unverändert, der längere Text wird wie bisher über die
  FittedBox einzeilig eingepasst; der Trost-Zustand trägt zusätzlich den Key
  `duell-funki-schneller` (`DuellKeys.funkiSchneller`). Keine neuen Pakete,
  keine Änderung an Duell-Logik, Farben oder Maßen. Die zwei Goldens
  `test/golden/goldens/duell_rundenverlust_*` (einzige Goldens mit dem Band
  im Verlust-Zustand) sind neu erzeugt. Tests:
  `test/abnahme/ap1_funki_punkt_trost_abnahme_test.dart` (neu, 2: je
  600×960 und 800×1280 die echte App vom Home über die Karte „Rechen-Duell“ –
  das Kind wartet, Funkis Zeit läuft ab und er trifft → Trost im Band, kein
  Lob, Text vollständig im Band; nächste Aufgabe richtig → Lob, kein Trost;
  übernächste Aufgabe falsch → wieder Trost, die Blasen sind gesperrt; zurück
  zum Home), `test/abnahme/ap37_ap3_duell_falsche_antwort_abnahme_test.dart`
  (angepasst: nach der falschen Antwort steht der Trost mit dem Key
  `duell-funki-schneller` im Band, das Lob fehlt ausdrücklich; 7),
  `test/abnahme/ap7_rechen_duell_abnahme_test.dart` (angepasst, dieselbe
  Stelle nach der falschen Blase; 10),
  `test/duell/duell_drache_punkt_band_test.dart` (5: Wortlaut des Trosts;
  Drachenzeit läuft ab mit erzwungenem Treffer → Trost-Text im Band, kein
  Lob, Band und Schrift unverändert, Semantik nennt den Trost; richtige
  Antwort → Lob bleibt, kein Trost – je bei 800×1280 und 600×960) und
  `test/golden/duell_golden_test.dart` angepasst (die Prüfung des
  Verlust-Bands erwartet jetzt den Trost-Text und kein Lob statt des Lobs).
  Bildschirmfotos für die Sichtprüfung (A5) schreibt der neue Abnahmetest bei
  jedem Lauf nach `build/abnahme-bilder/`: `ap1-01-funki-punkt-trost`,
  `ap1-02-richtige-antwort-lob` und `ap1-03-falsche-antwort-trost`, jeder
  Name als `-600x960.png` und `-800x1280.png` (sechs Dateien; die
  Schritt-Nummer stellt sie vor die `ap1-*`-Bilder der früheren Pakete), der
  Entwicklungstest zusätzlich `duell-funki-punkt-trost-*` und
  `duell-richtige-antwort-lob-*` (gleiche Größen-Suffixe) – angesehen: In
  beiden Fällen steht der Text vollständig und einzeilig im unveränderten
  Band. `flutter analyze` ohne Befunde, `flutter test` 1699/1699 grün
  (2 übersprungen).
- **Prüfungen und Factory-Arbeit auf GitHubs Runnern** (28.12.2026): Zwei neue
  Workflows, beide erst aktiv, wenn dieses Repo öffentlich ist.
  `.github/workflows/ci.yml` prüft jeden Pull Request und `main` (Analyse,
  Release-Bau ohne Schlüssel, alle Tests). `.github/workflows/factory-work.yml`
  führt Entwicklung, Test und Bau der Software Factory hier statt auf dem NAS
  aus (Einrichtung: `SETUP.md` im Repo software-factory).
- **Eigenes Spielgeld, kein 1000-€-Schein** (26.12.2026, Issue #111 Teil A):
  Die Münzen und Scheine des Mathe-Markts sind eigene Fantasie-Entwürfe im
  Stil der App statt der Abbilder echter Euro-Scheine und -Münzen
  (`docs/design/quellen/geld.py`, siehe „Assets und Launcher-Icon“). Die
  Dateinamen, Pixelmaße und Keys sind unverändert, die Beträge bleiben Euro.
  Der 1000-€-Schein ist weg: `Kasse.fuerKlasse(4)` hat dieselben neun Stücke
  wie Klasse 3, im Verkäufer-Szenario zahlt der Kunde in Klasse 4 mit 200 €
  oder 500 €, und Beträge bis 2.000 € legt das Kind mit mehreren 500ern
  (höchstens fünf Scheine plus „Bezahlen“). Entfernt: `schein_1000.png`,
  `tool/generate_schein_1000.dart`, `docs/design/quellen/scheine.py`,
  `BilderbuchAssets.schein1000`, `BilderbuchFarben.euro1000`/`euro200Text`.
  Die Entwürfe `01_home` und `06_mathe_markt` zeigen das neue Geld, die vier
  Goldens `ap1_home_*` und `ap6_mathe_markt_*` sind neu erzeugt.
- **AP5 – Ton-Einstellungen atomar speichern** (Issue #89):
  `FileAudioPresetStore.writeSettings` schreibt erst vollständig in
  `audio_einstellungen.json.tmp` im selben Ordner und benennt dann um. Ein
  Absturz mitten im Speichern lässt den alten Stand stehen, vorher setzte er
  die Lautstärke auf den Standard zurück. Ein Rest der Zwischendatei wird beim
  Laden still gelöscht, schnelle Reglerschübe speichern nacheinander. Tests:
  `test/audio_preset_store_test.dart` (+4, Gruppe „Regression Issue #89 AP5“).
- **AP4 – Installations-ID in keinem nativen Bericht** (Issue #89): Berichte der
  letzten Sitzung (ANR, Absturz in nativem Code) verarbeitet das Android-SDK
  schon während `SentryFlutter.init`; der `beforeSend`-Filter hängt erst danach
  und erreichte sie nicht. `MainActivity.kt` schreibt jetzt vor dem Start der
  Engine eine für alle Geräte gleiche Kennung in die Datei `INSTALLATION`, aus
  der das SDK seine ID liest – es gibt damit keine echte ID mehr, die in einen
  Bericht gelangen könnte. Beim ersten Start nach dem Update werden noch nicht
  gesendete Berichte der alten Version verworfen, weil sie die alte ID tragen.
  Der Filter bleibt als zweite Schicht. Die Dart-Regel steht als reine Funktion
  in `lib/fehlerberichte/id_filter.dart`. Tests:
  `test/fehlerberichte/id_filter_test.dart` (6); auf dem Gerät von Hand zu
  prüfen: ein ANR oder nativer Absturz erscheint bei Sentry mit der Kennung aus
  Nullen statt einer eigenen.
- **AP3 – Erster Start ohne Ton-Einstellungsdatei bleibt still** (Issue #89):
  Beim ersten Start gibt es `audio_einstellungen.json` noch nicht; das Lesen
  warf eine `FileSystemException`, die `FileAudioPresetStore.read` und
  `.readSettings` wie einen echten Lesefehler an die Fehlerberichte meldeten –
  auf jedem Gerät genau einmal, also pures Rauschen bei Sentry. Jetzt prüfen
  beide vor dem Lesen die Existenz der Datei
  (`lib/audio/audio_preset_store.dart`, innerhalb des bestehenden try, damit
  ein scheiternder Check selbst gemeldet wird): Fehlt sie, gilt der Standard
  (`read` → `null`, `readSettings` → `ToneSettings.standard`) – ohne Fehler,
  ohne Meldung und ohne Fehler-Breadcrumb, auch über den App-Pfad
  (`AudioService.ladeTon()` beim ersten Musikstart). Alle anderen Fehler
  (kein Verzeichnis, beschädigter Inhalt, Schreiben) werden wie bisher
  gemeldet; das Schreiben ist unverändert. Keine neuen Abhängigkeiten, keine
  sichtbare Änderung. Tests: `test/audio_preset_store_test.dart` (+5, Gruppe
  „Regression Issue #89 AP3“: fehlende Datei mit injiziertem Melder →
  Standard, keine Meldung; über den Standard-Melder wie in der App → keine
  Meldung, kein Breadcrumb; `AudioService.ladeTon()` beim ersten Start →
  Standard, nach `setTon` liest die nächste App den Wert; Gegenprobe
  beschädigte Datei → weiter gemeldet; Datei in nicht vorhandenem
  Verzeichnis → still). Vorher rot: Expected empty, Actual
  `Ton-Einstellungen lesen: PathNotFoundException: Cannot open file …
  (OS Error: No such file or directory, errno = 2)` und
  `Ton-Einstellungen lesen (Regler): …` – in vier der fünf Tests.
- **AP2 – „Neuer Sticker“ ab Runde 5 nur bei echtem Fund** (Issue #89):
  Schatzsuche und Mathe-Markt schalten in den Runden 1–4 je ein Motiv frei;
  ab der 5. Runde kam nichts mehr dazu, das Rundenende zeigte aber weiter
  die Karte „Neuer Sticker“ mit dem letzten (längst bekannten) Motiv, weil
  es den Zähler für die Anzeige auf den Katalog klemmte. Jetzt merkt sich
  jeder Spiel-Screen den Sticker-Zähler vor dem Schreiben der
  Rundenbelohnung (`_marktStickerVor` in `lib/games/markt/stand_screen.dart`,
  `_schatzStickerVor` in `lib/ui/screens/treasure_hunt/schatzsuche_screen.dart`,
  beim Annehmen einer Runde auf dem aktuellen Stand) und reicht
  `neuerSticker: Zähler gewachsen` an die Fabriken
  `RundenEndeViewData.markt`/`.schatzsuche` (`lib/ui/round_end/round_end_view_data.dart`);
  bei `false` gibt es keine Sticker-Karte und der Vorlese-Text nennt keinen
  Sticker – Sterne, XP, Münzen, Keys und der Rest der Belohnung bleiben
  unverändert, kein Platzhalter. Verhalten vor Runde 5, Duell und Puzzle
  unverändert; keine neuen Abhängigkeiten, keine Änderung an Gestaltung oder
  Texten. Tests: `test/ui/runden_ende_neuer_sticker_test.dart` (6: Regression
  durch den echten `MarktScreen` und `SchatzsucheScreen` mit 4/4 Motiven –
  kein „Neuer Sticker“, kein Sticker-Name, kein neuer Welt-Slot, XP- und
  Münz-Badge bleiben; 4. Runde zeigt „Bonbon-Blume“/„Zauberschlüssel“, 1.
  Runde „Glücks-Apfel“/„Funkel-Juwel“ – vorher rot: `Found 1 widget with
  text "Neuer Sticker"` in beiden Spielen) und
  `test/ui/round_end_view_data_test.dart` (+2: `neuerSticker: false` lässt
  `sticker` null und den Hinweis im `vorleseText` weg, Voreinstellung wie
  bisher).
- **AP1 – Duell-Urkunden zeigen denselben Sticker, den das Kind bekommt**
  (Issue #89, Entscheidung A des Owners: Das Buch bleibt bei 15 Slots): Die
  Silber- und die Gold-Urkunde schalten – weil ihre festen Slots 13 und 14
  schon durch Holz und Bronze frei sind – wie bisher den nächsten fehlenden
  Sticker frei; das Rundenende zeigte aber weiter das feste Motiv 13 bzw. 14.
  Jetzt gilt eine Regel für Vergabe und Anzeige:
  `StickerKatalog.freigeschalteterSlotFuerDuellUrkunde(index, freigeschaltet)`
  in `lib/welten/sticker_katalog.dart` (fester Slot, solange er fehlt, sonst
  der nächste fehlende in aufsteigender Reihenfolge; ist alles frei, bleibt
  es beim festen Slot). `ProgressState.belohneDuellRunde` vergibt nach genau
  dieser Regel (Ergebnis unverändert), der Duell-Screen merkt sich die Slots
  vor der Belohnung (`_slotsVor`) und reicht sie ans Rundenende
  (`RundenEndeViewData.duell(freigeschaltetVor:)`); `RundenEndeSticker.slot`
  trägt den Slot, `SpielStickerBild(slot:)` und `StickerKatalog.stickerFuerSlot`
  zeigen in der gewählten Welt genau diesen Sticker. Der Katalog ist
  unverändert (15 Slots, 13/14 wie bisher), bereits vergebene Sticker bleiben
  erhalten, ohne Welt bleibt das gemalte Urkunden-Emblem. Keine neuen
  Abhängigkeiten, keine Änderung an Gestaltung oder Texten. Tests:
  `test/duell/duell_urkunden_sticker_test.dart` (25: Katalogregel inkl.
  „alles frei“ und unveränderter Katalog; Vergabe wie bisher mit erhaltenen
  Alt-Stickern; `RundenEndeViewData.duell` trägt den Slot; `SpielStickerBild`
  und `RundenEndeScreen` zeigen Slot 0 statt Motiv 13/14 in beiden Welten;
  Regression durch den echten `DuellScreen` mit Welt – Silber- und
  Gold-Urkunde in Prinzessinnen und Fahrzeuge zeigen denselben Sticker, den
  der Controller freigeschaltet hat, Holz unverändert Motiv 13 – vorher rot:
  Expected `sticker_prinzessin`/`sticker_polizei`, Actual
  `sticker_zauberstab`/`sticker_herz`/`sticker_zug`/`sticker_rakete`).
- **AP5 – Ticker in Markt und Duell beenden sich** (Issue #88): Der
  Duell-Ticker endet mit dem Rundenende – nach „Duell gewonnen!“/„Knapp!“
  wird kein Tick-Callback mehr ausgeführt, auch nicht, wenn danach ein
  Eltern-Bereich oder Bottom-Sheet geschlossen wird; „Nochmal“ startet das
  frische Duell mit laufendem Ticker. Der Mathe-Markt hängt jetzt an der
  zentralen `PausenSteuerung` (`PausenKoppelung`, ohne PausenScope mit eigener
  Steuerung und Lifecycle-Beobachter, wie Duell und Schatzsuche): Sein Ticker
  läuft genau, solange die Runde läuft und nicht pausiert ist – Stopp mit dem
  Rundenende, bei offenem Eltern-Bereich, offenem Bottom-Sheet und im
  Hintergrund, Neustart nur bei Bedarf (Rückkehr ins laufende Spiel,
  „Nochmal“); pausierte Zeit wird nicht nachgeholt. Neu
  `lib/core/pause/tick_zaehler.dart` (Schnittstelle `TickZaehler` mit
  `tickAufrufe`/`tickerAktiv`, Test-Seam: Duell- und Markt-Screen zählen
  jeden Ticker-Callback). Keine neuen Abhängigkeiten, keine Änderung an
  Gestaltung oder Texten. Tests:
  `test/duell/duell_tick_stopp_test.dart` (8: Sieg und Niederlage über den
  echten Ticker-Weg → Ticker gestoppt, 30 s keine Tick-Callbacks; kein
  Neustart nach Rundenende durch Schließen eines Eltern-Bereichs; „Nochmal“
  tickt; Hintergrund → keine Tick-Callbacks, Rückkehr läuft an gleicher
  Stelle weiter; Rundenende + Hintergrund → Rückkehr startet den Ticker
  nicht, erst „Nochmal“ tickt wieder; Hintergrund im Feiern vor dem
  Rundenende → steht still, das Rundenende kommt erst nach der Rückkehr und
  stoppt den Ticker dann; schon beendetes Duell startet keinen Ticker) und
  `test/markt/markt_tick_stopp_test.dart` (6: Rundenende → Ticker gestoppt,
  keine Tick-Callbacks; „Nochmal“ startet den Ticker; Hintergrund während des
  Lobs → steht still, läuft nach Rückkehr weiter; Rundenende + Hintergrund →
  bleibt aus; Hintergrund im Lob vor dem Rundenende → steht still, das
  Rundenende kommt erst nach der Rückkehr und stoppt den Ticker dann;
  offenes Bottom-Sheet → Lob steht still, nach Schließen weiter).
  Abnahmetests (Rolle Test):
  `test/abnahme/ap88_ap5_ticker_stopp_abnahme_test.dart` – neun Tests durch
  die echte App-Wurzel, gespielt wie ein Kind (Home-Karte, Blasen tippen,
  „Nochmal“, „Fertig“): AP5-1 (800×1280 dp) Duell zu Ende → 30 s kein
  Tick-Callback, Ticker gestoppt, „Nochmal“ startet nur das neue Duell;
  AP5-1c (600×960 dp) verlorene Duellrunde – Kind tippt fünfmal daneben,
  Funki holt fünf Sterne, „Knapp!“ → 30 s kein Tick-Callback, Ticker
  gestoppt, das Rundenende bleibt, „Fertig“ führt zum Home; AP5-2 (600×960 dp)
  Markt-Runde zu Ende → 30 s kein Tick-Callback, „Nochmal“ startet den Ticker
  der neuen Runde; AP5-3a/3b (800×1280 dp) Android-Kette inactive → hidden →
  paused (30 s) → in Duell und Markt keine Tick-Callbacks, nach Rückkehr tickt
  es wieder (Markt: das Lob läuft nach seiner Restzeit aus); AP5-1b/2b
  (800×1280 bzw. 600×960 dp) Rundenende → Home-Taste → Rückkehr:
  „Duell gewonnen!“/„Runde geschafft!“ bleibt, der Ticker bleibt aus (10 s
  kein Tick-Callback), erst „Nochmal“ tickt wieder; AP5-3c/3d (800×1280 dp)
  Home-Taste mitten im Feiern bzw. Lob unmittelbar vor dem Rundenende: in der
  Vorstufe `inactive` (noch Frames) und 30 s im Hintergrund kein
  Tick-Callback, das Rundenende kommt erst nach der Rückkehr und stoppt den
  Ticker dann. Dazu acht Bildschirmfotos
  `build/abnahme-bilder/ap88-ap5-01…08` (für AP5-1c keins). Dafür ist
  `test/abnahme/spiel_ablauf_helfer.dart` minimal gespalten
  (`loeseMarktAuftragBisLob` + `loeseMarktAuftrag`, identisches Verhalten).
  `flutter analyze` ohne Befunde; der vollständige `flutter test`-Lauf
  (einschließlich `test/abnahme`) grün.
- **AP4 – Sprachausgabe mit Zeitgrenze, Antwort-Timer laufen weiter**
  (Issue #88): Das Einrichten der Sprachausgabe hat eine Zeitgrenze von
  3 Sekunden – hängt die Engine des Tablets beim Prüfen der deutschen Stimme
  (`isLanguageAvailable`) oder beim Binden (`setLanguage` …), gilt der
  Versuch als gescheitert: Der `GeraeteVorleser`
  (`lib/vorlesen/geraete_vorleser.dart`) spricht nicht, die ausstehende
  Wiedergabe der `VorleseSteuerung` endet, `spricht` wird false – und die
  Antwort-Timer von Duell (`_onTick`) und Schatzsuche (`SchatzWelt.update`)
  laufen weiter, das Spiel bleibt bedienbar; die Steuerung zeigt einmal pro
  Sitzung ihren vorhandenen Hinweis „Vorlesen geht auf diesem Tablet nicht.“
  (kein neuer Eltern-Hinweis – der offene Punkt der Spezifikation wird nicht
  umgesetzt). Innerhalb der 3 s stehen die Timer wie beim Vorlesen
  still, damit das Kind hören kann. Neu in `lib/vorlesen/vorleser.dart`:
  `enum VorleserStatus { ungeprueft, bereit, fehlgeschlagen }` und die
  Schnittstelle `SprachAusgabe implements Vorleser` („SprachAusgabe“ des
  Entwurfs) mit `einrichtenZeitgrenze`, `status`, `versuchNr`,
  `initialisieren()` und `sitzungBeginn()`; die Schnittstelle `Vorleser`
  selbst ist unverändert, bestehende Test-Doppel gelten weiter. Der
  `GeraeteVorleser` richtet über `Future.timeout(einrichtenZeitgrenze)`
  ein (Konstruktorparameter, Standard `GeraeteVorleser.standardZeitgrenze`
  = 3 s für das gesamte Einrichten inklusive Stimmenwahl): Bei der
  Zeitgrenze wird die laufende Versuchsnummer weitergezählt, jeder
  Einrichtungsschritt prüft nach seinem `await`, ob sein Versuch noch
  aktuell ist – eine Spätantwort der Engine bindet nichts und spricht
  nicht; `TimeoutException` und Einrichtungs-Fehler werden wie zuvor
  gemeldet, jetzt über `_melde` (Deckel 3 je Vorleser, weil jeder
  Spielstart einen neuen Versuch erlaubt). In derselben Sitzung gibt es
  keinen zweiten Versuch (`sprechen`/`initialisieren` enden sofort ohne
  `speak`); `sitzungBeginn()` setzt `fehlgeschlagen` auf `ungeprueft` und
  erlaubt ihn, bei Erfolg oder laufendem Versuch geschieht nichts. Wird
  während des Einrichtens gestoppt (Screenwechsel), spricht der alte Text
  nicht los (`stoppen` zählt). `VorleseSteuerung.spielStart()` startet das
  Einrichten entkoppelt (`sitzungBeginn` + `unawaited(initialisieren())`,
  bei anderem `Vorleser` nichts) und zeigt es nicht als Wiedergabe; ihn
  rufen `DuellScreen`, `SchatzsucheScreen` und `MarktScreen` beim Erzeugen
  ihrer Runde (auch bei „Nochmal“) und die `HomeShell` beim Wählen des
  Puzzle-Bereichs (kein eigener Screen). Neue Fangstelle `_versuch` in
  `docs/fehlerberichte.md` (36 Stellen), der Wachtest bleibt grün. Keine
  neuen Abhängigkeiten. Tests: `test/vorlesen/sprachausgabe_zeitgrenze_test.dart`
  (12 Tests: hängende Sprachprüfung → nach 3 s `fehlgeschlagen`, kein
  `speak`/`setLanguage`, `TimeoutException` gemeldet; Spätantwort der Engine
  wirkungslos; kein Wiederholen in der Sitzung; nächster Versuch erst nach
  `sitzungBeginn` und dann mit sprechender Engine; hängende Bindung an die
  Engine → dieselbe Zeitgrenze; `initialisieren` entkoppelt ohne zweiten
  Versuch; Stopp während des Einrichtens; Zeitgrenze als Parameter; Fehler
  der Engine mit Deckel; `spielStart` der Steuerung mit und ohne
  `SprachAusgabe`; echte App-Wurzel mit hängendem `flutter_tts`-Kanal:
  Rechen-Duell – nach 4 s Hinweis, Aufgabe lösbar, Feiern läuft ab, Funki
  tippt nach seiner Zeit, kein zweiter Versuch). Die bestehenden Vorlese-,
  Duell-, Schatzsuche-, Markt-, HomeShell- und Abnahmetests, die den
  Geräte-Vorleser injizieren, laufen unverändert. `flutter analyze` ohne
  Befunde; grün in diesem Lauf: alle Tests außerhalb von `test/abnahme`
  (1132 Tests) sowie die Abnahmetests zu Duell-Pause, Schatzsuche-Pause,
  Rechen-Duell, Vorlesen (AP2, AP7), Weltwahl und Sticker-Welten.
- **AP3 – Musik stoppt im Hintergrund, Musikstart wird abgebrochen**
  (Issue #88): Beim Wechsel in den Hintergrund ist die Musik stumm, und
  ein Musikstart, der in diesem Moment noch läuft, wird abgebrochen –
  er spielt nicht im Hintergrund los. Die Abbruchlogik sitzt hinter einer
  Generationsnummer in allen drei Schichten, die beim Start warten, und
  jede prüft nach ihrem eigenen `await`, ob ihr Start überholt ist: Der
  `AudioService` (`lib/audio/audio_service.dart`, „MusikLeitung“ des
  Entwurfs) merkt sich beim Hintergrundwechsel, ob die Musik laufen sollte
  (`_musikSollLaufen`: Schalter an und mindestens einmal gestartet), bricht
  den Start während des Ladens des gespeicherten Ton-Stands ab und ruft
  `pauseLoop` über den Bus; bei der Rückkehr (`resumed`) startet er die
  Musik über einen neuen `startLoop` neu (weich einblendend), nur wenn sie
  vor dem Hintergrund laufen sollte und der Schalter an ist – im
  Aus-Zustand passiert nach wie vor nichts. `pauseForBackground`/
  `resumeFromBackground` sind idempotent (die Android-Kette inactive →
  hidden → paused pausiert genau einmal; ein `resumed` ohne vorherigen
  Hintergrund startet nichts). Der `AudioBus` (`audio_bus.dart`) zählt
  ebenfalls: Kommt der `startLoop` des Backends erst nach der Pause zurück,
  entfällt das Hochblenden (`setLoopVolume`), und während der Pause setzt
  `setGains` keine neue Blende; `pauseMusic` ersetzt `resumeMusic` (entfernt,
  kein Aufrufer mehr). Das Produktiv-Backend `AudioplayersBackend`
  (`audioplayers_backend.dart`) greift seitdem über die neue Schnittstelle
  `MusikPlayer` (`lib/audio/musik_player.dart`; auf dem Gerät
  `AudioplayersMusikPlayer` um den `AudioPlayer` des Plugins, in Tests ein
  Fake) auf den Schleifen-Spieler zu: `startLoop` lädt Loop-Modus, Pegel und
  Quelle und spielt erst danach ab, wenn weder `pauseLoop`/`stopLoop` noch
  ein neuer Start dazwischenkamen; `pauseLoop` erhöht die Nummer ebenfalls.
  `SoundBackend` hat den neuen Getter `istAktiv` (Schleife läuft oder ihr
  Start lädt; ein abgebrochener Start ist nicht aktiv),
  `AudioService.musikPausiert` zeigt den Endzustand. Die Musik hängt weiter
  nur am App-Lifecycle (Hook der `HomeShell`), nicht an der
  `PausenSteuerung` – bei offenem Eltern-Bereich oder Bottom-Sheet spielt sie
  weiter (Spezifikations-Annahme). `SoundBackend.resumeLoop` bleibt Teil der
  Schnittstelle (vom Dienst seit AP3 nicht mehr genutzt). Keine neuen
  Abhängigkeiten, keine neue Fangstelle (`docs/fehlerberichte.md` unverändert).
  Tests: `test/audio/musik_hintergrund_test.dart` (15 Tests: Dienst mit
  laufender Musik – `pauseLoop` letzter Aufruf, 5 Minuten ohne weiteren,
  Rückkehr startet neu; Android-Kette pausiert genau einmal; Start hängt im
  Backend – Protokoll `[startLoop, pauseLoop]`, danach kein `setLoopVolume`,
  Rückkehr startet erneut; Start hängt beim Laden des Ton-Stands – kein
  `startLoop` im Hintergrund; `startBgm` im Hintergrund; „Aus“ während der
  Start lädt; echtes Backend mit Fake-Player – Reihenfolge ohne
  Unterbrechung, `pauseLoop`/`stopLoop` während `setSource` hängt → kein
  `resume`, `istAktiv`/`istPausiert`, neuer Start überholt den alten,
  Spieler-Fehler wird gemeldet; echte App-Wurzel mit Lifecycle-Kette und
  120 s ohne Frames für laufende und hängende Musik), dazu
  `test/audio_bus_test.dart` (Abbruch bei Pause/Stopp während des Ladens,
  keine Blende während der Pause) und `test/audio_service_test.dart`
  (Lifecycle-Gruppe auf Neustart statt `resumeLoop` umgestellt);
  `test/audio_test_doubles.dart` zeichnet `istAktiv` und das
  `loopProtokoll`. Abnahmetests (Rolle Test):
  `test/abnahme/ap88_ap3_musik_hintergrund_abnahme_test.dart` – vier Tests
  in 800×1280 und 600×960 dp durch die echte Kette AudioService → AudioBus →
  `AudioplayersBackend` (nur der rohe Spieler ist ein Fake): Home und
  Rechen-Duell mit laufender Musik → Hintergrund 120 s ohne Frame: `pauseLoop`
  ist der letzte Aufruf, kein `resume` am Spieler, Rückkehr startet neu und
  blendet auf; Quelle lädt noch → Protokoll exakt `[startLoop, pauseLoop]`,
  nach dem Laden kein `setLoopVolume`/`resumeLoop`; Ton-Stand lädt noch → im
  Hintergrund kein `startLoop`, Rückkehr startet die Musik. `flutter analyze`
  ohne Befunde; der vollständige `flutter test`-Lauf (einschließlich
  `test/abnahme`) grün, die bestehenden Sound-, HomeShell- und
  Abnahmetests (sound, n9, AP7-Hintergrund) unverändert.
- **AP2 – Schatzsuche pausiert, Truhen-Zeitfenster frieren ein** (Issue #88,
  baut auf AP1 auf): Der `SchatzsucheScreen`
  (`lib/ui/screens/treasure_hunt/schatzsuche_screen.dart`) ist jetzt
  `Pausierbar` und hängt über eine `PausenKoppelung` an der zentralen
  `PausenSteuerung` – wie das Duell seit AP1. `pausieren()` stoppt den
  Spiel-Loop der Welt (`SchatzWelt.paused`, Flame `pauseEngine`): kein
  `update` mehr, also weder `SchatzRunde.tick` (Zeitfenster `restZeit`,
  Stationswechsel `wechselRest`, Spielzeit `dauerSekunden`) noch
  Öffnungs-Animation, Nachrücken der Karte oder Konfetti; `fortsetzen()`
  startet den Loop an gleicher Stelle. Die Restdauern bleiben während der
  Pause unverändert (Eltern-Bereich inklusive Erwachsenen-Sperre, jedes
  modale Bottom-Sheet, Hintergrund über `AppLifecycleBeobachter`: inactive/
  hidden/paused), und nach dem Schließen läuft ein Fenster genau so lange
  weiter, wie es beim Öffnen offen war – der erste Tick nach dem Neustart hat
  die Länge 0, weil Flames `GameLoop` beim Stoppen den Zeitstempel
  zurücksetzt (in Tests geprüft: Restzeit nach `resumed` + ein Frame
  unverändert). Der dafür nicht benötigte eigene `WidgetsBindingObserver`
  des Screens ist entfernt; ohne `PausenScope` (isolierte Widget-Tests)
  bringt der Screen eine eigene Steuerung mit eigenem Lifecycle-Beobachter
  mit und stellt sie per `PausenScope` unter seinem Baum bereit, damit der
  Eltern-Bereich (langer Druck auf den Lautsprecher) sie findet. „Nochmal“
  am Rundenende erzeugt die neue Welt bereits im Pausenzustand, falls
  gerade einer pausiert. Abweichung vom Entwurf: keine 100-ms-Klemme pro
  Tick – Flame 1.38.2 liefert nach dem Neustart kein großes erstes `dt`, und
  die bestehenden Abnahmetests lassen Spielzeit in Einzel-Frames von
  mehreren Sekunden verstreichen. `SchatzRunde` war bereits vollständig
  Restdauer-basiert (kein `DateTime.now()`, keine `Timer`); Markt, Puzzle
  und Musik nutzen die Steuerung weiterhin nicht. Keine neuen
  Abhängigkeiten, keine neue Fangstelle (`docs/fehlerberichte.md`
  unverändert). Tests: `test/schatzsuche/schatzsuche_pause_test.dart`
  (15 Widget-Tests: Eltern-Bereich-Grund 120 s eingefroren – Fenster,
  Spielzeit und Glühen der Truhe unverändert, danach Ablauf nach genau der
  Restzeit; knappe Restzeit 0,5 s; Pause während des Laufs zur nächsten
  Truhe; Sheet über `AppBottomSheet.zeigen` und fremdes
  `showModalBottomSheet`; Hintergrund über die Steuerung inkl.
  inactive → hidden → paused und Kombination Eltern-Bereich + Hintergrund;
  „Nochmal“ unter Pause; isolierter Screen mit echtem Eltern-Bereich (langer
  Druck → Sperre → Sheet → Schließen) und Abbruch der Sperre; echte
  App-Wurzel mit Eltern-Bereich und Hintergrundwechsel);
  `flutter analyze` ohne Befunde, die bestehenden Schatzsuche-, Vorlese- und
  Abnahmetests (n10, ap5, ap9, Mehrfach-Tipps, ap37 AP2) unverändert grün.
- **AP1 – Duell pausiert bei Eltern-Bereich, Bottom-Sheet und Hintergrund**
  (Issue #88): Neu `lib/core/pause/` mit der zentralen `PausenSteuerung`
  (ChangeNotifier; Gründe `elternbereich`, `bottomSheet`, `hintergrund`;
  `pausiert`, sobald einer aktiv ist; `setzeGrund` idempotent,
  `grundHinzu`/`grundWeg` als Tiefenzähler für verschachtelte Sheets;
  Benachrichtigung nur bei echter Änderung), `PausenKoppelung` (`Pausierbar`:
  bei jedem Wechsel von `pausiert` genau einmal `pausieren`/`fortsetzen`),
  `PausenScope` (InheritedNotifier über dem Navigator, Test-Seam
  `LernolinoApp.pausenSteuerung`), `AppLifecycleBeobachter` (an der
  App-Wurzel: alles außer `resumed` setzt den Grund Hintergrund – wie seit
  AP7 pausiert auch eine kurze `inactive`-Unterbrechung; Abweichung vom
  Entwurf, der `inactive`/`hidden` „nichts auslösen“ lässt, weil sonst der
  bestehende AP7-Abnahmetest und sein Verhalten brächen) und
  `AppBottomSheet.zeigen` (einziger Einstieg für modale Bottom-Sheets, Grund
  Bottom-Sheet im try/finally; `PausenNavigatorBeobachter` am Wurzel-Navigator
  zählt zusätzlich jedes `ModalBottomSheetRoute`, auch fremde
  `showModalBottomSheet`-Aufrufe – doppelt gezählt ist symmetrisch
  wirkungslos). Das Duell (`DuellScreen`) beobachtet den Lifecycle nicht mehr
  selbst, sondern koppelt sich an die Steuerung: Ticker-Stopp bei offenem
  Eltern-Bereich, offenem Sheet und im Hintergrund, Fortsetzen an gleicher
  Stelle (Restdauer unverändert, mindestens 2 s Schonfrist wie AP7); ohne
  `PausenScope` (isolierte Widget-Tests) bringt der Screen eine eigene
  Steuerung mit eigenem Beobachter mit und stellt sie unter seinem Baum
  bereit. `showElternBereich` meldet den Grund Eltern-Bereich vom Aufruf an –
  also schon während der Erwachsenen-Sperre, die zum Öffnen des
  Eltern-Bereichs gehört – bis zum Schließen (auch bei Abbruch) und öffnet das
  Sheet über `AppBottomSheet.zeigen`. Nicht geändert: Musik (pausiert weiter
  nur im Hintergrund über die HomeShell), Markt (eigener
  Lifecycle-Beobachter), Vorlesen; die Schatzsuche kam mit AP2 dazu. Keine neuen
  Abhängigkeiten, keine neue Fangstelle. Tests: `test/core/pause/`
  (`pausen_steuerung_test`, `pausen_koppelung_test`,
  `app_lifecycle_beobachter_test`, `app_bottom_sheet_test`) und
  `test/duell/duell_pause_test.dart` (16 Widget-Tests: Eltern-Bereich-Grund
  120 s eingefroren, Schonfrist bei knapper Restzeit, Feier-Phase, Sheet über
  `AppBottomSheet.zeigen` und fremdes `showModalBottomSheet`, Hintergrund
  über die Steuerung inkl. Kombination Eltern-Bereich + Hintergrund,
  isolierter Screen mit echtem Eltern-Bereich (langer Druck → Sperre → Sheet
  → Schließen), echte App-Wurzel mit Eltern-Bereich und Hintergrundwechsel);
  `flutter analyze` ohne Befunde, die bestehenden Duell-, Eltern-Bereich- und
  AP7-Hintergrundtests unverändert grün.
- **AP3 – Bestehende .defekt-Sicherung wird nie gelöscht** (Issue #87, baut
  auf AP1 auf): `DriftProgressStore.sicherungZiel()` vergibt bei einer echt
  beschädigten `fortschritt.db` den Namen der Sicherung als niedrigste freie
  Nummer – `fortschritt.db.defekt`, ist dieser Name vergeben (Datei oder
  Verzeichnis, geprüft über `FileSystemEntity.typeSync`, nicht
  `File.existsSync`), `fortschritt.db.defekt-2`, `-3` … Das Umbenennen in
  `_benenneBeschaedigteDateiUm()` löscht keine vorhandene `.defekt` mehr
  (bisher wurde sie vor dem Umbenennen entfernt – beim zweiten Defekt war der
  erste Stand endgültig weg); es benennt immer nur auf einen freien Namen um.
  Scheitert das Umbenennen, bleibt die Datei wie bisher unangetastet
  (`ohneSpielstand`). Alles andere aus AP1 (Klassifikation, Wiederholung,
  In-Memory-Ersatzsitzung) und AP2 (Hinweis-Dialog) ist unverändert; die
  Nebendateien (`-wal`, `-shm`, `-journal`) werden wie bisher nach dem
  Umbenennen entfernt. Keine neuen Abhängigkeiten, keine neue Fangstelle
  (`docs/fehlerberichte.md` unverändert). Tests in
  `test/fortschritt_store_laden_test.dart` (jetzt 13): `sicherungZiel` neu
  (`.defekt`, `-2`, `-3`, `-4`; Lücke `-2` bei vorhandener `.defekt` und
  `-3` wird zuerst vergeben; Verzeichnis zählt als vergeben), K5 neuer Test
  (drei Beschädigungen hinterinander mit Spielsitzung dazwischen: `.defekt`,
  `.defekt-2`, `.defekt-3`; die alten Sicherungen bleiben byte-identisch
  (SHA-256), danach leerer Start und wieder speichern/bar), neuer Test für
  ein nicht leeres Verzeichnis unter `.defekt` (bleibt, Sicherung unter
  `-2`); der Test zum gescheiterten Umbenennen stellt sein Szenario um: Ein
  nicht leeres Verzeichnis unter `.defekt` blockiert die Sicherung seit AP3
  nicht mehr, deshalb scheitert das Umbenennen jetzt über einen
  250-Zeichen-Dateinamen, dessen Sicherungsname die Namenslänge des
  Dateisystems überschreitet (unabhängig von den Rechten im Temp-Verzeichnis).
  `flutter analyze` ohne Befunde; die vier Abnahmetests zu Issue #87 (K1–K4)
  und `test/fehlerberichte/catch_stellen_test.dart` bleiben unverändert grün.
- **AP2 – Fehlgeschlagene Migration zeigt Hinweis und erhält den Spielstand**
  (Issue #87): Endet das Laden vor dem Start im `SitzungsModus.mitHinweis`
  („sonstiger“ Ladefehler, z. B. eine fehlgeschlagene Migration), erscheint
  der Startbildschirm und darüber einmalig der kindgerechte Hinweis-Dialog
  „Oh, hoppla!“ mit Schatztruhe (120 dp, aus Flutter-Primitiven), einem
  tröstlichen Satz und dem Knopf „Weiter“. Neu:
  `lib/ui/screens/home/spielstand_hinweis_dialog.dart` mit dem Dialog, der
  Route `SpielstandHinweisRoute` (modal, Einblenden 250 ms als Fade + Skala
  0,92 → 1,0, Abdunkelung 200 ms, Ausblenden 150 ms, kein Loop/Sound),
  `zeigeSpielstandHinweis()` und dem Host `SpielstandHinweisBeimStart`, der
  bei `mitHinweis` nach dem ersten Frame den Dialog zeigt. „Weiter“ und die
  Zurück-Taste schließen ihn, Antippen daneben nicht; danach ist die App
  vollständig nutzbar; der Satz wird vorgelesen. Die Route trägt den
  weltneutralen Namen `WeltNeutraleRouten.spielstandHinweis`
  (`spielstand-hinweis`, Navigations-Breadcrumb). Anbindung:
  `LernolinoApp.ladeErgebnis` (Test-Seam; `main()` übergibt
  `progressStore.ladeErgebnis`), `null` → `ProgressController.ladeErgebnis`
  (neu, aus einem `DriftProgressStore`); `fortschritt.db` bleibt in der
  Sitzung unverändert (In-Memory-DB aus AP1). Tokens in `app_theme.dart`:
  `BilderbuchFarben.hinweis*` (Karte #FFF9F2, Titel #5D4037, Text #6D4C41,
  Knopf #FFB300/#4E342E, Truhe #FFB74D/#8D6E63/#FFD54F, Deckel Schwarz 35 %),
  `BilderbuchRadien.hinweisKarte` 28 / `hinweisKnopf` 18,
  `BilderbuchMasse.hinweis*` (Breite min(70 %, 480), Innenabstand 24,
  Illustration 120, Knopf 64, Bewegung), `BilderbuchSchatten.hinweisKarte`,
  `BilderbuchSchrift.hinweisTitel/Text/Knopf` (Fredoka 700/30, Nunito 700/20
  Höhe 1,4, Fredoka 700/24). Abweichung vom Entwurf: Der Knopf ist sichtbar
  64 dp hoch, seine Touch-Fläche 72 dp (Konvention Touch-Ziele ≥ 72 dp).
  Nachbesserung (Teil 2): Der Dialog liegt in einem transparenten `Material`
  – als `RawDialogRoute` ohne `Scaffold` erbten Titel, Satz und „Weiter“
  sonst den Fehler-Textstil, den `MaterialApp` als `DefaultTextStyle` setzt
  (gelbe Doppel-Unterstreichung, in den Screenshots von #96 sichtbar; die
  Token-Stile überschreiben nur Schrift, Größe, Gewicht und Farbe). Die
  Screenshots sind ohne Unterstreichung neu erzeugt.
  Keine neuen Abhängigkeiten, keine neue Fangstelle. Tests:
  `test/spielstand_hinweis_dialog_test.dart` (17 Widget-Tests: Aufbau und
  Keys, Texte ohne Fachwort, keine Unterstreichung (effektiver Textstil
  aller drei Texte), Karten-/Knopfmaße auch bei 600 dp Breite,
  „Weiter“, Tipp außen, Zurück-Taste, Bewegung, Startfluss nur bei
  `mitHinweis` und einmalig, Vorlesen-Reihenfolge vor der Weltwahl-Frage,
  Breadcrumb push/pop ohne Dialogtexte, echter Ablauf mit werfender Migration
  v2→v3 über den Controller ohne `ladeErgebnis` mit SHA-256-Vergleich der
  Datei und keinem `.defekt`, zwei Screenshots nach
  `build/abnahme-bilder/ap87-ap2-spielstand-hinweis-800x1280.png` und
  `-600x960.png` mit `autoUpdateGoldenFiles`). Abnahmetest (Rolle Test):
  `test/abnahme/ap87_ap2_k3_migration_hinweis_abnahme_test.dart` (K3: Stand
  auf Schema 2 mit werfendem Upgrade-Schritt → Hinweis über dem Start, Tipp
  daneben schließt nicht, „Weiter“ → Welt wählen und Puzzle lösen,
  `fortschritt.db` byte-identisch (SHA-256), kein `.defekt`, Verzeichnis
  unverändert; nächster Start mit intakter Migration lädt den alten Stand mit
  der damaligen Welt; fünf Screenshots `ap87-ap2-k3-*.png`).
- **AP1 – Vorübergehende Ladefehler wiederholen statt Spielstand verwerfen**
  (Issue #87): `DriftProgressStore.laden()` verwirft nur noch eine echt
  beschädigte `fortschritt.db`. Neu: `lib/progress/ladefehler.dart` mit der
  reinen Funktion `klassifiziereLadeFehler()` – „beschädigt“ als Whitelist
  (`SQLITE_CORRUPT` 11, `SQLITE_NOTADB` 26, auch über extended Codes; Meldung
  „file is not a database“ bzw. „database disk image is malformed“; eine
  fehlgeschlagene `quick_check`-Prüfung kommt als `FortschrittDateiBeschaedigt`
  und zählt weiter als Beschädigung), „vorübergehend“ (`SQLITE_BUSY` 5,
  `SQLITE_LOCKED` 6, `SQLITE_IOERR` 10 samt aller extended Varianten sowie
  alle `dart:io`-Ausnahmen) und „sonstig“ (alles andere, insbesondere
  Migrationsfehler; `DriftWrappedException`/`CouldNotRollBackException` werden
  bis zur Ursache aufgebrochen). Nur „beschädigt“ benennt die Datei in
  `fortschritt.db.defekt` um (bisheriges Verhalten, jetzt in
  `sicherungZiel()` gekapselt) und startet leer auf frischer Datei
  (`SitzungsModus.normal`).
  „Vorübergehend“ wiederholt `laden()` bis zu fünfmal mit 500 ms Abstand
  (`wiederholungen`/`wartezeit`, maximal 2,5 s; Öffnen, Integritätsprüfung und
  erste Lesung bilden einen Versuch) – endet die Störung, erscheint der
  gespeicherte Stand normal. Sind die Wiederholungen erschöpft
  (`SitzungsModus.ohneSpielstand`) oder ist der Fehler „sonstig“
  (`SitzungsModus.mitHinweis`), läuft die Sitzung auf einer In-Memory-Instanz
  derselben drift-Datenbank:
  `fortschritt.db` bleibt byte-identisch auf der Platte, auch die Welt-Wahl
  (`DriftStickerWeltStore` über `oeffneDatenbank()`) schreibt dann nur in den
  Speicher, ein zweites `laden()` bleibt in der Ersatzsitzung, und erst ein
  Start, der erfolgreich lädt, speichert wieder in die Datei. Scheitert das
  Umbenennen im Beschädigungsfall selbst, bleibt die Datei ebenfalls
  unangetastet (`ohneSpielstand`). Das Ergebnis liegt in `ladeErgebnis`
  (`LadeErgebnis`: `modus`, `klasse`, `ursache`, `versuche`) bzw.
  `ladenMitErgebnis()` und `sitzungsModus`/`schreibtInDatei`; `laden()`
  liefert unverändert `ProgressState?`. Fehlerberichte: je Fehlerklasse
  höchstens eine Meldung je Laden (`Fehlermeldebremse`), Wiederholungen
  fluten nicht; `docs/fehlerberichte.md` (35 Fangstellen) aktualisiert.
  Test-Seams an `DriftProgressStore.datei`/`.standard`: `oeffner`
  (Öffner-Doppel) und `warte` (Warte-Doppel), produktiv `FortschrittDb.datei`
  bzw. `Future.delayed`. Keine neuen Abhängigkeiten. Tests:
  `test/ladefehler_test.dart` (11 Unit-Tests zur Klassifikation, inklusive
  echtem `SQLITE_NOTADB` von einer Datei mit ungültigen Bytes) und
  `test/fortschritt_store_laden_test.dart` (11 Tests: K4 „file is not a
  database“ → `.defekt`, leerer Start, frische DB; K1 zweimal und einmal
  `SQLITE_BUSY` dann Erfolg, echte Sperre über eine zweite Verbindung mit
  `PRAGMA locking_mode = EXCLUSIVE` – nach Freigabe im dritten Versuch
  erscheint der Stand, kein `.defekt`, Datei-Hash unverändert; K2 sechs
  Versuche über Öffner-Doppel und echte Sperre → `ohneSpielstand`, Datei und
  WAL byte-identisch (SHA-256) nach `speichern`/`zuruecksetzen`/Welt-Wahl,
  nächster Start lädt den Stand; Schreib-Gate für sonstige Fehler über eine
  werfende Migration v2→v3 → `mitHinweis`; gescheitertes Umbenennen → Datei
  unangetastet; inMemory- und externe Ablage). Der bestehende
  Defektdatei-Test in `test/progress/drift_progress_store_test.dart` bleibt
  unverändert grün.
- **AP2 – Schatzsuche: Dieselbe falsche Option zählt nur einmal** (Issue #86,
  baut auf AP1 auf): In der Schatzsuche wird jede falsche Option pro Aufgabe
  (Truhe) höchstens einmal an den Lernstand gemeldet – wiederholte Tipps auf
  denselben Kristall sind für Lernstand, Stufe und Sterne folgenlos. `SchatzRunde`
  (`lib/games/schatzsuche/runde.dart`) nutzt den `RundenFehlerzaehler` aus AP1
  mit der getippten Option als Schlüssel und erzeugt eine Instanz je Aufgabe
  (in `_neueAufgabe`, Merkliste auch nach einem Abstieg leer); ein abgelaufenes
  Zeitfenster bringt dieselbe Aufgabe erneut, die Merkliste gilt dann weiter.
  `antworten()` liefert: Option richtig → `richtig` (unverändert); falsch und
  noch nicht gezählt → `falsch` (ein Versuch, eine Meldung); falsch und schon
  gezählt → neu `AntwortErgebnis.wiederholt` (kein Versuch, keine Meldung, kein
  `notifyListeners`). `mathe/lernstand.dart` ist unverändert. Der Screen
  (`lib/ui/screens/treasure_hunt/schatzsuche_screen.dart`, jetzt mit
  `TickerProviderStateMixin` und einer `HinweisBannerSteuerung`) trennt Zählung
  und Feedback: Nur `falsch` löst die bestehende Fehlerreaktion aus (sanfter
  Klang, orangenes Wackeln des Kristalls, Hinweis-Badge „Fast! Probier es
  nochmal.“ – unverändert); `wiederholt` zeigt das **Hinweis-Banner** aus AP1
  (Typ `HinweisBanner`, Key `hinweis_banner`) mit „Schon probiert! Such eine
  andere Zahl.“ (`SchatzTexte.hinweisWiederholt`, wird vorgelesen), der
  getippte Kristall wackelt kurz **sanft** (300 ms, 6 dp, ohne Orange –
  `AntwortKristall` mit `hinweisZaehler`/`hinweisGetippt`, Token
  `BilderbuchMasse.hinweisOptionWobbleDauer/Amplitude`), kein Ton. Die
  Kristalle bleiben immer bedienbar (keine Sperre, kein Ausgrauen). Jede neue
  Eingabe (richtige Antwort, neuer Fehler, Truhe offen, Rundenende, „Nochmal“)
  beendet das Banner; es blendet nach 3 s von selbst aus. Platzierung –
  Abweichung vom Entwurf, die Badge-Zeile bleibt verdeckt, der Zauberspruch
  frei: Das Banner liegt über der Badge-Zeile und endet 8 dp über dem
  Spruch-Band („24 dp über der Optionsreihe“ läge auf dem Spruch-Band und
  verdeckte die Aufgabe); es blockiert nichts (`IgnorePointer`). Hinweis an
  Design dazu im Issue. Keine neuen Abhängigkeiten. Tests: `test/schatzsuche/
  runde_test.dart` (+6 Unit-Tests: dieselbe Option dreimal → `falsch`,
  `wiederholt`, `wiederholt`, ein Versuch, eine Meldung; andere Option zählt
  erneut, Rückkehr nicht; drei verschiedene Optionen in Klasse 3 → Abstieg
  wie bisher, vierter Tipp folgenlos; Merkliste je Aufgabe mit festem
  Generator; Zeitfenster lässt die Merkliste gelten; Sterne sinken durch
  Wiederholungen nicht – 2 statt 1 Stern); `test/schatzsuche/
  schatzsuche_screen_test.dart` (+5 Widget-Tests mit injiziertem
  `ProgressController`: K5 dreimal dieselbe Option → nach dem ersten Tipp
  Fehlerreaktion, dann Banner statt Orange, `fehlerInFolge` 1, Stufe 2 bleibt;
  K7 Kristall bleibt bedienbar, sanftes Wackeln messbar, Banner blendet aus;
  K6 andere Option → 2 Fehler, Banner weg, Rückkehr zählt nicht; K8 drei
  verschiedene Optionen in Klasse 3 → Abstieg auf Stufe 2; Banner über der
  Badge-Zeile, Zauberspruch frei, Kristalle hit-testbar); auf den neuen Weg
  umgestellt: `test/progress/lernstand_abstieg_app_test.dart` (die zwei
  Schatzsuche-Abstiegstests tippen drei **verschiedene** falsche Kristalle –
  dazu in Klasse 3, denn Klasse 1–2 haben nur zwei falsche Optionen je
  Aufgabe, ein Abstieg über die Schatzsuche ist dort seit Issue 86 nicht mehr
  erreichbar; `rechne` löst jetzt auch ×, ÷ und die Sachtexte). Abnahme der
  Rolle Test: `test/abnahme/schatzsuche_mehrfach_tipps_test.dart` (AP2 K5–K8,
  vier Widget-Tests über die echte App-Wurzel – Home → Schatzsuche →
  Zauberspruch vom Band rechnen → Kristall tippen → Runde zu Ende → Sterne im
  Rundenende → „Fertig“ → Stufen-Pille auf dem Home; den Lernstand liest der
  Test zusätzlich als `fehlerInFolge`/`klasse`): K5 dreimal derselbe falsche
  Kristall → einmal die Fehlerreaktion (Orange, „Fast! Probier es nochmal.“),
  zweimal das Banner „Schon probiert! Such eine andere Zahl.“, ein Fehler,
  Rundenende 2 Sterne (Quote 6/7), Home „Stufe 2“; K6 anderer falscher
  Kristall → erneut die Fehlerreaktion (2 Fehler), Rückkehr zum ersten → nur
  das Banner, weiterhin 2, Rundenende 1 Stern (6/8), Home „Stufe 2“; K7 der
  falsche Kristall bleibt bedienbar – der wiederholte Tipp kommt durch, Banner
  und sanftes Wackeln ohne Orange, ein Fehler, Rundenende 2 Sterne, Home
  „Stufe 2“; K8 in Klasse 3 (drei falsche Optionen in einer Aufgabe gibt es
  nur dort) drei verschiedene falsche Kristalle → dreimal die
  Fehlerreaktion, Abstieg „Stufe 3“ → „Stufe 2“, Rundenende 1 Stern (7/10).
  Sterne sind die Runden-Sterne (Quote geöffnete Truhen/Versuche). Auf den
  neuen Weg umgestellt (angepasst, nichts gelöscht):
  `test/abnahme/ap37_ap5_lernstand_abnahme_test.dart` – die Schatzsuche-
  Abläufe erzeugten mehrere Fehler durch dreimaliges Tippen desselben
  Kristalls; `tippeSchatzDaneben(andere: n)` tippt jetzt den n-ten falschen
  Kristall: AP5-11a/11e/11h/11i und 13b/13c tippen zwei verschiedene falsche
  Kristalle je Aufgabe (die Fälle „zwei Fehler“, „drei in Folge“ und „zwei
  Fehler + Zeitfenster“ bleiben erhalten); AP5-11f, 12a und 13d (Klasse 1
  bzw. Einstiegsstufe mit nur zwei falschen Optionen) setzen den dritten
  Fehler nach „Zurück“ in einer neuen Runde – der Fehlerzähler gilt je Spiel
  weiter (AP5-11a); AP5-11d läuft in Klasse 3 („Stufe 3“ → „Stufe 2“), damit
  die drei Fehler in Folge in einer Aufgabe bleiben. Alle 19 Tests der Datei
  grün. Gesamtlauf `flutter analyze` und `flutter test` über die ganze Suite
  grün.

- **AP1 – Markt: „Bezahlen“ zählt jede falsche Summe nur einmal, leerer Tisch
  gar nicht** (Issue #86): Wiederholte Tipps auf dieselbe falsche Summe
  belasten den Lernstand im Mathe-Markt nur noch einmal pro Auftrag, und
  „Bezahlen“ ohne Geld auf dem Tisch gar nicht. Neue gemeinsame Klasse
  `RundenFehlerzaehler` (`lib/mathe/fehlerzaehlung.dart`): Merkliste
  (`Set`) der gezählten falschen Antworten einer Runde in kanonischer
  Wertform (Markt: die Tisch-Summe in Euro als `int`, bei Antwort-Blasen die
  getippte Option); `melde(antwort)` gibt `true` nur bei einer neuen Antwort
  und meldet sie über den `antwortMelder` der Runde – jede falsche Antwort
  höchstens einmal. `MarktRunde` erzeugt eine Instanz je Auftrag (in
  `_neuerAuftrag`, damit die Merkliste mit jeder Aufgabe leer ist, auch nach
  einem Abstieg); `mathe/lernstand.dart` ist unverändert. `bezahlen()` wertet
  in dieser Reihenfolge aus: Tisch leer → `MarktAntwortErgebnis.leererTisch`
  (kein Versuch, keine Meldung, nichts vermerkt); Summe richtig → `richtig`;
  falsch und noch nicht gezählt → `falsch` (ein Versuch, eine Meldung);
  falsch und schon gezählt → `wiederholt` (kein Versuch, keine Meldung).
  `antworten()` (Stapel-Vergleich, Teilen, Zählen) folgt derselben Regel mit
  der Option als Schlüssel – dieselbe falsche Blase zählt einmal, eine
  andere erneut. Der Screen (`stand_screen.dart`) trennt Zählung und
  Feedback: Nur `falsch` löst die bestehende Fehlerreaktion aus (orange
  Tisch-Karte mit „Fast! Zähl die Münzen nochmal.“, Wackeln, sanfter Klang –
  unverändert); `leererTisch` und `wiederholt` zeigen das neue
  **Hinweis-Banner** (`lib/widgets/hinweis_banner.dart`, Widget-Typ
  `HinweisBanner` mit Key `hinweis_banner`, `IgnorePointer`, hellgelb
  `#FFF3C4` mit Glühbirnen-Kreis `#FFB300`, Fredoka 600/22, Radius 24,
  Einblenden 200 ms mit Scale 0,92→1,0, nach 3 s Ausblenden 200 ms, dann
  stoppt der Controller) 24 dp über dem „Bezahlen“-Knopf (bei Blasen 24 dp
  unter der Optionsreihe): „Leg erst Geld auf den Tisch!“ – der Knopf wackelt
  kurz (2 × 6 dp, 350 ms) – bzw. „Schon probiert! Rechne noch mal.“ (Blasen:
  „Schon probiert! Such eine andere Zahl.“); dabei kehrt die Tisch-Karte zur
  Zeile „Auf dem Tisch“ zurück, kein Ton. Jede neue Eingabe (Geld hinlegen,
  „Zurück“, gelöster Auftrag, Rundenende) beendet das Banner sofort; der
  Hinweis wird wie jeder Hinweis vorgelesen (AP2). „Bezahlen“ bleibt bei
  leerem Tisch aktiv (nur so kann der Hinweis erscheigen). Design-Tokens in
  `lib/app_theme.dart` (`BilderbuchFarben.hinweisBanner/hinweisBannerText/
  hinweisBannerKreis`, `BilderbuchMasse.hinweisBanner*`, `hinweisWobble*`,
  `BilderbuchSchatten.hinweisBanner`, `BilderbuchSchrift.hinweisBanner`);
  Hinweis-Texte in `MarktTexte`. Keine neuen Abhängigkeiten. Tests: neu
  `test/mathe/fehlerzaehlung_test.dart` (5 Unit-Tests: gleiche Antwort
  zweimal → true/false und genau eine Meldung, zwei verschiedene → beide,
  neue Instanz leer, Werte statt Objektidentität, ohne Melder);
  `test/markt/runde_test.dart` (+6: leerer Tisch, dieselbe Summe dreimal,
  zwei Summen mit Rückkehr, Summe statt Stücke, Merkliste je Auftrag inkl.
  Abstieg nach drei verschiedenen Summen, Antwort-Blase);
  `test/markt/stand_screen_test.dart` (+6 Widget-Tests mit injiziertem
  `ProgressController` in Stufe 2: leerer Tisch → Banner statt
  Fehlerreaktion, 0 Versuche, `fehlerInFolge` 0, automatisches Ausblenden;
  neue Eingabe beendet das Banner; dieselbe Summe 3× → 1 Fehler, Stufe 2
  bleibt; zwei Summen → 2 Fehler, Rückkehr zählt nicht; drei verschiedene
  Summen → Abstieg auf Stufe 1 wie bisher; Blase wiederholt → Banner ohne
  weiteren Fehler). Abnahme der Rolle Test:
  `test/abnahme/markt_mehrfach_tipps_test.dart` (AP1 K1–K4, vier
  Widget-Tests über die echte App-Wurzel – Kind in Stufe 2 über einen
  injizierten `ProgressController`, Home → Mathe-Markt → Zielbetrag von den
  Preisschildern → Geld hinlegen → „Bezahlen“ → Runde zu Ende → Sterne im
  Rundenende → „Fertig“ → Stufen-Pille auf dem Home; den Lernstand liest der
  Test zusätzlich als `fehlerInFolge`/`klasse`): K1 dreimal dieselbe falsche
  Summe → einmal die Tisch-Karten-Reaktion, zweimal das Banner „Schon
  probiert! Rechne noch mal.“, ein Fehler, Rundenende 2 Sterne (Quote 5/6),
  Home „Stufe 2“; K2 dreimal „Bezahlen“ bei leerem Tisch → nur das Banner
  „Leg erst Geld auf den Tisch!“ mit Glühbirnen-Icon, kein Versuch,
  Rundenende 3 Sterne, Home „Stufe 2“, der Knopf bleibt aktiv; K3 Summe+1 und
  Summe+2 → je einmal die Fehlerreaktion (2 Fehler), Rückkehr zu Summe+1 →
  nur das Banner, weiterhin 2 Fehler, Home „Stufe 2“; K4 drei verschiedene
  falsche Summen → dreimal die Fehlerreaktion, Rundenende 1 Stern (5/8),
  Home „Stufe 1“ – der Abstieg wie bisher. Sterne sind hier die
  Runden-Sterne (Quote gelöst/Versuche); die XP-Sterne auf dem Home sinken
  nie. Bildschirmfotos `ap1-*.png` in `build/abnahme-bilder/`. Auf den neuen
  Weg umgestellt (angepasst, nichts gelöscht): die zwei Markt-Tests in
  `test/vorlesen/vorlesen_test.dart` (leerer Tisch liest den Banner-Text
  `hinweisLeererTisch`, die Tisch-Karte schweigt; der Tisch-Karten-Hinweis
  wird mit einem falschen Betrag – 50-€-Schein – geprüft);
  `test/abnahme/ap37_ap5_lernstand_abnahme_test.dart` (AP5-11c zahlt für
  den Abstieg drei verschiedene falsche Beträge – Summe+1, +2, +3 – mit
  „Zurück“ dazwischen, weil dieselbe Summe seit Issue 86 nur einmal zählt)
  und `test/abnahme/ap37_ap2_vorlesen_abnahme_test.dart` (fünf Markt-Tests:
  bei leerem Tisch prüfen sie das vorgelesene Hinweis-Banner statt des
  Tisch-Karten-Hinweises; für den Tisch-Karten-Hinweis samt Vorlesen legen
  sie vorher ein falsches Stück hin, und die „andere falsche Summe“ nach dem
  Hinweis ist ein zweites Stück). Die Schatzsuche folgt derselben Regel seit
  AP2 (Eintrag oben).

- **AP2 – Eltern-Bereich hinter Erwachsenen-Sperre** (Issue #85; baut auf
  AP1 auf): Der lange Druck (0,5 s, `kLongPressTimeout`) auf den
  Lautsprecher-Knopf öffnet den Eltern-Bereich nicht mehr direkt, sondern
  den Sperren-Dialog aus AP1 (`lib/sperre/sperre_dialog.dart`) mit dem
  Hinweis „Bitte löse die Aufgabe, um die Eltern-Einstellungen zu öffnen.“;
  erst nach bestandener Rechenaufgabe (a × b aus 12–19) öffnet das
  Eltern-Sheet. Falsche Antwort, „Schließen“ (X), die Zurück-Taste und drei
  falsche Antworten lassen den Eltern-Bereich geschlossen – der Bildschirm
  dahinter bleibt unverändert. Die Sperre wird nicht gespeichert: Jeder
  Zugriff verlangt eine neue Aufgabe. Umgesetzt an der einen Stelle, durch
  die jeder Lautsprecher-Knopf der App führt: `showElternBereich`
  (`lib/ui/screens/parents/eltern_sheet.dart`) zeigt zuerst die Sperre und
  prüft danach `context.mounted`; die Shell (`home_shell.dart`: Home,
  Puzzeln, Stickerbuch) und die Mathe-Spiele (Schatzsuche, Mathe-Markt,
  Duell, Ligen über `lib/widgets/sound_settings.dart`) rufen sie unverändert
  auf – der kurze Tipp auf den Lautsprecher schaltet weiterhin nur den Ton.
  Der Lautsprecher-Knopf (`RunderKnopf.schlossHinweis` in `karte.dart`, von
  `Kopfleiste` und `WeltBuchKopfzeile` gesetzt) trägt als dezenter Hinweis
  ein 16-dp-Schloss mit 50 % Deckkraft in der Ecke oben rechts (Tokens
  `BilderbuchMasse.kopfSchloss/kopfSchlossRand/kopfSchlossDeckkraft`;
  Symbol `Icons.lock_outline_rounded`: das Outline-Schloss des Sperren-Dialogs
  in der Rund-Variante; bewusst weder `Icons.lock`/`Icons.lock_rounded` – die
  Schlösser gesperrter Slots im Stickerbuch – noch `Icons.lock_outline`, das
  gezählte Schloss des Dialogs) – reine Deko: ohne Semantik, Tipps fallen auf den
  Knopf durch. Der Dialog
  läuft unter dem Routennamen `erwachsenensperre` (Navigations-Breadcrumb
  push/pop vor `elternbereich`). Keine neuen Abhängigkeiten. Tests: neu
  `test/ui/eltern_sperre_test.dart` (8 Tests: Kriterium 4 langer Druck →
  Sperre statt Sheet, Kriterium 5 bestanden → Sheet und nach Schließen neue
  Aufgabe, Kriterium 6 falsche Antwort/X/drei falsche/Zurück-Taste lassen
  das Sheet zu, kurzer Tipp schaltet nur den Ton, Schloss-Hinweis mit Maßen
  und Semantik, Stickerbuch- und Puzzle-Bereich, Schatzsuche über
  `showSoundSettings`); auf den neuen Weg umgestellt:
  `test/sound_settings_test.dart`, `test/ui/eltern_bereich_test.dart`,
  `test/ui/eltern_rechen_start_test.dart`, `test/ui/sticker_welt_app_test.dart`,
  `test/welten/eltern_weltwechsel_ap4_test.dart` (jeweils langer Druck →
  Sperre lösen → bisherige Erwartungen unverändert) und
  `test/fehlerberichte/navigations_breadcrumbs_test.dart` (Verlauf enthält
  push/pop `erwachsenensperre` vor `elternbereich`). Der Helfer
  `test/helfer/sperre_helfer.dart` scrollt Tasten und „Bestätigen“ vorher in
  den sichtbaren Bereich (quer 960×600 reicht der Dialoginhalt nicht auf den
  Schirm). Pixel-Goldens in `test/golden/goldens/duell_rundenverlust_*.png`
  neu erzeugt (nur mit `GOLDENS=1` geprüft), weil der Lautsprecher des
  Duell-Screens jetzt das Schloss trägt; die Goldens unter
  `test/abnahme/goldens/` gehören der Rolle Test.
- **AP1 – „Nochmal von vorn“ hinter Erwachsenen-Sperre** (Issue #85; AP2 –
  Eltern-Bereich hinter derselben Sperre – siehe den Eintrag darüber): Ein
  Tipp auf „Nochmal von vorn“ in der
  Feier zum vollen Stickerbuch löscht nichts mehr, sondern öffnet den
  modalen Sperren-Dialog (`lib/sperre/sperre_dialog.dart`,
  `zeigeErwachsenenSperre`): „Nur für Erwachsene“ mit einer Rechenaufgabe
  „a × b“ (beide Faktoren zufällig und verschieden aus 12–19, immer
  dreistelliges Produkt 156–342), Ziffernblock 0–9 mit Löschen, Anzeige der
  getippten Zahl und „Bestätigen“ (ohne Eingabe ausgegraut). Richtige Antwort
  schließt den Dialog und der bisherige Ablauf läuft unverändert weiter
  (`ProgressController.resetAll()` und Feier schließen); falsche Antwort
  schüttelt das Anzeigefeld einmal (250 ms), meldet „Das stimmt nicht. Neue
  Aufgabe – noch 2/1 Versuch(e).“ und stellt eine neue Aufgabe; nach drei
  falschen Antworten, „Schließen“ (X) oder der Zurück-Taste schließt der
  Dialog ohne Aktion – Sticker, XP, Münzen, Liga, Urkunden und Lernstand
  bleiben unverändert, die Feier steht weiter und der Knopf ist wieder frei.
  Die Sperre wird nicht gespeichert: Jeder Zugriff verlangt eine neue
  Aufgabe. Die Logik ist reines Dart (`sperre_logik.dart`: höchstens drei
  Ziffern, führende 0 wird nicht angenommen, Fehlversuche 0–3), die Aufgaben
  `sperre_aufgabe.dart` (Textformat exakt „a × b“ mit U+00D7 und je einem
  Leerzeichen). Feste Keys für die Abnahme: `sperre_dialog`, `sperre_aufgabe`,
  `sperre_antwort`, `sperre_ziffer_0` … `sperre_ziffer_9`, `sperre_zurueck`,
  `sperre_bestatigen`, `sperre_schliessen`. Design-Tokens in
  `lib/app_theme.dart` (`BilderbuchRadien.sperreDialog/sperreKarte`,
  `BilderbuchMasse.sperre*`, `BilderbuchSchrift.sperre*`); der Dialog ist
  höchstens 400 dp breit, scrollbar (passt damit auch quer) und folgt mit
  48/56/72 dp seinen eigenen, kleineren Maßen statt der 72-dp-Konvention der
  Kinder-Screens. Die Route heißt `erwachsenensperre`
  (`WeltNeutraleRouten`, Navigations-Breadcrumb, `docs/fehlerberichte.md`).
  Keine neuen Abhängigkeiten. Tests: `test/sperre/sperre_aufgabe_test.dart`,
  `test/sperre/sperre_logik_test.dart`, `test/sperre/sperre_dialog_test.dart`
  (Keys, richtig/falsch/abgebrochen, X, Zurück-Taste, Barriere, Eingabe,
  Maße hoch und quer) und `test/helfer/sperre_helfer.dart`; umgestellt bzw.
  ergänzt um die Sperre: `test/home_shell_test.dart` (Tipp öffnet die Sperre
  und ändert nichts, erst nach bestandener Sperre wird zurückgesetzt; falsche
  Antwort, X und drei falsche Antworten lassen den Fortschritt unverändert)
  und `test/progress/progress_persistence_app_test.dart` (AP1-3, Reset im
  Speicher und in SQLite erst nach bestandener Sperre). Abnahmetests (Rolle
  Test): neu `test/abnahme/ap85_ap1_sperre_nochmal_von_vorn_abnahme_test.dart`
  (3 Tests für die Kriterien 1–3: Tipp löscht nichts und öffnet die Sperre;
  erst nach bestandener Aufgabe ist alles zurückgesetzt – in der Datei und
  nach Neustart; falsche Antwort, X und drei falsche Antworten ändern nichts,
  Feier und volles Buch bleiben); vier bestehende Abnahmetests
  (`test/abnahme/stickerbuch_regression_abnahme_test.dart`,
  `ap37_ap1_fortschritt_persistenz_abnahme_test.dart`,
  `ap38_ap2_prinzessinnen_welt_abnahme_test.dart`,
  `ap38_ap3_fahrzeug_welt_abnahme_test.dart`) führen jetzt durch die Sperre:
  Der Tipp öffnet den Sperren-Dialog, Feier, Slots und Datei bleiben
  unverändert, nach gelöster Aufgabe laufen die bisherigen Erwartungen
  (Reset, Neustart) weiter.
- **AP1 – Release ohne Signierschlüssel bauen und signiert ausliefern**
  (Issue #84): `android/app/build.gradle.kts` – der `release`-Build-Typ
  hat keine `signingConfig` mehr (die Zeile `signingConfig =
  signingConfigs.getByName("debug")` samt TODO-Kommentar ist entfernt, der
  `debug`-Typ bleibt unverändert), und der Bau-Haken für `apk/icon` übergibt
  `tool/apk_icon_zuerst.dart` weder `--sdk` noch `--java-home` noch
  `--user-home` mehr; sein Fallback-Muster nimmt AGPs eigenen Bau auch unter
  dem Namen `app-release-unsigned.apk`. Das Werkzeug signiert nicht mehr –
  der Debug-Schlüssel des Runners (`debug.keystore`, `apksigner sign`) ist aus
  ihm entfernt; es stellt nur die Icon-Einträge um und schreibt das Ergebnis
  unsigniert (ein vorhandener Signaturblock fällt weg), die Kommandozeile ist
  nur noch `[--pruefen] [--out <datei>] <apk>`. `tool/apk_zip.dart` kennt den
  Signaturzustand (`istUnsigniert`: kein APK Signing Block, keine
  `META-INF/*.SF|RSA|DSA|EC`); `pruefeApkArtefakt` und `tool/verify_apk.dart`
  melden ihn („Signatur: unsigniert – Signatur bei der Auslieferung“) statt
  eine fehlende Signatur als Fehler zu werten – die Bau-APK ist seit diesem
  Paket absichtlich unsigniert (ein noch signiertes älteres Bau-Artefakt
  besteht weiter und wird als Abweichung gemeldet). Keine Keystore-Datei im
  Repo, keine Gradle-Datei liest `SIGNIER_SCHLUESSEL`/`SIGNIER_PASSWORT`/
  `SIGNIER_ALIAS`; `.gitignore` schließt `*.jks`/`*.keystore`/`*.p12` aus.
  Kein Dart-Code unter `lib/` geändert, keine neuen Abhängigkeiten. Der
  Release-Bau mit dem exakten Registry-Befehl (Vorbau der Factory,
  `--target-platform android-arm64`) ist grün: Android Gradle Plugin nennt
  seinen unsignierten Bau `app-release-unsigned.apk` (unter
  `build/app/outputs/apk/release/`), Flutter kopiert ihn als `app-release.apk`
  nach `build/app/outputs/flutter-apk/` – der Artefaktpfad der Registry
  bleibt unverändert; der Bau-Haken hat die Icon-Einträge direkt hinter das
  Manifest gestellt. `dart run tool/verify_apk.dart` besteht am Artefakt
  (23,9 MB, nur arm64-v8a) mit „Signatur: unsigniert (kein APK Signing
  Block, keine META-INF-Signaturdateien)“. `flutter analyze` ohne Befunde.
  Tests: `test/apk_icon_zuerst_test.dart` (ohne die Signier-Tests; neu:
  Ergebnis unsigniert, Dateiablauf ohne Signierer, Kommandozeile wie der
  Haken sie aufruft, alte Optionen werden abgelehnt) und
  `test/apk_icon_pfad_contract_test.dart` (Signaturzustand, v1-
  Signaturdateien) grün, `test/testsuite_wachtest_test.dart`,
  `test/altbestand_entfernt_test.dart`, `test/fehlerberichte/` grün.
  Abnahmen (Rolle Test): neu `test/abnahme/signierung_test.dart` (AK1,
  reiner Dateitest ohne App-Start, Schlüssel oder APK: `release`-Block in
  `build.gradle.kts` per Klammermatching ohne `signingConfig`, nirgends die
  Debug-Signatur des Runners, keine `SIGNIER_*`-Zeichenketten in
  Gradle-Dateien unter `android/`, keine `*.jks`/`*.keystore`/`*.p12`/
  `key.properties` außerhalb von `build/`, `.dart_tool/`, `.git/`; die
  Erkennung ist selbst getestet) mit dem gemeinsamen Helfer
  `test/abnahme/gradle_text.dart` (Kommentar- und Klammerlesen für
  Kotlin-Gradle-Skripte). Angepasst, nicht überholt:
  `test/abnahme/ap38_build_reparatur_apk_icon_abnahme_test.dart`: Die
  Signier-Tests BR-1b/1c, BR-2a–c, BR-3a, BR-4a–d und BR-6a–e
  (Neu-Signieren mit dem Debug-Schlüssel des Runners, Optionen
  `--keystore`/`--sdk`/`--java-home`/`--user-home`) sind entfernt; BR-1a/1d/1e
  (Artefakt) und BR-4e (`verify_apk.dart`) gelten unverändert weiter, BR-5a
  hält den neuen Haken-Vertrag fest (übergibt nur Dart, Skript und APK,
  nimmt auch `app-release-unsigned.apk` auf, keine Signatur im Haken).
  AP10-24b in `test/abnahme/ap37_ap10_testsuite_abnahme_test.dart`: Die
  `gradleWhitelist` der Textprüfungen von `build.gradle.kts` führt ap38
  (wegen BR-5a) und `signierung_test.dart` gemeinsam. Ebenfalls grün:
  `ap37_build_reparatur_apk_icon_abnahme_test.dart`,
  `apk_icon_paket_abnahme_test.dart`, `lieferordner_abnahme_test.dart`.
  Die volle Suite (`flutter test`) lief in der Fabrik grün (Rolle Test); im
  Nachbesserungslauf (nur README) die vier Dateien `signierung_test.dart`,
  ap38, ap37 (AP10-23b/24b) und `testsuite_wachtest_test.dart` erneut grün
  (21 Tests), der einmalige Start der vollen Suite auf dem 2-Kern-Runner
  wurde nach 309 grünen Tests am Zeitlimit abgebrochen (der einzige
  gemeldete Fehler ist das Abschalten des Runners beim Abbruch, kein
  Testfehler) – die volle Suite prüft die Factory.
  Offen: Die Auslieferung wartet auf den Merge von PR #148 in
  software-factory (Registry `deploy.signieren` mit dem Schlüssel aus dem
  Environment `wizzydo`); der Fingerabdruck des `wizzydo`-Schlüssels kommt
  in die Registry, sobald der Owner ihn nennt; am Tablet steht die
  einmalige Neuinstallation an (AK5, Update-Ablauf erst mit dem zweiten
  Release prüfbar).
- **AP4 – Lieferordner entfernen, README und Abschluss** (Issue #44, Teil 4
  von 4): Vor dem Entfernen hat die Entwicklung jede der 35 Zieldateien per
  Bytevergleich (`diff -rs`) gegen ihre Vorlage geprüft – 15/15 Icon-PNGs,
  15/15 Motive und 5/5 Münzen identisch, keine Abweichung. Neu die
  Prüfsummenliste `test/bild_pruefwerte.json` (Annahme A1 der Spezifikation):
  `dateien` als Zielpfad → SHA-256 für die 35 übernommenen Dateien und die
  vier unveränderten Scheine (`schein_5/10/20/1000.png` mit den Werten von
  vor AP3); Form und Werte stimmen mit dem, was die Abnahmetests
  `icon_`, `motive_` und `muenzen_abnahme_test` lesen. Der Lieferordner
  `design/` ist damit komplett aus dem Repo; `pubspec.yaml` bindet ihn nie
  ein (Asset-Liste unverändert: `assets/motives/`, `assets/stickers/`,
  `assets/audio/`, `assets/ui/`). Neuer Wachtest
  `test/bild_pruefwerte_test.dart` (3 Tests): erwarteter Bestand – Icon-PNGs
  jedes `mipmap-*`-Ordners, `motive_01` … `motive_15`, fünf Münzen, vier
  Scheine –, jeder Eintrag ein SHA-256 einer vorhandenen PNG mit genau
  dieser Prüfsumme, Lieferordner existiert nicht; `pubspec.yaml` liest er
  absichtlich nicht als Text (AP10-24b). `test/icon_assets_test.dart` prüft
  die 15 Icon-PNGs nach dem Entfernen gegen die Liste statt den Test zu
  überspringen. Keine neuen Abhängigkeiten (`crypto` war seit AP1
  dev_dependency), kein Code unter `lib/` geändert. README: Verweise auf den
  Lieferordner entfernt, Abschnitt „Assets und Launcher-Icon“ und
  Projektstruktur nennen die Prüfsummenliste; die „Offen (AP4)“-Hinweise der
  Einträge AP1, AP2b und AP3 sind auf erledigt umgestellt. Läufe: `flutter
  analyze` ohne Befunde; gezielt grün `test/bild_pruefwerte_test.dart`,
  `test/icon_assets_test.dart` (3 + 14),
  `test/abnahme/icon_abnahme_test.dart` + `test/abnahme/muenzen_abnahme_test.dart`
  (18), `test/abnahme/motive_abnahme_test.dart` (7),
  `test/testsuite_wachtest_test.dart` + `test/assets_test.dart` +
  `test/altbestand_entfernt_test.dart` + `test/apk_icon_pfad_contract_test.dart`
  (37); die volle Suite lief am Ende über alle 137 Testdateien grün (wegen
  der 10-min-Grenze je Befehl in neun Teilen: außerhalb `test/abnahme/`
  992 Tests, 2 übersprungen – die opt-in-Werkzeuge in `test/tool/`;
  `test/abnahme/` 379 Tests). Nachbessern zu PR #82 (17.12., kein Befund in
  der App): `flutter analyze` ohne Befunde; die Abnahme-Suite ist in den
  gefahrenen Teilen grün (25 der 49 Testdateien mit 261 Tests, keine Fehler,
  davon die vier neuen aus `lieferordner_abnahme_test.dart`), läuft auf dem
  2-Kern-Runner aber eine Datei nach der anderen (23 Minuten für diese
  25 Dateien, hochgerechnet rund 45 Minuten) – der Factory-Schritt
  `flutter test test/abnahme` war im Testlauf nicht gestartet worden; der
  Hinweis zur Laufzeit steht im Abschnitt „Hinweis zu den Tests“. Zweites
  Nachbessern zu PR #82 (18.12., kein Befund in der App): `main` mit der
  Build-Reparatur 3 war in den Branch gemergt, der einzige Konflikt stand in
  dieser Änderungsliste (AP4-Eintrag gegen den Eintrag der Build-Reparatur 3;
  beide bleiben, dieser oben). Am gemergten Stand: `flutter analyze` ohne
  Befunde; `flutter test` über alle 138 Testdateien grün (991 Tests außerhalb
  `test/abnahme/`, 371 darin; 15 übersprungen – vor allem Tests, die das
  Release-APK voraussetzen, das `flutter test` nicht baut, und die
  opt-in-Werkzeuge in `test/tool/`), in neun Teilen gefahren, je drei davon
  parallel gestartet.
  Damit sind AP1–AP4 von Issue #44 umgesetzt.
- **Build-Reparatur 3 – Deploy-Prüfung `apk/icon`: Icon-Einträge direkt hinter
  das Manifest statt an den Anfang**: Der Deployment-Lauf vom 17.12.
  (nach PR #79) war im Bau grün (der Haken stellte die Icon-Einträge an
  Position 0/1) und scheiterte dennoch an „Prüfung apk/icon – FEHLER:
  Icon-Datei res/mipmap-anydpi-v26/ic_launcher.xml fehlt im Paket“. Damit ist
  die Annahme der Reparaturen vom 14./15.12. widerlegt („die Werksprüfung
  liest nur einen Anfangsteil der Liste“). Befund: Die Werksprüfung ist ein
  Shell-Skript mit `set -o pipefail` und sucht den Icon-Pfad aus dem
  aapt2-Badging mit `unzip -l | grep -q`. `grep -q` beendet die Pipe nach dem
  Treffer; liegt das Icon nicht im letzten 4-KB-Block der `unzip -l`-Liste
  (stdio schreibt in 4-KB-Blöcken), stirbt `unzip` unter Last beim Schreiben
  des Rests an SIGPIPE (Exit 141) und die Pipe gilt als gescheitert. Das passt
  zu allen Läufen: bestanden nur v1.4.0-1 (Icon im letzten Block, ~17 Einträge
  vor dem Ende); rot 12.12. (Position 150/168) und 14.12. (140/158, jeweils
  dritter von vier Blöcken) und 17.12. (Position 0/1, erster Block). Messung
  am unbelasteten Läufer: `unzip -l` schreibt die ganze Liste (11,3 KB) in
  einem Chunk, bevor `grep` reagiert – dort besteht die Pipe 40/40 auch mit
  dem Icon vorn; der Deployment-Lauf lief aber 2,8-mal langsamer als ein
  unbelasteter. Maßnahme: `tool/apk_icon_zuerst.dart` (Dateiname historisch)
  löst jetzt nur die beiden Icon-XMLs heraus und setzt sie direkt hinter
  `AndroidManifest.xml` – wie Android Gradle Plugin sie packt, nur ohne die
  davor einsortierten Sentry-Drawables: `ic_launcher.xml` landet bei rund
  9,7 KB der Liste, hinter ihm folgen nur `res/` und `resources.arsc`
  (rund 1,5 KB, egal wie die Assets wachsen) – im letzten Block und weit vom
  Anfang. `iconsStehenNachAnker` ersetzt `iconStehtVorn`,
  `bringIconsNachAnker` ersetzt `bringIconNachVorn`; `tool/verify_apk.dart`
  verlangt die neue Position („Icon-Einträge direkt hinter dem Manifest“).
  Der Bau-Haken in `android/app/build.gradle.kts` ist unverändert (nur
  Kommentar). Tests: `test/apk_icon_zuerst_test.dart` auf die neue
  Reihenfolge umgestellt (27 Unit-Tests grün), `apk_icon_pfad_contract_test`
  und `testsuite_wachtest_test` grün. Der Abnahmetest
  `test/abnahme/ap38_build_reparatur_apk_icon_abnahme_test.dart` prüft seit
  der Anpassung durch die Rolle Test die neue Position (BR-1a–1e am
  vorgebauten Release-APK: Icon-Einträge direkt hinter `AndroidManifest.xml`,
  dahinter nur `res/` und `resources.arsc`, Einträge intakt, Signatur und
  Ausrichtung gültig, `tool/verify_apk.dart` Exit 0; BR-2c lehnt das alte
  Layout „Icon ganz vorn“ ab und stellt es mit dem Werkzeug um);
  `ap37_ap10_testsuite_abnahme_test.dart` (AP10-24b) bleibt unverändert
  grün, `flutter analyze` ohne Befund. Verifiziert: Der Bau der Factory mit
  dem exakten Registry-Befehl bestand `apk/minsdk` und `apk/icon` mit dem
  neuen Layout; am gemergten Stand (mit AP3 Münzen) lokal mit dem
  Registry-Befehl gebaut – 146 Einträge, Icon an Position 124/125 direkt
  hinter dem Manifest, 23,9 MB, `dart run tool/apk_icon_zuerst.dart
  --pruefen` und `dart run tool/verify_apk.dart` grün. Der Deployment-Lauf
  bestätigt es endgültig. Keine neuen Abhängigkeiten.
- **AP3 – Münzen übernehmen, Scheine unverändert** (Issue #44, Teil 3 von 4;
  die Bilder sind seit dem 26.12.2026 durch eigenes Spielgeld ersetzt):
  Die fünf Euro-Münzen `assets/ui/muenze_c10.png`, `muenze_c20.png`,
  `muenze_c50.png`, `muenze_e1.png` und `muenze_e2.png` sind jetzt die vom
  Owner freigegebenen realistischen Münzen aus der Owner-Lieferung zu
  Issue #44 – bytegleich kopiert (`cmp`, 5/5 identisch;
  SHA-256 `c6e154e8…`, `b924d60f…`, `9e219712…`, `d64ecad6…`, `56fe4737…`),
  gleiche Namen und Pixelmaße wie zuvor (345/384/415/399/438 px, quadratisch,
  8 Bit RGBA), nicht gezeichnet, skaliert oder neu kodiert. Die Geldscheine
  `schein_5/10/20/1000.png` sind bytegleich unverändert (SHA-256
  `22dd5991…`, `3dbc0653…`, `bd5a8233…`, `328757cf…`). Neu ist die zentrale
  Münz-Größenregel `lib/ui/muenz_groesse.dart` (Issue-44-Entwurf): `Muenzwert`
  c10/c20/c50/e1/e2, die Tabelle `muenzBild` (Asset-Pfad + Pixelbreite aus den
  PNG-IHDR-Headern) und `muenzGroesse(w, basis)` – linear in der Pixelbreite,
  die größte Münze (2 €) erhält die Basisgröße. Die Renderstellen beziehen
  ihre Münzgröße ausschließlich daraus: `EuroGeld.muenzGroesseFuer` statt des
  bisherigen Pauschal-Faktors 1,1 (`BilderbuchMasse.muenze2Faktor` ist
  entfallen), im Geld-Schlitten 2 € 110 / 1 € ≈ 100 dp und auf der Tisch-Karte
  2 € 88 / 1 € ≈ 80 dp wie im Entwurf 06 (die Tokens `schlittenMuenze` und
  `tischMuenze` benennen jetzt die größte Münze); `GeldReiheMass.muenzBasis`
  und `TischGeldLayout.muenzBasis` entsprechen dem. Neu `EuroMuenze`
  (`geld_stueck.dart`): eine der fünf Münzen rund mit Schatten, als
  `EuroMuenze.nachRegel(w, basis:)` in der Größe der Regel – so stehen alle
  fünf Münzen zueinander im echten Größenverhältnis (10 Cent 86,6 · 20 Cent
  96,3 · 50 Cent 104,1 · 1 € 100,2 · 2 € 110 dp bei Basis 110); die Kasse des
  Markts führt weiter nur 1 € und 2 € als Münzen (Spiellogik unverändert).
  Neue Tests: `test/ui/muenz_groesse_test.dart` (16 Tests: eingetragene
  Pixelbreite == IHDR je Datei, Regel linear, größte = Basis, kleinste ≥ 48 dp,
  2 €/1 € ≈ 25,75/23,25 mm, `EuroGeld`-Zuordnung; am Bildschirm in beiden
  Zielgrößen die fünf Münzen, Geld-Schlitten und Tisch-Karte im
  Pixelverhältnis, Scheine nach wie vor 1,81 : 1; schreibt die Bildschirmfotos
  `build/abnahme-bilder/ap3-muenzen-verhaeltnis-*.png` und
  `ap3-muenzen-tisch-*.png`). Keine neuen Abhängigkeiten. Läufe: `flutter
  analyze` ohne Befunde; `flutter test test/ui` (240 Tests, darin
  `muenz_groesse_test`, `geld_schlitten_test`, `theme_bilderbuch_test`),
  `test/markt test/assets_test.dart`,
  `test/abnahme/ap37_ap9_markt_klasse4_abnahme_test.dart`,
  `test/abnahme/n11_markt_abnahme_test.dart` grün;
  `test/abnahme/ap6_mathe_markt_abnahme_test.dart` grün (14 Tests): Die
  ehemalige Sichtbarkeits-Heuristik in `pruefeEuroGeld` (12 Ring-Punkte bei
  0,84 des Münzradius gegen den Holztisch) war auf die alte gemalte Münze
  geeicht und ist ersetzt durch einen Vergleich des Bildschirms gegen die
  gelieferte PNG (Mitte, 8 innere und 12 Ring-Punkte innerhalb der opaken
  Scheibe, Median-Abweichung ≤ 18; Hintergrund muss ≥ 30 abweichen); die
  Goldens `goldens/ap6_mathe_markt_600x960.png` und `_800x1280.png` liegen
  mit den neuen Münzen neu ab (Scheine unverändert). AP10-24a in
  `ap37_ap10_testsuite_abnahme_test.dart` bleibt unverändert und grün (AP6-3
  ist weiter die einzige Golden-Testdatei des Screens „markt“). **Erledigt
  (AP4):** Prüfsummenliste `test/bild_pruefwerte.json` angelegt, Lieferordner
  entfernt – siehe den AP4-Eintrag oben.
- **AP4 – Breadcrumbs für Navigation und Fehler** (Spezifikation
  „Fehlerberichte an Sentry“): Jeder Routenwechsel und jeder gemeldete Fehler
  hinterlässt jetzt einen Breadcrumb – ohne Texte oder Eingaben aus der
  Oberfläche. Der Fehlerkanal `lib/fehlerberichte/fehler_kanal.dart` bekommt
  die Methode `fuegeBreadcrumbHinzu` (produktiv `Sentry.addBreadcrumb`, ohne
  aktives SDK wirkungslos) und den eigenen Datentyp `FehlerBreadcrumb`
  (Kategorie `navigation`/`error`, Art `push`/`pop`/`replace`/`remove`/`fehler`,
  Name = weltneutraler Routenname bzw. nur die Fehlerart `runtimeType` – nie
  Argumente, Fehlertexte oder Eingaben). Zwei Quellen, mehr nicht: der neue
  `NavigationsBreadcrumbObserver` (`navigations_breadcrumbs.dart`, eigener
  Observer statt `SentryNavigatorObserver`) hängt am Wurzel-Navigator der
  `MaterialApp` und zeichnet Öffnen, Schließen, Ersetzen und Entfernen
  benannter Routen auf (`schatzsuche`, `markt`, `duell`, `ligen`,
  `elternbereich`; unbenannte Routen und der Start bekommen keinen Eintrag);
  `meldeGefangenenFehler` legt vor jeder Meldung einen Fehler-Breadcrumb ab,
  damit er im selben Bericht landet (gilt auch für alle injizierten
  `fehlerMelder` und die `Fehlermeldebremse`). Alle automatischen
  Breadcrumb-Quellen des SDK bleiben aus, die Allow-Liste `breadcrumbAllowListe`
  lässt nur `navigation`/`error` durch. Tests:
  `test/fehlerberichte/navigations_breadcrumbs_test.dart` (Kriterium 7 über den
  Fake-Kanal: Einträge mit Art und Routenname ohne Argumente, unbenannte Route
  ohne Eintrag, Fehler-Breadcrumb vor der Meldung, sichtbarer Text in keinem
  Eintrag, SDK-Abbildung samt Allow-Liste, echte App-Wurzel mit Schatzsuche und
  Eltern-Blatt), 9 Tests, kein Netzwerk, Sentry bleibt inaktiv. Keine neuen
  Abhängigkeiten, keine sichtbare Änderung. Abnahmetest zu Kriterium 7 schreibt
  die Rolle Test.
- **AP3 – Bewusst abgefangene Fehler an Sentry melden** (Spezifikation
  „Fehlerberichte an Sentry“): Jede try/catch- und `on …`-Stelle, die einen
  Fehler bewusst abfängt und weiterläuft, meldet ihn jetzt mit Fehler und
  Stacktrace – über den neuen Fehlerkanal `lib/fehlerberichte/fehler_kanal.dart`
  (Schnittstelle `Fehlerkanal`; produktiv `SentryFehlerkanal` →
  `Sentry.captureException`, nur bei aktivem SDK, ohne Schlüssel wirkungslos;
  für Tests tauschbar). `lib/fehlerberichte/fehler_melder.dart` bündelt den
  Einstieg `meldeGefangenenFehler`, `FehlerMitKontext` (nur technischer
  Kontext wie Vorgang oder Asset-Pfad) und die `Fehlermeldebremse` (Muster des
  Vorlesers: je Quelle eine Meldung, höchstens `hoechstzahl` insgesamt – ein
  Gerät, das bei jedem Ton oder jedem Motiv scheitert, flutet die Berichte
  nicht). Neu gemeldet werden die bisher stillen Stellen: Audio-Backend
  `audioplayers_backend.dart` (7 Vorgänge), Ton-Einstellungen
  `audio_preset_store.dart` (4, injizierbarer `fehlerMelder`), Motiv-Vorladen
  `motive_cache.dart` und Motiv-Laden mit Malerei-Fallback
  `puzzle_game.dart`, Schließen der beschädigten Fortschritts-Datenbank
  `drift_progress_store.dart`, der native Bereiniger in `app_start.dart` und
  der Alt-Datei-Store `ui/sticker/sticker_welt.dart` (Fehler vor der Meldung
  von Welt-/Geschlechtsbegriffen bereinigt); die bereits meldenden Stellen
  (Welt-Wahl, Fortschritt, Vorlesen, Welt-Zustand) laufen jetzt ebenfalls über
  den Kanal (`standardFortschrittsFehlerMelder` ist ein Delegat). Zwei
  bewusste Verzichte tragen im Code `// kein-fehlerbericht: <Grund>`: das
  Fehlen des nativen Kanals außerhalb von Android und das Scheitern der
  Sentry-Initialisierung selbst (SDK nicht aktiv). Das Inventar aller 35
  Stellen steht in `docs/fehlerberichte.md`; der Wachtest
  `test/fehlerberichte/catch_stellen_test.dart` prüft jeden catch/on-Block
  unter `lib/` (melden oder kennzeichnen) und die Vollständigkeit des Inventars.
  Tests: `test/fehlerberichte/fehler_melder_test.dart` (Kriterium 6: Fehler und
  Stacktrace über den Fake-Kanal `test/helfer/aufzeichnender_fehlerkanal.dart`
  an echten Fangstellen – Puzzle-Fallback lädt die Runde weiter, Audio-Backend
  läuft weiter, Vorladen schlägt nicht durch, Fortschritts-Lesen fällt auf leer
  zurück, Ton-Einstellungen auf den Standard; Bremse), 14 Tests, kein Netzwerk,
  Sentry bleibt inaktiv. Keine neuen Abhängigkeiten, keine sichtbare Änderung.
  Navigations-Breadcrumbs und Fehler-Breadcrumb vor jeder Meldung: seit AP4
  umgesetzt. Abnahmetest zu Kriterium 6 schreibt die Rolle Test.
- **AP2 – INTERNET-Berechtigung für Fehlerberichte** (Spezifikation
  „Fehlerberichte an Sentry“): `android/app/src/main/AndroidManifest.xml`
  deklariert jetzt `android.permission.INTERNET` – die vom Owner freigegebene
  Berechtigung, damit das Release-APK Fehlerberichte senden kann. Vorher war
  das Quell-Manifest berechtigungsfrei; es kommt keine weitere Deklaration
  hinzu (einzige `uses-permission`, keine eigene `<permission>`, keine
  `uses-permission-sdk-*`). Die App braucht das Netz nur für die
  Fehlerberichte (nur technische Daten); ohne Netz läuft sie unverändert
  weiter. Neu `test/fehlerberichte/manifest_berechtigungen_test.dart`
  (Quell-Manifest: genau INTERNET, ein sauberes Element, übrige Angaben
  unverändert; die Auswertung blendet Kommentar-Texte aus). Der Unit-Test
  mit der alten Offline-Regel (`test/audio_assets_test.dart`) prüft jetzt
  den neuen Vertrag „genau INTERNET“ (die frühere Offline-Regel in
  `test/icon_assets_test.dart` ist mit deren Neufassung für Issue #44 auf
  `main` entfallen). Release-APK am Artefakt (Registry-Befehl, nach dem Merge von
  `main` Version 1.5.0, 25,9 MB; aapt2-Badging über `dart run
  tool/verify_apk.dart`): `android.permission.INTERNET` und die app-interne
  `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` von AndroidX – keine weitere
  Berechtigung (Kriterium 5; die Berechtigung hat der Owner freigegeben).
  Neu ist `test/abnahme/fehlerberichte_ap2_manifest_abnahme_test.dart`
  (Kriterium 4 am Quell-Manifest, Gegenprobe der Berechtigungsliste am
  Release-APK per aapt2); die Abnahmetests `test/abnahme/icon_abnahme_test.dart`
  und `test/abnahme/sound_abnahme_test.dart` prüfen jetzt ebenfalls „als
  einzige Berechtigung INTERNET“ statt der alten Offline-Regel „keine
  INTERNET-Permission“.
- **AP2b – Puzzle-Motive im Test-Modus laden, Goldens neu erzeugt** (Issue #44,
  Teil 2 des Pakets AP2): Unter `flutter test` zeigt das Puzzle jetzt die
  echten Motiv-PNGs statt der Malerei – `MotiveAssets.load` lädt sie im
  Test-Modus synchron: `lib/screens/puzzle/motive_png.dart` entpackt das PNG
  in Dart (`dart:io`-zlib, Zeilen-Filter Sub/Up/Average/Paeth, Farbtypen
  Grau/RGB/Palette/Grau+Alpha/RGBA zu 8 Bit, unverflochten) und rastert die
  Pixel pixelgenau über einen `Picture` (je Zeile ein 1-px-Balken mit
  Farbstopps an den Pixelgrenzen, `toImageSync`), weil die Engine-Dekodierung
  unter Fake-Async nie anspringt und `decodeImageFromPixelsSync` im
  Skia-Gerät der Test-Umgebung nicht implementiert ist. Die Bilder hält der
  Test-Modus je Asset vor (aktuelles, voriges, nächstes; der Geräte-Cache
  bleibt unberührt, `debugUseRealDecode` erzwingt weiter den echten Pfad);
  scheitert das Laden, fällt die Runde wie auf dem Gerät auf die Malerei
  zurück. Die Goldens `test/abnahme/goldens/ap2_puzzle_600x960.png` und
  `ap2_puzzle_800x1280.png` werden mit `flutter test --dart-define=GOLDENS=1
  --update-goldens test/abnahme/ap2_puzzle_abnahme_test.dart` neu erzeugt (in
  drei Läufen pixelgleich, SHA-256 `835a81a5aa175315203c711f3d70011893282245bfcf225de96032827f02de1a`
  bzw. `fbf9c98b8ee241cf7eac134af54b40a0fe1cdee37e704410035c55715613e56c`; die
  Belohnungs-Goldens `ap2_puzzle_geschafft_*.png` zeigen kein Motiv und bleiben
  bytegleich, `1f29f33e…` bzw. `db63fdb2…`). **Erledigt:** Beide Goldens liegen
  seit dem 16.12. im Branch – abgelegt von der Rolle Test, weil die Factory
  Änderungen der Entwicklung unter `test/abnahme/` nach jedem Lauf verwirft;
  mit ihnen ist `test/abnahme/motive_abnahme_test.dart` 7/7 grün
  („Referenzbilder“ misst ≤ 1,4 bzw. ≤ 6,1 bei Grenze 12; die alte Malerei
  aus PR #27 lag bei rund 50) und
  `flutter test --dart-define=GOLDENS=1 test/abnahme/ap2_puzzle_abnahme_test.dart`
  14/14. `MotiveArt` ist nur noch Not-Fallback; der Generator
  `test/tool/generate_assets_test.dart` schreibt nur noch die Sticker (er
  hätte die Owner-Bilder überschrieben), der Kontaktbogen nimmt die Motive
  aus den PNGs – gerastert über `rastereRgba`, weil
  `decodeImageFromPixelsSync` auf Skia (Test-Umgebung) nicht implementiert
  ist. Neue Tests: `test/motive_png_test.dart` (Dekoder und Rasterung
  gegen die Engine-Dekodierung, alle Filter und Farbtypen, Fehlerfälle) und
  `test/motive_test_modus_test.dart` (echtes PNG ohne `runAsync`, Fallback,
  Geräte-Cache unberührt). Ein Motiv kostet im Test-Modus rund 0,8 s je
  Test-Datei und Motiv. Keine neuen Abhängigkeiten. **Erledigt (AP3/AP4):**
  Münzen, Prüfsummenliste `test/bild_pruefwerte.json`, Lieferordner entfernt –
  siehe die AP3- und AP4-Einträge oben.
- **AP2a – Puzzle-Motive bytegleich übernehmen** (Issue #44, Teil 1 von 2
  des Pakets AP2): Die 15 Puzzle-Motive `assets/motives/motive_01.png` …
  `motive_15.png` sind jetzt die vom Owner freigegebenen Bilder aus der
  Owner-Lieferung zu Issue #44 – bytegleich kopiert (`cmp`, 15/15
  identisch), gleiche Namen, gleiche Pixelgröße 1024 × 1024 (8 Bit RGBA); nicht
  gezeichnet, skaliert oder neu kodiert. Auf dem Gerät lädt das Puzzle die
  neuen Bilder über den bestehenden Dekodier-Pfad (`MotiveAssets.load`), die
  Dateien sind nur größer (261–537 KB statt 62–87 KB); das Größenbudget je
  Motiv-Datei in `test/assets_test.dart` liegt deshalb bei 1 MB, das
  Gesamt-Budget der Assets (20 MB) bleibt unverändert. Der Test-Modus und die
  Goldens folgten in AP2b (siehe oben).
- **AP1 – App-Symbol ersetzen (klassisch und adaptiv)** (Issue #44, Teil 1
  von 4): Die 15 Launcher-Icon-PNGs unter
  `android/app/src/main/res/mipmap-*/` (`ic_launcher.png`,
  `ic_launcher_round.png`, `ic_launcher_foreground.png` je Dichte mdpi–xxxhdpi)
  sind jetzt die vom Owner freigegebenen Wizzy-Bilder aus der
  Owner-Lieferung zu Issue #44 – bytegleich kopiert (15/15 per Bytevergleich
  geprüft, nicht gezeichnet, skaliert oder neu kodiert). Das Adaptive Icon
  (`mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_round.xml`) nutzt als
  Hintergrund die Farbressource `ic_launcher_background` = `#3A2490` in
  `values/colors.xml` (statt des früheren Türkis-/Himmelblau-Gradient-
  Drawables, das entfernt wurde) und bindet den Vordergrund per `inset` von
  18 dp je Seite ein: Das gelieferte Vordergrund-Bild ist vollflächig (108 dp),
  Wizzy reicht darin von rund 25 dp bis 99 dp also über die sichtbaren 72 dp
  hinaus; mit dem inset wird es auf 72/108 verkleinert, sodass Wizzy bei jeder
  Launcher-Maske komplett in der sicheren Zone (⌀ 66 dp) liegt und der Bildrand
  genau an der Maskenkante endet. Das PNG selbst bleibt unverändert. Der
  frühere Icon-Generator `tool/generate_icon_pngs.dart` ist entfernt (die
  Icon-PNGs sind keine App-Malerei mehr); die Candy-Maler in
  `lib/art/icon_art.dart` haben keine Verwendung mehr und bleiben nur, bis der
  alte Abnahmetest `test/abnahme/icon_abnahme_test.dart` umgeschrieben ist.
  `lib/art/icon_art.dart` hält die Android-Maße, die sichere Zone und das
  inset als Konstanten. `tool/apk_zip.dart` fordert vom APK nicht mehr
  `res/drawable/ic_launcher_background.xml` (die Farbe steckt in
  `resources.arsc`). `test/icon_assets_test.dart` ist auf das neue
  Symbol umgestellt (Pixelmaße je Dichte, Bytegleichheit mit der Vorlage,
  Farbressource, inset auf allen vier Seiten, Hutspitze und Füße nach dem
  inset innerhalb des 66-dp-Kreises, exakter res/-Bestand). **Erledigt
  (AP3/AP4):** Münzen, Prüfsummenliste, Lieferordner entfernt – siehe die
  AP3- und AP4-Einträge oben.
- **Build-Reparatur 2 – Haken `apk/icon` scheitert laut statt stumm** (Issue
  #38): Nach dem Merge von PR #72 war der Deployment-Lauf vom 14.12. im Bau
  grün, die Prüfung `apk/icon` aber erneut rot – ohne Diagnose, weil
  `flutter build` Gradle mit `-q` aufruft und der Haken in
  `android/app/build.gradle.kts` seine Meldungen nur auf lifecycle-/warn-Stufe
  ausgegeben hat (unter `-q` unsichtbar) und bei jedem Fehler stumm
  weiterlief. Jetzt: Der Erfolg steht auf quiet-Stufe im Bau-Log („apk/icon:
  … Icon-Einträge an Position …“), ein Fehlschlag des Werkzeugs, eine fehlende
  Ausführbarkeit oder ein fehlendes Release-APK machen den Bau mit der
  Ausgabe des Werkzeugs rot (`GradleException`) – ein unverändertes APK kann
  nicht mehr unbemerkt in die Werksprüfung gehen. Zusätzlich sucht der Haken
  Dart auch unter `<flutter.sdk>/bin/cache/dart-sdk/bin/dart` und stellt, wenn
  unter `outputs/flutter-apk/` kein Release-APK liegt, AGPs eigenen Bau unter
  `outputs/apk/release/` um; `debugKeystore()` in `tool/apk_icon_zuerst.dart`
  prüft innerhalb der bevorzugten Umgebungsvariablen zusätzlich den um
  `.android` ergänzten Unterordner (AGP-Auflösung). `dart run
  tool/verify_apk.dart` besteht jetzt nur noch, wenn die Icon-Einträge ganz
  vorn stehen (sonst Exit 1 mit Positions-Hinweis). Der `apksigner`-Wrapper der
  build-tools liest `JAVA_HOME` nicht (er ruft `java` nur über PATH und endet
  ohne java dort mit Exit 127): Das Werkzeug ruft apksigner deshalb über
  `<java-home>/bin/java -Xmx1024M -jar <build-tools>/<Version>/lib/apksigner.jar`
  auf (Reihenfolge `--java-home`, `JAVA_HOME`, `java` im PATH, erst dann der
  Wrapper), und der Haken gibt die Java-Eigenschaft `user.home` des
  Bau-Prozesses als `--user-home` weiter, damit `debugKeystore()` den
  Debug-Key so findet wie Android Gradle Plugin. Der Testsuite-Wachtest
  `test/testsuite_wachtest_test.dart` erkennt einen In-Test-APK-Bau jetzt wie
  der Abnahme-Wachtest (AP10-23a): `flutter build apk` bzw. `gradlew`/
  `assembleRelease` als Prozess – apksigner, keytool oder `dart run
  tool/verify_apk.dart` auf einer synthetischen APK sind kein Bau. Der
  Nachbesserung 15.12.: Der Haken kompilierte seit seinem ersten Commit nicht
  (`listFiles { … }.orEmpty()` ergibt `Array<out File>`, nicht den
  deklarierten Rückgabetyp `List<File>` – „Return type mismatch“ in
  `releaseApks`), der Release-Bau der Factory war deshalb rot; jetzt
  `?.toList().orEmpty()`. Der Release-Bau mit dem Registry-Befehl läuft danach
  lokal durch `assembleRelease` inklusive Haken (Bau-Log: „apk/icon: …
  Icon-Einträge an Position {…ic_launcher.xml: 0, …ic_launcher_round.xml: 1}
  (vorher 129/130), 147 Einträge“); `dart run tool/verify_apk.dart` und
  `--pruefen` sind am gebauten APK grün. Nachbesserung 15.12. (Deployment-Lauf
  rot im Schritt `flutter test`: BR-4b/4c/4d): Der Deployment-Lauf testet vor
  dem Bau, und `flutter test` schreibt `android/local.properties` nur mit
  `flutter.sdk` (ohne `sdk.dir`) – die Abnahmetests rufen das Werkzeug dann
  ohne `--sdk` und mit ersetztem `HOME` auf; das SDK des Runners ist aber nur
  über `flutter config` unter dem Heimatverzeichnis des Kontos angemeldet
  (kein `ANDROID_HOME`), das Werkzeug antwortete „Kein apksigner im
  Android-SDK gefunden“. `findeAndroidSdk()`/`sucheAndroidSdk()` in
  `tool/apk_zip.dart` sucht deshalb zusätzlich unter `--user-home` (Java-
  Eigenschaft `user.home` des Bau-Prozesses), unter dem Ablageort von
  `tools/android_sdk_setup.dart` (`$RUNNER_TOOL_CACHE/android-sdk`, sonst
  `<home>/android-sdk`) und unter `/usr/local/lib/android/sdk` (Standardpfad
  der Werksprüfung, dort verlinkt das Setup-Werkzeug das SDK);
  `findeApksigner()` und der Signierschritt geben `--user-home` mit. Tests:
  `test/apk_icon_zuerst_test.dart` (28 Unit-Tests, zwei davon
  mit dem echten apksigner/java des SDK und überspringen ohne SDK) und
  `test/abnahme/ap38_build_reparatur_apk_icon_abnahme_test.dart`. Keine neuen
  Abhängigkeiten.
- **Build-Reparatur – Deploy-Prüfung `apk/icon` (Icon-Einträge im Release-APK
  nach vorn und weitere Build-Metadaten ausgeschlossen)** (Issue #38): Nach
  dem Hinzufügen der 20 neuen Sticker-PNGs aus AP2/AP3 wuchs das
  Release-APK auf 158 Einträge (`res/mipmap-anydpi-v26/ic_launcher.xml` an
  Position 140) und der Deployment-Lauf scheiterte erneut im Schritt
  `Prüfung apk/icon` („Icon-Datei res/mipmap-anydpi-v26/ic_launcher.xml fehlt
  im Paket“), obwohl die Datei vollständig und gültig im APK lag. Zwei
  dauerhafte Maßnahmen: (1) `tool/apk_icon_zuerst.dart` (aufgerufen im
  `doLast`-Haken von `assembleRelease` in `android/app/build.gradle.kts`, bei
  Fehlern bleibt das APK unverändert) schreibt das Release-APK bytegleich und
  4-Byte-/16-KiB-aligniert so um, dass `res/mipmap-anydpi-v26/ic_launcher.xml`
  (Position 0), `ic_launcher_round.xml` (Position 1), `AndroidManifest.xml`,
  `res/` und `resources.arsc` ganz vorn stehen, und signiert mit demselben
  Debug-Schlüssel per `apksigner` neu (nur v2, keine `.idsig`-Datei) –
  unabhängig von künftigen Assets; (2) `excludedBuildMetadataPatterns` in
  `android/app/build.gradle.kts` schließt zusätzlich zur Laufzeit ungenutzte
  Metadaten-Dateien (`META-INF/SENTRY_THIRD_PARTY_NOTICES.md`,
  `META-INF/io/sentry/**`, `META-INF/native-image/**`,
  `kotlin/*.kotlin_builtins`, `kotlin/**/*.kotlin_builtins`) aus, sodass das
  Zentralverzeichnis kompakt bleibt. Nachbesserung in PR #72: Der Haken
  kompiliert nun (explizite Importe von `java.util.Properties` und
  `java.io.File` – in Projekt-Skripten ist `java` die Gradle-Erweiterung,
  `java.util…` löst sich nicht auf); der Release-Bau mit dem Registry-Befehl
  lief damit durch (147 Einträge, Icon an Position 0/1, `dart run
  tool/verify_apk.dart` grün). Tests: `test/apk_icon_zuerst_test.dart`
  (17 Unit-Tests), `test/abnahme/ap38_build_reparatur_apk_icon_abnahme_test.dart`
  (BR-1 am gebauten Release-APK – überspringt ohne APK –, BR-2/BR-3 mit dem
  echten Werkzeug und `apksigner`) sowie Verifikation per
  `apksigner verify` und `zipalign -c 4`. Keine neuen Abhängigkeiten.
- **AP4 – Sticker-Welt im Eltern-Bereich umschalten** (Spezifikation
  „Sticker-Welten: Prinzessinnen oder Fahrzeuge“, Issue #38): Der vorhandene
  Eltern-Bereich (`lib/ui/screens/parents/eltern_sheet.dart`, erreichbar über
  langen Druck auf den Lautsprecher-Knopf in allen Bereichen und Spielen,
  weltneutraler Routenname `elternbereich`) schaltet die Sticker-Welt gemäß
  Entwurf um: Die beiden Optionskarten im Abschnitt „Sticker-Welt“ zeigen nun
  die einheitlichen Vorschausticker Prinzessin (`sticker_prinzessin.png`) und
  Polizeifahrzeug (`sticker_polizei.png`) aus `StickerKatalog.wahlBildFuer`
  samt den Eltern-Beschriftungen „Prinzessinnen“ / „Fahrzeuge“ und der
  Bestätigungszeile „Die Sticker deines Kindes bleiben erhalten.“ (Fließtext
  ≥ 16 sp, nach dem Antippen in `mintDunkel` mit `Icons.check_circle_rounded`
  und `liveRegion: true` aktiv hervorgehoben; Keys `ElternKeys.weltTouch` und
  `ElternKeys.weltBestaetigung`, Tokens in `lib/app_theme.dart`). Tippen
  speichert sofort lokal in `fortschritt.db` (`welt_wahl`); `WeltZustand`
  (`lib/welten/welt_zustand.dart`) serialisiert Schreibvorgänge in einer
  geordneten Schreibkette (`ausstehendeSpeicherungen`) und schützt getroffene
  Auswahlen vor einem noch laufenden `lade()`. Das Stickerbuch und die
  „Buch voll“-Feier übernehmen die neue Welt unmittelbar, der weltunabhängige
  15-Slot-Fortschritt bleibt beim Wechsel hin und zurück vollständig erhalten
  und zählt nahtlos weiter, und beim nächsten App-Start erscheint keine erneute
  Weltwahl. Alle interaktiven Bausteine des Sheets (`ElternSegment`,
  `ElternWeltKarte`, `ElternStartKarte`, `ElternRegler`) garantieren mindestens
  72 dp Höhe in allen vier Zielgrößen (Hoch- und Querformat 600×960, 800×1280,
  960×600, 1280×800), ohne Überlappung und komplett offline. Tests:
  `test/welten/eltern_weltwechsel_ap4_test.dart` (Kriterien 16–18 inkl.
  SQLite-Neustart, 7/15 hin & zurück, 4 Formate, Sentry-Datenschutz) sowie
  Ergänzung von `test/ui/eltern_bereich_test.dart`. Überholter Alt-Abnahmetest
  `test/abnahme/ap10_eltern_abnahme_test.dart` (erwartete noch die früheren
  Einhorn-/Feuerwehr-Vorschausticker und festen Abstand ohne Bestätigungszeile)
  samt dem zugehörigen Golden-Abdeckungs-Wachtest
  `test/abnahme/ap37_ap10_testsuite_abnahme_test.dart` über `abnahme_veraltet`
  an die Rolle Test gemeldet. Keine neuen Abhängigkeiten.
- **AP3 – Fahrzeug-Welt mit Stickerbuch und Buch-voll-Feier** (Spezifikation
  „Sticker-Welten: Prinzessinnen oder Fahrzeuge“, Issue #38): Die zehn neuen
  Fahrzeug-Sticker (`sticker_polizei`, `sticker_krankenwagen`, `sticker_traktor`,
  `sticker_muellauto`, `sticker_flugzeug`, `sticker_hubschrauber`,
  `sticker_schiff`, `sticker_motorrad`, `sticker_kran`, `sticker_lastwagen`)
  wurden 1:1 bytegleich aus `design/sticker-welten/fahrzeuge/` nach `assets/ui/`
  übernommen; anschließend wurde der Vorlagenordner `design/sticker-welten/`
  vollständig aus dem Repo entfernt (Kriterium 12). Alle 15 Fahrzeug-Motive
  (inkl. Bagger, Feuerwehr, Rennauto, Zug, Rakete) erscheinen im gemeinsamen
  15-Slot-Stickerbuch (`lib/ui/screens/sticker_book/`, 3×5 Hochformat / 5×3
  Querformat, `cacheWidth <= 512`, `precacheImage`, `RepaintBoundary` je Slot)
  und bei der Sticker-Vergabe nach jedem Spiel (Puzzle Slots 0–4, Schatzsuche
  5–8, Mathe-Markt 9–12, Rechen-Duell 13–14). Das Fahrzeug-Design
  (`StickerBuchDesign.fahrzeuge` in `lib/stickerbuch/stickerbuch_design.dart`,
  Farb-Tokens in `lib/app_theme.dart`) unterscheidet sich klar vom bisherigen
  Einheitsdesign und von der Prinzessinnen-Welt: hellblauer Verlauf
  `#BEE3FA` → `#E8F4FF`, marineblauer Rahmen `#1F4E79` mit gelben
  Diagonalstreifen `#FFC72C` (`DiagonalStreifenRahmenMalerei`) und
  Zielfahnen-Karo an allen vier Ecken (`ZielfahnenKaroDekoMalerei`, 18 %
  Deckkraft). Bei 15/15 freigeschalteten Slots startet die eigene Fahrzeug-Feier
  (`Key('feier_fahrzeuge')`, `FahrzeugeFeierMalerei`: blauer Verlauf, 34
  blau/gelbe Konfetti-Partikel ≤ 40 Budget ohne `saveLayer`, stolz wehende
  Zielfahne komplett im Bild, 15 Fahrzeug-Kacheln, automatisches Schließen nach
  6 s, erneut öffnender Feier-Knopf im vollen Buch). Tests:
  `test/welten/fahrzeug_welt_ap3_test.dart` (Kriterien 11–14), Umstellung der
  Vorlagen-Bytevergleiche in `test/welten/prinzessinnen_welt_ap2_test.dart` und
  `test/welten/weltwahl_ap1_test.dart` auf feste CRC32-Prüfsummen sowie
  Anpassung der Fahrzeug-Welt-Erwartungen in `test/ui/sticker_welt_test.dart`,
  `test/ui/sticker_welt_app_test.dart`, `test/vorlesen/vorlesen_test.dart` und
  `test/progress/progress_persistence_app_test.dart`. Keine neuen Abhängigkeiten.
- **AP2 – Prinzessinnen-Welt mit Stickerbuch und Buch-voll-Feier** (Spezifikation
  „Sticker-Welten: Prinzessinnen oder Fahrzeuge“, Issue #38): Die zehn neuen
  Prinzessinnen-Sticker (`sticker_prinzessin`, `sticker_kutsche`, `sticker_schuh`,
  `sticker_spiegel`, `sticker_fee`, `sticker_frosch`, `sticker_diadem`,
  `sticker_schmuckkasten`, `sticker_schwan`, `sticker_teeparty`) und das
  Ersatz-Einhorn (`sticker_einhorn.png`, ganzes Einhorn statt Kopf) liegen
  1:1 bytegleich aus `design/sticker-welten/` unter `assets/ui/`. Mit der Wahl
  Mädchen zeigt das Stickerbuch (`lib/ui/screens/sticker_book/`) alle 15 Motive
  in Slot-Reihenfolge als geladene Bilder (`cacheWidth <= 512`, vorab
  gecacht, `RepaintBoundary` je Slot) im 3×5- bzw. 5×3-Raster; Hintergrund,
  Gold-Doppellinie, Eck-Deko (Krone, Herz, Zauberstab, 18 %), Slot-Farben und
  Feier-Stil kommen aus der neuen Datenklasse `StickerBuchDesign`
  (`lib/stickerbuch/stickerbuch_design.dart`). Die Sticker-Vergabe nach einem
  Spiel folgt in der Prinzessinnen-Welt dem Katalog
  (`lib/ui/sticker/sticker_katalog.dart`: Puzzle-Slots 0–4, Schatzsuche 5–8,
  Mathe-Markt 9–12, Duell 13–14). Der Freischaltstand liegt weltunabhängig in
  15 Slots: neue Tabelle `sticker_slots` (Schema-Version 3), die v1/v2→v3-
  Migration leitet die Slots aus den bestehenden Spielständen ab (Review-Hinweis
  aus AP1, Migrationstest gegen alte Spielstände in
  `test/welten/prinzessinnen_welt_ap2_test.dart`). Sind alle 15 Slots frei,
  startet die eigene Prinzessinnen-Feier (`Key('feier_prinzessinnen')`, Goldfunken,
  Herzen, Regenbogenbogen, 34 Partikel, schließt nach 6 s automatisch oder per
  „Stickerbuch ansehen“); im vollen Buch öffnet ein Gold-Knopf die Feier erneut.
  Fällt der 15. Sticker in Schatzsuche, Mathe-Markt oder Duell (Route über der
  Shell), wartet die Feier in `HomeShell`, bis die Shell wieder oben liegt. Die
  Kopfzeile des Welt-Buchs (`WeltBuchKopfzeile`) setzt den Lautsprecher an
  dieselbe Stelle wie die Kopfleiste der anderen Bereiche. Die Feier des
  bisherigen Einheitsbuchs bleibt für die Fahrzeug-Welt (bis AP3) unverändert.
  Test-Voreinstellung: Startet `flutter test` die App-Wurzel ohne eigene
  Ablage (`LernolinoApp()`), gilt die **Fahrzeug-Welt** als gewählt, weil nur
  sie noch das bisherige Einheitsbuch zeigt – so laufen die bestehenden
  Prüfungen dieses Buchs weiter; die Prinzessinnen-Welt testen Dateien mit
  eigenem `stickerWeltStore` (`initial: StickerWelt.prinzessinnen`). Keine neuen
  Abhängigkeiten; `design/sticker-welten/` bleibt bis AP3 erhalten. Offen:
  Zuordnung der 17 bisherigen Spiel-Sticker (5+4+4+4) auf 15 Slots – die
  Duell-Urkunden 3 und 4 füllen den nächsten freien Slot (Entscheidung der
  Entwicklung, zur Bestätigung durch Design/Spec).
- **AP1 – Auswahl Mädchen/Junge beim ersten Start** (Spezifikation
  „Sticker-Welten: Prinzessinnen oder Fahrzeuge“, Issue #38): Beim ersten Start
  – und einmalig bei bestehenden Spielständen ohne gespeicherte Welt-Wahl –
  erscheint vor dem Home-Screen der neue Auswahlbildschirm `WeltwahlScreen`
  (`lib/ui/weltwahl/weltwahl_screen.dart`) komplett ohne Lesetext. Zwei große
  antippbare Bildkarten zeigen Mädchen (`assets/ui/sticker_prinzessin.png`) und
  Junge (`assets/ui/sticker_polizei.png`, 1:1 aus `design/sticker-welten/`
  übernommen; `cacheWidth <= 512`, Schwebe-Puls ±2 %, Hoch- und Querformat,
  Touch-Ziele ≥ 72 dp, keine Überlappungen), dazu ein Lautsprecher-Knopf oben
  rechts zum Wiederholen der Eingangsfrage. Beim Erscheinen spricht die
  Offline-Sprachausgabe automatisch die Frage; nach dem Antippen wird die Wahl
  sofort in der lokalen SQLite-Datenbank (`fortschritt.db`, Schema-Version 2,
  neue Tabelle `welt_wahl` ohne Geschlechtsfeld, DAO & `DriftStickerWeltStore`
  in `lib/data/welt_wahl.dart`) gespeichert, weitere Taps werden ignoriert, die
  Sprachausgabe bestätigt die Wahl und blendet innerhalb von 1,1 s zum Home
  über. Bestehende Schema-v1-Datenbanken migrieren unter vollständigem Erhalt
  aller gesammelten Sticker und Fortschritte auf Version 2. Neue Kernmodule:
  `lib/welten/sticker_welt.dart`, `lib/welten/sticker_katalog.dart` (je 15
  Motive in Slot-Reihenfolge 0–14) und `lib/welten/welt_zustand.dart`.
  Datenschutz: `lib/fehlerberichte/sentry_optionen.dart` ergänzt Kontext-/Tag-
  Allowlists, Breadcrumb-Filter gegen Welt-/Geschlechtshinweise und
  `WeltNeutraleRouten` (u. a. `weltwahl`, `stickerbuch`, `elternbereich`), ohne
  jede Verbindung zu `WeltZustand` oder `welt_wahl`. Keine neuen Abhängigkeiten;
  `design/sticker-welten/` bleibt bis AP3 erhalten. Tests:
  `test/welten/weltwahl_ap1_test.dart` (Kriterien 1–5) sowie Anpassung der
  betroffenen Unit-/Widget-Tests (`drift_progress_store_test`,
  `sticker_welt_app_test`, `eltern_rechen_start_test`, `vorlesen_test`,
  `altbestand_entfernt_test`, `testsuite_wachtest_test`). Die fünf überholten
  Abnahmetests mit dem alten Text-Erststart-Screen bzw. dessen Golden-Vertrag
  (`ap11_sticker_welt_abnahme_test.dart`, `ap37_ap2_vorlesen_abnahme_test.dart`,
  `ap37_ap5_lernstand_abnahme_test.dart`,
  `ap37_ap11_altbestand_abnahme_test.dart`,
  `ap37_ap10_testsuite_abnahme_test.dart`) sind über `abnahme_veraltet` an die
  Rolle Test gemeldet.
- **Bugfix – Deploy-Prüfung `apk/icon` (Build-Metadaten aus APK-Packaging
  ausgeschlossen)**: Der Deployment-Lauf nach PR #65 (12.12.) meldete
  „FEHLER: Icon-Datei res/mipmap-anydpi-v26/ic_launcher.xml fehlt im Paket“,
  obwohl die Datei im vorgebauten Release-APK desselben Stands vollständig und
  unbeschädigt vorhanden ist (STORED, 448 Bytes, gültiges Adaptive-Icon-XML,
  verifiziert durch `aapt2 dump badging`, `aapt2 dump xmltree`,
  `tool/verify_apk.dart` und `apk_icon_paket_abnahme_test.dart`). Befund: Durch
  die zusätzlichen Einträge aus Issue 37 wuchs das APK-Inhaltsverzeichnis auf
  168 Einträge (`unzip -l` ≈ 12,9 KB), sodass `res/mipmap-anydpi-v26/
  ic_launcher.xml` bei ≈ 11,6 KB im dritten 4-KB-Block lag und 610 Bytes in den
  vierten Block überliefen – bei `unzip -l … | grep -q` unter `pipefail` führt
  ein vorzeitiges Beenden von `grep -q` zu SIGPIPE (Exit 141). Maßnahme in
  `android/app/build.gradle.kts`: `packaging.resources.excludes` schließt 30
  zur Laufzeit ungenutzte Build-/Debugger-Metadaten (`META-INF/*.version`,
  `DebugProbesKt.bin`, `kotlin-tooling-metadata.json`) aus; damit sinkt die
  Eintragszahl auf 138 (arm64, `unzip -l` ≈ 10,5 KB) bzw. 144 (Dual-ABI,
  ≈ 10,9 KB), und `ic_launcher.xml` samt Listenende liegen mit > 1,3 KB Reserve
  im selben 4-KB-/8-KB-Puffer. Hinweis an Deployment zur dauerhaften Behebung
  von `pipefail`/SIGPIPE in der Werksprüfung ist mitgegeben. Keine neuen
  Abhängigkeiten.
- **AP12 – Release-Bau mit 32-Bit für die Zielgeräte** (Spezifikation
  „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz, schnellere
  Tests“, Issue 37): Die Projekt-Build-Konfiguration ermöglicht jetzt den
  Dual-ABI-Release-Bau (`armeabi-v7a` + `arm64-v8a`) für Fire HD 10 (9./11. Gen.
  mit 32-Bit-Fire-OS-7 / Android 9 sowie 13. Gen. Fire OS 8) und Lenovo Tab M10
  Plus bei unverändertem `minSdk = 28` (Android 9). Alle Android-Plugins und
  nativen Abhängigkeiten (`audioplayers_android`, `flutter_tts`, `jni`,
  `jni_flutter`, `package_info_plus`, `path_provider_android`,
  `sentry_flutter` 10.7.0, `sqlite3` 3.9.3 mit `libsqlite3.arm.android.so` und
  `libsqlite3.arm64.android.so`) wurden auf `armeabi-v7a`-Fähigkeit,
  `minSdk <= 28` und Freiheit von Google Play Services bzw.
  Hardware-Pflichtfeatures geprüft. In `android/app/build.gradle.kts` wurde der
  feste 32-Bit-Ausschluss (`lib/*eabi*/**`) entfernt: `ndk.abiFilters` (bei
  deaktiviertem `--split-per-abi`) und `packaging.resources`/`jniLibs.excludes`
  richten sich dynamisch nach `-Ptarget-platform`, sodass bei
  `--target-platform android-arm,android-arm64` beide ABIs vollständig und ohne
  `x86_64` gepackt werden und bei einem reinen `android-arm64`-Lauf keine
  verwaisten `armeabi-v7a`-Plugin-`.so`-Dateien ohne `libflutter.so`/`libapp.so`
  entstehen; `packaging.jniLibs.useLegacyPackaging = true` komprimiert die
  `.so`-Dateien (das Vorbau-APK trug allein für `arm64-v8a` 20,6 MB
  unkomprimierte `.so` bei 28,4 MB gesamt und würde mit unkomprimiertem
  `armeabi-v7a` das 40-MB-Budget sprengen). `tool/apk_zip.dart` und
  `tool/verify_apk.dart` prüfen zusätzlich ABI-Vollständigkeit,
  `.so`-Symmetrie zwischen `arm64-v8a` und `armeabi-v7a`, `native-code:` im
  `aapt2`-Badging sowie per `--require-arm32` explizit beide Ziel-ABIs
  (unit-getestet in `test/apk_icon_pfad_contract_test.dart`). Keine neuen
  Abhängigkeiten. Offen für Deployment: Registry-Bau-Befehl von
  `--target-platform android-arm64` auf
  `--target-platform android-arm,android-arm64` umstellen (Hinweis an
  Deployment) sowie manuelle Geräteprüfung auf Fire HD 10 und Lenovo M10 Plus.
- **AP11 – Altbestand entfernen** (Spezifikation „Fortschritt speichern,
  Vorlesen, faire Lernlogik, Datenschutz, schnellere Tests“, Issue 37): Die fünf
  ungenutzten Alt-Dateien (`lib/screens/book/book_screen.dart`,
  `lib/screens/book/celebration_screen.dart`,
  `lib/screens/book/sticker_slot.dart`, `lib/widgets/star_progress.dart`,
  `lib/widgets/kid_nav_bar.dart`) samt ihrer fünf dedizierten Alt-Tests
  (`test/book_screen_test.dart`, `test/celebration_screen_test.dart`,
  `test/sticker_slot_test.dart`, `test/star_progress_test.dart`,
  `test/kid_nav_bar_test.dart`) wurden entfernt; `sticker_repository.dart` und
  `sticker_art.dart` (Asset-Quelle) sowie `sound_settings.dart` und
  `sound_toggle.dart` bleiben erhalten. `test/home_shell_test.dart` und
  `test/vorlesen/vorlesen_test.dart` importieren `CelebrationScreen` jetzt
  direkt aus `lib/ui/screens/book_complete/buch_voll_feier.dart`;
  `test/stickerbuch_halte_zugang_vertrag_test.dart` prüft nur noch den
  aktuellen `StickerbuchScreen`. Neu: `test/altbestand_entfernt_test.dart`
  (Wachtest auf Dateiabwesenheit und importfreie Codebasis sowie Widget-Tests
  für App-Start, Erreichbarkeit aller vier Spiele inkl. Liga-Übersicht,
  Stickerbuch, Sticker-Welt-Auswahl und Abschluss-Feier in 600×960 und
  800×1280 dp). Zusätzlich behebt `ElternRegler`
  (`lib/ui/screens/parents/eltern_regler.dart`, `clipBehavior: Clip.none` am
  `Stack`, geprüft in `test/ui/eltern_bereich_test.dart`) den Befund der
  Sichtprüfung zu PR #63, bei dem der Regler-Daumen bei 100 % am rechten Rand
  abgeschnitten war. Die drei überholten Abnahmetests mit Import auf den
  entfernten Altbestand (`halte_zugang_entfernt_abnahme_test.dart`,
  `puzzle_erfolgskette_abnahme_test.dart`,
  `stickerbuch_regression_abnahme_test.dart`) sind über `abnahme_veraltet` an
  die Rolle Test gemeldet. Keine neuen Abhängigkeiten.
- **AP10 – Testsuite beschleunigen** (Spezifikation „Fortschritt speichern,
  Vorlesen, faire Lernlogik, Datenschutz, schnellere Tests“, Issue 37): Die
  Testsuite läuft parallel statt seriell, doppelte Goldens sind zusammengelegt,
  APK-Prüfungen liegen im Bau-Schritt-Werkzeug statt in `flutter test`, und
  reine Textprüfungen von `README.md`, `pubspec.yaml` und `build.gradle.kts`
  ohne echten Nutzen sind entfernt. `dart_test.yaml` trägt kein
  `concurrency: 1` mehr (Standard-Parallelität des Runners, `timeout: 3m`).
  `tool/apk_zip.dart` und `tool/verify_apk.dart` wurden eigenständig (ohne
  Import aus `test/abnahme/`) um alle bisherigen APK-Verträge erweitert:
  minSdk 28 (AXML + `aapt2 dump badging`), App-Icon (Originalpfade, keine
  Hash-Kürzung, vollständige PNG-Familie), Rename (`Wizzydo` /
  `de.wizzydo.prototype`), alle vier Sound-WAVs unter `assets/audio/`,
  Offline-Assets (15 Motive, 5 Sticker), `versionName` aus `pubspec.yaml`,
  `INTERNET`, `TTS_SERVICE`, APK-Signatur (v2/v3) und Größenbudget (< 40 MB);
  `test/apk_icon_pfad_contract_test.dart` testet `tool/apk_zip.dart` jetzt
  rein synthetisch im Speicher ohne `app-release.apk`. In `test/golden/` wurden
  die zehn doppelten Golden-Testdateien und 32 doppelten Golden-PNGs
  (`home_bilderbuch`, `home_auswahl`, `ligen_bilderbuch`, `stickerbuch_bilderbuch`,
  `book_*`, `buch_voll_feier`, `schatzsuche_*`, `markt_bilderbuch*`,
  `duell_arena`, `duell_rundenende`, `eltern_bereich*`, `sticker_welten`)
  entfernt – jeder Screen hat genau eine kanonische Golden-Suite unter
  `test/abnahme/goldens/`, `test/golden/duell_golden_test.dart` hält nur noch
  den eigenständigen AP3-Verlustvergleich (`duell_rundenverlust`), und
  `test/golden/golden_helfer.dart` bleibt als gemeinsamer Helfer. Entfernt:
  `test/build_robustheit_test.dart`, `test/version_contract_test.dart` und
  `test/rename_contract_test.dart`; die `pubspec.yaml`-/`build.gradle.kts`-
  Textprüfungen in `test/audio_assets_test.dart`,
  `test/ui/theme_bilderbuch_test.dart` und `test/icon_assets_test.dart` wurden
  durch echte `rootBundle`-Ladeprüfungen ersetzt bzw. gestrichen. Neu:
  `test/testsuite_wachtest_test.dart` (Wachtests für `dart_test.yaml`,
  APK-Bau-Verbot, eindeutige Golden-Zuordnung je Screen über ganz `test/` und
  Whitelist für README/pubspec/build.gradle-Textprüfungen). Die acht überholten
  Abnahmetest-Dateien mit In-Test-APK-Bau bzw. Textprüfungen außerhalb der
  Whitelist (`release_apk`, `rename`, `sound`, `release_build`, `n13_home`,
  `ap11_sticker_welt`, `apk_display_regression`, `icon_abnahme`) sind über
  `abnahme_veraltet` an die Rolle Test gemeldet. Keine neuen Abhängigkeiten.
- **AP9 – Markt: 1000-€-Schein und Obergrenze 2000 €** (der Schein ist seit
  dem 26.12.2026 wieder entfernt, die Obergrenze gilt weiter; Spezifikation
  „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz, schnellere
  Tests“, Issue 37): Große Beträge im Mathe-Markt der Klasse 4 sind ohne
  Dauertippen in höchstens sechs Tipps lösbar. `Kasse.fuerKlasse(4)`
  (`lib/games/markt/kasse.dart`) enthält zusätzlich den 1000-€-Schein
  (`GeldStueck(wert: 1000, istSchein: true)`, Key `markt-schein-1000`, insgesamt
  zehn Geldstücke in zwei Reihen à fünf im Geld-Schlitten; Klassen 0–3 bleiben
  unverändert) sowie die Hilfsmethode `gierigeTipps(int betrag)`. Die neue
  PNG-Grafik `assets/ui/schein_1000.png` (`866 × 478 px`, Bildverhältnis 1,81
  wie `schein_5`/`10`/`20`, erzeugt über `tool/generate_schein_1000.dart`)
  gestaltet den 1000-€-Schein im warmen Gold-/Ockerton mit Kronenmotiv und
  großer „1000“ in Fredoka 700, deutlich abgesetzt von 50 € (orange), 200 €
  (gelb) und 500 € (lila); eingebunden über `BilderbuchAssets.schein1000`,
  `BilderbuchFarben.euro1000` (`lib/app_theme.dart`) und `EuroGeld`
  (`lib/ui/screens/market/geld_stueck.dart`). `MatheGenerator`
  (`lib/mathe/generator.dart`) begrenzt `geldSumme` in Klasse 4 auf
  `marktObergrenzeKlasse4 = 2000` (glatte Hunderter, Summe 400–2.000 € → gierig
  höchstens 4 Scheine); `wechselgeld` bleibt bei Scheinen 200/500/1000 €
  (Wechselgeld 100–900 €, höchstens 3 Scheine), und `vielfache` stellt in
  Klasse 4 höchstens 6 Waren (`3..6` × `20..90 €` = 60–540 €, höchstens 5
  Scheine), sodass Regal, Wizzys Satz (`lib/ui/screens/market/markt_keys.dart`)
  und Zielbetrag stets übereinstimmen. In `lib/ui/screens/market/waren_regal.dart`
  erhalten vierstellige Preisschilder (z. B. „1800 €“) freien Raum in ihrer
  Regal-Spalte plus `FittedBox`, ohne die bestehenden Klasse-1–3-Layouts zu
  verändern. Keine neuen Abhängigkeiten. Tests:
  `test/markt/klasse4_markt_test.dart` (Property-Test über 600 Seeds / 3.000
  Aufgaben sowie 1.000 Seeds je Geld-Familie, PNG-/Proportionen-Prüfung,
  `EuroGeld`, `MarktScreen` und echte App-Runde in 600×960 und 800×1280 dp),
  erweitert: `test/markt/kasse_test.dart`, `test/ui/geld_schlitten_test.dart`,
  `test/ui/theme_bilderbuch_test.dart`.
- **AP8 – Puzzle: Teil nur mit einem Finger ziehen** (Spezifikation
  „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz, schnellere
  Tests“, Issue 37): Zwei oder mehr Finger auf demselben Puzzle-Teil bewegen es
  nicht doppelt und legen es beim ersten Loslassen nicht ab. `PuzzlePiece`
  (`lib/screens/puzzle/puzzle_piece.dart`) führt die aktiven Zeiger als
  geordnete Pointer-ID-Liste (`_activePointers`; `dragging`/`isDragged` leiten
  sich daraus ab, `activePointerId` nennt den führenden Finger): `onDragStart`
  startet Greif-Animation und Priorität nur beim ersten Zeiger und merkt
  weitere Finger lediglich vor; `onDragUpdate` bewegt das Teil ausschließlich
  für den führenden Zeiger (`_activePointers.first`), sodass zusätzliche Finger
  auf demselben Teil das Teil nicht doppelt oder entgegengesetzt verschieben.
  `onDragEnd` und `onDragCancel` legen erst ab (bzw. federn zurück), wenn der
  letzte noch aufliegende Finger das Teil verlässt; hebt das Kind den ersten
  Finger bei noch aufliegendem zweitem, bleibt `dragging` aktiv und der
  verbleibende Finger übernimmt ohne Positionssprung. Ein Guard auf
  `onDragCancel` verhindert zudem, dass Flames `DragCallbacks.onDragCancel`
  (ruft intern `onDragEnd` auf) ein abgebrochenes Teil fälschlicherweise
  ablegt; `snapToSlot`, `updateMotive` und `onRemove` leeren die Zeigerliste.
  Keine neuen Abhängigkeiten, keine optische Änderung. Tests:
  `test/puzzle_piece_test.dart` (19 Tests: gemeinsame/entgegengesetzte/einseitige
  Zwei- und Drei-Finger-Bewegung, Loslassen des ersten oder zweiten Fingers über
  Ziel-Slot und abseits inkl. Audio-Cues, Umgreifen ohne Sprung, Cancel mit
  einem und zwei Fingern, zwei verschiedene Teile gleichzeitig, bereits
  platziertes Teil, Motivwechsel und Layout-Pass während Ziehen, 9. Teil mit
  zwei Fingern bis zur Belohnung, echte `PuzzleScreen`-Abläufe in 600×960 und
  800×1280 dp).
- **AP7 – Duell: Drache wartet nach Rückkehr aus dem Hintergrund**
  (Spezifikation „Fortschritt speichern, Vorlesen, faire Lernlogik,
  Datenschutz, schnellere Tests“, Issue 37): Nach Pause, Hintergrund oder einem
  Zeitsprung im Ticker antwortet Funki im Blitz-Rechen-Duell nicht sofort,
  sondern wartet mindestens 2 Sekunden. `_DuellScreenState`
  (`lib/games/duell/duell_screen.dart`) bindet `WidgetsBindingObserver` und
  stoppt den Ticker bei jedem Verlassen des Vordergrunds (`inactive`, `hidden`,
  `paused`, `detached`) – so läuft im Hintergrund weder Funkis Uhr noch die
  Feier-Phase weiter. Bei der Rückkehr (`resumed`) startet der Ticker frisch
  bei `Duration.zero` und ruft
  `DuellRunde.sichereMindestWartezeit(DuellScreen.mindestWartezeitNachRueckkehr)`
  (`lib/games/duell/runde.dart`, `2.0` s) auf: Eine kürzere Restzeit wird auf
  2 Sekunden angehoben, eine längere bleibt ungekürzt; außerhalb der
  Fragemphase oder nach Funkis Murmeln geschieht nichts. Zusätzlich fängt der
  Ticker Zeitsprünge über `DuellScreen.zeitsprungSchwelle` (2 s) ab – etwa
  nach ungemeldeten Hängern oder nach langer Rückkehr aus einer verdeckenden
  Route wie der Liga-Übersicht –, verwirft den Sprung und sichert ebenfalls
  mindestens 2 Sekunden. Keine neuen Abhängigkeiten. Tests:
  `test/duell/runde_test.dart` (Gruppe AP7: Anheben, Nicht-Verkürzen, übrige
  Phasen) und `test/duell/duell_screen_test.dart` (Gruppe AP7: 30 s
  Hintergrund bei kurzer/langer Restzeit, komplette Android-Lifecycle-Kette
  ohne Frames via `binding.delayed` in Klasse 4 Gold-Liga, kurzes `inactive`,
  wiederholte Pausen, doppeltes `resumed`, Ticker-Klemmung bei 30-s-Sprung und
  nach 30 s in der Liga-Übersicht, Pause in Feier- und Endphase, Ton-Wechsel
  ohne Pause, Kind antwortet in der Schonfrist); die einzelnen
  6–9-s-Einzel-Pumps in `test/duell/duell_screen_test.dart`,
  `test/golden/duell_golden_test.dart` und `test/vorlesen/vorlesen_test.dart`
  laufen nun in 1-s-Schritten.
- **AP6 – Sentry: keine Sitzungen, keine Geräte-ID, Umgebung trennen**
  (Spezifikation „Fortschritt speichern, Vorlesen, faire Lernlogik,
  Datenschutz, schnellere Tests“, Issue 37): Fehlerberichte gehen nur noch bei
  echten Fehlern und Abstürzen raus – ohne Sitzungsmeldungen, ohne
  Geräte-/Installations-ID als Nutzer-ID und nicht aus Release-Builds unter der
  Umgebung `test`. In `lib/fehlerberichte/sentry_optionen.dart` schaltet
  `konfiguriereSentryOptionen` `enableAutoSessionTracking = false` (gilt für
  Flutter und wird an das native Android-SDK durchgereicht) und setzt
  `beforeSend = bereinigeSentryEvent`, das vor dem Versand `event.user` sowie
  Geräte-/Installations-Kennungen (`device_unique_identifier`, `device.id`)
  entfernt, die das native SDK über `LoadContextsIntegration` einbringt.
  Für native Android-Abstürze und ANRs registriert `MainActivity.kt` den
  MethodChannel `de.wizzydo.prototype/fehlerberichte`
  (`bereinigeNativenSentry`), den `starteApp` (`lib/fehlerberichte/app_start.dart`)
  nach `SentryFlutter.init` und vor `runApp` aufruft: Ein idempotenter nativer
  `beforeSend`-Filter gibt bestehende Tags weiter und löscht `user` sowie
  `contexts.device.id`. Neu in `lib/fehlerberichte/fehlerberichte_konfiguration.dart`:
  die reinen Funktionen `aktiv({releaseBuild, umgebung, dsnGesetzt})` und
  `fehlerberichteAktivFuerBuild` – Release-Builds (`kReleaseMode`) deaktivieren
  Fehlerberichte bei `test`, leerem Wert oder Platzhalter `{…}` und melden erst
  mit einer Produktiv-Umgebung (z. B. `produktion`) und gültigem Schlüssel;
  `lib/main.dart` übergibt `releaseBuild: kReleaseMode`. Die README beschreibt
  das Verhalten in Einleitung, Projektstruktur und Konfiguration entsprechend.
  Keine neuen Abhängigkeiten. Tests:
  `test/fehlerberichte/fehlerberichte_konfiguration_test.dart`,
  `test/fehlerberichte/sentry_optionen_test.dart`,
  `test/fehlerberichte/app_start_test.dart`,
  `test/fehlerberichte/datenschutz_wachtest_test.dart` sowie die bestehende
  Abnahme `test/abnahme/fehlerberichte_ap1_app_start_abnahme_test.dart` – alle
  grün.
- **AP5 – Lernstand fair einstufen und absenken (Paket abgeschlossen)**
  (Spezifikation „Fortschritt speichern, Vorlesen, faire Lernlogik,
  Datenschutz, schnellere Tests“, Issue 37): Die Teile 1 und 2 (AP5a und
  AP5b) sind bereits mit Pull Request #57 vollständig umgesetzt, abgenommen
  und gemergt; dieser Lauf fügt keine neue Funktion hinzu, sondern schließt
  das Paket im Paketplan ab. Alle drei Akzeptanzkriterien (11–13) sind gegen
  Spezifikation und Entwurf verifiziert: Abstieg um genau eine Stufe nach
  drei aufeinanderfolgenden Fehlern im selben Spiel mit Zähler-Reset
  (richtige Antwort und Spielwechsel setzen zurück, nie unter die
  Einstiegsstufe, Fehlerzähler bleibt Sitzungszustand); Einstiegsstufe
  „Zählen und Plus bis 10“ (Stufen-Pille „Zählen bis 10“ mit 2×5-Punkten,
  Plus bis 10 in Schatzsuche/Duell, Zählen und Kunden bis 10 € im
  Mathe-Markt) mit dauerhaft gespeichertem Vorschul-Start über „Rechen-Start“
  im Eltern-Bereich (Grundschüler starten unverändert in Klasse 1);
  abgelaufene Zeitfenster in der Schatzsuche werden nicht an den Lernstand
  gemeldet. Die überholten Abnahmetests (`ap10_eltern`, `AP5-12d`) wurden von
  der Rolle Test bereits im Rahmen von PR #57 angepasst. Belege:
  `test/mathe/lernstand_test.dart`,
  `test/mathe/generator_einstiegsstufe_test.dart`,
  `test/schatzsuche/runde_test.dart`, `test/markt/einstiegsstufe_test.dart`,
  `test/progress/lernstand_abstieg_test.dart`,
  `test/progress/lernstand_abstieg_app_test.dart`,
  `test/progress/rechen_start_test.dart`,
  `test/ui/eltern_rechen_start_test.dart`, `test/ui/eltern_bereich_test.dart`
  sowie die Abnahme `test/abnahme/ap37_ap5_lernstand_abnahme_test.dart`
  (14 Tests) – alle grün. Keine neuen Abhängigkeiten. Offen beim Design wie
  in PR #57
  vermerkt: Entwurf `11_eltern` um den dritten Abschnitt „Rechen-Start“
  nachziehen.
- **AP5b – Lernstand fair einstufen (Teil 2: Vorschulkinder beginnen in der
  Einstiegsstufe)** (Spezifikation „Fortschritt speichern, Vorlesen, faire
  Lernlogik, Datenschutz, schnellere Tests“, Issue 37): Die App fragt weder
  Alter noch Klasse ab; deshalb wählen Eltern den Rechen-Start im
  Eltern-Bereich (langer Druck auf den Lautsprecher). Dort trägt das Sheet
  einen dritten Abschnitt „Rechen-Start“ mit zwei Karten im Stil der
  Sticker-Welt-Karten (`ElternStartKarte` in
  `lib/ui/screens/parents/eltern_sheet.dart`, Touch-Flächen
  `touch-eltern-start-vorschule`/`-grundschule`): „Vorschule“ (Kachel „10“,
  „Zählen bis 10“) und „Grundschule“ (Kachel „1–4“, „Ab Stufe 1“). Ein Tipp
  auf „Vorschule“ stellt den gemeinsamen Lernstand auf die Einstiegsstufe
  („Zählen und Plus bis 10“; Antwortfenster und Fehlerzähler beginnen neu) –
  die Stufen-Pille auf dem Home zeigt sofort „Zählen bis 10“, alle drei
  Mathe-Spiele stellen Aufgaben der Einstiegsstufe, und die Wahl wird über
  die bestehende Ablage dauerhaft gespeichert (kein Schema-Wechsel: Stufe 0
  passt in die bisherige Spalte) und überlebt Neustart und Taskkill. Ein Tipp
  auf „Grundschule“ bringt ein Kind aus der Einstiegsstufe in die bisherige
  Startstufe Klasse 1; ein Kind ab Klasse 1 behält Klasse und Fenster. Der
  Ring zeigt, wo das Kind nach dem aktuellen Stand rechnet (Einstiegsstufe →
  „Vorschule“, ab Klasse 1 → „Grundschule“, auch nach einem Aufstieg aus der
  Einstiegsstufe). Ein frischer Start bleibt bei Klasse 1 (Start für
  Grundschüler, alle bestehenden Abläufe unverändert); „Nochmal von vorn“
  setzt auch den Rechen-Start zurück. Weg für ein Vorschulkind: App öffnen →
  Sticker-Welt wählen → Lautsprecher lange drücken → „Vorschule“ tippen.
  Logik: `RechenStart` (vorschule/grundschule) und
  `Lernstand.fuerRechenStart` in `lib/mathe/lernstand.dart`,
  `ProgressState.waehleRechenStart` sowie
  `ProgressController.waehleRechenStart`/`rechenStart`. Entscheidung des
  Entwicklers (der Entwurf nannte kein Erkennungsmerkmal, die Anfrage an das
  Design blieb ohne Antwort): Eltern-Bereich statt Abfrage beim ersten Start
  oder Start aller Kinder in der Einstiegsstufe – kein neuer Screen, kein
  neues Bedienelement im ersten Start, Grundschüler starten weiter in der
  bisherigen Startstufe. Das Eltern-Sheet ist durch den dritten Abschnitt
  höher (rund 69 % der Bildschirmhöhe statt rund 55 %); oben bleibt das
  Drittel des Home sichtbar. Keine neuen Abhängigkeiten, keine neuen Assets
  (Token `BilderbuchFarben.elternStartVorschule`). Tests:
  `test/progress/rechen_start_test.dart` (Lernstand, State, Controller,
  Neustart, „Nochmal von vorn“, SQLite-Roundtrip),
  `test/ui/eltern_rechen_start_test.dart` (Aufbau und Texte in beiden
  Zielgrößen, Wahl mit Ringwechsel und Pille auf dem Home, erster Start über
  den Eltern-Bereich, Neustart, Schatzsuche mit Plus bis 10, Darstellung ohne
  Fortschritt) und `test/ui/eltern_bereich_test.dart` (an den dritten
  Abschnitt angepasst). Die überholten Abnahmetests (`ap10_eltern`:
  Eltern-Sheet mit zwei Abschnitten und Höhe unter 65 %; `AP5-12d`: Start
  ohne Eltern-Weg) stehen im Pull Request unter „ABNAHMETESTS ÜBERPRÜFEN“.
  Nachbesserung im selben Pull Request: Das Duell stellt nie dieselbe
  Aufgabe zweimal hintereinander (`DuellRunde` zieht in `_neueAufgabe` eine
  wiederholte Ziehung neu, höchstens `ziehungenJeAufgabe` mal) – zufällige
  Wiederholungen in Klasse 1 ließen den Abnahmetest N12-1 gelegentlich
  scheitern; Test „Nächste Aufgabe“ in `test/duell/runde_test.dart`.
- **AP5a – Lernstand fair einstufen und absenken (Teil 1: Abstieg,
  Einstiegsstufe, Zeitfenster)** (Spezifikation „Fortschritt speichern,
  Vorlesen, faire Lernlogik, Datenschutz, schnellere Tests“, Issue 37): Der
  gemeinsame Lernstand (`lib/mathe/lernstand.dart`) bekam unterhalb der
  Klassen eine Einstiegsstufe für Vorschulkinder (Stufe 0, „Zählen und
  Plus bis 10“) und einen Abstieg. Ein frischer Start (neue Installation,
  „Nochmal von vorn“) beginnt wie bisher in Klasse 1
  (`Lernstand.startStufe`; Grundschüler starten in der bisherigen Startstufe),
  gespeicherte Klassen bleiben (alte Stände ohne Lernstand-Zeile laden weiter
  als Klasse 1). Die Einstiegsstufe wird über den Abstieg erreicht: Drei
  falsche Antworten in Folge im selben Spiel
  senken den Stand um genau eine Stufe, nie unter die Einstiegsstufe; danach
  steht der Zähler wieder auf 0. Eine richtige Antwort setzt den Zähler
  zurück, ein Wechsel des Spiels ebenfalls (die drei Spiele melden ihre
  Antworten mit Spiel-Kennung `MatheSpiel`; der Wechsel wird mit der ersten
  Antwort des anderen Spiels wirksam). Der Fehlerzähler ist Sitzungszustand
  und wird nicht gespeichert. Der Aufstieg (8 von 10 richtigen Antworten) ist
  unverändert. In der Schatzsuche zählt ein abgelaufenes Zeitfenster nicht
  an den Lernstand (weder auf- noch abwärts); als Versuch für die Sterne
  zählt es seit Issue #2 (AP1, Eintrag oben) ebenfalls nicht mehr. Der
  Generator (`lib/mathe/generator.dart`)
  liefert in der Einstiegsstufe nur Plus bis 10 (Schatzsuche und Duell, die
  nur Text zeigen) sowie für den Mathe-Markt Zählen (ein Apfel-Stapel ohne
  Zahl auf dem Schild, „Wie viele Äpfel hat der Stapel?“, Antwort-Blasen) und
  Kunden-Aufträge mit zwei Preisen bis zusammen 10 €; die Auftragsfolge dort
  ist Kunde, Zählen, Kunde, Zählen, Kunde. Auf dem Home zeigt die Stufen-Pille
  in der Einstiegsstufe „Zählen bis 10“ mit 10 Punkten in 2×5-Anordnung
  statt Wizzys (gleiche Pille, schrumpft als Ganzes, wenn die Kopfleiste eng
  wird). Die Aufgaben ab Klasse 1 sind unverändert. Dass Vorschulkinder
  direkt in der Einstiegsstufe beginnen, folgte in Teil 2 (AP5b, Eintrag
  darüber: Eltern-Bereich „Rechen-Start“). Keine neuen Screens, keine neuen
  Abhängigkeiten, kein Schema-Wechsel (Stufe 0 passt in die bestehende
  Spalte). Tests: `test/mathe/lernstand_test.dart` (Einstiegsstufe, Aufstieg,
  Abstieg, Zähler-Reset, Spielwechsel, Gleichheit),
  `test/mathe/generator_einstiegsstufe_test.dart` (nur Plus bis 10 bzw.
  Zählen, 500 Seeds), `test/schatzsuche/runde_test.dart` (Zeitfenster ohne
  Lernstand-Meldung), `test/markt/einstiegsstufe_test.dart` und
  `test/markt/stand_screen_test.dart` (Zähl-Auftrag im Screen),
  `test/progress/lernstand_abstieg_test.dart` (State, Controller,
  SQLite-Roundtrip der Stufe 0), `test/progress/lernstand_abstieg_app_test.dart`
  (über die echte App: Abstieg im Duell und in der Schatzsuche, Spielwechsel,
  Zeitfenster) und `test/ui/home_screen_test.dart` (Pille, Abstieg live).
- **AP4 – Klasse 4: falsche Antworten nicht erkennbar** (Spezifikation
  „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz, schnellere
  Tests“, Issue 37): In Klasse 4 war die richtige Antwort am Aussehen zu
  erkennen – Plus/Minus liefern nur glatte Tausender, die falschen Antworten
  lagen ±1/±2/±5/±10/±20/±100 daneben, meist war die richtige Antwort die
  einzige Zahl auf „000“. `MatheGenerator` (`lib/mathe/generator.dart`) erzeugt
  falsche Antworten in Klasse 4 jetzt rundungsgleich: Jede endet auf genauso
  viele Nullen wie die richtige Antwort (gleiche Rundungs-Einheit
  `rundungsEinheit`, die größte teilende Zehnerpotenz), und zwar bei allen
  Familien der Klasse, deren Antwort auf Nullen endet – Plus, Minus und
  Division (auch im Teilen-Szenario des Mathe-Markts) sowie Malnehmen,
  Sachaufgaben und die Geld-Familien; endet die Antwort nicht auf Null
  (Anzahlen-Vergleich), bleiben die klassischen Distraktoren. Jede Aufgabe
  hat mindestens eine nahe (1–2 Rundungs-Einheiten) und mindestens eine ferne
  (ab 3 Einheiten; Abstand höchstens 99 Einheiten bzw. so viele Einheiten wie
  die Antwort hat, mindestens aber bis 9) falsche Antwort (`DistanzKlasse`,
  `distanzKlasse`);
  ferne stammen zur Hälfte aus 3–9 und zur Hälfte aus 10–99 Einheiten
  Abstand. Wie viele falsche Antworten unter- und oberhalb liegen, ist
  gleichverteilt – die richtige Antwort steht genauso oft als kleinste, als
  größte und dazwischen; das Ergebnis der Gegenoperation bleibt Distraktor,
  wenn es genauso rund ist. Raten nach Aussehen („die runde Zahl“) oder nach
  Wert (kleinste, größte, Mittelwert, Mitte) trifft damit nur noch eine von
  vier Optionen. Klasse 1–3 ist unverändert (Prüfsummen der Aufgabenfolgen
  wie vor AP4). Rezepte, Zahlenräume und Optionszahl bleiben gleich; kein
  neuer Screen, keine neuen Abhängigkeiten. Tests:
  `test/mathe/generator_runde_antworten_test.dart` (je 500 Aufgaben für Plus,
  Minus und Division: alle Optionen gleich rund; alle Familien der Klasse 4;
  ganze Runden von Schatzsuche, Duell und Markt; nah und fern in jeder
  Aufgabe; Raten nach Wert und Rang der richtigen Antwort je um die 25 %;
  Gegenoperation; Prüfsummen der Klassen 1–3; Klasse 4 ohne runde Antwort;
  Determinismus und ein Zufallsgenerator ohne Streuung).
  Nachbesserung aus dem Review: Sechsstellige Antworten brachen auf den
  Antwort-Kristallen der Schatzsuche je nach Ziffernbreite mitten in der Zahl
  um („16300“ / „0“), sodass die richtige Antwort als einzige einzeilige Zahl
  erkennbar war. Jetzt steht jede Zahl einzeilig und innerhalb der
  Kristallfläche (`lib/ui/screens/treasure_hunt/antwort_kristall.dart`):
  `SchatzFrageBlock` misst die Zahlen der Aufgabe und gibt allen vier
  Kristallen denselben Verkleinerungs-Faktor
  (`AntwortKristall.gemeinsameZahlSkala`, Rand `antwortZahlRand`), eine
  `FittedBox` deckt den Rest ab. Kurze Zahlen bis „1000“ (Klassen 1–3)
  bleiben unverändert in Fredoka 700/52. Tests:
  `test/ui/antwort_kristall_test.dart` (beide Zielgrößen, echte Schriften).
- **AP3 – Duell: falsche Antwort kostet die Runde** (Spezifikation
  „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz, schnellere
  Tests“, Issue 37): Eine falsche Antwort im Blitz-Rechen-Duell hat jetzt
  eine Folge – Raten führt nicht mehr zum Sieg. `DuellRunde.antworten`
  (`lib/games/duell/runde.dart`) gibt bei einer falschen Antwort den Stern der
  Aufgabe sofort an Funki und geht in die Phase `drache` – denselben Ablauf
  wie sein Treffer nach Time-out (`_dracheHoltStern`, für beide Wege
  gemeinsam):
  Funki freut sich (`drache_freut`), seine Blase nennt die richtige Antwort
  („Ich hab’s! N“), das Lob-Band steht, die Antwort-Blasen sind bis zur
  nächsten Aufgabe gesperrt. Der Hinweis „Fast! Tipp noch einmal.“, das
  orange Wobble und der Fehlerton entfallen im Duell (die Darstellung ist
  absichtlich exakt die des Time-outs, ohne rotes X). Punkte bleiben, die
  Serie beginnt von vorn, die Antwort geht weiter an den Lernstand; auch
  nach Funkis Murmeln kostet ein falscher Tipp die Aufgabe. Tests:
  `test/duell/runde_test.dart` (falsche Antwort → Stern für Funki,
  zustandsgleich zum Time-out, alle Knöpfe durchtippen gewinnt nie in 40
  Seed-Duellen, 300 geratene Duelle gewinnen unter einem Viertel),
  `test/duell/duell_screen_test.dart` (Darstellung, gesperrte Blasen,
  sichtbarer Zustand nach falscher Antwort gleich nach Time-out),
  `test/golden/duell_golden_test.dart` (Pixel-Vergleich der beiden
  Verlust-Fälle untereinander – läuft immer; opt-in-Golden
  `duell_rundenverlust_<Größe>.png` für beide Fälle). Keine neuen
  Abhängigkeiten. `DuellKeys.hinweis`/`DuellTexte.hinweis` bleiben als
  stabile Benennung für die bestehenden Abnahmetests, das Duell zeigt sie
  nicht mehr. Die überholten Abnahmetests, die den alten „freundlichen
  Anreiz ohne Abzug“ prüfen, stehen im Pull Request unter
  „ABNAHMETESTS ÜBERPRÜFEN“.
- **AP2 – Aufgaben, Sprechblasen und Hinweise automatisch vorlesen (Paket abgeschlossen)**
  (Spezifikation „Fortschritt speichern, Vorlesen, faire
  Lernlogik, Datenschutz, schnellere Tests“): Die Teile 1–3 sind mit den
  Pull Requests #51, #52 und #53 gemergt; dieser Lauf fügt keine Funktion
  hinzu, sondern schließt das Paket. Der Stand ist gegen Spezifikation und
  Entwurf geprüft, alle drei Kriterien sind erfüllt: automatisches Vorlesen
  der Aufgaben, Sprechblasen, Hinweise, des Lobs, des Rundenendes, der
  Belohnung und der Feier; Wiederholen über Wizys Blase und das Spruch-Band;
  Vorlesen ohne Internet mit Hinweis, wenn keine deutsche Stimme da ist.
  Nachgetragen in der Projektstruktur: Der Geräte-Vorleser bricht eine
  Wiedergabe, deren Engine kein Ende meldet, nach einer Höchstdauer ab
  (Wachhund), und meldet Fehler höchstens dreimal je Vorleser. Bewusst
  unverändert: Die Auftragssätze des Mathe-Markts gehen mit „€“ an die Stimme
  (nur das Spruch-Band schreibt „Euro“ aus; wie das Zeichen klingt, hängt vom
  Gerät ab), und auf Belohnung, Feier und Rundenende gibt es keinen
  Wiederhol-Knopf (Entwurf: „bestehender Vorlese-Knopf“). Belege:
  `test/vorlesen/vorlesen_test.dart` (36 Tests) und
  `test/abnahme/ap37_ap2_vorlesen_abnahme_test.dart` (27 Tests), beide grün.
  Keine neuen Abhängigkeiten. Offen wie zuvor: Deutsche Stimme und Pacing auf
  dem Fire HD 10 prüft der Owner auf dem Gerät.
- **AP2 – Aufgaben, Sprechblasen und Hinweise automatisch vorlesen (Abschluss)**
  (Spezifikation „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz,
  schnellere Tests“): Die Teile 1 und 2 sind mit den Pull Requests #51 und #52 gemergt; dieser Lauf schließt den
  vom Test angemerkten letzten Punkt im Mathe-Markt. Legt das Kind nach dem
  Hinweis der Tisch-Karte („Fast! Zähl die Münzen nochmal.“) ein Geldstück hin,
  weicht der Hinweis der Zeile „Auf dem Tisch“ bzw. „Wechselgeld“ – diese
  Beschriftung schweigt jetzt (zuvor wurde sie vorgelesen und schnitt dabei
  einen noch laufenden Hinweis ab). Damit der Hinweis beim nächsten falschen
  Betrag trotzdem erneut vorgelesen wird, gilt ein Text, dessen Widget vom
  Bildschirm verschwindet, nicht mehr als „aktuell vorgelesen“
  (`VorleseSteuerung.vergessen`, gerufen von `VorleseMeldung`,
  `WizzySprechblase` und `SpruchBand` beim Entsorgen); die laufende Wiedergabe
  wird dabei nie gestoppt. Belege: `test/vorlesen/vorlesen_test.dart`
  (Steuerung „Vergessen …“, Meldung „Verschwindet ein Hinweis …“, Markt
  „… der nächste falsche Betrag liest den Hinweis erneut“); die Abnahme
  `test/abnahme/ap37_ap2_vorlesen_abnahme_test.dart` (23 Tests) läuft
  unverändert grün. Die README nennt das Vorlesen jetzt auch im Zweck, in den
  Voraussetzungen (deutsche Stimme) und in der Projektstruktur. Keine neuen
  Abhängigkeiten. Offen wie zuvor: Pacing und deutsche Stimme auf dem Fire HD
  10 prüft der Owner auf dem Gerät.
- **AP2 – Aufgaben, Sprechblasen und Hinweise automatisch vorlesen (Teil 2)**
  (Spezifikation „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz,
  schnellere Tests“): Der Rest der Texte wird jetzt ebenfalls vorgelesen –
  Funkis Blase im Rechen-Duell („Hmm … vielleicht 28?“, „Ich hab’s! 24“), der
  Hinweis der Tisch-Karte im Mathe-Markt („Fast! Zähl die Münzen nochmal.“),
  die Karte des gemeinsamen Rundenendes als ein Satz („Runde geschafft! 3 von
  3 Sternen. 6 XP. Neuer Sticker: …“, beim Duell mit „5 zu 2 gegen den
  Drachen“ und Aufstieg; `RundenEndeViewData.vorleseText`), die Belohnung des
  Puzzels („Super gemacht! Noch 2 Puzzles bis zum Sticker!“), die
  Fortschritts-Karte des Puzzels als Auskunft („Sticker 2, Teil 2 von 3“;
  sie schweigt, solange die Belohnung erscheint) und die Abschluss-Feier
  („Buch voll! Du hast alle 5 Sticker gesammelt.“); mehrzeilige Texte werden
  mit `saetzeVerbinden` (`lib/vorlesen/vorlese_texte.dart`) zu einem Satz.
  **Faire Antwortzeit:** In Duell und Schatzsuche beginnt die Antwortzeit
  erst, wenn das Vorlesen zu Ende ist – im Duell steht die Uhr des Drachen
  und des kurzen Feierns still, solange gesprochen wird
  (`DuellScreen`-Ticker), in der Schatzsuche läuft das Zeitfenster der Frage
  nicht (`SchatzWelt.sprichtVorlesen`); ohne deutsche Stimme läuft die Zeit
  sofort wie bisher. **Stopp bei Screenwechsel:** Jeder Routenwechsel des
  Navigators (Spiel öffnen, Liga-Übersicht, Eltern-Blatt, Zurück) und jeder
  Wechsel der Shell-Bereiche stoppt die laufende Wiedergabe
  (`VorleseNavigatorBeobachter` in `lib/main.dart`, `HomeShell._zeig`); der
  nun sichtbare Screen liest seinen Text, beim Zurückkehren erneut. Belege:
  `test/vorlesen/vorlesen_test.dart` (Gruppe „AP2, Teil 2“). Keine neuen
  Abhängigkeiten. Offen: Das Pacing auf dem Gerät (Tempo der Stimme, Dauer
  der Pausen) prüft der Owner auf dem Fire HD 10.
- **AP2 – Aufgaben, Sprechblasen und Hinweise automatisch vorlesen (Teil 1)**
  (Spezifikation „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz,
  schnellere Tests“): Die Texte, die das Kind nicht lesen kann, werden über die
  Sprachausgabe des Geräts vorgelesen (Plugin `flutter_tts`, offline – kein
  Netz, keine mitgelieferten Audiodateien). Neu unter `lib/vorlesen/`: die
  Schnittstelle `Vorleser`, der `GeraeteVorleser` (de-DE, Sprechrate 0,5,
  Tonhöhe 1,15; wählt unter den Stimmen der Engine nur eine deutsche
  **Offline**-Stimme – Netzwerk-Stimmen und nicht installierte Stimmen werden
  nie gewählt) und die zentrale `VorleseSteuerung` hinter dem `VorleseScope`
  der App-Wurzel. Vorgelesen werden beim Anzeigen und bei Textwechsel: Wizys
  Sprechblase (Home, Stickerbuch-Reiter, Mathe-Markt, Ligen, Sticker-Welt-
  Auswahl), das Spruch-Band der Schatzsuche und des Duells (Rechnungen als
  Frage „Wie viel ist 7 plus 5?“), der Fehler-Hinweis der Schatzsuche und des
  Duells sowie die Lob-Bänder. Der Vorlese-Knopf (Tipp auf Blase/Band) stoppt
  die laufende Wiedergabe und wiederholt denselben Text. Fehlt auf dem Gerät
  eine deutsche Stimme, erscheint einmal pro Sitzung der Hinweis „Vorlesen
  geht auf diesem Tablet nicht.“ als SnackBar; alles bleibt bedienbar. Es wird
  nur vorgelesen, was zu sehen ist: Verdeckte Bereiche (Shell unter der
  Sticker-Welt-Auswahl und unter der Abschluss-Feier, Mathe-Markt unter
  seinem Rundenende) schweigen, und beim Freigeben liest der nun sichtbare
  Bereich seinen Text. Bei App-Pause stoppt die Ausgabe. Das Manifest fragt
  die TTS-Engine des Geräts ab (`android.intent.action.TTS_SERVICE` unter
  `<queries>`, Pflicht ab Android 11) – keine Netzwerkberechtigung. Test-Seam
  der App-Wurzel: der Parameter `vorleser:`. Belege: `test/vorlesen/vorlesen_test.dart` und
  die Abnahme `test/abnahme/ap37_ap2_vorlesen_abnahme_test.dart`. Die
  Punkte des Teil 2 (Antwort-Timer von Duell und Schatzsuche, Funkis Blase,
  Tisch-Karten-Hinweis, Rundenende, Belohnung, Feier, Fortschritts-Karte,
  Stopp bei Screenwechsel) stehen im Eintrag darüber.
- **AP1 – Fortschritt dauerhaft in SQLite speichern** (Spezifikation
  „Fortschritt speichern, Vorlesen, faire Lernlogik, Datenschutz, schnellere
  Tests“): Der gesamte Spielfortschritt (Stickerbuch, Schatz-/Markt-Sticker,
  Duell-Ligen, Urkunden, Lernstand inkl. Antwortfenster, XP und Münzen) wird
  ab sofort lokal in einer versionierten drift/SQLite-Datenbank
  (`fortschritt.db` im App-Support-Verzeichnis) gespeichert und beim App-Start
  vor `runApp` geladen. Neue Module unter `lib/progress/`: `fortschritt_db.dart`
  (+ generiertes `fortschritt_db.g.dart`: Tabellen `meta`, `kinder`, `sticker`,
  `ligen`, `urkunden`, `lernstand`, `schemaVersion = 1` / `PRAGMA user_version`,
  `MigrationStrategy`, `WAL` + `synchronous = NORMAL`), `progress_store.dart`
  (`ProgressStore` + `InMemoryProgressStore`) und `drift_progress_store.dart`
  (komplette Neuschreibung in einer Transaktion pro Änderung, Reset in einer
  Transaktion, Selbstheilung bei defekter Datei durch Umbenennen nach
  `fortschritt.db.defekt` + Meldung an Sentry falls aktiv).
  `ProgressController` lädt beim Start (`ladenAusStore`), serialisiert alle
  Schreib- und Reset-Vorgänge in einer geordneten Kette (`ausstehendeSpeicherungen`)
  und löscht bei „Nochmal von vorn“ (`resetAll`) Speicher und Datenbank
  dauerhaft. Neue Abhängigkeiten: `drift`, `sqlite3` (Native Assets für Android
  und Test-Host), sowie `drift_dev` und `build_runner` (nur Dev). Belege:
  `test/progress/drift_progress_store_test.dart` (Schema-Version, WAL,
  Neustart/Taskkill, Transaktions-Rollback bei Abbruch, Defektdatei, Reset,
  Schreib-Reihenfolge) und `test/progress/progress_persistence_app_test.dart`
  (Ende-zu-Ende-Neustart und „Nochmal von vorn“ in der echten App).
- **Bugfix – Deploy-Prüfung apk/icon (Release 1.5.0)**: Der Deployment-Lauf
  vom 07.12. (nach PR #48) scheiterte an „Prüfung apk/icon – FEHLER:
  Icon-Datei res/BW.xml fehlt im Paket“, nachdem apk/minsdk bestanden hatte.
  Befund am vorgebauten Release-APK: Die Datei `res/BW.xml` liegt gepackt
  (STORED, 448 Bytes, gültiges Adaptive-Icon-XML) und `aapt2 dump badging`
  nennt sie für alle Dichten – die Ressourcen-Optimierung von AGP/aapt2
  (`optimize`) hatte im 1.5.0-Bau alle Ressourcenpfade auf Hash-Namen
  gekürzt (`res/mipmap-anydpi-v26/ic_launcher.xml` → `res/BW.xml`); die
  Namen hängen vom gesamten Ressurcenbestand ab und hatten sich mit den
  hinzu gekommenen Sentry-Ressourcen geändert. Die Werksprüfung sucht den
  im Badging genannten Pfad im Paket; mit dem gekürzten, gewechselten Namen
  fand sie ihn nicht. Maßnahme: `android.enableResourceOptimizations=false`
  in `android/gradle.properties` – die Icon-Dateien liegen künftig unter
  ihren lesbaren Originalpfaden im APK (`res/mipmap-anydpi-v26/
  ic_launcher.xml`, `res/mipmap-mdpi/ic_launcher.png` …); Icon, Manifest
  und Spiellogik sind unverändert, `resources.arsc` wächst nur um wenige
  Hundert Byte. Dazu spiegelt `tool/verify_apk.dart` die Prüfung jetzt
  vollständig: Es liest alle Icon-Pfade aus dem Badging (`tool/apk_zip.dart`)
  und verlangt, dass jede als Eintrag im Zentralverzeichnis des APK liegt
  und ein Originalpfad ist. Vertragstest
  `test/apk_icon_pfad_contract_test.dart` (Flag in gradle.properties, Quell-
  Bestand unter res/, Auswertung von Badging und Zentralverzeichnis am
  echten APK, sofern vorhanden). Nachweis: Der Testlauf der Factory zu diesem
  Pull Request (08.12.) hat das Release-APK mit dem Flag neu gebaut – die
  zuvor gescheiterte Werksprüfung apk/icon ist dort bestanden, und `dart run
  tool/verify_apk.dart` meldet für diesen Bau „OK: minSdk 28, App-Icon-
  Einträge und Icon-Dateien im Paket“ (Icon unter
  `res/mipmap-anydpi-v26/ic_launcher.xml`, kein gekürzter Pfad); ein Bau vor
  der Änderung meldet weiter „Originalpfad=NEIN“.
- **AP3 – Versteckten Entwickler-Zugang entfernen** (Spezifikation zum Auftrag
  „Puzzle löscht Fortschritt; versteckten Entwickler-Zugang entfernen“): Der
  versteckte 5-Sekunden-Haltegriff auf der Buch-Seite, der das ganze
  Stickerbuch füllte und die „Buch voll“-Feier auslöste, ist ersatzlos
  entfernt – aus dem neuen `StickerbuchScreen`
  (`lib/ui/screens/sticker_book/stickerbuch_screen.dart`) und dem alten
  `BookScreen` (`lib/screens/book/book_screen.dart`), nicht hinter
  `kDebugMode`. Mit ihm fielen der Timer, die Pointer-Listener, die
  Füll-Hilfsfunktionen, die Rückrufe `onBuchVoll`/`onBookFilled` und die
  allein dafür vorhandene Controller-Haltung des neuen Screens; `HomeShell`
  verdrahtet keinen Stickerbuch-Rückruf mehr. Drücken und Halten (egal wie
  lange) hat jetzt keinerlei Wirkung; Blättern, Sticker antippen und der
  Play-Knopf sind unverändert. Die Feier löst nur noch der reguläre Weg aus:
  15. Puzzle lösen → Belohnung → „Weiter“ (`PuzzleScreen.onCelebration`).
  Der Key `buch-seite` der Buch-Seite bleibt bestehen. Belege:
  `test/stickerbuch_halte_zugang_vertrag_test.dart` (Quell-Vertrag: kein
  `Timer`, `Listener(`, Pointer-Callback, Gesten-Erkennung, `kDebugMode`,
  keine Fortschritts-Schreibzugriffe in beiden Screens; Shell ohne
  Buch-Rückruf), `test/ui/stickerbuch_bilderbuch_test.dart` (10 s Halten auf
  der Buch-Seite: teilgefüllter und leerer Stand aus dem Scope bleiben
  unverändert, keine Ausnahme), `test/book_screen_test.dart` (dasselbe am
  alten Screen, 14 gelöste Puzzles und leeres Buch),
  `test/home_shell_test.dart` (in der echten Shell: 10 s Halten bei 14
  gelösten Puzzles füllt nichts und zeigt keine Feier, danach löst das 15.
  Puzzle sie weiterhin aus; die bestehenden Tests des regulären Feier-Wegs
  bleiben). Rot-Grün-Probe: mit den alten Screen-Dateien fallen alle fünf
  Halten-Tests. Keine neuen Abhängigkeiten, keine Änderungen an Gestaltung
  oder Assets. Die Abnahmetests `test/abnahme/ap4_buch_voll_abnahme_test.dart`
  und `test/abnahme/stickerbuch_regression_abnahme_test.dart` erreichten die
  Feier früher über den Haltegriff; die Rolle Test hat sie (PR #42) auf den
  regulären Weg umgestellt (14 gelöste Puzzles vorbelegt → 15. Puzzle per
  Touch → „Weiter“; „Feier erneut“ durch nochmaliges Puzzeln bei vollem Buch;
  „AP4/Anforderung 9“ per App-Neustart mit 15 gelösten Puzzles, dafür der
  optionale Parameter `schluessel` an `starteAppMitFortschritt` in
  `test/abnahme/abnahme_helfer.dart`) – alle ursprünglichen Prüfungen und der
  Golden bleiben. Der Abnahmetest
  der Rolle Test, `test/abnahme/halte_zugang_entfernt_abnahme_test.dart`
  (AP3-4a/4b/5 je 600×960 und 800×1280: 10-s-Halten auf der Buch-Seite lässt
  Zähler, Slots, Wizys Ansage und gespeicherten Fortschritt unverändert, keine
  Feier – im neuen Stickerbuch-Screen der echten App und im alten
  `BookScreen`; AP3-6: Feier über das 15. Puzzle → „Weiter“, „Stickerbuch
  ansehen“ zeigt 5 / 5), ist grün (8 Tests). Alle drei Arbeitspakete des
  Auftrags sind damit umgesetzt.
- **Bugfix – Deploy-Laufzeit von `flutter test` (Release 1.5.0)**: Kein
  Fehler in der App – der Deployment-Lauf vom 07.12. riss das 45-Minuten-Limit
  des Schritts `flutter test`: Die Suite läuft seriell (`concurrency: 1`,
  damit nur ein Gradle-Bau zur Zeit läuft) und braucht ohne Bau rund 17–20
  Minuten; in `release_apk_abnahme_test.dart` (N8-2) kommt der Release-Bau
  des APKs dazu, wenn das Artefakt im frischen Checkout fehlt (11–25 Minuten,
  je nach Last des Runners). Maßnahme: lokaler Gradle-Build-Cache
  (`org.gradle.caching=true` in `android/gradle.properties`), siehe
  „Deployment“. Offen: Auf einem nebenbei belasteten Runner (der
  Deployment-Lauf brauchte für dieselben Tests rund 2,8-mal so lang wie ein
  unbelasteter Lauf) bleibt das Zeitlimit knapp – das lässt sich im Repo
  nicht beheben (Läufe auf dem NAS-Runner serialisieren oder Limit anheben).
- **AP11 – Sticker-Welt (12_sticker_welten)**: Beim ersten Start erscheint
  vor dem Home die Auswahl der Sticker-Welt (`StickerWeltenScreen` in
  `lib/ui/screens/sticker_worlds/`, Entwurf 12_sticker_welten: Wiese, Wizzy
  mit „Welche Sticker möchtest du sammeln?“, zwei große Karten Prinzessinnen
  und Fahrzeuge mit je vier Stickern der Welt, Titel und rundem Pfeil-Knopf,
  darunter „Später änderbar unter „Für Eltern““). Ein Tipp auf eine Karte
  (Touch-Fläche `touch-sticker-welt-prinzessinnen`/`-fahrzeuge`, die ganze
  Karte) wählt die Welt und speichert sie dauerhaft in `sticker_welt.json` im
  App-Support-Verzeichnis (`FileStickerWeltStore`; unter `flutter test` ein
  In-Memory-Store). Später ändern Eltern die Welt im Eltern-Bereich: Die
  Karten unter „Sticker-Welt“ sind jetzt antippbar (`touch-eltern-welt-…`),
  die gewählte trägt den Ring. Die Welt bestimmt die Sticker der drei
  Mathe-Spiele – Stickerbuch (Reiter Schätze/Markt/Urkunden) und Rundenende
  („Neuer Sticker“, Aufstieg) zeigen die Grafiken der Welt aus `assets/ui/`
  (Prinzessinnen: Einhorn, Krone, Schloss, Zauberstab; Fahrzeuge: Feuerwehr,
  Rennauto, Bagger, Zug, Rakete) statt der bisherigen gemalten Embleme; je
  Spiel um eins versetzt, damit jedes Motiv erreichbar ist. Namen und
  Nummern der Sticker bleiben unverändert, das Puzzle-Buch ist nicht
  betroffen. Test-Seam: die App-Wurzel (Parameter `stickerWeltStore`); ohne eigene
  Ablage gilt unter `flutter test` „Prinzessinnen“ als bereits gewählt,
  damit alle bestehenden Prüfungen der App-Wurzel weiter auf dem Home starten
  – der erste Start ist mit einem frischen `InMemoryStickerWeltStore()`
  prüfbar. Version in `pubspec.yaml`: 1.5.0. Tests:
  `test/ui/sticker_welt_test.dart` (Modell, Ablage inkl. Datei-Store und
  Neustart, Katalog, Sticker-Bild folgt der Welt, Screen in beiden Größen
  ohne Überlauf, Touch-Ziele ≥ 72 dp; Nachbesserung PR #47: die Wizzy-Zeile
  hat den Innenabstand 34 nur einmal (der Baustein bringt ihn selbst mit,
  Entwurf `padding:0 34px` – Regressionstest „Wizzy-Zeile: Innenabstand 34 nur
  einmal“), und die Welt-Karten verlaufen 160° diagonal wie die
  Home-Spielkarten statt senkrecht (Regressionstest „Welt-Karten: Verlauf
  160°“)), `test/ui/sticker_welt_app_test.dart`
  (erster Start über die echte App, Änderung im Eltern-Bereich, Neustart,
  Sticker im Stickerbuch), opt-in-Goldens
  `test/golden/sticker_welten_golden_test.dart` (`sticker_welten_600x960/
  800x1280`, Referenzbilder liegen unter `test/golden/goldens/`, mit der
  Nachbesserung neu erzeugt). Zweite Nachbesserung PR #47 nach der
  Abnahme `test/abnahme/ap11_sticker_welt_abnahme_test.dart` (AP11-1a bis
  AP11-4, beide Größen): Die vier Sticker der Welt-Karten werden nur beim
  Malen gedreht (`_GedrehtMalen`, Render-Proxy) – Layout und gemessenes
  Rechteck des Bildes bleiben 140 × 140 wie der `<img>` des Entwurfs
  (Pixel-Goldens unverändert); die vollständigen Slots der Mathe-Reiter im
  Stickerbuch nennen den Sticker sichtbar unter dem Bild („Funkel-Juwel“,
  Fredoka 700/22, Token `buchSlotName`; der Puzzle-Reiter bleibt wie
  Entwurf 04); im Eltern-Bereich trägt die gewählte Welt in beiden Welten
  den Ring (Prinzessinnen Pink, Fahrzeuge Blau `weltFahrzeugeUnten`).
  Die vier von der Version 1.5.0 und den
  PNG-Stickern betroffenen Abnahmetests (`n13_home_abnahme_test.dart`,
  `release_build_abnahme_test.dart`, `release_apk_abnahme_test.dart`,
  `ap9_rundenende_helfer.dart`) hat die Rolle Test auf diesen Vertrag
  umgestellt; die opt-in-Referenz-Goldens `ap9_rundenende_*` im
  Abnahmeverzeichnis zeigt noch das gemalte Emblem (dort neu zu erzeugen).
- **AP10 – Eltern-Bereich mit Ton-Einstellungen (11_eltern)**: Langes
  Drücken auf den Lautsprecher-Knopf (alle Kopfleisten) öffnet den
  Eltern-Bereich als Sheet im Bilderbuch-Stil (`lib/ui/screens/parents/`):
  abgedunkelter Screen, weißes Sheet mit Griff, „Für Eltern“ und der Badge
  „langer Druck auf 🔊“, Abschnitt „Lautstärke“ mit den Preset-Segmenten
  „Standard“ (Musik und Effekte normal) und „Kindergarten“ (Effekte leiser),
  zwei getrennte Reglern für Musik und Effekte (Tippen/Ziehen auf der Bahn,
  72 dp hohe Touch-Flächen `touch-eltern-musik`/`touch-eltern-effekte`) und
  dem Abschnitt „Sticker-Welt“ (Karten Prinzessinnen/Fahrzeuge, in AP10 nur
  Darstellung – Wahl, Speicherung und Wirkung auf die Sticker folgen mit
  AP11, umgesetzt). Die Regler sind die Kanal-Verstärkungen 0–1 (`ToneSettings` in
  `lib/audio/tone_settings.dart`): Standard = Musik 0,8 / Effekte 1,0,
  Kindergarten = Effekte 0,45; ein verschobener Regler ist eine eigene
  Einstellung ohne aktivem Preset. Sie wirken sofort (Musik weich neu
  ausgerichtet, Effekte ab dem nächsten Klang), werden beim Loslassen in der
  bereits vorhandenen Ablage `audio_einstellungen.json` gespeichert (Felder
  `musik`, `effekte`, dazu `preset` für frühere Versionen) und gelten nach
  dem Neustart. `lib/widgets/sound_settings.dart` bleibt als Name
  (`showSoundSettings`, `SoundSettingsPanel`) und öffnet den Eltern-Bereich.
  Schließen: Tipp neben das Sheet, Griff ziehen oder Zurück-Taste.
  Abweichungen vom Entwurf: Die Regler-Zeilen sind 72 dp hoch (im Entwurf
  33 px mit herausragendem Daumen), dadurch ist das Sheet etwa 50 px höher
  und der Abstand der beiden Regler größer; die Regler zeigen die
  Verstärkung (80 %/100 %) statt der Illustrationswerte 45 %/70 %; das 🔊
  der Badge ist ein Lautsprecher-Symbol (kein Emoji im Bilderbuch-Stil).
  In der Titelzeile steht die Badge rechts bündig mit dem Sheet-Innenabstand
  (Freiraum zwischen Titel und Badge wie `.sp` im Entwurf).
  Tests: `test/audio/tone_settings_test.dart` (Modell, Speicherform, Store),
  `test/ui/eltern_bereich_test.dart` (Öffnen, Regler wirken und speichern,
  Neustart, Presets, Touch-Ziele ≥ 72 dp ohne Überlappung in beiden
  Größen), opt-in-Goldens `test/golden/eltern_bereich_golden_test.dart`
  (`eltern_bereich_600x960/800x1280`, `eltern_bereich_kindergarten_800x1280`),
  Abnahme `test/abnahme/ap10_eltern_abnahme_test.dart` (Entwurf, Regler,
  Golden-Layout, Touch-Ziele in beiden Größen; Pixel-Vergleich nur mit
  `GOLDENS=1` gegen `test/abnahme/goldens/ap10_eltern_600x960/800x1280.png`
  und `ap10_eltern_kindergarten_600x960/800x1280.png`). Der alte Abnahmetest
  `n9_sound_settings_ui_abnahme_test.dart` (N9-Panel) ist entfallen.
- **AP9a – Gemeinsames Rundenende im Bilderbuch-Stil (09_rundenende)**: Das
  neue `RundenEndeScreen` (`lib/ui/round_end/`) ersetzt die drei bisherigen
  Rundenende-Widgets der Schatzsuche, des Mathe-Markts und des Rechen-Duells
  (Vollbild über dem Spiel: Hintergrund `bg_wiese`, Konfetti, Kopfleiste mit
  Zurück und Lautsprecher, jubelnder Wizzy, weiße Karte mit Titel, Sternen-Reihe,
  Badges „+N XP“ und „🪙 +N“, Karte „Neuer Sticker“ mit dem Sticker-Bild des
  Stickerbuchs; unten „Nochmal“ und „Fertig →“, mindestens 72 dp). Das Duell
  füllt dieselbe Karte mit „Duell gewonnen!“/„Knapp!“, der Zeile mit dem
  Spielstand, XP nur bei Sieg, der Detail-Zeile (Punkte, beste Serie, Level)
  und beim Aufstieg der Urkunde-Karte – ohne Sternen-Reihe. Alle Keys
  (`schatz-rundenende`, `markt-xp`, `duell-aufstieg` …) bleiben unverändert.
  Tests: `test/ui/round_end_view_data_test.dart`,
  `test/ui/runden_ende_bilderbuch_test.dart` (Aufbau, Maße, Touch-Ziele
  ≥ 72 dp, Innenabstand der Karte in beiden Zielgrößen). Die opt-in-Goldens
  mit Rundenende in `test/golden/` (`schatzsuche_rundenende_`,
  `markt_bilderbuch_rundenende_`, `duell_rundenende_`, dazu `schatzsuche_spiel_`
  und `duell_arena_` im Bilderbuch-Look mit geladenen Schriften und
  Lautsprecher-Knopf) sind neu erzeugt; ihre Tests prüfen immer die Struktur
  („Runde geschafft!“ bzw. „Duell gewonnen!“, Sterne als `stern`/`stern_leer`-
  Grafiken, Keys `<id>-xp`, `<id>-muenzen`, `<id>-sticker-name`). Nachbesserungen
  (Review und Test, PR #39): Der Innenabstand der Karte wird nur noch einmal skaliert
  (bei 600×960 30/33 dp statt 22,5/24,75); die Ränder der Karten-Blöcke
  kollabieren wie im Entwurf (Sterne → Badges 18 dp statt 28); „Nochmal“
  startet in der Schatzsuche und im Mathe-Markt die frische Runde im selben
  Screen (kein Seitenwechsel, das Rundenende verschwindet mit dem Tap), das
  Duell behält den Routenwechsel. Abnahme der Rolle Test:
  `test/abnahme/ap9_rundenende_abnahme_test.dart` (AP9-1 bis AP9-5, beide
  Größen, echte App, Referenz-Goldens `ap9_rundenende_600x960/800x1280`);
  die älteren Abnahmetests mit den bisherigen Rundenende-Texten sind
  umgestellt.
- **AP2 – Übrige ProgressState-Übergänge absichern** (Spezifikation zum
  Auftrag „Puzzle löscht Fortschritt; versteckten Entwickler-Zugang
  entfernen“): Audit aller Übergänge in `lib/progress/progress_state.dart`
  und dort, wo Übergänge sonst definiert sind. Ergebnis: Die fünf
  bewahrenden Übergänge (`registerSolvedPuzzle`, `erfasseMatheAntwort`,
  `belohneSchatzRunde`, `belohneMarktRunde`, `belohneDuellRunde`) bauen den
  neuen Zustand bereits über `copyWith`; `ProgressController` ist eine dünne
  Hülle ohne eigene Konstruktion; `reset` bleibt die benannte Ausnahme. Das
  eingebettete `Lernstand` in `lib/mathe/lernstand.dart` konstruierte in
  `erfasse` noch direkt (`Lernstand(klasse: …, fenster: …)`) – dasselbe
  Muster wie der AP1-Fehler, ohne Datenverlust, weil das Modell nur zwei
  Felder hat. Es bekommt jetzt `copyWith` und `erfasse` nutzt es. Belege in
  `test/progress/progress_state_uebergaenge_test.dart` (24 Tests): je
  Übergang mit dem voll vorbelegten Stand nur die eigenen Felder geändert
  (auch am Sticker-Maximum, beim Aufstieg, in Gold, bei Niederlage),
  `copyWith` je Feld einzeln vollständig und im Gleichlauf mit der
  Feldliste des Helfers, Quell-Vertrag, dass kein Übergang den Konstruktor
  direkt ruft (Rot-Grün-Probe: mit altem Muster fallen fünf Tests), der Weg
  über den Controller, `Lernstand.copyWith`. `flutter analyze` ohne Befund;
  die betroffenen Suiten (Progress, Mathe-Lernstand, Schatzsuche, Markt,
  Duell, Home, AP1-Abnahme) laufen grün. Keine neuen Abhängigkeiten.
  Nachbesserung (Runde 1: `flutter test` der Factory lief ohne Fehlschlag
  ins 25-min-Limit): Der in der APK-Abnahme angestoßene Release-Build
  hinterließ einen Gradle-Daemon mit 8 G Heap plus Kotlin-Daemon im Speicher
  des NAS-Runners; die folgenden Suiten (`test/golden`) krochen (Minuten
  statt Sekunden je Test). `android/gradle.properties` jetzt ohne
  dauerhaften Daemon (`org.gradle.daemon=false`), Kotlin in-process, Heap
  4 G. Release-Build mit dem Registry-Befehl neu verifiziert (25,8 MB);
  Kontrolllauf APK-Abnahmen mit In-Test-Build plus der betroffenen Golden-
  Suiten grün (1:19 min). Offen: AP3 (5-s-Halte-Zugang im Stickerbuch
  entfernen).
- **AP1 – Puzzle lösen ohne Fortschrittsverlust** (Spezifikation zum
  Auftrag „Puzzle löscht Fortschritt; versteckten Entwickler-Zugang
  entfernen“): `registerSolvedPuzzle` in `lib/progress/progress_state.dart`
  erzeugte den neuen Zustand über einen direkten Konstruktoraufruf
  `ProgressState(solvedPuzzles: …)` – alle nicht genannten Felder fielen auf
  die Startwerte, nach jedem gelösten Puzzle standen XP, Münzen, Liga,
  Urkunden, Schatz- und Markt-Sticker sowie die Klasse wieder am Anfang.
  Jetzt läuft der Übergang über `copyWith(solvedPuzzles: solvedPuzzles + 1)`:
  Geändert wird nur `solvedPuzzles` (und der daraus abgeleitete Sticker-
  Fortschritt), alles andere bleibt. Der bisher private Kopier-Helfer ist das
  öffentliche `ProgressState.copyWith({… alle neun Felder …})`, das alle
  Übergänge nutzen (`registerSolvedPuzzle`, `erfasseMatheAntwort`,
  `belohneSchatzRunde`, `belohneMarktRunde`, `belohneDuellRunde`); `reset`
  bleibt die bewusste Ausnahme. Tests in `test/progress/`:
  `fortschritt_helfer.dart` hält die Feldliste aller Fortschritts-Werte an
  einer Stelle (`expectErhalten(before, after, geaendert: {…})` vergleicht
  alle Felder außer den genannten, `vollerStand` ist ein voll vorbelegter
  Zustand, `sammleMatheBelohnungen` sammelt Liga/Urkunde, Schatz- und Markt-
  Sticker, XP, Münzen und Klasse 2 über die echten Übergänge);
  `progress_state_fortschritt_test.dart` (12 Tests: nur `solvedPuzzles`
  ändert sich, Sticker-Fortschritt rückt weiter, mehrere Puzzles, volles
  Buch, `copyWith()` identisch, Ablauf Mathe-Belohnungen → Puzzle auf Logik-
  und Controller-Ebene, der Helfer meldet das alte Fehler-Muster mit allen
  acht verlorenen Feldern); `puzzle_screen_fortschritt_test.dart` (echter
  `PuzzleScreen`, neun Touch-Drags: Controller-Zustand, Stern-/Münz-Pille
  der Kopfleiste und Belohnung zeigen danach unverändert die gesammelten
  Werte). Der Abnahmetest Mathe → Puzzle in `test/abnahme` schreibt die
  Rolle Test. Keine neuen Abhängigkeiten. Offen (in AP2 umgesetzt): Audit der
  übrigen Übergänge je mit Test, copyWith-Vollständigkeit; offen: AP3 (5-s-
  Halte-Zugang im Stickerbuch entfernen).
- **AP8 – Liga-Übersicht im Bilderbuch-Stil (08_ligen)**: Die `LigaScreen`
  (`lib/games/duell/liga_screen.dart`, über das Liga-Badge im Duell erreichbar)
  zeigt auf der Arena (`bg_arena`) die Kopfleiste „Ligen“ (weißer Titel,
  Zurück-Knopf, Lautsprecher), Funki (`drache_freut`, 220 hoch), die vier
  Liga-Karten von Gold oben bis Holz unten mit den Medaillen aus `assets/ui/`
  (`liga_holz` … `liga_gold`): die aktuelle Liga mit Gelb-Ring, drei
  Sieg-Kreisen („Siege“) und dem Bonbon-Knopf „Spielen“ (zurück ins Duell),
  geschaffte mit „Urkunde geschafft!“, gesperrte grau und halb durchsichtig
  mit „Noch gesperrt“; unten Wizzys Sprechblase („Noch 1 Sieg bis zur
  Silber-Urkunde!“). Neue Bausteine in `lib/ui/screens/duel/`
  (`liga_karte.dart`, `sieg_kreise.dart`, `liga_keys.dart`), Tokens für die
  Ligen in `lib/app_theme.dart`; `Kopfleiste` hat den optionalen Parameter
  `titelFarbe`, `BonbonKnopf` die optionalen Parameter `textStil` und
  `innenabstand`. Bestehende Keys (`liga-zurueck`, `liga-karte-<i>`,
  `liga-urkunde-<i>`, `liga-status`) bleiben; die Titel „Ligen & Urkunden“,
  „Urkunde gesammelt“ und „N Siege bis zum Aufstieg“ gibt es nicht mehr.
  Nachbesserung (Test PR #35): Die Leiste belegt über den neuen
  `Kopfleiste`-Parameter `entwurfsHoehe` auch bei 600×960 nur ihre
  Entwurfshöhe (28 + 72 im Maßstab); die 72-dp-Knöpfe ragen dort 18 dp in
  den freien Rand neben Funki und bleiben antippbar – vorher drängten sie
  die Karten in Wizzys Sprechblase (Gelb-Ring der Holz-Liga überdeckt).
  Tests: `test/ui/ligen_bilderbuch_test.dart` (Aufbau, Zustände, 72 dp in
  800×1280 und 600×960, freier Raum unter dem Ring, Tipp im überhängenden
  Teil des Knopfs), `test/ui/bausteine_test.dart` (`Kopfleiste` mit
  `entwurfsHoehe`), opt-in-Goldens `test/golden/ligen_golden_test.dart`.
- **AP7a – Rechen-Duell im Bilderbuch-Stil: Screen 07_rechen_duell (Teil 1
  von AP7)**: Der `DuellScreen` (`lib/games/duell/duell_screen.dart`) zeigt
  die Arena mit Hintergrund `bg_arena`, die Kopfleiste mit Zurück-Knopf,
  Liga-Badge (Medaille + Name, Tippen öffnet die Liga-Übersicht – der bisherige
  Liga-Knopf des alten Look) und Lautsprecher, die Spielerkarten „Du“ (Wizzy)
  und „Funki“ (Drache) mit je fünf Sternen und „VS“, die Badges „N richtig ·
  ×M“ (Orange-Verlauf mit Flamme) und „N Punkte“, Funki als Grafik
  (`drache_denkt`/`drache`/`drache_freut`) mit Sprechblase („Hmm … 6 mal 4 …“,
  „Ich hab’s! 24“, „Hmm … vielleicht 28?“), das Spruch-Band „6 × 4 = ⍰“ und
  die Antwort-Blasen (128 hoch, ≥ 72 dp). Nach einem Treffer steht das
  Lob-Band an Stelle des Bands, nach einer falschen Antwort der Hinweis über
  der Arena (Wobble, kein Abzug). Neue Bausteine in `lib/ui/screens/duel/`
  (LigaBadge, SpielerKarte, SerieBadge, DracheArena, DuellFrageBlock,
  DuellKeys/DuellTexte), Tokens für Duell in `lib/app_theme.dart`,
  Seed-Seam `duellSeed` (App-Wurzel/`HomeShell`, wie `schatzSeed`).
  Bestehende Keys bleiben (`duell-zurueck`, `duell-spruch`, `duell-antwort-<n>`
  …); `duell-liga-info` liegt jetzt auf dem Liga-Badge, der Titel
  „Blitz-Rechen-Duell“ und das Level-Badge des alten Look entfallen.
  `DuellRundenEnde` steht bis AP9 im bisherigen Look (eigene Datei
  `lib/games/duell/duell_runden_ende.dart`, über `duell_screen.dart`
  exportiert), seine Knöpfe sind jetzt 72 dp hoch. `test/duell/
  duell_screen_test.dart` ist an den neuen Look angepasst (Liga-Badge statt
  Titel, Spruch unter `duell-zauberspruch`) und prüft in beiden Zielgrößen,
  dass die Ink-Fläche des Liga-Badges das 72-dp-Touch-Ziel komplett füllt
  (auch ober- und unterhalb des 60-dp-Bandes tappbar – Nachbesserung aus dem
  Test-Lauf). `flutter analyze` ohne Befund;
  `flutter test` für Duell, Bausteine, Schatzsuche, Markt, Home-Auswahl und
  die Abnahmen AP5/AP6/N13 grün. Offen (AP7b): eigene AP7-Tests (Aufbau,
  72-dp-Messung in allen Zuständen, Seed-Vertrag, Pixel-Goldens 07), Abnahme
  der alten N12-Duell-Tests (Test-Rolle), Sichtprüfung.

- **AP1 – App mit und ohne Fehlerberichte starten** (Spezifikation
  „Fehlerberichte an Sentry“, erste Umsetzung der Fehlerberichte): Neue
  Abhängigkeit `sentry_flutter` (pub.dev; bringt `package_info_plus` für die
  App-Version im Bericht mit). `lib/fehlerberichte/fehlerberichte.dart`
  entscheidet rein per `fehlerberichteAktiv(dsn)` (aktiv genau bei `https://`
  nach `trim()`), `app_start.dart` startet die App ohne Schlüssel exakt wie
  bisher ohne jeden Sentry-Aufruf und mit Schlüssel über den injizierbaren
  Starter (`SentryFlutter.init` mit `appRunner`, App-Start erst nach der
  Initialisierung; scheitert sie, startet die App ohne Sentry).
  `sentry_optionen.dart` setzt die Optionen des Auftrags (Umgebung aus
  `FEHLERBERICHTE_UMGEBUNG`, `sendDefaultPii`/Screenshot/View-Hierarchie aus,
  `tracesSampleRate = 0`, kein Replay, kein Feedback) und zusätzlich die
  Datenschutz-Filter für Breadcrumbs (Allow-Liste nur `navigation`/`error`,
  alle automatischen Breadcrumb-Quellen des SDK aus). `main.dart` liest die
  Bau-Konstanten und ruft `starteApp`. Tests in `test/fehlerberichte/`
  (Entscheidung, Options, Ablauf mit aufzeichnendem Starter, echtes `main()`
  ohne Schlüssel im Widget-Test – 28 Tests, kein Netzwerk, Sentry bleibt
  inaktiv). Nachbesserung (Review): Der Satz „bis AP2 sendet auch ein Bau
  mit Schlüssel noch nichts" war falsch – das Sentry-SDK merged INTERNET
  bereits zur Bauzeit; der Release-Bau (Registry-Befehl mit
  Platzhalter-Schlüssel, 25,8 MB) lief jetzt und das gemergte Manifest
  enthält genau `android.permission.INTERNET` (aus
  `io.sentry:sentry-android-core`) sowie die app-interne, von AndroidX
  eingetragene `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` – keine weitere
  Berechtigung. INTERNET zusätzlich im Quell-Manifest ist seit AP2 umgesetzt.
  Navigations-Breadcrumbs sind seit AP4, die Meldung der bewusst abgefangenen
  Fehler seit AP3 umgesetzt.

- **AP6b – Nachbesserung zu PR #32: Geld-Schlitten aufsteigend wie im
  Entwurf 06**: `GeldSchlitten.aufReihen` (`lib/ui/screens/market/
  geld_schlitten.dart`) sortiert den Nennwert jetzt aufsteigend – oben die
  kleine, unten die große Reihe, in der Reihe links klein, rechts groß
  (Klasse 1: 1/2/5 € über 10/20/50 €, Klasse 3: 1/2/5/10/20 € über
  50/100/200/500 €); vorher lag das große Geld links (50/20/10 € über
  5/2/1 €). Die Stücke sind über ihre Keys erreichbar, die Reihenfolge
  ändert an den Abläufen nichts; Schlitten-Höhe und Touch-Flächen (≥ 72 dp)
  sind unverändert. Neu `test/ui/geld_schlitten_test.dart` (Reihen-Regeln
  für Klasse 1 und 3, unveränderte Eingabeliste, Anordnung am Bildschirm in
  beiden Zielgrößen). Die opt-in-Goldens `test/golden/goldens/
  markt_bilderbuch_*.png` und `markt_bilderbuch_rundenende_*.png` sind neu
  erzeugt (mit `GOLDENS=1` pixelgleich).

- **AP6b – Nachbesserung zu PR #32: Regal mit drei Waren wie im Entwurf 06**:
  Beim Kunden-Auftrag standen bisher zweimal dieselbe Ware im Regal („Ich
  nehme den Apfel und den Apfel“), weil `MarktSzenarien` die zweite Ware am
  Index `shift + 3` holte und der Katalog nur drei Einträge hat. Jetzt stehen
  drei verschiedene Waren mit Preisschild im Regal – Apfel, Ball, Buch –, und
  Wizzys Satz nennt zwei davon („Ich nehme den Ball und das Buch. Wie viel
  kostet das?“): `MarktAuftrag.waren` bleibt die beiden Waren des Auftrags
  (Preise = Operanden, Zielbetrag = Summe), neu kommt `dekoWare` (dritte
  Ware, eigener Preis zwischen 1 € und dem teureren Auftragspreis, nie
  mitgerechnet) und der Getter `regal` (alles, was im Regal steht);
  `WarenRegal` rendert `regal`. Verkäufer (eine Ware), Vielfach-Kauf,
  Stapel-Vergleich und Teilen sind unverändert. Der zusätzliche
  Zufallsschritt für den Preis der dritten Ware verschiebt die Folgezustände
  der geseedeten Runde – die Referenz-Goldens `ap6_mathe_markt_*` und
  `markt_bilderbuch_*` müssen neu erzeugt werden. Neu
  `test/ui/markt_regal_test.dart` (drei verschiedene Waren mit Preisschild in
  beiden Zielgrößen, gleichmäßig verteilt, Satz nennt zwei davon, Verkäufer
  mit einer Ware) und zwei Unit-Tests in `test/markt/runde_test.dart`
  (Regal-Regeln über vier Klassen × zwölf Seeds, dritte Ware nur beim
  Kunden). `flutter analyze` ohne Befund; die Abnahme
  `ap6_mathe_markt_abnahme_test.dart` ist in beiden Zielgrößen komplett grün
  (AP6-1a bis AP6-4).

- **AP6b – Nachbesserung zu PR #32: Stapel-Karten ohne Überlauf**: Die
  Stapel-Karten des Stapel-Vergleichs und des Teilen-Szenarios
  (`StapelKarte` in `lib/ui/screens/market/waren_regal.dart`) legen ihre
  Äpfel nicht mehr in ein fließendes `Wrap` mit fester Kante 44, das ab zehn
  Äpfeln eine vierte Reihe hinter dem Preisschild versteckte, sondern in ein
  gerechnetes Raster (`StapelRaster.planen`, reine Funktion): Von allen
  Rastern (1 … n Spalten, so viele Reihen wie nötig) das mit der größten
  Kante – höchstens 44 × Maßstab –, bei gleicher Kante das mit den wenigsten
  Reihen, dann Spalten; das Raster passt rechnerisch in Breite und Höhe der
  Bildfläche (Konvention „Nichts darf überlaufen“). Bis neun Äpfel bleiben
  drei Reihen mit Kante 44, zehn bis zwölf liegen als 4 × 3 mit Kante 40
  (800-Rahmen) bzw. 4 × 3 mit Kante 30 (600 × 960); vier Äpfel liegen als
  2 × 2 statt 3 + 1. Wort-Karten („Tüten“) planen kein Raster. Der
  Kassen-Zustand und seine Goldens (`ap6_mathe_markt_*`,
  `markt_bilderbuch_*`) sind unverändert, die Stapel-Karten sind keine
  Touch-Ziele. Neuer Test
  `test/ui/markt_stapel_raster_test.dart` (Raster-Regeln, „jedes geplante
  Raster passt in Breite und Höhe“ über sechs Innenräume × 1–12 Äpfel,
  Widget-Tests der Karte in beiden Zielgrößen mit der Überlauf-Prüfung der
  Abnahme AP6-3b, Wort-Karte). `flutter analyze` ohne Befund; die Abnahme
  `ap6_mathe_markt_abnahme_test.dart` ist in beiden Zielgrößen komplett grün
  (AP6-1 bis AP6-4).

- **AP6b – Mathe-Markt im Bilderbuch-Stil: Screen 06_mathe_markt (Teil 2 von
  AP6, Nachbesserung zu PR #32)**: `MarktScreen` (`lib/games/markt/stand_screen.dart`)
  zeigt den Entwurf: Kopfleiste ohne Titel, Markise, Waren-Reihe mit den
  Grafiken Apfel/Ball/Buch (neuer Warenkatalog in `MarktSzenarien`) und
  Preisschildern, Holzbalken, Wizzy-Sprechblase mit dem Satz je Szenario
  (`MarktSatz`, Waren und Geldbeträge in Lila-Dunkel), Tisch-Karte mit
  echten Euro-Grafiken und Summe, Geld-Schlitten (Nennwert aufsteigend wie im
  Entwurf, Reihe 1/2/5 € über 10/20/50 €, Höhe über `GeldSchlitten.hoeheFuer`
  gerechnet),
  Bonbon-Knöpfe „Zurück“/„Bezahlen“, Antwort-Blasen für Stapel-Vergleich und
  Teilen; im Lob jubelt Wizzy („Super! Die Kasse klingelt!“), ein falscher
  Betrag lässt die Tisch-Karte orange wackeln. `MarktLayout` teilt den Restplatz
  (maximal 40 vor der Blase, der Rest vor den Knöpfen). Die Wizzy-Sprechblase
  misst ihren Satz und schrumpft bei drei Zeilen den Innenabstand, damit die
  Zeile so hoch bleibt wie Wizzy (`textKey` für die Lob-Zeile). `InkFlaeche`
  (`lib/ui/widgets/ink_flaeche.dart`) bringt Material/InkWell der Bausteine
  nur mit, wenn oben kein Material liegt. Seed-Seam `marktSeed` an
  der App-Wurzel/`HomeShell` (wie `schatzSeed`). Die Abnahme
  `ap6_mathe_markt_abnahme_test.dart` (AP6-1 bis AP6-4, beide Zielgrößen) ist
  grün. Die alten Widget-Tests `test/markt/stand_screen_test.dart` sind auf
  den Bilderbuch-Screen umgestellt (Abläufe im kleinsten Zielgerät 600×960,
  Layout-Checks und Touch-Ziele ≥ 72 dp in beiden Zielgrößen, Key-Stabilität,
  Wizzys Satz statt Zetteltext, Schriften der App geladen – mit der doppelt
  so breiten Test-Schrift brächen die Sätze in vier Zeilen und die Zeile
  liefe über); der opt-in-Golden `test/golden/markt_golden_test.dart` zeigt
  den Bilderbuch-Markt (Referenzen `markt_bilderbuch_*.png` und
  `markt_bilderbuch_rundenende_*.png`, die alten `markt_stand_*`/`
  markt_rundenende_*` sind entfernt). Überholt und der Rolle Test gemeldet:
  `test/abnahme/n11_markt_abnahme_test.dart` (N11-1..4) und
  `test/abnahme/n11_markt_ui_abnahme_test.dart` – sie erwarten den Titel
  „Mathe-Markt“, den Münz-Beutel `markt-geldbeutel`, Zetteltexte wie
  „3 € + 4 €“ und die alten Goldens. Offen bis AP9: das Rundenende des
  Markts im bisherigen Look. `flutter analyze` ohne Befund, alle Tests grün.

- **AP6a – Mathe-Markt im Bilderbuch-Stil: Grundlagen (Teil 1 von AP6, noch
  nicht im Screen verbaut)**: Tokens für den Entwurf `06_mathe_markt` in
  `lib/app_theme.dart` (Markise, Waren-Reihe, Preisschild, Holzbalken,
  Tisch-Karte, Geld auf dem Tisch, Geld-Schlitten, Knöpfe, Antwort-Blasen,
  Stapel-Karten, Farben Balken/Tisch/Geld-Schatten/Fallback-Scheine, Schriften
  `preisSchild`/`tischSumme`/`tischZeile`/`tischHinweis`/`stapelWort`/
  `euroSchein`, Asset-Konstanten der Euro-Münzen `muenzeE1/E2/C10/C20/C50`).
  Bausteine in `lib/ui/screens/market/` (noch von keinem Screen benutzt, der
  Markt zeigt weiter den bisherigen Look): `EuroGeld` ordnet jeden Nennwert
  der echten Euro-Grafik zu (1 €, 2 € Münzen; 5 €, 10 €, 20 € Scheine – die
  5 €/10 € der Kasse heißen im Key weiter `markt-muenze-*`), 50–500 € ohne
  Grafik als `FallbackSchein` in der Farbe des echten Scheins;
  `GeldStueckBild` (Bild mit Schatten, Scheine drehbar), `GeldStueckKnopf`
  (Touch-Fläche ≥ 72 dp, Key `markt-muenze-<n>`/`markt-schein-<n>`),
  `PreisSchild`, `Ware`, `StapelKarte`, `WarenRegal` (Waren je Szenario),
  `TischKarte` mit `TischGeldLayout` (Geld in höchstens zwei Reihen, Summe
  `markt-summe`, Hinweis `markt-hinweis` in Orange, Wobble, Lob-Schein),
  `GeldSchlitten` (Reihen zu drei, ab sieben Stücken zu fünf; Stücke schrumpfen
  mit dem Platz, nie unter 72 dp), `AntwortBlase` (`touch-antwort-markt-<n>`,
  Wobble), `MarktLayout` (Höhen des Screens als reine Rechnung: Waren-Grafik
  72–150 je nach Restplatz) sowie `MarktSatz` (Wizzys Satz je Szenario mit
  hervorgehobenen Waren und Geldbeträgen). `WizzySprechblase` hat die
  Parameter `textSpan` (hervorgehobene Wörter) und `blaseKey`; `MarktWare`
  die Felder `artikel`/`plural` (Standardwerte, Katalog unverändert).
  `flutter analyze` ohne Befund; die bestehenden Tests (Theme, Bausteine,
  Stickerbuch, Markt, Spieleauswahl) sind grün. Offen (AP6b): der Screen
  `MarktScreen` im Bilderbuch-Stil (Markise, Waren mit Preisschildern,
  Sprechblase, Tisch-Karte, Geld-Schlitten, Knöpfe „Zurück“/„Bezahlen“,
  Antwort-Blasen für Vergleich/Teilen), Warenkatalog auf die Grafiken
  Apfel/Ball/Buch, Seed-Seam für Goldens, Widget-Tests der Bausteine, README.

- **AP5a – Schatzsuche im Bilderbuch-Stil (Teil 1 von AP5: Screen
  05_schatzsuche mit Karte, Truhen, Fackel-Pille, Spruch-Band und
  Antwort-Kristallen)**: Der Screen `SchatzsucheScreen` (Name, Konstruktor
  `klasse`/`rng`/`runde` und Import-Pfad `lib/games/schatzsuche/screen.dart`
  bleiben, die Datei leitet nur weiter) steht in
  `lib/ui/screens/treasure_hunt/schatzsuche_screen.dart`: Hintergrund
  `bg_karte`, Kopfleiste mit rundem Zurück-Knopf (zusätzlich Key
  `schatz-zurueck`), der neuen Fackel-Pille (eine Flamme je Truhe, geöffnete
  in Farbe, Rest grau – Truhen-Fortschritt statt Titel „Zahlen-Schatzsuche“)
  und Lautsprecher (`touch-ton`, lang drücken: Ton-Einstellungen); auf der
  Karte die Truhen als PNG (`truhe`/`truhe_offen`): oben die zuletzt
  geöffnete (200), in der Mitte die aktuelle (180) mit Wizzy (120) daneben,
  darunter die nächste (150, 85 %) – Plätze wie im Entwurf (`schatz_slots.dart`,
  reine Rechnung mit Zwischenwerten fürs Nachrücken); unten Badge
  „Zauberspruch“, Spruch-Band „7 + 5 = ?“ (Rechenzeichen in Lila, der
  Aufgabentext bleibt genau ein `Text` unter `schatz-zauberspruch`) und die
  3–4 Antwort-Kristalle (`touch-antwort-<n>`, zusätzlich `schatz-antwort-<n>`,
  150 dp hoch, Zahl in Fredoka 700/52). Falsche Antwort: der getippte
  Kristall wackelt orange, der Hinweis „Fast! Probier es nochmal.“ steht in
  der Badge-Zeile (`schatz-hinweis`); richtige Antwort: Lob-Band „Super! Die
  Truhe ist offen!“ (`schatz-lob`), Konfetti, Wizzy läuft zur nächsten Truhe,
  die Karte rückt nach (300 ms). `SchatzWelt` (Flame) treibt weiter die
  Rundenlogik über `tick`, die Öffnungs-Animation (0,45 s), den Lauf und das
  Nachrücken (`SchatzKarteAnsicht`) und malt nur noch Konfetti
  (durchsichtiger Hintergrund); die Karte selbst malt `SchatzKarte` als
  Flutter-Widgets (`Transform`/`Opacity`, Bilder in Anzeige­größe dekodiert).
  Das Rundenende zeigt bis AP9 das bisherige `RundenEnde` (nach
  `runden_ende.dart` verschoben, Keys unverändert). `Kopfleiste` hat die
  Parameter `mitte` und `zurueckKey`, `SpruchBand` den Parameter `inhalt`,
  `BilderbuchBadge` den Parameter `stil`; Tokens in `lib/app_theme.dart`
  (Fackel-Pille, Fragen-Block, Truhen-Plätze, Wizzy, Glühen, Zeiten, Schrift
  `lob`/`hinweis`). Tests: `test/ui/schatzsuche_bilderbuch_test.dart` (19:
  Plätze und Glühen-Regel, Fackel-Pille, Zauberspruch-Text, SpruchBand mit
  `inhalt`, Aufbau des Screens in der echten App bei 800×1280, 600×960 und
  520×915 ohne Überlauf mit Maßen des Entwurfs, Regression der Truhen-Plätze
  (aktuelle und nächste Truhe sowie Wizzy auf den Entwurfs-Plätzen × Maßstab
  bei allen drei Größen – der 18-dp-Fehler aus dem Review), Touch-Ziele ≥
  72 dp, Bildschirmfotos
  `build/abnahme-bilder/ap5-schatzsuche-entwurf-*.png`),
  `test/schatzsuche/schatzsuche_screen_test.dart` auf den Start ohne Titel
  umgestellt, `test/ui/theme_bilderbuch_test.dart` prüft die neuen Dateien auf
  Tokens. Überholt und der Rolle Test gemeldet: `test/abnahme/
  n10_schatzsuche_abnahme_test.dart` erwartet den Titel „Zahlen-Schatzsuche“
  in der Kopfleiste. Nachbesserung (Review PR #31): Der Inhalt liest den
  Bilderbuch-Maßstab jetzt unter der `BilderbuchSkala` (Builder) – auf
  600 × 960 hingen Truhen und Wizzy vorher 18 dp zu tief; die Konfetti-Mitte
  der aktuellen Truhe rechnet `SchatzKarteAnsicht` selbst aus dem Karten-
  Maßstab (`karteEinrichten`, kein Schreiben im Build der Karte, ohne
  Widget-Cache); die App-Wurzel in `lib/main.dart` hat den Parameter
  `schatzSeed` (ebenso `HomeShell.schatzSeed`) – die Test-Seam für einen
  fest geseedeten Zufallsgenerator der Schatzsuche (pixelstabiler Golden
  des Frage-Zustands); die Knöpfe „Nochmal“/„Fertig“ des Übergangs-
  Rundenendes sind 72 dp hoch; Literale (Band-Innenabstand, Zahl-Versatz,
  Wackeln) liegen in Tokens; die Truhen-Plätze sind als Regressionstest
  festgenagelt (siehe oben); dieser Text nennt die App-Wurzel wie überall
  ohne den alten Klassennamen (Rename-Vertrag N4 der Tests). Das warme Glühen
  der aktuellen Truhe ist gemessen so leise wie im Entwurf (Farbe ≈ Sand der
  Karte, CSS `rgba(255,236,150,.9)`), also kein Fehler. Offen (AP5b):
  Widget-Tests für Ablauf (falsch → Wobble/Hinweis, richtig →
  Lob/Fortschritt, Rundenende, Fertig/Nochmal), 72-dp-Messung aller Flächen,
  opt-in-Golden 05 in beiden Größen
  (`test/golden/schatzsuche_golden_test.dart` zeigt noch den alten Look,
  Referenzen `schatzsuche_spiel_*`/`_rundenende_*` veraltet); die
  Abnahme-Goldens `test/abnahme/goldens/n10_*` der Rolle Test ebenfalls.
- **AP4 – Abschluss-Feier im Bilderbuch-Stil (Entwurf 10_buch_voll)**: Ist
  das Stickerbuch voll (15. Puzzle → Belohnung → „Weiter“ oder die
  versteckte 5-s-Vorschau im Stickerbuch), zeigt die Shell über allem die
  Feier im neuen Look: `lib/ui/screens/book_complete/buch_voll_feier.dart`
  (`CelebrationScreen`; der Name und der Import-Pfad
  `lib/screens/book/celebration_screen.dart` bleiben als Weiterleitung
  erhalten). Aufbau nach Entwurf: radialer Lila-Verlauf (Mitte bei 38 % der
  Höhe), die zwölf Konfetti-Stückel des Entwurfs (fallen beim Öffnen einmal
  an ihre Stelle und ruhen dann – keine Loop-Animation; `animate: false`
  bzw. `MediaQuery.disableAnimations` lassen sie sofort ruhen), „Buch voll!“
  (Fredoka 700/64, Weiß mit Schatten), „Du hast alle 5 Sticker gesammelt.“
  (Nunito 800/28), die Krone (360) auf warmem Lichtschein mit dem jubelnden
  Wizzy (200), die Reihe der fünf Puzzle-Buch-Sticker auf halbtransparenten
  Kacheln (118, Radius 30) und unten die Bonbon-Knöpfe „Stickerbuch ansehen“
  (Gelb, Key `touch-stickerbuch-ansehen`) und „Nochmal von vorn“ (Weiß, Key
  `touch-nochmal-von-vorn`) – „ansehen“ schließt die Feier und zeigt das
  Stickerbuch, „nochmal“ setzt den Fortschritt zurück (unveränderte
  Verdrahtung in `HomeShell`). Der Screen skaliert über `BilderbuchSkala`,
  Touch-Ziele nie unter 72 dp, sehr kleine Flächen scaleDown statt Überlauf;
  Semantik „Abschluss-Feier: Buch voll!“ und „Alle 5 Sticker gesammelt“.
  Neue Tokens in `lib/app_theme.dart` (Feier-Verlauf, Textfarben, Kachel,
  Lichtschein, Maße, `feierKachel`-Radius, Schriften feierTitel/feierText,
  Konfetti-Dauer). Tests: `test/ui/buch_voll_feier_test.dart` (13: Aufbau
  bei 800×1280/600×960/520×915 ohne Überlauf, Entwurfsmaße, Rückrufe,
  Konfetti-Animation ohne Loop, Tokens, keine Literale),
  `test/celebration_screen_test.dart` auf den neuen Look umgestellt (auch
  über den alten Pfad), `test/home_shell_test.dart` auf die neuen Texte,
  Golden-Test `test/golden/buch_voll_feier_golden_test.dart` (Pixel-Vergleich
  nur mit `GOLDENS=1`, Referenzen `goldens/buch_voll_feier_600x960.png` /
  `_800x1280.png` liegen im Repo). Überholt und der Rolle Test gemeldet:
  Abnahmetests, die die alten Feier-Texte („Alle Sticker gesammelt!“ /
  „Dein Stickerbuch ist voll – 5 von 5 Stickern!“) erwarten.
- **AP3a – Nachbesserung zu PR #28 (Test: Gelb-Ring des aktuellen Slots)**:
  `BilderbuchSchatten.buchSlotAktuell` malt jetzt wie der Entwurf
  (`0 0 0 6px Gelb, 0 6px 0 6px Gelb-Dunkel, …`): Flutter zeichnet BoxShadow-
  Listen von hinten nach vorn, CSS umgekehrt – die Liste ist gedreht (weicher
  Schatten, Gelb-Dunkel-Unterrand, Gelb-Ring zuoberst), vorher lag Gelb-Dunkel
  über dem ganzen Ring. Dazu heißen die Motive des Reiters Urkunden einheitlich
  wie in den anderen Mathe-Reitern „Urkunden-Sticker“ (Semantik „Urkunden-
  Sticker 1: Holz-Urkunde“ / „Noch verborgener Urkunden-Sticker 1“), damit
  verborgene Slots in jedem Reiter am Präfix „Noch verborgener“ zu erkennen
  sind. Tests: `test/ui/stickerbuch_bilderbuch_test.dart` (18) mit Pixel-Prüfung
  des Rings an allen vier Seiten bei 800×1280 und 600×960.
- **AP3a – Stickerbuch im Bilderbuch-Stil (Teil 1 von AP3: Screen 04_stickerbuch
  mit vier Reitern, im bisherigen Rahmen der Feier)**: Der Stickerbuch-Bereich
  der Shell ist jetzt der Screen `04_stickerbuch` (`StickerbuchScreen`):
  Kopfleiste „Mein Stickerbuch“ mit Stern-Pille (XP) und Lautsprecher – kein
  Zurück-Knopf, keine Münz-Pille wie im Entwurf, zurück führt der Reiter
  „Spielen“; die Reiter-Leiste Puzzle/Schätze/Markt/Urkunden (`BuchReiterLeiste`,
  Grafik aus `assets/ui`, Keys `touch-buch-<reiter>`, Touch-Ziel nie unter
  72 dp); die Buch-Seite (warmer Verlauf, weißer Innenrand 6, Radius 44,
  Unterrand 10 in Sand) mit Titel („Puzzle-Sticker“, Fredoka 700/32), Zähler-
  Pille „2 / 5“ und dem 3-Spalten-Raster: Sticker vollständig (farbig, 170),
  aktuell (gelber Ring, Sticker grau, drei Balken in Lila, Play-Knopf `touch-
  buch-play` „Weiter puzzeln“ → Puzzeln), verborgen (gestrichelter Rand mit
  Schloss), Wizzy in der sechsten Zelle; darunter Wizys Sprechblase („Noch 2
  Puzzles bis zur Blume!“, bei vollem Buch jubelnd) und die untere Navigation.
  Die Reiter Schätze/Markt/Urkunden zeigen im selben Raster die bisherigen
  Sticker-Motive der Mathe-Spiele (Schatzsuche 0–4, Markt 0–4, Duell-Urkunden
  0–4) mit eigenem Zähler und eigener Ansage; der Wechsel ist ein reiner
  Zustandswechsel. Versteckte Vorschau weiter dabei: 5 s auf die Buch-Seite
  (Key `buch-seite`) halten füllt das Buch und öffnet die Feier. Tokens in
  `lib/app_theme.dart` (Buch-Seite, Slots, Reiter, Balken, Schloss, Schriften
  buchTitel/buchZaehler/buchReiter, Liga-Medaillen als Assets); `ZaehlerPille`
  hat optionale Maße/Stil, `WizzySprechblase` eine Wizzy-Höhe, der Titel der
  `Kopfleiste` füllt jetzt den Platz bis zu den Zählern (vorher teilte er ihn
  mit dem Spacer und kürzte „Mein Stickerbuch“). Das bisherige `BookScreen`
  ist nicht mehr in der App verbaut (Abriss offen). Tests:
  `test/ui/stickerbuch_bilderbuch_test.dart` (15), Golden-Test
  `test/golden/stickerbuch_bilderbuch_golden_test.dart` (Pixel-Vergleich nur
  mit `GOLDENS=1`; Referenzen `stickerbuch_bilderbuch_*.png` liegen noch nicht
  im Repo, einmalig mit `GOLDENS=1 --update-goldens` erzeugen),
  `test/home_shell_test.dart` auf den neuen Screen umgestellt. Offen (AP3b):
  Abnahme-Goldens 04 in beiden Größen durch die Rolle Test; Abnahmetests mit
  den alten Buch-Texten („Sticker N: T/3 Teile“, „Stickerbuch voll: 5/5“,
  „?“-Platzhalter, LongPress-Ziel „Sticker 1: 0/3 Teile“) sind überholt.
- **AP2 – Nachbesserung zu PR #27 (Review: Belohnung ohne Brett-Teile, Tokens)**:
  Während der Belohnung blendet `PuzzleScreen` die Flame-Spielfläche (Brett,
  Teile, Konfetti) sofort aus (`Opacity` 0 plus `IgnorePointer`/`ExcludeSemantics`
  um das `GameWidget`; Zustand, Game-Loop und Größe bleiben erhalten) – die
  Belohnungs-Karte steht wie in Entwurf `03_puzzle_geschafft` frei auf Wiese
  und Himmel, im Spalt zur Fortschritts-Karte sind keine Brett-Teile mehr
  sichtbar; der Erfolgsmoment (600 ms Konfetti/Brett-Hüpfer) läuft vorher
  weiter sichtbar, „Weiter“ blendet die Spielfläche wieder ein. Neue Tokens in
  `lib/app_theme.dart`: `BilderbuchFarben.schattenWeich` (Tinte 12 %, Schatten
  der Flame-Brettkarte und der Flutter-Karten, runden Knöpfe und Blasen) und
  `BilderbuchFarben.durchsichtig` (Hintergrund der Spielfläche, Fangfläche der
  Belohnung); die Konfetti-Ecken nutzen `BilderbuchRadien.konfetti` – keine
  Hex-/Radius-/TextStyle-Literale mehr in den Bilderbuch-Dateien des Puzzles
  (Quell-Prüfung in `test/ui/theme_bilderbuch_test.dart`). Neuer Widget-Test in
  `test/ui/puzzle_bilderbuch_test.dart` (Spielfläche während der Belohnung
  unsichtbar und eingabegesperrt, Runde und Größe bleiben, sofort zurück nach
  „Weiter“). Die Referenz-Goldens `ap2_puzzle_geschafft_*` der AP2-Abnahme
  (Pixel-Vergleich nur mit `GOLDENS=1`) werden nach dieser Änderung von der
  Rolle Test neu erzeugt.
- **AP2 – Nachbesserung zu PR #27 (Sichtbarkeit nach Entwurf 02/03)**: Der
  Fortschritts-Balken der Fortschritts-Karte zeigt seine Gelb-Füllung jetzt
  sichtbar (die Füllung fiel ohne `heightFactor` auf Höhe 0); die Flame-
  Spielfläche malt keinen schwarzen Hintergrund mehr (`PuzzleGame.background-
  Color()` ist transparent), damit die Wiese um Brett, Ablage und Belohnungs-
  Karte stehen bleibt wie im Entwurf; der „Weiter“-Knopf der Belohnung trägt
  den Pfeil hinter dem Text („Weiter →“, `BonbonKnopf.iconHinten`). Kein
  Abdunkeln unter der Belohnung: Das PNG zu `03_puzzle_geschafft` zeigt keins
  (nur die CSS-Quelle enthält ein `.dim`). Neue Tests in
  `test/ui/bausteine_test.dart` (Fortschritts-Balken: Füllung volle Höhe und
  Breite = Wert, Tokens; BonbonKnopf: Symbol hinter dem Text) und
  `test/ui/puzzle_bilderbuch_test.dart` (Spielfläche der Shell durchsichtig
  bei allen drei Größen, Pfeil hinter „Weiter“). Die AP2-Abnahme
  (`test/abnahme/ap2_puzzle_abnahme_test.dart`) ist grün.
- **AP2b – Puzzle und Belohnung im Bilderbuch-Stil (Teil 2 von AP2, Nachbesserung
  zu PR #27)**: Der Puzzle-Bereich der Shell ist jetzt der Screen `02_puzzle`
  (`PuzzleScreen` trägt Kopfleiste ohne Zurück-Knopf, Fortschritts-Karte
  „Sticker N · Teil T von 3“ mit Sticker und Balken, Flame-Spielfläche und
  untere Navigation mit „Spielen“ aktiv). Das Flame-Spiel malt die weiße
  Karte, gestrichelte leere Felder, eingelegte Teile mit Innenrand und
  Ablage-Teile mit weißem Stanzrand, Schatten und leichter Drehung (Anker
  Mitte); die Zellenkante passt sich der Fläche so an, dass Brett und zwei
  Ablage-Reihen (Teile ≥ 72 dp) hineinpassen. Nach dem Erfolgsmoment erscheint
  `PuzzleBelohnung` (Entwurf `03_puzzle_geschafft`): „Super gemacht!“, großer
  Sticker auf Lichtschein, drei Teile-Balken, „Sticker komplett!“ bzw. „Noch N
  Puzzles bis zum Sticker!“, Badge „+1“ mit Stern (das Badge „+10 Punkte“ des
  Entwurfs ist seit Issue 5 weg), Mint-Knopf „Weiter →“; die
  Fortschritts-Karte zeigt während der Belohnung das neue Teil, die untere
  Navigation bleibt bedienbar. Texte damit: „Sticker 1 · Teil 0 von 3“ statt
  „Sticker 1: 0/3 Teile“, „Super gemacht!“ statt „Geschafft!“ – eigene Tests
  (puzzle_screen, puzzle_success_chain, home_shell, widget, spiele_auswahl,
  icon_assets) auf die neuen Texte umgestellt. Offen: Die Rest-Teile der Ablage
  rücken nach dem Einlegen nicht zusammen (Entwurf 02 zeigt sie mittig in einer
  Reihe); das Zusammenrücken brach die Touch-Züge der Abnahme und ist wieder
  entfernt. Neue Tests: `test/ui/puzzle_bilderbuch_test.dart` (Fortschritts-
  Karte, Belohnungs-Texte und -Aufbau, Puzzle-Screen in der Shell bei
  520×915, 600×960 und 800×1280 ohne Überlauf, Touch-Ziele ≥ 72 dp, Kette
  „Weiter“ und Reiter „Spielen“). Alte Abnahmetests, die „Sticker N: T/3
  Teile“, „Geschafft!“ oder „X/3“ erwarten, sind überholt (siehe
  `abnahme_veraltet`).
- **AP2a – Puzzle im Bilderbuch-Stil: Grundlagen (Teil 1 von AP2, noch nicht
  im Screen verbaut)**: Tokens für 02_puzzle/03_puzzle_geschafft in
  `lib/app_theme.dart` (Fortschritts-Karte, Brett, Ablage, Belohnung:
  Farben, Radien, Maße, Schriften, Sticker-Assets Stern/Herz/Blume/Krone/
  Ballon). Neue Bausteine unter `lib/ui/widgets/`: `rahmen.dart` (gestrichelter
  Rahmen, geteilt mit dem Spruch-Band), `bild_filter.dart` (Sättigungs-Filter),
  `fortschritts_balken.dart`, `teile_balken.dart`, `badge.dart`;
  `lib/ui/sticker/puzzle_buch_sticker.dart` ordnet die fünf Puzzle-Buch-
  Sticker den Sticker-Nummern zu. Die `Kopfleiste` erlaubt jetzt auch ohne
  Zurück-Knopf und Stufen-Pille (so zeigt sie 02_puzzle). Screen und
  Belohnungs-Overlay sind seit AP2b im neuen Look; eigene Tests für die
  neuen Bausteine stehen noch aus.
- **AP1b – Home-Screen als Start der App (Nachbesserung zu PR #25)**: Die
  App-Wurzel nutzt `AppTheme.bilderbuch`; `lib/screens/home_shell.dart`
  hält drei Bereiche in einem IndexedStack – Home (`HomeScreen`, 01_home),
  Puzzeln und Stickerbuch – über dem Hintergrund `bg_wiese`. Die Karte
  `home-puzzle` und die drei Mathe-Karten starten die Spiele wie bisher
  (Puzzle als Bereich, Mathe-Spiele als Routen); die Reiter
  `touch-nav-spielen` (Home) und `touch-nav-buch` (Stickerbuch) und der
  Zurück-Knopf `touch-zurueck` der Kopfleiste wechseln den Bereich. Der
  Lautsprecher-Knopf `touch-ton` aller Kopfleisten schaltet den Ton, langes
  Drücken öffnet die Ton-Einstellungen (`RunderKnopf`/`Kopfleiste` haben
  dafür `onLongPress`/`onTonLang`). Das pausiert startende Flame-Puzzle
  montiert Teile und Drag-Erkennung vor der ersten Pause
  (`PuzzleGame.bereit`/`onBereit`): Der erste Zug nach dem Öffnen rastet
  direkt ein. Die App-Wurzel in `lib/main.dart` hat den Parameter
  `progressController` (Test-Seam für vorbelegten Fortschritt). Die
  Bildschirm-Textstile legen Zeilenhöhe und
  Laufweite ausdrücklich fest, damit nichts von Theme-Einstellungen abhängt.
  Angepasst (kein Abnahmetest): `test/home_shell_test.dart`,
  `test/sound_toggle_test.dart`, `test/sound_effects_test.dart`,
  `test/sound_settings_test.dart`, `test/widget_test.dart`,
  `test/home/spiele_auswahl_test.dart`, `test/icon_assets_test.dart`,
  `test/puzzle_real_asset_path_test.dart` – alle auf den Start über den
  Home-Screen. Offen: Die alte Spieleauswahl (`lib/home/spiele_auswahl.dart`,
  `KidNavBar`) ist seit AP1b nicht mehr in der App verbaut, wird aber bis zu
  ihrem Abriss in AP2/AP3 mitgetestet; Abnahmetests, die noch den Start im
  Puzzle voraussetzen, sind bei der Rolle Test zur Anpassung gemeldet.
- **AP1a – Bilderbuch-Stil: Grundlage (Tokens, Schriften, Assets, Bausteine,
  Home-Screen als Widget)**: `lib/app_theme.dart` enthält neben den
  Candy-Tokens die Bilderbuch-Tokens (`BilderbuchFarben`, `-Radien`,
  `-Masse`, `-Schatten`, `-Schrift`, `BilderbuchAssets`,
  `AppTheme.bilderbuch`) mit den Werten aus `factory/KONVENTIONEN.md` und
  `docs/design/quellen/screens.css`. `pubspec.yaml` bindet `assets/ui/` und
  die Schriften Fredoka (500/600/700) und Nunito (600/700/800) ein. Neue
  Bausteine in `lib/ui/widgets/`: `BilderbuchSkala` (skaliert die Entwurfs-
  maße 800×1280 auf kleinere Bildschirme, Touch-Ziele nie unter 72 dp) und
  `touchKey` (Key-Präfix `touch-` aller interaktiven Bausteine),
  `BilderbuchHintergrund`/`BilderbuchBild` (BoxFit.cover unten ausgerichtet,
  contain, FilterQuality.medium, dekodiert in Anzeige­größe),
  `BonbonKnopf` (96 dp, Unterrand 8 dp, Varianten mint/lila/gelb/weiß,
  drückt sich beim Tippen um den Rand nach unten), `BilderbuchKarte` (Radius
  32/40, Unterrand 6 dp), `ZaehlerPille`, `RunderKnopf` (72 dp),
  `Kopfleiste` (Zurück oder Stufen-Pille, Titel, Stern-/Münz-Pille,
  Lautsprecher), `WizzySprechblase` (mit Lautsprecher-Kreis, Tippen →
  `onSprechen`), `SpruchBand` (132 dp, Fredoka 76, gestrichelte Lücke),
  `UntereNavigation` (Reiter Spielen/Stickerbuch, 104 dp, Keys
  `touch-nav-spielen`/`touch-nav-buch`), `SterneReihe` (Sterne je
  Fortschrittsdrittel, aufgerundet). `lib/ui/screens/home/home_screen.dart`
  baut daraus den Home-Screen nach Entwurf `01_home` (Stufen-Pille = Klasse,
  Stern-Pille = XP, Münze = Münzbestand, Karten `home-puzzle`,
  `home-schatzsuche`, `home-markt`, `home-duell` mit Illustration, Sternen
  und Zähler „7 / 15“). Noch nicht Start der App (AP1b). Tests:
  `test/ui/theme_bilderbuch_test.dart`, `test/ui/bausteine_test.dart`,
  `test/ui/home_screen_test.dart` (Aufbau, Zähler-Bindung, Rückrufe,
  Touch-Ziele ≥ 72 dp bei 800×1280, 600×960, 520×915, kein Überlauf),
  `test/golden/home_bilderbuch_golden_test.dart` (Opt-in-Goldens
  `home_bilderbuch_600x960.png`/`_800x1280.png` mit geladenen Schriften).
- **N13 – Home-Screen-Spieleauswahl + Querschnitts-Politur + Release
  1.4.0-1**: Der Home-Screen zeigt die finale Auswahl aller vier Spiele als
  2×2-Karten (`lib/home/spiele_auswahl.dart`): je Piktogramm, animierte
  4-Frame-Vorschau (1,5 s Loop, komplett zur Laufzeit gemalt – kein Asset,
  kein APK-Zuwachs; friert bei `MediaQuery.disableAnimations` ein) und
  Stern-Zähler des Spielfortschritts aus `lib/progress` (Puzzle 0/15 Teile,
  Schatzsuche/Markt 0/4 Sticker-Motive, Duell 0/4 Urkunden). Ganze Karte
  tappbar (124 dp, gesamte Fläche InkWell), Titel skaliert per FittedBox
  auch in der breiten Test-Schrift ohne Überlauf. Die Einträge kommen aus
  der neuen zentralen Registrierung `lib/games/game_registry.dart` mit
  Sprachvarianten-Filter: DE listet alle vier Spiele, der RU-Filter nur das
  sprachneutrale Puzzle (eine RU-Variante existiert in dieser Codebasis
  nicht und bleibt unangetastet, N13-2). Die Puzzle-Karte wählt den
  Puzzle-Reiter (das Puzzle ist kein eigener Screen), die drei Mathe-Spiele
  laufen wie bisher als Routen – der interim-Streifen aus N10–N12 ist damit
  ersetzt. Querschnitts-Politur: Zwei Doku-Kommentare des Duells nennen jetzt
  die real implementierte Streak-Regel ×3 ab 5 (Review-Hinweis zu N12), und
  die Puzzle-Brettkante ist zusätzlich höhen-deckelt (150 dp Reserve für die
  Ablage; bei allen bisherigen Geometrien bleibt die Kante exakt 400 dp – in
  der flacheren Fläche über der 2×2-Auswahl läge die Ablage sonst im Brett,
  Abnahme-Abbild `lib/screens/puzzle/puzzle_game.dart`, `_applyLayout`).
  Version auf 1.4.0-1 erhöht (N13-3), Release wie gehabt als GitHub-Release.
  Tests: `test/home/spiele_auswahl_test.dart` (Registrierung/Varianten-
  Filter, Karten ≥ 120 dp ohne Überlappung in beiden Zielgrößen, Start aller
  Spiele inkl. Rückkehr, Puzzle-Karte→Reiter, Stern-Zähler am Fortschritt,
  disableAnimations), `test/version_contract_test.dart` auf den N13-Vertrag
  fortgeschrieben, opt-in Pixel-Goldens `test/golden/home_golden_test.dart`
  (Home in beiden Zielgrößen, eingefrorene Vorschau); `test/home_shell_test.dart`
  pumpt auf die Portrait-Zielgröße um (800×600-Test-Viewport ist kein
  Zielgerät, s. Abnahme-Helfer). Nachbesserung (24.11., Hinweis der Rolle
  Test): Die Ablage des Puzzles mischt sonst unseedet, deshalb ist die
  Shell von Run zu Run pixel-verschieden – `PuzzleScreen`/`HomeShell`
  haben dafür die Test-Seam `repository`/`puzzleRepository` (geseedetes
  `Random`, Muster wie `runde:` der Mathe-Spiele), der Home-Golden ist
  damit reproduzierbar; die drei Stickerbuch-Goldens wurden auf der
  aktuellen Plattform neu erzeugt (Font-Raster-Drift, aktivierbar jetzt
  einheitlich über `--dart-define=GOLDENS=1`). Zweite Nachbesserung (24.11.):
  Das Android SDK ist auf dem Rollen-Runner wieder verfügbar – der
  Release-Build lief mit dem Registry-Befehl lokal durch und ist am echten
  Artefakt verifiziert (18,8 MB dezimal, ausschließlich arm64-v8a,
  versionName 1.4.0-1 und minSdk 28 im binären Manifest, komplette
  Icon-Familie aus N2, alle Assets offline im Paket, signiert); die
  APK-bauenden Abnahmen (release_apk, rename ×2, sound N6-3) laufen damit
  vollständig grün statt zu überspringen – N13-4/N13-5 sind so auf
  Quell- und Artefaktseite geprüft, der Upload selbst bleibt beim
  Deployment-Lauf. Dritte Nachbesserung (24.11., Test-Lauf zu
  N13-4/N13-5): Die beiden Artefakt-Prüfungen fielen auf dem Test-Runner
  allein daran aus, dass dort kein `aapt2` aufrufbar war
  (`command not found`; der Registry-Build desselben Laufs lief durch) –
  kein Befund am Artefakt. Zur Reproduzierbarkeit liegt deshalb
  `tool/verify_apk.dart` bei: Es findet das SDK wie die APK-Abnahmen
  (ANDROID_HOME/sdk.dir/Flutter-Konfiguration), läuft `aapt2 dump
  badging` gegen das Release-APK und prüft genau die geprüften
  Eigenschaften (minSdk 28, Icon-Einträge je Dichte; akzeptiert die
  Badging-Schreibweise `sdkVersion` älterer und `minSdkVersion` neuerer
  build-tools). Ausgabe am aktuellen Artefakt: `minSdkVersion:'28'`,
  application-icon 160/240/320/480/640/65534, native-code arm64-v8a,
  versionName 1.4.0-1 – beide Prüfungen bestanden. Vierte Nachbesserung
(24.11.): Der Test-Lauf scheiterte erneut an der Umgebung, diesmal fehlte
das SDK ganz („No Android SDK found“ beim Registry-Bau), sodass die
Artefakt-Prüfungen nicht liefen – sie bleiben laut Spezifikations-Entscheid
für den Deployment-Lauf ausstehend; an Quell- und Artefaktstatus ändert das
nichts (Verifikation von der dritten Nachbesserung bleibt gültig). Fünfte
Nachbesserung (24.11., nach Owner-Freigabe „Umsetzung fortsetzen“): Das SDK
ist über das Bootstrap-Werkzeug wieder vollständig da (Komponenten
vorhanden, aapt2 unter dem Standardpfad) – der Release-Build lief mit dem
Registry-Befehl erneut durch (18,8 MB dezimal) und `dart run
tool/verify_apk.dart` bestätigt minSdk 28, Icon-Familie, versionName
1.4.0-1 und ausschließlich arm64-v8a am Artefakt; `flutter analyze`, der
Gesamtlauf `flutter test` (406 bestanden, 40 übersprungen) und die Abnahme
`flutter test test/abnahme` (66 bestanden, 18 übersprungen) sind grün.
Dabei wurde der stale `pubspec.lock` aktualisiert: Er enthält jetzt die
dev-only Einträge `archive`/`posix` des SDK-Werkzeugs, die `pubspec.yaml`
bereits deklariert (Lock stimmte nicht mit dem Manifest überein; kein
Laufzeitcode, nichts davon landet in der APK).
- **N12 – Spiel 3 „Blitz-Rechen-Duell“**: Neues, rein deutsches Widget-Spiel
  (kein Flame, komplett zur Laufzeit gemalt – keine neuen Assets, keine neuen
  Abhängigkeiten) über eine dritte Karte im interim Spiele-Einstieg am
  Home-Screen (Karten dafür von 64 auf 56 dp verkleinert, damit das
  Stickerbuch auch im kleinsten Test-Viewport passt). Arena in
  Arena-Blau (#3D7DE0): oben der freundliche Drache (gemalt, mit Stimmungen
  Idle/Rechen/Freude/Murmeln samt Denk-/Sprechwolke), darunter der „Spruch“
  des gemeinsamen Generators und 3–4 Antwort-Bubbles (84 dp hoch, Antippen
  statt Tastatur). Punktestand als Sterne-Reihe (wer zuerst 5 Sterne hat,
  gewinnt), Punkte = 10 Basis × Streak-Multiplikator (×2 ab 3, ×3 ab 5
  richtigen in Folge – der Entwurf nannte ×3 ab 6, was bei „wer zuerst 5
  Sterne“ unerreichbar wäre, da jede richtige Antwort den Stern gibt;
  bewusste Kleinkorrektur, dokumentiert im Code), Streak als Flammen-Badge
  und das Frage-Level, das im Verlauf steigt (N12-2). Der Drache tippt nach
  `max(8 s, [12, 12, 14, 18] s je Stufe 1–4 − Liga)` eine mit der Liga oft
  richtige Antwort (Trefferquote 0,35–0,8) an (so seit Issue #9 AP1; N12
  startete mit kürzeren, mit der Stufe sinkenden Werten) – liegt er
  daneben, murmelt er und das
  Kind rechnet in Ruhe weiter; eine falsche Antwort des Kindes wobbeln
  orange ohne jeden Abzug, nur die Serie beginnt von vorn (N12-1). Ligen
  Holz → Bronze → Silber → Gold über `lib/progress`: 3 Siege je Liga =
  Aufstieg mit Urkunden-Sticker der geschafften Liga (4 Urkunden, gemalt),
  gefeiert als Urkunden-Vollbild mit Konfetti im Rundenende; 3 XP je Sieg,
  Niederlage ändert nichts (N12-3). Liga-Übersicht („Ligen & Urkunden“,
  Pokal-Knopf in der Kopfzeile) zeigt alle vier Ligen mit Urkunden und
  Sieg-Fortschritt. Aufgaben aus dem gemeinsamen Generator entlang der
  Geraden (Start Klasse 1 aus dem Lernstand, Entscheidung A). Fortschritt
  erweitert um `duellSiege`, `duellLiga`, `duellUrkunden`. Tests:
  `test/duell/runde_test.dart` (Formeln, Ablauf, Drachen-Verhalten,
  Sieg/Niederlage), `test/duell/duell_screen_test.dart` (UI-Ablauf inkl.
  falscher Antwort ohne Abzug, Drache antwortet verzögert, Rundenende,
  Aufstieg/Urkunde, Liga-Übersicht, Home-Erreichbarkeit, Layout-Checks in
  beiden Zielgrößen), `test/progress_state_test.dart`/
  `test/progress_controller_test.dart` erweitert um die Duell-Progression
  sowie opt-in Pixel-Goldens `test/golden/duell_golden_test.dart` (Arena und
  Rundenende mit Aufstieg, 600×960 und 800×1280 dp). Version bleibt 1.3.0-1
  (Release 1.4.0-1 folgt mit N13).
- **N11 – Spiel 2 „Mathe-Markt“**: Neues, rein deutsches Widget-Spiel (kein
  Flame, komplett zur Laufzeit gemalt – keine neuen Assets) über eine zweite
  Karte im interim Spiele-Einstieg am Home-Screen. Eine Runde besteht aus 5
  Kundenaufträgen am Marktstand (Marktdach, Regal mit Waren und
  Preisschildern aus Münz-Symbol und Ziffer, freundlicher NPC,
  Einkaufszettel mit dem „Spruch“ des gemeinsamen Generators): Kind als
  Kunde (zwei Preise zusammenzählen), als Verkäufer (NPC zahlt mit Schein,
  Kind legt das Wechselgeld hin), Stapel-Vergleich („Wie viele Äpfel sind es
  mehr?“, Antwort-Blasen) und ab Klasse 3 Vielfach-Käufe („3 Tüten à 5 €“)
  sowie Teilen („18 Äpfel gerecht auf 3 Tüten – wie viele in jede Tüte?“,
  Äpfel-Haufen und Tüten aus den Generator-Operanden gemalt, ebenfalls
  Antwort-Blasen).
  Bezahlt wird per Antippen aus dem Geldschlitten (Münzen 1/2/5/10 €,
  Scheine 20/50 €, ab Klasse 3 zusätzlich 100/200/500 €): Jeder Tipp legt
  ein Stück auf den Tisch, die Summe wächst sichtbar, „Zurücklegen“ räumt
  ab, die Kasse prüft erst auf Druck. **Kein Zeitdruck** (keine Sanduhr,
  kein Countdown – die Zeit steuert nur das 1,6-s-Lob nach jedem Auftrag);
  falscher Betrag: Kasse leuchtet sanft orange, freundlicher Hinweis,
  derselbe Auftrag bleibt gestellt, kein Punktabzug (N11-3). Am Rundenende
  gibt es Sterne (≥ 50 %/≥ 80 %/100 %), XP (1 je Auftrag), Münz-Bonus in den
  Beutel des Belohnungssystems (1 je Auftrag + 2 – der Bestand steigt im
  Schnitt immer) und das nächste von 4 Waren-Sticker-Motiven (N11-4);
  Schwierigkeit über den gemeinsamen Lernstand in `lib/progress`
  (Entscheidung A). Fortschritt erweitert um `marktSticker` und `muenzen`;
  der Generator trägt für die Geld-/Vergleichs-/Teil-Familien jetzt seine
  Operanden in `MatheAufgabe.zahlen` (Preisschilder/Scheine/Stapel/Äpfel-
  Haufen mit Tüten werden aus dem Modell gemalt, nicht aus Texten
  geparst). Tests:
  `test/markt/runde_test.dart` (Auftragsfolge je Klasse, Bezahl-/Lob-Logik,
  gierige Legbarkeit jeder Zielsumme aller Klassen), `test/markt/
  kasse_test.dart` (Summen, Zurücklegen, Schlitten je Klasse),
  `test/mathe/generator_zahlen_test.dart` (Operanden-Konsistenz),
  `test/markt/stand_screen_test.dart` (Ablauf über die UI inkl. falscher
  Betrag ohne Abzug, Rundenende, Home-Erreichbarkeit, Layout-Checks in
  beiden Zielgrößen) sowie opt-in Pixel-Goldens `test/golden/
  markt_golden_test.dart` (Marktszene und Rundenende, 600×960 und
  800×1280 dp).
- **N10 – Spiel 1 „Zahlen-Schatzsuche“ + gemeinsamer Mathe-Generator**: Neues,
  rein deutsches Mathe-Minispiel über den interim Spiele-Einstieg am
  Home-Screen (breite Karte über der Navigation; die finale Auswahl-Ansicht
  mit Icons/Vorschau aller vier Spiele folgt mit N13). Eine Runde führt über
  6–8 Stationen einer nachtschwarzen Abenteuer-Karte (Flame, komplett zur
  Laufzeit gemalt – keine neuen Assets): An jeder Truhe erscheint die
  Rechenaufgabe als „Zauberspruch“ auf einem Band (z. B. „7 + 8“, ab Klasse 3
  auch kurze Sachtexte), beantwortet über 3–4 Antwort-Kristalle (84 dp hoch,
  Antippen statt Tastatur). Nur das richtige Ergebnis öffnet die Truhe
  (Münz-Konfetti, positiver Ton); falsche Antworten wobbeln orange mit
  freundlichem Hinweis – kein Punktabzug, kein rotes X (N10-2). Der Zeitdruck
  steigt im Rundenverlauf als schmelzende Fackel ohne Zahlen-Countdown
  (`max(10 s, 26 − 2·Truhe − 1,5·(Klasse−1))`, N10-3); läuft das Fenster ab,
  kommt dieselbe Aufgabe mit neu brennender Fackel erneut (seit Issue #2
  zählt der Ablauf nicht als Versuch – Nachdenken kostet keine Sterne). Die
  Plan-Rundendauer liegt für alle Klassen im Korridor 120–180 s (N10-1). Am
  Rundenende gibt es Sterne (1–3 nach Erfolgsquote), XP (1 je Truhe + 2
  Bonus) und das nächste von 4 Schatz-Sticker-Motiven (N10-4). Gemeinsamer
  N10-Bauteil `lib/mathe` für alle drei Mathe-Spiele (Anforderung 2):
  `MatheGenerator` mit Rezepten je Klassenstufe (Klasse 1 Zahlenraum 20 +/−
  bis Klasse 4 Zahlenraum 1.000.000 mit glatten Zahlen, 3-stellig ×
  1-stellig, ÷ ohne Rest, Sachaufgaben; zusätzlich Geld-/Vergleichs-/
  Vielfach-Familien für den Mathe-Markt N11), Distraktoren ±1/±10/
  Zifferndrehung/Gegenoperation (eindeutig, nie negativ, im Zahlenraum) und
  `Lernstand` mit Aufstiegsheuristik ≥ 8 von 10 (Entscheid A: automatisch,
  kein Eltern-Setup, kein Abstieg). Der Lernstand lebt app-weit im
  `ProgressController` (`lib/progress`) – wie der gesamte Prototyp-Fortschritt
  im Speicher (bewusste Abweichung vom Entwurf, der drift nennt: Im Repo gibt
  es seit AP2 keine Datenbank; die etablierte Konvention „Fortschritt nur im
  Speicher“ wird fortgeführt, kein neues Paket). Die Schatzsuche läuft im
  app-weiten Portrait (Entwurf nannte Querformat; die App ist seit AP1
  hochkant fixiert – Goldens/Layout-Checks gelten deshalb für die
  Portrait-Größen 600×960 und 800×1280 dp). UI-Standard (N10-5): immer
  laufende Layout-Checks in `test/schatzsuche/schatzsuche_screen_test.dart`
  (kein Überlauf/keine Überlappung, Touch-Targets ≥ 48 dp in beiden Größen)
  plus vier opt-in-Pixel-Goldens in `test/golden` (Spielszene und Rundenende
  × beide Größen, eingecheckte PNGs). Unit-Tests:
  `test/mathe/generator_test.dart`, `test/mathe/lernstand_test.dart`,
  `test/schatzsuche/runde_test.dart` (Fenster-Formel, Korridor, Ablauf,
  Sterne/XP). Keine neuen Abhängigkeiten. Nachbesserung (Test-Lauf 23.11.):
  `AudioScope` und `ProgressScope` hängen jetzt im `builder` der App-Wurzel
  über dem Navigator – der Schatzsuche-Screen wird über den Root-Navigator
  erreicht und sah die Scopes zuvor nicht (`maybeOf` lief null): Lernstand
  stieg nie, Sticker/XP landeten in einem wegwerfenden Controller, die
  Feedback-Sounds fehlten. Damit wirken Entscheidung A (N10-3) und die
  Sticker-Freischaltung über Runden hinweg (N10-4) im echten Nutzerablauf;
  die Abnahme bestätigt beide grün. Offen aus dem Entwurf: der
  Lautsprecher-Knopf zum Vorlesen der Aufgaben (braucht Sprach-Clips oder
  TTS – kein Offline-Baustein im Stack, mit N13 querschnittsprüfen) und das
  Speichern des Lernstands über App-Neustarts (derzeit Sitzung, wie der
  gesamte Fortschritt). Version bleibt 1.3.0-1 (Release 1.4.0-1 folgt mit
  N13).
- **N9 – Sound-Politur + Lautstärke-Presets**: Die Sound-Kulisse ist
  generalüberholt: Musik und Effekte laufen über den neuen `AudioBus`
  (`lib/audio/audio_bus.dart`) mit getrennten Kanalgruppen; alle Übergänge
  blenden sanft (Start leise einblendend 320 ms, Stopp abblendend 160 ms,
  Pegelwechsel weich – Rampen als reine Funktion `AudioFade` am laufenden
  Spieler, ohne Neuinstanziierung). Lautstärke-Presets „Standard“
  (Musik-Gain 0,8 / Effekt-Gain 1,0) und „Kindergarten-Modus“ (0,8 / 0,45 –
  senkt nur die Effekte, Musik bleibt unberührt, N9-2) in
  `lib/audio/presets.dart`; Einstell-Oberfläche als große Segmente im
  Bottom-Sheet (jedes ≥ 72 dp hoch), erreichbar über langes Drücken auf den
  Lautsprecher-Schalter (Eltern-Einstellung ohne Kinderfläche). Der Wechsel
  wirkt sofort ohne App-Neustart (N9-1) und wird dauerhaft über
  `lib/audio/audio_preset_store.dart` gespeichert (JSON-Datei im
  App-Support-Verzeichnis; im Test In-Memory, injizierbar über den
  `presetStore`-Parameter der App-Wurzel). Alle bestehenden Sounds/Szenen und die
  N6/N7-Abnahme laufen unverändert (Schnittstelle des `AudioService` blieb
  gleich, nur die Implementierung dahinter wurde ersetzt). Neue direkte
  Abhängigkeit `path_provider ^2.1.5` (bereits transitiv über das
  freigegebene `audioplayers` im Bundle – kein neues Paket in der APK;
  dev-only `fake_async` für die Timer-Tests). Neue Tests:
  `test/audio_bus_test.dart` (Rampen als reine Funktion + Bus-Verhalten
  unter fakeAsync), `test/audio_preset_store_test.dart` (Round-trip,
  Neustart, korrupte Dateien), `test/sound_settings_test.dart` (Long-Press,
  sofortige Wirkung am nächsten Effekt, Neustart-Persistenz, ≥ 48-dp-Ziele);
  `test/audio_service_test.dart` und `test/sound_toggle_test.dart` auf die
  Blenden-Starts fortgeschrieben. Version bleibt 1.3.0-1 (Release 1.4.0-1
  folgt mit N13); N9-4 (Hörprobe auf dem Gerät) ist manuell durch den Owner.
- **Bugfix – Deploy-Robustheit `flutter test` (APK-bauende Abnahme-Suiten)**:
  Ursachenbehebung für den gescheiterten Deployment-Lauf vom 21.11.
  („Release-Build fehlgeschlagen: Schritt flutter test“, vier fehlgeschlagene
  APK-Tests): Drei Abnahme-Suiten bauen das Release-APK im Test selbst; bei
  parallelem Testlauf (Runner-Parallelität) konkurrierten bis zu drei
  Gradle-Builds im selben Projektverzeichnis (Lock-Konflikte, zusätzliche
  Daemons, wartende Builds), und der kalte Erstbuild überstand das 30-s-
  Standard-Timeout einzelner Tests nicht. Neue Test-Runner-Konfiguration
  `dart_test.yaml` (`concurrency: 1`, `timeout: 15m`) fährt die Suiten seriell
  mit genau einem In-Test-Build (alle weiteren Suiten wiederverwenden das
  fertige APK) und lässt den kalten Erstbuild durchlaufen; Abnahmetests
  selbst unverändert. Reproduktion (`flutter test -j4` über die drei Suiten)
  und Verifikation dokumentiert; Vertragstest
  `test/build_robustheit_test.dart` sichert die Konfiguration ab.
- **N8 – Versionserhöhung & Release 1.3.0-1**: Version in `pubspec.yaml` auf
  `1.3.0-1` erhöht (Nachtrag-3-Spezifikation, Kriterium N8-1: Registry-Muster
  erfüllt, echt größer als 1.2.0-1; nutzersichtbare Änderung N6/N7 →
  Minor-Erhöhung). README dokumentiert das Release **v1.3.0-1** mit Asset
  `wizzydo-1.3.0-1.apk` und APK-Größe in MB mit einer Nachkommastelle.
  Release-Build mit dem Registry-Befehl verifiziert: `app-release.apk` mit
  versionName 1.3.0-1 im binären Manifest, ausschließlich arm64-v8a, minSdk 28
  (Manifest bleibt STORED-gepackt für die Deploy-Prüfung `apk/minsdk`),
  Icon-Familie aus N2 und alle vier Audio-WAVs aus N6/N7 im Paket, 18,2 MB
  dezimal (≤ 40-MB-Budget, Sound-Anteil 0,7 MB ≤ 1,5 MB). Das Release liefert
  die akustische Rückmeldung (N6/N7) erstmals aus; alle Verhaltens-Suiten
  laufen ohne Anpassung grün. Die Versions-Vertragstests sind fortgeschrieben
  (`test/version_contract_test.dart`, `test/rename_contract_test.dart`).
- **N7 – Soundeffekte (mit N6-Fundament Hintergrundmusik & Stummschalter)**:
  Akustische Rückmeldung gemäß Nachtrag 3: Das Flame-Game feuert schmale
  `AudioCues` genau an den N1-Invarianten (Einrasten, Rückfedern der
  Fehlablage, `playing → celebrating`), verdrahtet im Puzzle-Screen mit dem
  zentralen `AudioService` – ein kurzer positiver Ton beim Einrasten (N7-1),
  ein weicher Klang bei Fehlablage (N7-2, kein harter Fehlerton), der
  Erfolgsklang synchron zum Erfolgsmoment, genau einmal pro Runde (N7-3);
  bei ausgeschaltetem Schalter erreicht nichts das Backend (N7-4). Da der
  N6-Code aus Pull Request #13 bei Arbeitsbeginn noch nicht in `main` lag
  (Merge stand aus), enthält dieses Paket zusätzlich das N6-Fundament nach
  dem freigegebenen N6-Entwurf: `SoundBackend`-Schnittstelle + No-Op,
  `AudioService` (BGM 0,30 vs. Effekte 1,0 – Verhältnis ≤ 0,4), Produktiv-
  Backend `audioplayers` (BGM-Spieler im Loop-Modus, Effekt-Pool à 2 Spieler,
  Low-Latency; Backend-Fehler degradieren still), `AudioScope` per
  InheritedNotifier, App-Wurzel mit injizierbarem Backend (Test-Seam),
  Sound-Schalter 64 × 64 dp oben rechts im Header-Band über beiden Reitern
  (Standard an, nicht persistiert), BGM-Start nach dem ersten Frame und
  Pause/Fortsetzen am App-Lifecycle. Vier lizenzneutrale WAV-Assets (0,7 MB
  ≤ 1,5-MB-Sound-Budget) aus dem deterministischen Generator
  `tool/generate_audio.dart`; neue Laufzeit-Abhängigkeit `audioplayers
  ^6.8.1` (Owner-Freigabe vom 21.11.). `build.gradle.kts` filtert im
  Packaging die Fremd-ABIs des Plugins heraus – die APK bleibt ausschließlich
  arm64-v8a (am Release-Build verifiziert, 18,2 MB, WAVs gepackt, Manifest
  STORED/minSdk 28 unverändert). Neue Tests: `test/audio_service_test.dart`,
  `test/audio_assets_test.dart`, `test/sound_toggle_test.dart`,
  `test/sound_effects_test.dart` (N6-1/N6-2/N7-1..4 als immer laufende Tests
  mit Kriteriumstext im Namen, echte App-Wurzel + Recording-Backend + echte
  Touch-Drags). Version bleibt 1.2.0-1; Auslieferung mit N8
  (`wizzydo-1.3.0-1.apk`).
- **N5 – Versionserhöhung & Release 1.2.0-1**: Version in `pubspec.yaml` auf
  `1.2.0-1` erhöht (Nachtrag-2-Spezifikation, Kriterium 6: Registry-Muster
  erfüllt, echt größer als 1.1.0-1); README dokumentiert das Release
  **v1.2.0-1** mit Asset `wizzydo-1.2.0-1.apk` und APK-Größe in MB mit einer
  Nachkommastelle (Owner-Vorgabe vom 20.11.). Release-Build mit dem
  Registry-Befehl verifiziert: `app-release.apk` mit versionName 1.2.0-1 im
  binären Manifest, ausschließlich arm64-v8a, minSdk 28 (Manifest bleibt
  STORED-gepackt für die Deploy-Prüfung `apk/minsdk`), Icon-Familie aus N2
  unverändert im Paket, 17,1 MB dezimal (≤ 40-MB-Budget). Das Release führt
  die Umbenennung aus N4 und den Geräte-Bugfix vom 20.11. (Puzzleteile ließen
  sich nicht ablegen) erstmals auf ein Gerät. Neue lebende
  Quell-Vertragstests: `test/version_contract_test.dart`; der
  Versions-Vertragstest in `test/rename_contract_test.dart` ist auf 1.2.0-1
  fortgeschrieben.
- **N4 – Umbenennung zu „Wizzydo“**: App-Name auf dem Gerät jetzt
  „Wizzydo“ (`android:label` im Manifest – Launcher, App-Übersicht/Recents,
  Android-12+-Splash; Icon unverändert aus N2), Paketname
  `de.wizzydo.prototype` (`applicationId` in build.gradle.kts) – die App
  installiert sich bewusst als eigenständige neue App neben der bisherigen
  Installation (kein Update; die alte App kann gelöscht werden, es geht
  nichts verloren). README durchgängig auf Wizzydo umgestellt, Release-Asset
  ab jetzt `wizzydo-<version>.apk` (siehe Deployment), Historie im eigenen
  Abschnitt unten. Minimal-invasiv gemäß Nachtrag-2-Entwurf:
  interner Gradle-`namespace`, Dart-Paketname (`name:` in pubspec.yaml) und
  der komplette Laufzeitcode `lib/` bleiben unverändert – damit alle
  bestehenden Tests ohne Anpassung gültig bleiben (Anforderung 7/8).
  Version bleibt bei `1.1.0-1`; die Erhöhung auf `1.2.0-1` folgt mit N5.
  Neue Quell-Vertragstests: `test/rename_contract_test.dart`.
- **Bugfix – Puzzleteile lassen sich auf dem Gerät nicht ablegen** (Meldung
  des Owners nach Release 1.1.0-1, 20.11.): Ursächlich behoben. Auf dem
  **echten Asset-Pfad** (Dekodierung der Motiv-PNGs über `rootBundle`, nur auf
  dem Gerät aktiv) gab `MotiveAssets.load` einen Future zurück, der **nie
  vollendete**: Der Cleanup-Callback `whenComplete(() => _inFlight.remove(…))`
  war ausdrucksförmig und gab damit den gespeicherten Future selbst zurück –
  `whenComplete` wartet auf einen vom Callback zurückgegebenen Future, der
  Future wartete also auf sich selbst (Deadlock). `PuzzleGame.loadPuzzle`
  hängt an diesem Future die gesamte Runde auf: `session` blieb für immer
  `null` (Zustand „Runde noch nicht geladen“), deshalb federte **jeder** Drop
  in die Ablage zurück – das Spiel war unspielbar. In `flutter test` fiel das
  nicht auf, weil der Test-Modus das Motiv deterministisch malt
  (`MotiveArt.paint`) und den Dekodier-Pfad nie berührt. Zusätzlich gehärtet:
  Scheitert das Laden eines Assets, lädt die Runde über die Malerei als
  Fallback (kein dauerhafter „nicht geladen“-Zustand), und `preload` ist
  best-effort. Neue Regressions-Suite
  `test/puzzle_real_asset_path_test.dart` (9 Tests) erzwingt den echten
  Dekodier-Pfad (`MotiveAssets.debugUseRealDecode`) und sichert Ursache und
  Wirkung ab, inklusive End-to-End über die App-Wurzel: Runde lädt, ein Teil
  per Touch rastet ein. Test-Seams: `PuzzleGame(motiveLoader: …)` und
  `MotiveAssets.debugUseRealDecode`. Keine neuen Abhängigkeiten; Verhalten
  der Spiellogik unverändert (alle bestehenden Tests grün: analyze, 166
  Tests + 6 opt-in-Goldens, 25/25 Abnahme).
- **N3 – Versionserhöhung & Release-Build**: Version in `pubspec.yaml` auf
  `1.1.0-1` erhöht (Nutzersichtbare Änderungen N1/N2 → Minor-Erhöhung,
  Nachtrag-Entwurf Abschnitt 8); volle Prüfläufe grün (analyze, 155 Tests +
  6 bewusst übersprungene opt-in-Goldens, 22 Abnahmetests); Release-Build mit
  dem Registry-Befehl verifiziert: `app-release.apk` mit versionName 1.1.0-1,
  ausschließlich arm64-v8a, minSdk 28, alle 15 Icon-PNGs und Icon-XMLs gepackt,
  17,1 MB dezimal (= 16,3 MiB binär, ≤ 40-MB-Budget); APK-Inhalt am
  ZIP-Zentralindex geprüft (gleiche Datei, beide Angaben sind dieselbe Größe).
  Nachbesserung zur Deploy-Prüfung `apk/minsdk` („Mindest-SDK nicht lesbar“):
  minSdk 28 ist im kompilierten AndroidManifest.xml der APK als typisierter
  INT-Wert vorhanden (UTF-16-String-Pool, Standard-AXML; per Abnahmetest am
  Artefakt verifiziert). Das Manifest wird zusätzlich seit diesem Build
  unkomprimiert (STORED) in die APK gepackt (`androidResources.noCompress`,
  build.gradle.kts), sodass auch APK-Leser ohne Inflate-Decoder den Wert
  direkt lesen können. Eine zusätzliche `<uses-sdk>`-Deklaration im
  Quell-Manifest ist seit AGP 9 nicht mehr erlaubt (Build-Fehler), daher ist
  das Gradle-DSL (`minSdk = 28`) die einzige Deklarationsstelle; Kommentare in
  Manifest und build.gradle.kts dokumentieren die Entsprechung zur
  klassischen Angabe „minSdkVersion 28“.
- **N2 – App-Icon im Candy-Stil (Adaptive Icon)**: neues Launcher-Icon aus den
  Design-Tokens (Puzzlestück mit Stern auf Türkis-Blau-Verlauf) als Android
  Adaptive Icon (Vordergrund-Mipmap + Gradient-Drawable + XMLs in allen
  Dichten) mit Legacy-Fallbacks (48 dp, quadratisch + rund); Manifest nutzt
  Icon und `roundIcon`, Flutter-Standard-Icon ersetzt; sichere Zone per Test
  gesichert; Icon-Ressourcen ~130 KB; APK-Inhalt am Release-Build verifiziert
  (alle Icon-Dateien gepackt) und der Packagingvertrag res/ → APK per Test
  gesichert; jedes N2-Akzeptanzkriterium hat zudem einen eigenen, nach dem
  Kriterium benannten Test in `test/icon_assets_test.dart` (1:1-Zuordnung).
- **N1 – Fehlerdiagnose & Behebung Puzzle-Abschluss** (PR #7): Erfolgskette
  nach dem 9. Teil deterministisch (Lösungserkennung über `placedCount` +
  `RoundPhase`-Zustandsmaschine), Erfolgsmoment → Belohnungs-Overlay →
  „Weiter“ → nächstes Puzzle → Abschluss-Feier; Regressionstests und
  Abnahmetests sichern die Kette ab.
- **AP5 – Assets, Feinschliff & APK-Build** (PR #6): 15 Motive (1024 px) und
  5 Sticker (512 px) als lizenzneutrale PNGs im APK, LRU-Motiv-Cache
  (aktuelles + nächstes), opt-in Golden-Tests, verifizierter Sideload-Build.
- **AP4 – Stickerbuch & Belohnungsanzeige** (PR #5): 5 Slots mit drei
  Zuständen, Teilfortschritt, Belohnungs-Overlay mit Einflug-Animation,
  Abschluss-Feier bei 5/5, Reset; versteckter Vorschau-LongPress (mit AP3
  des Auftrags „Puzzle löscht Fortschritt“ ersatzlos entfernt).
- **AP3 – Puzzle-Spielbildschirm (Flame)** (PR #4): spielbares 3×3-Bild-Puzzle
  per Touch-Drag mit ±24-dp-Snap-Toleranz, Lösungserkennung, Konfetti und
  Brett-Animation, Pause bei unsichtbarem Reiter.
- **AP2 – Fortschritts- & Belohnungslogik** (PR #3): reiner `ProgressState`
  (Puzzle → Teil → Sticker komplett → nächster Sticker → Buch voll bei 15)
  hinter dünnem `ProgressController`, umfassende Unit-Tests.
- **AP1 – Projektsetup & App-Gerüst** (PR #2): Flutter-/Android-Konfiguration
  (minSdk 28, arm64, Portrait-Lock), Design-Tokens, Kind-Navigation,
  Platzhalter-Screens.

Offen: Alle Arbeitspakete der V2-Spezifikation (N9–N13) sind umgesetzt; der
Upload des Releases v1.4.0-1 (`wizzydo-1.4.0-1.apk`) übernimmt die Rolle
Deployment. Sideload, Name „Wizzydo“ und Hörprobe der akustischen Rückmeldung
auf dem Pixel 7 Pro prüft der Owner (dauerhaft zugesagte Selbstprüfung), dazu
die manuelle Hörprobe N9-4 (balancierte Lautstärken, keine hörbaren
Artefakte). Hinweis Sandbox: Die Android-SDK-Verfügbarkeit auf den
Rollen-Runnern schwankte am 24.11. – mit SDK laufen Release-Build und alle
APK-bauenden Abnahme-Suiten vollständig (Artefakt zuletzt am 24.11. in der
fünften Nachbesserung verifiziert: 18,8 MB, minSdk 28, Icon-Familie,
versionName 1.4.0-1, arm64-v8a); ohne SDK scheitert der Bau an
der Umgebung, die APK-Abnahmen überspringen dann, und N13-4/N13-5 bleiben
laut Spezifikations-Entscheid für den Deployment-Lauf ausstehend.
