import 'package:flutter/widgets.dart';

import 'vorlese_scope.dart';
import 'vorlese_steuerung.dart';

/// Meldet den Text eines angezeigten Widgets der Vorlese-Steuerung (AP2):
/// beim ersten Erscheinen, bei Textwechsel und immer, wenn das Widget wieder
/// sichtbar wird (Bereichswechsel der Shell, Rückkehr einer Route). Das
/// [child] bleibt unverändert – die Meldung ist unsichtbar.
///
/// Für Texte, die kein eigener Baustein (Sprechblase, Spruch-Band) trägt:
/// Hinweis-Badges, Funkis Blase, der Hinweis der Tisch-Karte, Rundenende und
/// Belohnungen. Ohne [VorleseScope] passiert nichts (isolierte Tests).
///
/// Verschwindet das Widget, vergisst die Steuerung seinen Text als aktuellen
/// ([VorleseSteuerung.vergessen]): Erscheint er später wieder – der Hinweis
/// der Tisch-Karte nach dem nächsten falschen Betrag –, wird er erneut
/// vorgelesen, statt als „schon gelesen“ zu gelten.
class VorleseMeldung extends StatefulWidget {
  const VorleseMeldung({
    super.key,
    required this.text,
    required this.child,
    this.art = VorleseArt.hinweis,
  });

  /// Der angezeigte Satz.
  final String text;

  /// Art (Vorrang gegen andere Meldungen desselben Frames).
  final VorleseArt art;

  final Widget child;

  @override
  State<VorleseMeldung> createState() => _VorleseMeldungState();
}

class _VorleseMeldungState extends State<VorleseMeldung> {
  VorleseSteuerung? _steuerung;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _steuerung = VorleseScope.maybeOf(context);
    if (vorleseSichtbar(context)) _melden();
  }

  @override
  void didUpdateWidget(VorleseMeldung alt) {
    super.didUpdateWidget(alt);
    // Auch ein neuer Text wird nur gemeldet, wenn das Widget zu sehen ist:
    // Ein unveränderter Bereich eines `IndexedStack` (z. B. die Fortschritts-
    // Karte des Puzzels hinter dem Stickerbuch) liest bei Fortschritts-
    // Änderungen nicht im Hintergrund vor; sein Turn kommt, sobald der Bereich
    // wieder sichtbar wird ([didChangeDependencies]).
    if ((alt.text != widget.text || alt.art != widget.art) &&
        vorleseSichtbar(context)) {
      _melden();
    }
  }

  void _melden() {
    final text = widget.text;
    if (text.isEmpty) return;
    _steuerung?.melden(text, art: widget.art);
  }

  @override
  void dispose() {
    // Der Text verschwindet vom Bildschirm: Er ist nicht mehr der aktuelle.
    _steuerung?.vergessen(widget.text);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
