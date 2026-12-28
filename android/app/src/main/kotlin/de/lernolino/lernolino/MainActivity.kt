package de.lernolino.lernolino

import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.sentry.Hint
import io.sentry.ScopesAdapter
import io.sentry.SentryEvent
import io.sentry.SentryOptions
import java.io.File
import java.io.IOException

/**
 * Einstiegs-Activity der App.
 *
 * AP6 (Datenschutz Fehlerberichte): Das native Android-SDK von Sentry trägt
 * standardmäßig eine persistente Installations-UUID als Nutzer- und
 * Geräte-Kennung in native Ereignisse ein. Über den Kanal
 * [KANAL_FEHLERBERICHTE] hängt die App unmittelbar nach `SentryFlutter.init`
 * einen idempotenten `beforeSend`-Filter ein, der Nutzer- und Geräte-Kennung
 * vor dem Versand entfernt und bestehende Tags (z. B. `event.origin`) aus dem
 * Flutter-Plugin unverändert weitergibt.
 *
 * Issue #89 AP4: Dieser Filter kommt für Berichte der letzten Sitzung (ANR,
 * Absturz in nativem Code) zu spät – das SDK verarbeitet sie schon während
 * seiner Initialisierung, Abstürze aus nativem Code sogar ganz ohne
 * `beforeSend`. Deshalb ersetzt [neutralisiereInstallationsId] die Kennung an
 * der Quelle, bevor die Engine und damit Sentry startet. Das Gegenstück für
 * Dart-Ereignisse ist `lib/fehlerberichte/id_filter.dart`.
 */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        neutralisiereInstallationsId()
        super.onCreate(savedInstanceState)
    }

    /**
     * Schreibt eine für alle Geräte gleiche Kennung in die Datei, aus der das
     * Sentry-SDK seine Installations-ID liest (`Installation.java`: Es erzeugt
     * nur dann eine eigene, wenn die Datei fehlt).
     *
     * Steht dort noch die Kennung einer früheren App-Version, wird einmalig
     * auch der Zwischenspeicher des SDK geleert: Noch nicht gesendete Berichte
     * tragen die alte Kennung bereits.
     */
    private fun neutralisiereInstallationsId() {
        try {
            val datei = File(filesDir, SENTRY_INSTALLATIONSDATEI)
            if (datei.exists()) {
                if (datei.readText() == NEUTRALE_KENNUNG) return
                File(cacheDir, SENTRY_ZWISCHENSPEICHER).deleteRecursively()
            }
            datei.writeText(NEUTRALE_KENNUNG)
        } catch (fehler: IOException) {
            // Der App-Start geht vor; der beforeSend-Filter bleibt als zweite
            // Schicht.
            Log.w(LOG_MARKE, "Installationskennung nicht ersetzt", fehler)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, KANAL_FEHLERBERICHTE)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    METHODE_BEREINIGE_NATIVEN_SENTRY -> {
                        bereinigeNativenSentry()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun bereinigeNativenSentry() {
        val scopes = ScopesAdapter.getInstance()
        if (!scopes.isEnabled) return
        val options = scopes.options
        val vorherigesBeforeSend = options.beforeSend
        if (vorherigesBeforeSend is AnonymisierendesBeforeSend) return
        options.beforeSend = AnonymisierendesBeforeSend(vorherigesBeforeSend)
    }

    private class AnonymisierendesBeforeSend(
        private val inneres: SentryOptions.BeforeSendCallback?,
    ) : SentryOptions.BeforeSendCallback {
        override fun execute(
            event: SentryEvent,
            hint: Hint,
        ): SentryEvent? {
            val ergebnis = if (inneres != null) inneres.execute(event, hint) else event
            if (ergebnis != null) {
                ergebnis.user = null
                ergebnis.contexts.device?.id = null
            }
            return ergebnis
        }
    }

    companion object {
        private const val LOG_MARKE = "Fehlerberichte"
        private const val SENTRY_INSTALLATIONSDATEI = "INSTALLATION"
        private const val SENTRY_ZWISCHENSPEICHER = "sentry"
        private const val NEUTRALE_KENNUNG = "00000000000000000000000000000000"
        private const val KANAL_FEHLERBERICHTE = "de.wizzydo.prototype/fehlerberichte"
        private const val METHODE_BEREINIGE_NATIVEN_SENTRY = "bereinigeNativenSentry"
    }
}
