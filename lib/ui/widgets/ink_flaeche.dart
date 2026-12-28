import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, MaterialType, InkWell;

/// Ink-Fläche der interaktiven Bausteine: ein [InkWell], das sein [Material]
/// nur dann selbst mitbringt, wenn über dem Kontext keines liegt – sonst
/// malt es in die Ink-Fläche des äußeren (Scaffold oder die Hülle der Route).
///
/// So bleibt der Widget-Baum eines Screens frei von eigenen Material-Flächen
/// (jedes `Material` bringt einen `CustomPaint` für seinen Rand mit): Der
/// Mathe-Markt etwa zeigt – Konvention „kein Zeichnen“ – keine gemalten
/// Waren und keine gemalten Münzen, und die Abnahme prüft das am Baum.
/// Die farbigen Bonbon-Knöpfe, runden Knöpfe und Blasen tragen ihre Fläche
/// selbst; die Ink-Fläche liegt ohnehin unter ihnen, sichtbar bleibt die
/// Druck-Rückmeldung des Bausteins (sinken, schrumpfen).
class InkFlaeche extends StatelessWidget {
  const InkFlaeche({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.customBorder,
    this.splashColor,
    this.highlightColor,
    this.onHighlightChanged,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final ShapeBorder? customBorder;
  final Color? splashColor;
  final Color? highlightColor;
  final ValueChanged<bool>? onHighlightChanged;

  @override
  Widget build(BuildContext context) {
    final ink = InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: borderRadius,
      customBorder: customBorder,
      splashColor: splashColor,
      highlightColor: highlightColor,
      onHighlightChanged: onHighlightChanged,
      child: child,
    );
    if (Material.maybeOf(context) != null) return ink;
    return Material(
      type: MaterialType.transparency,
      borderRadius: borderRadius,
      shape: customBorder,
      child: ink,
    );
  }
}
