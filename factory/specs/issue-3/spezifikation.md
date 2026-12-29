## Spezifikation

### 1. Ziel
Die Android-Zurück-Geste beendet die App derzeit überall, auch im Puzzle und im Stickerbuch. Künftig führt sie dort zur Startseite, und nur auf der Startseite verlässt sie die App.

### 2. Umfang
- `lib/screens/home_shell.dart`: `PopScope` um den in `build()` zurückgegebenen Baum, `onPopInvokedWithResult` mit Wechsel zu `ShellBereich.home`.
- Neuer Abnahmetest in `test/abnahme/` über `tester.binding.handlePopRoute()`.
- Anpassung bestehender Tests nur dort, wo sie das alte Verhalten festgeschreiben; Neuerzeugen betroffener Goldens.

**Nicht im Umfang:** neue Pakete oder Abhängigkeiten, visuelle Änderungen, Zurück-Verhalten unterhalb der Shell (z. B. in Minispielen, Dialogen oder Detailansichten), Änderungen an anderen Screens als `home_shell.dart`.

### 3. Anforderungen
1. Der in `build()` von `lib/screens/home_shell.dart` zurückgegebene Baum ist in `PopScope(canPop: _bereich == ShellBereich.home)` gelegt.
2. In `onPopInvokedWithResult` wird bei `!didPop` `_zeig(ShellBereich.home)` aufgerufen.
3. Ein Abnahmetest in `test/abnahme/` ruft in den Bereichen `puzzle` und `buch` `tester.binding.handlePopRoute()` auf und prüft, dass danach die Startseite sichtbar ist; ein dritter Fall prüft auf der Startseite, dass kein Bereichswechsel passiert.
4. Der Test entsteht zuerst und schlägt gegen den alten Stand fehl (rot); nach der Änderung ist er grün.
5. `flutter analyze` und `flutter test` sind grün; bestehende Tests werden nur angepasst, wo sie das alte Verhalten festgeschrieben haben, und nie abgeschwächt.
6. Betroffene Goldens werden neu erzeugt und angesehen (Anleitung aus der Registry).
7. Keine neuen Pakete; Farben und Maße ausschließlich über `lib/app_theme.dart`.
8. Vorab `factory/KONVENTIONEN.md` lesen; nur die genannten Stellen ändern.

### 4. Akzeptanzkriterien
- **A1**: Im Puzzle führt die Android-Zurück-Geste zur Startseite: die Startseite ist sichtbar, das Puzzle nicht mehr. [test]
- **A2**: Im Stickerbuch führt die Android-Zurück-Geste zur Startseite. [test]
- **A3**: Auf der Startseite bleibt die Startseite sichtbar; die Zurück-Geste wechselt nicht in Puzzle oder Stickerbuch. [test]
- **A4**: Auf dem echten Gerät (Fire HD 10 / Lenovo M10 Plus) beendet die Zurück-Geste nur auf der Startseite die App; in Puzzle und Stickerbuch erscheint die Startseite. [manuell]
- **A5**: Die statische Analyse läuft ohne Befunde und die gesamte Testsuite einschließlich `test/abnahme/` ist grün. [schritt:flutter analyze, schritt:flutter test]

### 5. Annahmen
- „Startseite sichtbar“ wird im Test über ein identifizierendes Element der Startseite geprüft (z. B. Key oder Titel); gibt es kein geeignetes Kennzeichen, vergibt die Entwicklung einen Key. Ohne das wäre der Test nicht assertionsfähig.
- `PopScope` ändert das Layout nicht, daher sind voraussichtlich keine Goldens betroffen; schlägt die Golden-Prüfung im Lauf an, werden sie neu erzeugt und angesehen.
- `handlePopRoute()` ist die im Flutter-Widget-Test übliche Simulation der System-Zurück-Geste (auftragsgemäß so vorgegeben).
- Der im Foto sichtbare Reiter „Spielen“ entspricht `ShellBereich puzzle`, „Stickerbuch“ entspricht `ShellBereich buch`.

### 6. Offene Punkte (blockieren die Umsetzung nicht)
- Falls die Zurück-Geste auch innerhalb von Minispielen oder Detailansichten unerwünscht wirkt, folgt ein eigenes Issue.
- Ob andere Screens außerhalb der Shell ein eigenes Pop-Handling brauchen, klärt ein separates Issue bei Bedarf.

### 7. Arbeitspakete
**AP1 – Zurück-Geste führt zur Startseite**
- Ziel: In Puzzle und Stickerbuch führt die Android-Zurück-Geste zur Startseite, nur auf der Startseite verlässt sie die App.
- Kriterien: A1, A2, A3, A4, A5.
- braucht: keine.
