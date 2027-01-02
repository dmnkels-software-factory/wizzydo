import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Abnahme AP2 – Übergabeprüfung dokumentiert (Issue „Prüfung ergänzen:
/// bestehende-tests-nach-verhaltensaenderung-nicht-angepasst“, PR #34).
/// Kein App-Code, kein Bildschirm – deshalb keine Bildschirmfotos.
///
/// Geprüftes Akzeptanzkriterium der Spezifikation (AP2):
/// 5. „Im Repo ist die Übergabeprüfung dokumentiert (README-Abschnitt
///    „Übergabeprüfung“): exakter Aufruf, beide Übergabepunkte (Entwicklung →
///    Test, Test → Review), Sperrregel bei roter Suite und der Meldetext.“
///    [test]
///
/// Was ein Owner oder eine Rolle der Factory erlebt: Sie öffnet die
/// `README.md` im Wurzelverzeichnis, sucht den Abschnitt „Übergabeprüfung“
/// und findet dort alles, um das Gate zu fahren: den exakten Aufruf, vor
/// welchen Übergaben er Pflicht ist, was bei roter Suite passiert (keine
/// Übergabe) und wie die Sperrmeldung aussieht. Das Skript selbst prüft
/// `pre_handover_check_abnahme_test.dart` (AP1, Kriterien 1–4); hier geht es
/// nur um die Dokumentation. Die Wortlaute stammen aus der Spezifikation
/// (Anforderung 7, Annahme 5.3 – Sperr-Hinweis in der allgemeinen Form),
/// nicht aus dem Skript.
///
/// Dieser Test liest die README bewusst als Text und steht dafür auf der
/// Nutzwert-Whitelist des Testsuite-Wachtests (AP10-24b in
/// `ap37_ap10_testsuite_abnahme_test.dart`).
void main() {
  group('PHC-AP2 Übergabeprüfung dokumentiert (README.md)', () {
    late String readme;

    setUpAll(() {
      readme = File('README.md').readAsStringSync();
    });

    test(
      'PHC-AP2 K5: Die README enthält genau einen Abschnitt „Übergabeprüfung“ '
      'mit dem exakten Aufruf (dessen Skript vorhanden ist), der Regel für '
      'beide Übergabepunkte (Entwicklung → Test, Test → Review), der '
      'Sperrregel bei roter Suite (keine Übergabe) und dem Sperr-Meldetext',
      () {
        // Schritt 1 – Abschnitt suchen: genau eine Überschrift zweiten
        // Levels „Übergabeprüfung“; der Abschnitt reicht bis zur nächsten
        // Überschrift (ebenso oder höher).
        final ueberschriften = RegExp(
          r'^## (.+?)\s*$',
          multiLine: true,
        ).allMatches(readme).toList();
        final titel = ueberschriften.map((m) => m.group(1)!.trim()).toList();
        expect(
          titel.where((t) => t == abschnittsTitel).length,
          1,
          reason:
              'Die README braucht genau einen Abschnitt „$abschnittsTitel“ '
              '(Überschrift „## $abschnittsTitel“); gefunden: '
              '${titel.where((t) => t == abschnittsTitel).length}×.\n'
              'Überschriften zweiten Levels: $titel',
        );
        final start = ueberschriften.firstWhere(
          (m) => m.group(1)!.trim() == abschnittsTitel,
        );
        final rest = readme.substring(start.end);
        final naechsteUeberschrift = RegExp(
          r'^#{1,2} .+$',
          multiLine: true,
        ).firstMatch(rest);
        final abschnitt = naechsteUeberschrift == null
            ? rest
            : rest.substring(0, naechsteUeberschrift.start);
        // Fließtext: weiche Zeilenumbrüche im Markdown-Fließtext zu
        // Leerzeichen, damit Sätze über Zeilengrenzen lesbar sind.
        final fliessText = abschnitt
            .replaceAll(RegExp(r'[ \t]*\r?\n[ \t]*'), ' ')
            .replaceAll(RegExp(r' {2,}'), ' ');

        // Schritt 2 – Exakter Aufruf: als eigene Zeile kopierbar im
        // Abschnitt, und das gerufene Skript existiert wirklich.
        expect(
          RegExp(
            '^[ \\t]*${RegExp.escape(aufruf)}[ \\t]*\\r?\$',
            multiLine: true,
          ).hasMatch(abschnitt),
          isTrue,
          reason:
              'Im Abschnitt „$abschnittsTitel“ steht der Aufruf '
              '„$aufruf“ nicht als eigene Zeile.\n--- Abschnitt ---\n'
              '$abschnitt',
        );
        expect(
          File(skriptPfad).existsSync(),
          isTrue,
          reason:
              'Der dokumentierte Aufruf „$aufruf“ zeigt auf '
              '$skriptPfad, aber die Datei fehlt.',
        );

        // Schritt 3 – Regel für beide Übergabepunkte.
        for (final uebergabe in const ['Entwicklung → Test', 'Test → Review']) {
          expect(
            fliessText,
            contains(uebergabe),
            reason:
                'Der Abschnitt „$abschnittsTitel“ nennt den Übergabepunkt '
                '„$uebergabe“ nicht.\n--- Abschnitt ---\n$abschnitt',
          );
        }

        // Schritt 4 – Sperrregel bei roter Suite: In einem Satz steht, dass
        // eine rote Suite die Übergabe verhindert.
        expect(
          RegExp(
            r'\brot(?:e|er|en)?\s+Suite\b[^.]*?'
            r'(?:keine Übergabe|Übergabe (?:nicht|gesperrt)|sperrt die Übergabe)',
          ).hasMatch(fliessText),
          isTrue,
          reason:
              'Im Abschnitt „$abschnittsTitel“ steht nicht in einem Satz, '
              'dass bei roter Suite keine Übergabe zustande kommt '
              '(Sperrregel).\n--- Abschnitt ---\n$abschnitt',
        );

        // Schritt 5 – Sperr-Meldetext in der allgemeinen Form (Annahme 5.3,
        // drei Zeilen unmittelbar nacheinander: gesperrte Übergabe mit dem
        // Schritt, Regel, erneuter Aufruf).
        expect(
          RegExp(
            r'ÜBERGABE GESPERRT – Prüfung vor der Übergabe fehlgeschlagen '
            r'\(Schritt: flutter analyze oder flutter test\)\.\r?\n'
            r'Keine Übergabe an die nächste Rolle\. Fehler beheben und '
            r'erneut ausführen:\r?\n'
            '[ \\t]*${RegExp.escape(aufruf)}',
          ).hasMatch(abschnitt),
          isTrue,
          reason:
              'Im Abschnitt „$abschnittsTitel“ fehlt der Sperr-Meldetext in '
              'der allgemeinen Form (drei Zeilen: „ÜBERGABE GESPERRT – … '
              '(Schritt: flutter analyze oder flutter test).“, „Keine '
              'Übergabe an die nächste Rolle. Fehler beheben und erneut '
              'ausführen:“, eingerückter erneuter Aufruf).\n'
              '--- Abschnitt ---\n$abschnitt',
        );
      },
    );
  });
}

/// Titel des geforderten README-Abschnitts (Überschrift zweiten Levels).
const abschnittsTitel = 'Übergabeprüfung';

/// Der exakte Aufruf des Gates von der Projektwurzel (Anforderung 1).
const aufruf = 'dart run tools/pre_handover_check.dart';

/// Skript, auf das der Aufruf zeigt (AP1).
const skriptPfad = 'tools/pre_handover_check.dart';
