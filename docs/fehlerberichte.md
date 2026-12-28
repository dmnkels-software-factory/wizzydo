# Fehlerberichte – Inventar der Fangstellen

Stand: AP3 „Bewusst abgefangene Fehler an Sentry melden“ (Spezifikation
„Fehlerberichte an Sentry“, Anforderung 8) und AP4 „Breadcrumbs für
Navigation und Fehler“ (Anforderung 9).

Jede `try/catch`- bzw. `on … {`-Stelle, die einen Fehler bewusst abfängt und
weiterläuft, meldet ihn an die Fehlerberichte – mit Fehler und Stacktrace.
Die Meldung läuft über den **Fehlerkanal** (`lib/fehlerberichte/fehler_kanal.dart`,
Schnittstelle `Fehlerkanal`, produktiv `SentryFehlerkanal` →
`Sentry.captureException`, nur bei aktivem SDK). Einstieg für Aufrufer ohne
eigene Injektion ist `meldeGefangenenFehler(fehler, stackTrace)`
(`lib/fehlerberichte/fehler_melder.dart`); Klassen mit Test-Seam nehmen einen
injizierbaren `fehlerMelder` entgegen, der standardmäßig darauf zeigt. Seit AP4
entsteht vor jeder Meldung zusätzlich ein **Fehler-Breadcrumb** (nur die
Fehlerart) – siehe Abschnitt „Breadcrumbs“.

Ohne aktives SDK (Tests, lokale Bauten ohne Schlüssel) ist jeder Aufruf
wirkungslos. Tests beobachten Meldungen über den Fake-Kanal
`test/helfer/aufzeichnender_fehlerkanal.dart` (`verwendeAufzeichnendenFehlerkanal()`)
oder den injizierten `fehlerMelder` – nie über ein echtes Sentry.

## Regeln

- **Melden statt schlucken:** Ein `catch`-Block, der weiterläuft, ruft
  `meldeGefangenenFehler`, einen `fehlerMelder` oder eine `Fehlermeldebremse` auf.
- **Nur technische Daten:** Als Kontext gehören nur Vorgang und Asset-Pfad in
  eine Meldung (`FehlerMitKontext`), nie Texte oder Eingaben aus der Oberfläche;
  Fehler, die Dateiinhalte mit Welt-/Geschlechtsangabe tragen können, werden vor
  der Meldung bereinigt (`bereinigeWeltUndGeschlechtsText`).
- **Nicht fluten:** Wiederkehrende Fehler einer Quelle melden sich über die
  `Fehlermeldebremse` – höchstens `hoechstzahl` Meldungen, je Quelle (Vorgang,
  Asset) genau eine; der Ablauf bleibt unberührt.
- **Bewusster Verzicht** trägt im Block den Kommentar
  `// kein-fehlerbericht: <Grund>` und steht unten in der Liste „Ohne Meldung“.
- Der Wachtest `test/fehlerberichte/catch_stellen_test.dart` prüft beides an
  jedem `catch`/`on`-Block unter `lib/` und hält dieses Inventar aktuell.
- **Breadcrumbs nur für Navigation und Fehler** (AP4): Neue Quellen entstehen
  nur über `Fehlerkanal.fuegeBreadcrumbHinzu` – mit Routenname bzw. Fehlerart,
  nie mit Argumenten, Texten oder Eingaben aus der Oberfläche (Abschnitt
  „Breadcrumbs“).

## Stellen mit Meldung

| Datei | Stelle | Weg |
| --- | --- | --- |
| `lib/audio/audioplayers_backend.dart` | `startLoop`, `setLoopVolume`, `stopLoop`, `pauseLoop`, `resumeLoop`, `play`, `preload` (7) | `_melde` → `Fehlermeldebremse` (je Vorgang einmal) → `FehlerMitKontext('Audio …')` |
| `lib/audio/audio_preset_store.dart` | `FileAudioPresetStore._datei` (`on Exception`), `read`, `readSettings`, `writeSettings` (`on FileSystemException`; schreibt atomar über eine Zwischendatei, Issue #89 AP5); fehlt die Datei (erster Start), prüfen `read`/`readSettings` vorher die Existenz und bleiben still – Issue #89 AP3, kein Fang, keine Meldung | `_melde` → `Fehlermeldebremse` (4) → injizierter `fehlerMelder` (Standard `meldeGefangenenFehler`) |
| `lib/data/welt_wahl.dart` | `DriftStickerWeltStore.read`, `.write` | `_fehlerMelder` mit bereinigtem Fehler (`_bereinigeSpeicherFehler`: keine SQL-Bind-Parameter) |
| `lib/fehlerberichte/app_start.dart` | `bereinigeNativenAndroidSentry` (`on Object`), `appRunner` in `starteApp` (Bereiniger gescheitert) | `meldeGefangenenFehler` – Sentry ist zu dem Zeitpunkt bereits initialisiert |
| `lib/progress/drift_progress_store.dart` | `ladenMitErgebnis` → `_ladenAusDatei` (jeder Fehlversuch beim Öffnen, Integritätsprüfung und erster Lesung; seit Issue #87 AP1 höchstens eine Meldung je Fehlerklasse je Laden – wiederholte `SQLITE_BUSY`-Versuche fluten nicht), `_ladenOhneDatei`, `_gibDateiDbFrei`/`_gibMemoryDbFrei` (Schließen der beschädigten oder gesperrten Verbindung), `_benenneBeschaedigteDateiUm` (Umbenennen) | `_ladenAusDatei`: `Fehlermeldebremse.melde` → `_fehlerMelder`; sonst direkt `_fehlerMelder` (Standard `standardFortschrittsFehlerMelder` → `meldeGefangenenFehler`) |
| `lib/progress/progress_controller.dart` | `laden`, `_einreihen` | `_fehlerMelder` |
| `lib/screens/puzzle/motive_cache.dart` | `MotiveAssets.preload` | `Fehlermeldebremse` (3 Motive) → `FehlerMitKontext('Puzzlemotiv vorladen <Asset>')` |
| `lib/screens/puzzle/puzzle_game.dart` | `PuzzleGame.loadPuzzle` (Fallback auf die Malerei) | `Fehlermeldebremse` (3 Motive) → `FehlerMitKontext('Puzzlemotiv laden <Asset>')` |
| `lib/ui/sticker/sticker_welt.dart` | `FileStickerWeltStore._datei`, `read` (`on Exception`), `write` (`on FileSystemException`) – Alt-Store aus v1.5.0, produktiv ungenutzt | `_fehlerMelder` mit bereinigtem Fehler (Dateiinhalt kann die Welt nennen) |
| `lib/vorlesen/geraete_vorleser.dart` | `_versuch` (Zeitgrenze des Einrichtens, Issue #88 AP4), `_einrichten`, `sprechen`, `stoppen`; `_bevorzugeDeutscheStimme` | `_melde` → `fehlerMelder` (höchstens 3 je Vorleser: Einrichten, Sprechen, Stoppen, Wachhund); die Stimmenwahl `_bevorzugeDeutscheStimme` direkt über `fehlerMelder` (Kür, gilt nicht als Ausfall) |
| `lib/vorlesen/vorlese_steuerung.dart` | `_vorsprechen`, `stoppen` | `fehlerMelder?.call` (die App-Wurzel setzt `meldeGefangenenFehler`) |
| `lib/welten/welt_zustand.dart` | `WeltZustand.lade`, `waehle` | `_fehlerMelder` mit bereinigtem Fehler |

Das sind 36 Fangstellen mit Meldung.

## Ohne Meldung (mit Grund im Code)

| Datei | Stelle | Grund (`kein-fehlerbericht`) |
| --- | --- | --- |
| `lib/audio/audio_preset_store.dart` | `FileAudioPresetStore._raeumeTmpAuf` (`on FileSystemException`) | Rest einer Zwischendatei nach einem Absturz (Issue #89 AP5) – stört nicht, das nächste Speichern überschreibt ihn |
| `lib/fehlerberichte/app_start.dart` | `bereinigeNativenAndroidSentry`, `on MissingPluginException` | Plattform ohne nativen Kanal (unter `flutter test`, nicht Android) – kein Fehler, sondern das Fehlen der Plattform |
| `lib/fehlerberichte/app_start.dart` | `starteApp`, gescheiterte `SentryFlutter.init` | Sentry ist zu diesem Punkt nicht initialisiert, ein Bericht könnte nicht versendet werden; die App startet ohne Fehlerberichte (Fehler aus dem App-Start selbst wird weitergereicht) |

## Keine try/catch-Stellen (zur Vollständigkeit)

- `lib/screens/puzzle/puzzle_piece.dart` (`onDragCancel`): `try/finally` ohne
  `catch` – der Fehler fällt weiter durch.
- `lib/screens/puzzle/motive_cache.dart` (`load`): `.ignore()` am
  `whenComplete`-Future verhindert nur eine doppelte Fehlermeldung; der Fehler
  des Ladens erreicht den Aufrufer (`loadPuzzle` meldet ihn).
- `lib/ui/screens/sticker_book/stickerbuch_screen.dart`
  (`_precacheWeltMotive`): `precacheImage(…, onError: (_, _) {})` – kein
  try/catch; das Vorladen ist Kür, ein fehlendes Bild meldet das `Image`
  selbst über den Flutter-Fehlerpfad (vom SDK erfasst).

## Breadcrumbs (AP4 „Breadcrumbs für Navigation und Fehler“)

Breadcrumbs entstehen in der App **nur** an zwei Stellen und nur über den
Fehlerkanal (`Fehlerkanal.fuegeBreadcrumbHinzu`, Datentyp `FehlerBreadcrumb`
in `lib/fehlerberichte/fehler_kanal.dart`); produktiv trägt `SentryFehlerkanal`
sie per `Sentry.addBreadcrumb` ein, ohne aktives SDK ist der Aufruf wirkungslos.

| Quelle | Stelle | Eintrag |
| --- | --- | --- |
| Navigation | `NavigationsBreadcrumbObserver` (`lib/fehlerberichte/navigations_breadcrumbs.dart`) am Wurzel-Navigator der `MaterialApp` (`lib/main.dart`): `didPush`, `didPop`, `didReplace`, `didRemove` | Kategorie `navigation`, Art `push`/`pop`/`replace`/`remove`, Name = weltneutraler Routenname aus den `RouteSettings` (`WeltNeutraleRouten`: schatzsuche, markt, duell, ligen, elternbereich, erwachsenensperre – der Sperren-Dialog vor „Nochmal von vorn“ und dem Eltern-Bereich, Issue #85; spielstand-hinweis – der Hinweis-Dialog beim Start nach einem „sonstigen“ Ladefehler, Issue #87 AP2) |
| Fehler | `meldeGefangenenFehler` (`lib/fehlerberichte/fehler_melder.dart`) vor jeder Meldung – auch über `fehlerMelder` und `Fehlermeldebremse`, die standardmäßig darauf zeigen | Kategorie `error`, Art `fehler`, Name = `fehler.runtimeType` (z. B. `StateError`, `FehlerMitKontext`) – nie die Meldung |

**Niemals aufgezeichnet werden:** Argumente einer Route (`settings.arguments`),
Texte oder Eingaben aus der Oberfläche, Fehlertexte, Bildschirminhalte. Unbenannte
Routen (Startseite, Dialoge ohne `routeSettings`) und der allererste Push des
Navigators (Anlegen der Startseite) bekommen keinen Eintrag. Bereiche der Shell
ohne Route (Home, Puzzle, Stickerbuch, Weltwahl-Overlay) sind kein Routenwechsel.

**Doppelter Schutz im SDK:** Alle automatischen Breadcrumb-Quellen des SDK sind
aus (`enablePrintBreadcrumbs`, `enableAutoNativeBreadcrumbs`,
`enableUserInteractionBreadcrumbs` = `false` in `konfiguriereSentryOptionen`), und
die Allow-Liste `beforeBreadcrumb = breadcrumbAllowListe` (`sentry_optionen.dart`)
lässt nur die Kategorien `navigation` und `error` ohne Welt-/Geschlechts-Hinweis durch.

**Reihenfolge bei einem Fehler:** Erst der Fehler-Breadcrumb, dann
`Sentry.captureException` – der Ringpuffer des SDK nimmt den Eintrag synchron an,
der Bericht enthält ihn damit (ein Absturz, den das SDK selbst erfasst, bekommt
keinen eigenen Fehler-Eintrag: Er *ist* das Fehlerereignis).

**Tests:** `test/fehlerberichte/navigations_breadcrumbs_test.dart` (Kriterium 7:
push/pop/replace/remove mit Routennamen ohne Argumente, unbenannte Route ohne
Eintrag, Fehler-Breadcrumb vor der Meldung, sichtbare Texte in keinem Eintrag,
Abbildung in den SDK-Breadcrumb inklusive Allow-Liste, echte App-Wurzel mit
Schatzsuche und Eltern-Blatt). Der Fake-Kanal
`test/helfer/aufzeichnender_fehlerkanal.dart` zeichnet Breadcrumbs (`breadcrumbs`)
und Meldungen gemeinsam im Protokoll (`protokoll`) auf.
