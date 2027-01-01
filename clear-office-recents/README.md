# clear-office-recents

Leert die Liste „Zuletzt geöffnet" (Recent Files) von Microsoft Office für Mac
(Word, Excel, PowerPoint) auf einen Schlag – inklusive Backup vor jeder Änderung.

Hintergrund: Aktuelle Office-for-Mac-Versionen bieten keinen Schalter, um die
Recent-Liste zu deaktivieren. Die Einträge stecken in einer SQLite-Datenbank
(`MicrosoftRegistrationDB*.reg` unter
`~/Library/Group Containers/UBF8T346G9.Office/`). Das Skript löscht daraus nur
die Recent-Einträge (`name='path'`), andere Office-Einstellungen bleiben
unverändert. Die SQL-Grundlage stammt aus der öffentlich dokumentierten
Vorgehensweise (siehe Referenzen unten).

## Voraussetzung

- macOS mit Microsoft Office (Microsoft 365 / Office 2021 o. ä.)
- `sqlite3` (auf macOS unter `/usr/bin/sqlite3` vorinstalliert)

## Aufruf

```bash
./clear-office-recents.sh              # Recent-Liste leeren (mit Backup)
./clear-office-recents.sh --dry-run    # nur zählen, nichts löschen
./clear-office-recents.sh --quit       # laufende Office-Apps vorher beenden
./clear-office-recents.sh --securebookmarks  # zusätzlich securebookmarks.plist leeren
```

| Option | Wirkung |
| --- | --- |
| `--dry-run` | Zeigt nur die Anzahl der Einträge, löscht nichts |
| `--quit` | Beendet Word/Excel/PowerPoint/Outlook vorab per AppleScript |
| `--force` | Ignoriert die Warnung bei laufenden Office-Apps |
| `--securebookmarks` | Leert zusätzlich `com.microsoft.*.securebookmarks.plist` unter `~/Library/Containers` |
| `-h`, `--help` | Hilfe anzeigen |

- **Backups:** vor jeder Änderung nach `~/.office-recents-backup/<Zeitstempel>/`
- **Laufende Office-Apps:** ohne `--quit` oder `--force` bricht das Skript ab,
  damit die Liste beim Beenden der Apps nicht wieder zurückgeschrieben wird.
- **Alias-Dateien** (`MicrosoftRegistrationDB.reg` auf Apple Silicon) werden
  automatisch übersprungen, indem vorab die enthaltenen Tabellen geprüft werden.

## Wichtiger Hinweis zu OneDrive

Einträge für Dateien aus OneDrive/SharePoint werden zusätzlich über das
Microsoft-Konto synchronisiert und können wieder auftauchen. Das Skript leert
nur die lokale Liste auf diesem Mac und ist daher für die regelmäßige Reinigung
geeignet (manuell, per Shortcut oder beim Abmelden), nicht für eine dauerhafte
Blockade. Den Zulauf aus der Cloud reduziert man unter
**Word → Einstellungen → Datenschutz** (optionale verbundene Funktionen
deaktivieren).

## Referenzen

- [ClearRecordsRecentFilesMSOffice (idle4you)](https://github.com/idle4you/ClearRecordsRecentFilesMSOffice) – Herleitung der Datenbank und der SQL-Abfrage
- [Tech Otaku: Removing Entries from the Microsoft Office Apps Recent Files Lists](https://www.tech-otaku.com/mac/removing-entries-microsoft-office-apps-recent-files-lists-macos/)
