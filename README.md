# Vitals

A minimal system monitor dashboard for Linux desktops. Dark (or light) card,
monospaced type, sparklines and a one-minute history chart - all in a single
Qt Quick window with no background daemons.

![Vitals screenshot](docs/screenshot.png)

## Features

- **CPU** - total load, frequency, temperature, package power (when RAPL is readable), iowait
- **RAM / SWAP** - percent, used / total, cache, process count
- **GPU** - load, temperature, power, clock, VRAM and fan speed via `nvidia-smi`
- **Network** - download / upload speed, interface address, totals
- **NVMe** - temperature, read / write activity
- **Disks** - activity plus usage bars for `/` and `/mnt/DATA`
- **Top processes** - CPU and memory per process, computed from CPU-time deltas
- **History chart** - CPU / RAM / GPU for the last minute
- Responsive grid - sections rearrange into 1-3 columns as the window changes
- Follows the system light/dark colour scheme; toggle with `T`, double click
  or the dot in the header

## Requirements

- Linux with a Wayland or X11 session
- Python 3.10+
- `PySide6` and `psutil`
- Optional: `nvidia-smi` for NVIDIA GPU details, `iproute2` for the IP address,
  `JetBrains Mono` for the intended look (falls back to the system monospace font)

```bash
pip install -r requirements.txt
# or on Fedora:
sudo dnf install python3-pyside6 python3-psutil
```

## Install

```bash
git clone https://github.com/bess1lie/vitals.git vitals
cd vitals
./install.sh        # adds the icon and a menu entry to ~/.local/share
```

Or just run it from the checkout:

```bash
./app/run.sh
```

## Customization

- **Colours and themes** - `app/qml/Themes.js` holds the complete dark and light
  palettes. Every colour of the UI comes from there.
- **Layout** - `app/qml/Main.qml`: `sectionIds` controls which sections exist and
  in what order, `columnCount` decides how many columns are used for a given
  width, and the last section spans the remaining columns.
- **Metrics** - `app/backend.py` collects everything into one `snapshot`
  dictionary once per second. To add a value, add it to the dict and use it in
  any section's QML.
- **Fonts and sizes** - `themeTokens` in `Main.qml` (`fTiny`, `fSmall`,
  `fValue`, `labelWidth`) and `scaleFactor` for the window-relative scaling.
- **Sections** - each section lives in its own `Component` at the bottom of
  `Main.qml`: `cpuComponent`, `ramComponent`, and so on.

## Performance

- One timer per second for cheap procfs/sysfs reads via psutil.
- Heavy queries are rare: `nvidia-smi` every 5 s, process scan every 5 s,
  mount usage every 15 s, `ip` once a minute.
- Timers stop while the window is minimised.
- Sparklines are small Canvas items repainted only when new data arrives.
- History buffers are fixed-size deques; the process scan reads memory details
  only for the processes that make the list.

## CPU package power

`/sys/class/powercap/intel-rapl:0/energy_uj` is root-only by default. If you want
the CPU wattage, run once:

```bash
./enable-cpu-power.sh   # asks for sudo, installs a udev rule
```

Without it the field is simply hidden.

## Project structure

```
app/
  main.py           entry point: Qt Quick engine + backend
  backend.py        metrics collection (psutil, nvidia-smi, ip)
  run.sh            launcher
  vitals.desktop.in menu entry template
  icons/vitals.svg  application icon
  qml/
    Main.qml        window, grid layout, sections
    MetricRow.qml   label + sparkline + values row
    Sparkline.qml   Canvas sparkline
    DetailRow.qml   wrapping secondary metrics line
    SectionTile.qml tile frame
    MText.qml       themed text
    Format.js       formatting helpers
    Themes.js       dark / light palettes
docs/screenshot.png README screenshot
install.sh          installs icon and menu entry
enable-cpu-power.sh makes RAPL readable for the user
```

## License

MIT - see [LICENSE](LICENSE).
