import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../audio/audio_scope.dart';
import 'sound_settings.dart';

/// Kindgerechter An/Aus-Schalter für Musik und Effekte gemeinsam (N6,
/// Anforderungen 5–6).
///
/// Ohne Text, nur Lautsprecher-Symbol – bedienbar ohne Lesefähigkeit. Die
/// Touch-Fläche beträgt 64 × 64 dp. Eine Instanz liegt im HomeShell über
/// beiden Reitern und ist damit jederzeit erreichbar, ohne Brett, Ablage
/// oder Navigation zu verdecken.
///
/// N9: Langes Drücken öffnet die Ton-Einstellungen (Preset „Standard“ /
/// „Kindergarten-Modus“) – eine Eltern-Einstellung, die bewusst keine
/// dauerhafte Fläche auf den Kinder-Screens belegt.
///
/// Zustände (Entwurf N6, Abschnitt 4): an = gefüllter Lautsprecher mit
/// Schallwellen auf Sonnengelb; aus = grauer Lautsprecher mit Balken.
/// Sofortiges Feedback: Icon-Bounce (150 ms easeOutBack) + Crossfade; das
/// stärkste Feedback ist akustisch – die Musik stoppt/ startet unmittelbar.
class SoundToggle extends StatefulWidget {
  const SoundToggle({super.key});

  @override
  State<SoundToggle> createState() => _SoundToggleState();
}

class _SoundToggleState extends State<SoundToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: AppMotion.micro,
  );

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audio = AudioScope.maybeOf(context);
    // Ohne AudioScope (isolierte Tests, die nur den Shell-Aufbau prüfen)
    // blendet sich der Schalter aus, statt kaputt zu sein.
    if (audio == null) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[audio, _bounce]),
      builder: (context, _) {
        final on = audio.isOn;
        // Bounce: 0.88 → 1 mit easeOutBack-Overshoot bei jedem Umschalten.
        final t = Curves.easeOutBack.transform(_bounce.value);
        final scale = 0.88 + 0.12 * t;
        return Semantics(
          button: true,
          label: on ? 'Ton ausschalten' : 'Ton einschalten',
          hint: 'Lange drücken für Lautstärke-Einstellungen',
          child: Transform.scale(
            scale: scale,
            child: Material(
              color: on ? AppColors.primary : AppColors.locked,
              shape: StadiumBorder(
                side: on
                    ? BorderSide.none
                    : const BorderSide(
                        color: AppColors.lockedBorder,
                        width: AppRadii.border,
                      ),
              ),
              child: InkWell(
                onTap: () {
                  audio.toggle();
                  _bounce.forward(from: 0);
                },
                onLongPress: () => showSoundSettings(context),
                customBorder: const StadiumBorder(),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: AppMotion.micro,
                      child: Icon(
                        on ? Icons.volume_up : Icons.volume_off,
                        key: ValueKey<bool>(on),
                        size: 34,
                        color: on
                            ? AppColors.onPrimary
                            : AppColors.lockedBorder,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
