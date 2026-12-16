#!/usr/bin/env bash
set -euo pipefail

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

rm -f "$DATA_HOME/applications/vitals.desktop"
rm -f "$DATA_HOME/icons/hicolor/scalable/apps/vitals.svg"

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "$DATA_HOME/icons/hicolor" 2>/dev/null || true
fi

echo "Vitals удалён из меню приложений."
echo "Исходники и настройки остались на месте."
