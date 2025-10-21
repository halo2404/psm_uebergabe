# PSM Übergabe - Automatisierte Testergebnis-Übergabe

Perl-Skripte für die automatisierte Generierung und Übergabe von PSM-Regressionstests.

## Beschreibung

Dieses Repository enthält Perl-Skripte zur Verwaltung und Automatisierung von PSM-Regressionstests. Die Skripte ermöglichen das Generieren, Verarbeiten und Übertragen von CDR-Dateien (Call Detail Records) für verschiedene Telekommunikationsformate.

## Features

- **Automatisierte CDR-Generierung** für multiple Formate (AMA, AMAIN, GENERIC, CISCOIP, etc.)
- **Datenbankintegration** für Kundeninformationen
- **FTP-Upload** generierter Testdateien
- **Datumsanpassung** in CDR-Dateien (28 Jahre in die Zukunft)
- **Paket-basierte Organisation** von Testergebnissen
- **Sichere Verarbeitung** mit Input-Validierung und Prepared Statements

## Voraussetzungen

### Perl-Version
- Perl 5.10 oder höher

### Erforderliche Perl-Module
```bash
# Core Module
use strict;
use warnings;
use utf8;
use English;

# Standard Module
use Getopt::Long;
use File::Find;
use File::Copy;
use File::Basename;
use File::Path qw(make_path remove_tree);
use File::Glob;
use Cwd;
use Fcntl;
use Config;

# Zusätzliche Module (Installation erforderlich)
use File::Copy::Recursive qw(dircopy);
use Net::FTP;
use Text::Wrap qw(wrap);
use DBI;
```

### Installation zusätzlicher Module

```bash
# Mit cpanm (empfohlen)
cpanm File::Copy::Recursive Net::FTP Text::Wrap DBI

# Oder mit cpan
cpan File::Copy::Recursive Net::FTP Text::Wrap DBI
```

### Systemvoraussetzungen
- Zugriff auf Oracle-Datenbank
- FTP-Server für Datei-Upload
- Lesezugriff auf `/ccb/ccb20b/sharereg/` Verzeichnisse

## Installation

1. Repository klonen:
```bash
git clone <repository-url>
cd psm_uebergabe
```

2. Perl-Module installieren (siehe oben)

3. Umgebungsvariablen konfigurieren (siehe nächster Abschnitt)

## Konfiguration

### Erforderliche Umgebungsvariablen

Erstellen Sie eine `.env` Datei oder setzen Sie die Variablen in Ihrer Shell:

```bash
# Datenbank-Konfiguration
export DB="your_database_connection_string"
export DB_USER="your_database_user"
export DB_PASSWORD="your_database_password"

# FTP-Konfiguration (WICHTIG!)
export FTP_HOST="as04r03"              # Optional, Standardwert vorhanden
export FTP_USER="your_ftp_username"    # ERFORDERLICH
export FTP_PASSWORD="your_ftp_password" # ERFORDERLICH

# Umgebung
export ENVIRONMENT="TL"                # z.B. TL, N3, O3, TI, TH, TG
export ENVIRONMENT_LC="tl"             # Kleingeschrieben
export SCRIPTS="/path/to/scripts"      # Pfad zu Utils-Modulen
```

**SICHERHEITSHINWEIS:** Fügen Sie `.env` zu `.gitignore` hinzu und committen Sie niemals Zugangsdaten!

## Verwendung

### uebergabePSM_Regression_test.pl

Hauptskript für PSM-Regressionstests.

#### Syntax

```bash
./uebergabePSM_Regression_test.pl -modus <MODUS> [-paket <PAKETNUMMER>]
```

#### Modi

**PSM_SHOW**
- Zeigt verfügbare Pakete an
- Keine Paket-Nummer erforderlich

```bash
./uebergabePSM_Regression_test.pl -modus PSM_SHOW
```

**PSM_REGRESSION**
- Vollständiger Regressionslauf für ein Paket
- Paket-Nummer erforderlich

```bash
./uebergabePSM_Regression_test.pl -modus PSM_REGRESSION -paket 123
```

#### Workflow PSM_REGRESSION

1. **getPsmRegression()** - Zeigt Kunden für das Paket
2. **createPutFile()** - Erstellt Kunden-Textdatei
3. **getCdrs()** - Kopiert CDR-Ordner
4. **doReplace2()** - Passt Datumsangaben an
5. **createGenerate()** - Erzeugt generate.ksh Skripte
6. **doTar()** - Komprimiert Dateien

### get_psm_skript_erzeugung.pl

Hilfsskript für Datenbankabfragen von PSM-Paketen.

```bash
./get_psm_skript_erzeugung.pl
```

## Unterstützte CDR-Formate

| Format    | Beschreibung | Verzeichnis    |
|-----------|--------------|----------------|
| AMA       | AMA Records  | AMA / AMA.src  |
| AMAIN     | AMAIN Format | AMAIN / AMAIN.src |
| GENERIC   | Generic CDR  | GENERIC / GENERIC.src |
| CISCOIP   | Cisco IP     | CISCOIP / CISCOIP.src |
| IN2AMA13  | IN2AMA13     | IN2AMA13 / IN2AMA13.src |
| FKTO      | FKTO Format  | FKTO / FKTO.src |
| FSMS      | FSMS Format  | FSMS / FSMS.src |

## Generierte Dateien

- `Kunden_PSM_<paket>.<umgebung>` - Kundenliste mit CDR-Informationen
- `CDRS_PSM_<paket>_<umgebung>.tar` - Komprimierte CDR-Dateien
- `generate.ksh` - Generierungsskript (temporär)

## Sicherheitshinweise

### Version 1.1+ (aktuell)
✅ **Sicher**
- Keine hardcodierten Zugangsdaten
- SQL-Injection-Schutz durch Prepared Statements
- Command-Injection-Schutz durch sichere Perl-Funktionen
- Input-Validierung für alle Benutzereingaben
- UTF-8 Encoding aktiviert

### Version 1.0 (Legacy)
⚠️ **UNSICHER - NICHT VERWENDEN**
- Hardcodierte FTP-Zugangsdaten
- SQL-Injection-anfällig
- Command-Injection-anfällig
- Keine Input-Validierung

**Bitte aktualisieren Sie auf die neueste Version!**

## Fehlerbehandlung

### Häufige Fehler

**"FTP_USER environment variable not set"**
```bash
# Lösung: Umgebungsvariable setzen
export FTP_USER="ihr_benutzer"
export FTP_PASSWORD="ihr_passwort"
```

**"Paket-Nummer muss numerisch sein"**
```bash
# Falsch:
./uebergabePSM_Regression_test.pl -modus PSM_REGRESSION -paket abc

# Richtig:
./uebergabePSM_Regression_test.pl -modus PSM_REGRESSION -paket 123
```

**"Cannot change to directory"**
- Prüfen Sie, ob die Verzeichnisstruktur existiert
- Prüfen Sie Berechtigungen auf `/ccb/ccb20b/sharereg/`

## Entwicklung

### Projektstruktur

```
psm_uebergabe/
├── .gitignore                          # Git-Ignorierung
├── README.md                           # Diese Datei
├── uebergabePSM_Regression_test.pl    # Hauptskript
└── get_psm_skript_erzeugung.pl        # Datenbankabfrage
```

### Code-Stil

- **Strict & Warnings:** Immer aktiviert
- **UTF-8:** Für korrekte Umlaute
- **Dokumentation:** POD-Format für Funktionen
- **Sicherheit:** Input-Validierung, keine Shell-Injections

## Änderungshistorie

Siehe [CHANGELOG.md](CHANGELOG.md) für detaillierte Versionshistorie.

### Aktuelle Version: 1.1.0 (2025)
- ✅ Sicherheitsprobleme behoben
- ✅ Code-Qualität verbessert
- ✅ Dokumentation erweitert

### Legacy Version: 1.0.1 (2007)
- ⚠️ Deprecated - Sicherheitsrisiken

## Autoren

- **Koehler, Jens OSEV** - Original-Autor (Version 1.0.0 - 1.0.1)
- **Claude Code** - Sicherheitsverbesserungen und Modernisierung (Version 1.1.0)

## Lizenz

Bitte fügen Sie eine geeignete Lizenz hinzu.

## Support

Bei Fragen oder Problemen:
1. Prüfen Sie die Fehlerbehandlung oben
2. Prüfen Sie die Logs in `/ccb/ccb20b/sharereg/<umgebung>/`
3. Kontaktieren Sie das Entwicklungsteam

---

**Letzte Aktualisierung:** 2025-01-21
**Status:** Aktiv gewartet