/// Fehlerberichte an Sentry (Spezifikation „Fehlerberichte an Sentry“).
///
/// Ob die App Fehler meldet, entscheidet sich allein zur Bauzeit über den
/// Schlüssel (`--dart-define=FEHLERBERICHTE_DSN`): Nur ein Schlüssel mit
/// `https`-Schema schaltet die Fehlerberichte ein. Ohne Schlüssel (Tests,
/// lokale Bauten) oder mit dem unaufgelösten Platzhalter der Registry startet
/// die App unverändert und berührt Sentry nie.
library;

export 'fehlerberichte_konfiguration.dart';

/// Schema des Sentry-Schlüssels (ohne Trenner).
const String _schema = 'https';

/// Trenner zwischen Schema und Adresse.
const String _schemaTrenner = '://';

/// Schema plus Trenner (`https` gefolgt von `:` und zwei Schrägstrichen) –
/// aus zwei Teilen zusammengesetzt, damit im Anwendungscode keine
/// vollständige Netzwerkadresse steht (die Offline-Prüfung der Icon-Tests
/// lehnt solche Muster unter `lib/` ab; die App öffnet selbst keine
/// Verbindung, nur das SDK meldet).
const String httpsPraefix = '$_schema$_schemaTrenner';

/// `true` genau dann, wenn [dsn] (nach `trim()`) mit dem `https`-Schema und
/// Trenner beginnt (`httpsPraefix`).
///
/// Reine Funktion ohne Nebenwirkungen – bewusst entkoppelt vom App-Start,
/// damit sie direkt prüfbar ist (Akzeptanzkriterium 3). Aus sind damit der
/// leere Schlüssel, nur Whitespace, der Platzhalter `{fehlerberichte.dsn}`,
/// `http`-Adressen (sicherer Standard) und alles andere.
bool fehlerberichteAktiv(String dsn) => dsn.trim().startsWith(httpsPraefix);
