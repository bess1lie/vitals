#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$SCRIPT_DIR/app"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

fail() {
    echo "Ошибка: $*" >&2
    exit 1
}

# Environment check ---------------------------------------------------
command -v python3 >/dev/null 2>&1 || fail "не найден python3"
python3 -c "import PySide6" 2>/dev/null || fail "нет PySide6 (pip install -r requirements.txt)"
python3 -c "import psutil" 2>/dev/null || fail "нет psutil (pip install -r requirements.txt)"

command -v nvidia-smi >/dev/null 2>&1 \
    || echo "Примечание: nvidia-smi не найден, GPU-показатели будут пустыми."
command -v ip >/dev/null 2>&1 \
    || echo "Примечание: ip не найден, IP-адрес не будет показан."

# Install menu entry and icon ----------------------------------------
chmod +x "$APP_DIR/run.sh"
mkdir -p "$DATA_HOME/applications" "$DATA_HOME/icons/hicolor/scalable/apps"

cp "$APP_DIR/icons/vitals.svg" "$DATA_HOME/icons/hicolor/scalable/apps/vitals.svg"
sed "s|@EXEC@|$APP_DIR/run.sh|g" \
    "$APP_DIR/vitals.desktop.in" > "$DATA_HOME/applications/vitals.desktop"
chmod +x "$DATA_HOME/applications/vitals.desktop"

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "$DATA_HOME/icons/hicolor" 2>/dev/null || true
fi

echo "Vitals установлен."
echo "Запуск: $APP_DIR/run.sh или из меню приложений."
