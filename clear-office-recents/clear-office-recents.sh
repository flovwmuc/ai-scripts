#!/bin/bash
set -euo pipefail

OFFICE_ROOT="${OFFICE_ROOT:-$HOME/Library/Group Containers/UBF8T346G9.Office}"
BACKUP_ROOT="${BACKUP_ROOT:-$HOME/.office-recents-backup}"
DRY_RUN=0
QUIT_APPS=0
FORCE=0
CLEAR_BOOKMARKS=0

usage() {
  cat <<'EOF'
Aufruf: clear-office-recents.sh [Optionen]

  --dry-run          Nur zählen, nichts löschen
  --quit             Laufende Office-Apps vorher beenden
  --force            Warnung bei laufenden Office-Apps ignorieren
  --securebookmarks  Zusaetzlich die securebookmarks.plist-Dateien leeren
  -h, --help         Diese Hilfe

Ohne Optionen wird die Recent-Liste in der Office-Datenbank geleert.
Vor jeder Aenderung wird eine Sicherungskopie angelegt.
EOF
}

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --quit) QUIT_APPS=1 ;;
    --force) FORCE=1 ;;
    --securebookmarks) CLEAR_BOOKMARKS=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unbekannte Option: $arg" >&2; usage >&2; exit 1 ;;
  esac
done

if ! command -v sqlite3 >/dev/null 2>&1; then
  echo "FEHLER: sqlite3 wurde nicht gefunden." >&2
  exit 1
fi

running_apps() {
  pgrep -fl 'Microsoft (Word|Excel|PowerPoint|Outlook)' 2>/dev/null || true
}

apps=$(running_apps)
if [ -n "$apps" ]; then
  if [ "$QUIT_APPS" -eq 1 ]; then
    for app in "Microsoft Word" "Microsoft Excel" "Microsoft PowerPoint" "Microsoft Outlook"; do
      osascript -e "tell application \"$app\" to quit" 2>/dev/null || true
    done
    sleep 3
    apps=$(running_apps)
  fi
  if [ -n "$apps" ] && [ "$FORCE" -eq 0 ]; then
    echo "FEHLER: Office-Programme laufen noch. Bitte beenden oder --quit verwenden:" >&2
    echo "$apps" >&2
    exit 1
  fi
fi

timestamp=$(date +%Y%m%d-%H%M%S)
backup_dir="$BACKUP_ROOT/$timestamp"
processed=0

if [ -d "$OFFICE_ROOT" ]; then
  while IFS= read -r db; do
    tables=$(sqlite3 "$db" ".tables" 2>/dev/null || true)
    case "$tables" in
      *HKEY_CURRENT_USER_values*) ;;
      *) continue ;;
    esac

    count_sql="SELECT count(*) FROM HKEY_CURRENT_USER_values WHERE node_id IN (SELECT node_id FROM HKEY_CURRENT_USER_values WHERE name='path');"
    before=$(sqlite3 "$db" "$count_sql")

    mkdir -p "$backup_dir"
    cp -p "$db" "$backup_dir/$(basename "$db").bak"

    if [ "$DRY_RUN" -eq 1 ]; then
      echo "$db: $before Eintraege (Trockenlauf, nichts geloescht, Backup: $backup_dir)"
    else
      sqlite3 "$db" "DELETE FROM HKEY_CURRENT_USER_values WHERE node_id IN (SELECT node_id FROM HKEY_CURRENT_USER_values WHERE name='path');"
      after=$(sqlite3 "$db" "$count_sql")
      echo "$db: $before Eintraege geloescht, danach $after. Backup: $backup_dir/$(basename "$db").bak"
    fi
    processed=$((processed + 1))
  done < <(find "$OFFICE_ROOT" -type f -name 'MicrosoftRegistrationDB*.reg' 2>/dev/null)
fi

if [ "$processed" -eq 0 ]; then
  echo "Keine Office-Recent-Datenbank unter $OFFICE_ROOT gefunden." >&2
  echo "Tipp: Office mindestens einmal starten und den Pfad oben pruefen." >&2
fi

if [ "$CLEAR_BOOKMARKS" -eq 1 ] && [ -d "$HOME/Library/Containers" ]; then
  while IFS= read -r plist; do
    mkdir -p "$backup_dir"
    cp -p "$plist" "$backup_dir/$(basename "$plist").bak"
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "$plist: wuerde geleert (Trockenlauf)"
    else
      : > "$plist"
      echo "$plist: geleert. Backup: $backup_dir/$(basename "$plist").bak"
    fi
  done < <(find "$HOME/Library/Containers" -type f -name 'com.microsoft.*.securebookmarks.plist' 2>/dev/null)
fi

cat <<'EOF'

Hinweis zu OneDrive:
Eintraege fuer Dateien aus OneDrive werden zusaetzlich ueber dein
Microsoft-Konto synchronisiert und koennen wieder auftauchen.
Dieses Skript leert nur die lokale Liste auf diesem Mac.
Reduzieren kannst du den Zulauf unter Word > Einstellungen > Datenschutz
(optionale verbundene Funktionen deaktivieren).
EOF
