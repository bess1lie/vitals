#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

sudo install -m 644 "$SCRIPT_DIR/rapl-readable.rules" /etc/udev/rules.d/99-rapl-readable.rules
sudo udevadm control --reload-rules
sudo chmod 0444 /sys/class/powercap/intel-rapl:*/energy_uj

echo "Готово. RAPL-энергия теперь читается без root:"
head -c 32 /sys/class/powercap/intel-rapl:0/energy_uj
echo
echo "После этого виджет покажет ватты CPU (нужен перезапуск plasmashell)."
