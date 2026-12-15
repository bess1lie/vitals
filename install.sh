#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$SCRIPT_DIR/app"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

chmod +x "$APP_DIR/run.sh"

mkdir -p "$DATA_HOME/applications" "$DATA_HOME/icons/hicolor/scalable/apps"

cp "$APP_DIR/icons/vitals.svg" "$DATA_HOME/icons/hicolor/scalable/apps/vitals.svg"

sed "s|@EXEC@|$APP_DIR/run.sh|g" \
    "$APP_DIR/vitals.desktop.in" > "$DATA_HOME/applications/vitals.desktop"
chmod +x "$DATA_HOME/applications/vitals.desktop"

gtk-update-icon-cache -f -t "$DATA_HOME/icons/hicolor" 2>/dev/null || true
kbuildsycoca6 --noincremental 2>/dev/null || true

echo "Vitals установлен."
echo "Запуск: $APP_DIR/run.sh или из меню приложений."
