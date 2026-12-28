/// App-Start mit oder ohne Fehlerberichte (Spezifikation Anforderung 4 und 6).
///
/// [starteApp] enthält nur die Ablauflogik: Ohne aktiven Schlüssel startet
/// die App genau wie bisher, ohne jeden Sentry-Aufruf. Mit Schlüssel wird
/// Sentry vor `runApp` initialisiert – der App-Start läuft als `appRunner`
/// der Initialisierung. Initialisierer ([sentryStarter]) und App-Start
/// ([appStarten]) sind injizierbare Funktionen, damit ein Test den Ablauf
/// ohne echtes Sentry und ohne Netzwerk prüfen kann.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../runtime_env.dart';
import 'fehler_melder.dart';
import 'fehlerberichte_konfiguration.dart';
import 'sentry_optionen.dart';

/// Signatur von `SentryFlutter.init`: Options-Konfiguration und optionaler
/// `appRunner`, der erst nach fertiger Initialisierung läuft.
typedef SentryStarter =
    Future<void> Function(
      FlutterOptionsConfiguration optionsConfiguration, {
      AppRunner? appRunner,
    });

/// Injizierbarer Schritt nach der Sentry-Initialisierung (AP6), der im nativen
/// Android-SDK den `beforeSend`-Filter zum Entfernen von Nutzer- und
/// Installations-IDs einhängt.
typedef NativerSentryBereiniger = Future<void> Function();

/// Name des Plattformkanals für die native Android-Sentry-Bereinigung.
const String fehlerberichteKanalName = 'de.wizzydo.prototype/fehlerberichte';

/// Methodenname auf [fehlerberichteKanalName] (implementiert in
/// `MainActivity.kt`).
const String methodeBereinigeNativenSentry = 'bereinigeNativenSentry';

/// Produktiver Starter: `SentryFlutter.init`.
Future<void> starteSentryFlutter(
  FlutterOptionsConfiguration optionsConfiguration, {
  AppRunner? appRunner,
}) => SentryFlutter.init(optionsConfiguration, appRunner: appRunner);

/// Hängt auf Android den nativen `beforeSend`-Filter ein, damit auch native
/// Abstürze und ANRs keine Installations-/Geräte-ID als Nutzer-ID übertragen.
///
/// Zweite Schicht: Berichte der letzten Sitzung (ANR, Absturz in nativem Code)
/// verarbeitet das SDK schon während `SentryFlutter.init`, also vor diesem
/// Filter. Für sie sorgt `neutralisiereInstallationsId` in `MainActivity.kt`
/// vor dem Start der Engine dafür, dass es gar keine echte Kennung gibt
/// (Issue #89 AP4).
/// Unter `flutter test` und außerhalb von Android ein No-Op.
Future<void> bereinigeNativenAndroidSentry() async {
  if (isRunningInTest || defaultTargetPlatform != TargetPlatform.android) {
    return;
  }
  try {
    await const MethodChannel(
      fehlerberichteKanalName,
    ).invokeMethod<void>(methodeBereinigeNativenSentry);
  } on MissingPluginException {
    // kein-fehlerbericht: Plattform ohne nativen Kanal (unter flutter test,
    // nicht Android) – das ist kein Fehler, sondern das Fehlen der Plattform.
  } on Object catch (fehler, stackTrace) {
    // Der Datenschutz-Filter fehlt auf dieser Plattform: Der App-Start läuft
    // weiter, der Fehlschlag wird aber gemeldet (AP3) – so fällt er auf.
    meldeGefangenenFehler(fehler, stackTrace);
    debugPrint(
      'Fehlerberichte: Native Android-Bereinigung fehlgeschlagen '
      '(${fehler.runtimeType}).',
    );
  }
}

/// Startet die App – mit Fehlerberichten, wenn [fehlerberichteAktivFuerBuild]
/// für [dsn], [umgebung] und [releaseBuild] gilt, sonst genau wie bisher ohne
/// Sentry.
///
/// Insbesondere melden Release-Builds ([releaseBuild] `true`) nicht unter der
/// Umgebung `test` (oder leer / Platzhalter, AP6 Anforderung 14).
///
/// Ablauf bei aktivem Betrieb: [sentryStarter] erhält die
/// Options-Konfiguration (Schlüssel, [konfiguriereSentryOptionen] mit
/// [umgebung]) und [appStarten] als `appRunner` – Sentry steht damit vor der
/// Oberfläche bereit, der native Android-Filter ([nativBereinigen]) greift vor
/// dem Start der Oberfläche, und Fehler aus dem App-Start selbst werden
/// zusätzlich erfasst (Entwurfsentscheidung).
///
/// Scheitert die Initialisierung selbst (z. B. ungültiger, aber mit
/// `https`-Schema beginnender Schlüssel), startet die App ohne Sentry – ein
/// Konfigurationsfehler blockiert nie den App-Start. Ein Fehler aus dem
/// App-Start nach erfolgreicher Initialisierung wird dagegen nicht
/// verschluckt, sondern wie bisher weitergereicht.
Future<void> starteApp({
  required String dsn,
  required String umgebung,
  required FutureOr<void> Function() appStarten,
  required SentryStarter sentryStarter,
  bool releaseBuild = kReleaseMode,
  NativerSentryBereiniger? nativBereinigen,
}) async {
  if (!fehlerberichteAktivFuerBuild(
    dsn: dsn,
    umgebung: umgebung,
    releaseBuild: releaseBuild,
  )) {
    await appStarten();
    return;
  }

  final bereiniger = nativBereinigen ?? bereinigeNativenAndroidSentry;
  var appGestartet = false;
  Future<void> appRunner() async {
    try {
      await bereiniger();
    } on Object catch (fehler, stackTrace) {
      meldeGefangenenFehler(fehler, stackTrace);
      debugPrint(
        'Fehlerberichte: Native Bereinigung fehlgeschlagen '
        '(${fehler.runtimeType}).',
      );
    }
    appGestartet = true;
    await appStarten();
  }

  try {
    await sentryStarter(
      (options) {
        options.dsn = dsn;
        konfiguriereSentryOptionen(options, umgebung: umgebung);
      },
      appRunner: appRunner,
    );
  } on Object catch (fehler, stackTrace) {
    // kein-fehlerbericht: Sentry ist zu diesem Punkt nicht initialisiert
    // (die Initialisierung selbst scheiterte) – es gäbe nichts, das den
    // Bericht versenden könnte.
    if (appGestartet) {
      Error.throwWithStackTrace(fehler, stackTrace);
    }
    // Nur die Fehlerart ausgeben – Meldungen könnten den Schlüssel enthalten.
    debugPrint(
      'Fehlerberichte: Sentry-Initialisierung fehlgeschlagen '
      '(${fehler.runtimeType}) – die App startet ohne Fehlerberichte.',
    );
    await appStarten();
  }
}
