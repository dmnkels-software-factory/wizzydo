/// Filterregel gegen Kennungen in Fehlerberichten (Issue #89 AP4).
///
/// Reine Funktion ohne App-Zustand; `bereinigeSentryEvent` wendet sie auf
/// jedes Dart-Ereignis an. Das native Gegenstück steht in `MainActivity.kt`:
/// `neutralisiereInstallationsId` (vor dem Start von Sentry) und
/// `AnonymisierendesBeforeSend`. Beide Stellen gemeinsam ändern.
library;

import 'package:sentry_flutter/sentry_flutter.dart';

/// Schlüssel im Geräte-Kontext, die ein Gerät oder eine Installation
/// wiedererkennbar machen.
const Set<String> geraeteKennungen = <String>{'id', 'device_unique_identifier'};

/// Entfernt Nutzer (das Android-SDK trägt dort die Installations-ID ein) und
/// Geräte-Kennungen aus [event]. Alles andere bleibt unverändert.
void entferneKennungen(SentryEvent event) {
  event.user = null;

  final geraet = event.contexts.device;
  if (geraet == null) return;
  geraet.deviceUniqueIdentifier = null;
  final json = geraet.toJson();
  if (!json.keys.any(geraeteKennungen.contains)) return;
  json.removeWhere((schluessel, _) => geraeteKennungen.contains(schluessel));
  event.contexts.device = SentryDevice.fromJson(json);
}
