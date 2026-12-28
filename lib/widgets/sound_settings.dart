import 'package:flutter/widgets.dart';

import '../ui/screens/parents/eltern_sheet.dart';

/// Ton-Einstellungen (N9) – seit dem UI-Upgrade (AP10) der Eltern-Bereich im
/// Bilderbuch-Stil (Entwurf 11_eltern): Sheet mit den Preset-Segmenten
/// „Standard“ / „Kindergarten“, den getrennten Reglern für Musik und Effekte
/// und der Sticker-Welt. Erreichbar über langes Drücken auf den
/// Lautsprecher-Knopf – seit Issue #85 AP2 hinter der Erwachsenen-Sperre
/// (der lange Druck öffnet zuerst den Sperren-Dialog, erst nach bestandener
/// Rechenaufgabe das Sheet).
///
/// [showSoundSettings] ist der bisherige Name (die Mathe-Spiele rufen ihn am
/// Lautsprecher-Knopf auf) und öffnet jetzt [showElternBereich] – inklusive
/// der Sperre; [SoundSettingsPanel] ist der bisherige Typename des
/// Sheet-Inhalts.
export '../ui/screens/parents/eltern_sheet.dart'
    show ElternBereichSheet, showElternBereich;

Future<void> showSoundSettings(BuildContext context) =>
    showElternBereich(context);

/// Bisheriger Typename des Ton-Einstell-Panels (N9) – jetzt der Inhalt des
/// Eltern-Sheets ([ElternBereichSheet]).
typedef SoundSettingsPanel = ElternBereichSheet;
