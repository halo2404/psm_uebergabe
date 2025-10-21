# Changelog

Alle wichtigen Änderungen an diesem Projekt werden in dieser Datei dokumentiert.

Das Format basiert auf [Keep a Changelog](https://keepachangelog.com/de/1.0.0/),
und dieses Projekt folgt [Semantic Versioning](https://semver.org/lang/de/).

## [Unreleased]

### Geplant
- Unit-Tests für kritische Funktionen
- Code-Modularisierung in separate Module
- Erweiterte Fehlerbehandlung und Logging
- Konfigurationsdatei statt Umgebungsvariablen (optional)

## [1.1.0] - 2025-01-21

### Sicherheit (KRITISCH)
- **BEHOBEN:** Hardcodierte FTP-Zugangsdaten entfernt
  - Zugangsdaten werden jetzt aus Umgebungsvariablen gelesen
  - `FTP_USER` und `FTP_PASSWORD` erforderlich
- **BEHOBEN:** SQL-Injection-Schwachstellen eliminiert
  - Alle SQL-Abfragen nutzen jetzt Prepared Statements
  - Betrifft: `getPsmRegression()`, `createPutFile()`, `getCdrs()`, `getCdrFiles()`
- **BEHOBEN:** Command-Injection-Risiken beseitigt
  - `system("cp -R ...")` ersetzt durch `dircopy()`
  - `system("rm ...")` ersetzt durch `unlink glob()` und `remove_tree()`
  - `system("cd ...")` ersetzt durch `chdir()`
- **NEU:** Input-Validierung für alle Benutzereingaben
  - Paketnummer muss numerisch sein
  - Verhindert Shell-Metazeichen in Eingaben

### Hinzugefügt
- UTF-8 Encoding-Unterstützung (`use utf8`, `use open qw(:std :utf8)`)
- Umfassende README.md Dokumentation
- `.env.example` Template für Konfiguration
- `.gitignore` für Perl-Projekte optimiert
- `validate_paket()` Funktion für Input-Validierung
- Dieses CHANGELOG.md

### Geändert
- `use warnings` aktiviert (war auskommentiert)
- Alle Umlaute korrekt als UTF-8 kodiert
- Verbesserte Fehlerbehandlung mit aussagekräftigen Meldungen
- Module-Importe erweitert:
  - `File::Copy::Recursive qw(dircopy)`
  - `File::Path qw(make_path remove_tree)`

### Behoben
- **Bug:** Funktionsaufruf `&Generic` → `&Generate` in GENERIC() korrigiert
- Encoding-Probleme in Fehlermeldungen (öffnen, schließen)
- Inkonsistente Verwendung von `strict` und `warnings`

### Entfernt
- Keine unsicheren `system()`-Aufrufe mehr für Dateioperationen

### Deprecated
- Version 1.0.x wird nicht mehr unterstützt aufgrund kritischer Sicherheitslücken

## [1.0.1] - 2007-12-05

### Geändert
- Kleinere Anpassungen und Bugfixes (Details nicht dokumentiert)

## [1.0.0] - 2007-11-13

### Hinzugefügt
- Initiale Version von `uebergabePSM_Regression_test.pl`
- Grundlegende Funktionalität für PSM-Regressionstests
- Unterstützung für Modi: PSM_SHOW, PSM_REGRESSION
- CDR-Generierung für Formate: AMA, AMAIN, GENERIC, CISCOIP, IN2AMA13, FKTO, FSMS
- Datenbankintegration für Kundeninformationen
- FTP-Upload von generierten Dateien
- Automatische Datumsanpassung in CDR-Dateien (28 Jahre)

### Sicherheitshinweis
⚠️ **Version 1.0.x enthält kritische Sicherheitslücken:**
- Hardcodierte FTP-Zugangsdaten im Quellcode
- SQL-Injection-anfällig
- Command-Injection-anfällig
- Keine Input-Validierung

**Migrieren Sie umgehend auf Version 1.1.0 oder höher!**

---

## Migrations-Guide: 1.0.x → 1.1.0

### Erforderliche Schritte

1. **Umgebungsvariablen setzen:**
   ```bash
   # FTP-Zugangsdaten (früher hardcodiert)
   export FTP_USER="ihr_benutzer"
   export FTP_PASSWORD="ihr_passwort"
   export FTP_HOST="as04r03"  # Optional
   
   # Bestehende Variablen (unverändert)
   export DB="..."
   export DB_USER="..."
   export DB_PASSWORD="..."
   export ENVIRONMENT="TL"
   export ENVIRONMENT_LC="tl"
   export SCRIPTS="/path/to/scripts"
   ```

2. **Perl-Module installieren (falls nicht vorhanden):**
   ```bash
   cpanm File::Copy::Recursive
   ```

3. **Skript-Ausführung testen:**
   ```bash
   ./uebergabePSM_Regression_test.pl -modus PSM_SHOW
   ```

### Breaking Changes

- **FTP_USER und FTP_PASSWORD:** Jetzt erforderlich als Umgebungsvariablen
- **Paketnummer-Validierung:** Nur numerische Werte erlaubt (z.B. 123, nicht "abc")

### Verhaltensänderungen

- Fehlermeldungen jetzt auf Deutsch mit korrekten Umlauten
- Bessere Fehlerbehandlung mit `die` bei kritischen Fehlern
- `chdir()` mit Fehlerprüfung statt `system("cd ...")`

---

## Versionierungs-Schema

Wir verwenden [Semantic Versioning](https://semver.org/):

- **MAJOR** (1.x.x): Inkompatible API-Änderungen
- **MINOR** (x.1.x): Neue Funktionalität, abwärtskompatibel
- **PATCH** (x.x.1): Bugfixes, abwärtskompatibel

---

[Unreleased]: https://github.com/halo2404/psm_uebergabe/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/halo2404/psm_uebergabe/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/halo2404/psm_uebergabe/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/halo2404/psm_uebergabe/releases/tag/v1.0.0
