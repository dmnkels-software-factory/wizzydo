**Kein Entwurf nötig.** Ich folge dem Hinweis der Spezifikation: `PopScope` ändert weder Aussehen noch Layout, und der Owner hat die Umsetzung exakt vorgegeben (`lib/screens/home_shell.dart`, `PopScope(canPop: _bereich == ShellBereich.home)`, bei `!didPop` Wechsel zu `ShellBereich.home`). Es gibt nichts zu gestalten, daher liefere ich keinen Entwurf und halte die Entwicklung nicht auf.

**Prüfbarkeit der Akzeptanzkriterien** – alle mit der angegebenen Prüfart in diesem Auftrag prüfbar:
- **A1, A2** [test]: Im Abnahmetest über `tester.binding.handlePopRoute()` in `puzzle` bzw. `buch` prüfbar; „Startseite sichtbar“ über ein eindeutiges Kennzeichen der Startseite (vorhandener Key oder Titel, sonst vergibt die Entwicklung einen Key – z. B. `Key('startseite')` – und reicht ihn der Test-Rolle über `hinweise` weiter, damit beide Seiten dasselbe Kennzeichen nutzen).
- **A3** [test]: Auf der Startseite prüft der Test sinnvollerweise nur, dass kein Bereichswechsel passiert (ein App-Verlassen ist im Widget-Test nicht darstellbar) – genau so formuliert die Spezifikation das Kriterium bereits.
- **A4** [manuell]: Nur auf dem Gerät prüfbar, passt.
- **A5** [schritt:`flutter analyze`, schritt:`flutter test`]: Beide Befehle stehen in der Prüfliste der Factory, passt.

**Goldens:** Durch `PopScope` sind keine Layout-Änderungen zu erwarten; schlägt die Golden-Prüfung im Lauf dennoch an, werden die betroffenen Goldens nach Anleitung der Registry neu erzeugt und angesehen (so sieht es die Spezifikation vor).

Keine Rückfragen, keine offenen Punkte aus meiner Seite.
