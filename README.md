# Vitals

A minimal system monitor dashboard for Linux desktops. Cool graphite
surfaces, monospaced type, sparklines and a one-minute history chart - all in
a single Qt Quick window with no background daemons.

![Vitals screenshot](docs/screenshot.png)

## Features

- **CPU** - total load, frequency, temperature (Intel `coretemp`, AMD
  `k10temp`/`zenpower`, ARM `cpu_thermal`), package power when RAPL is
  readable, iowait, thread count
- **RAM / SWAP** - percent, used / total, cache, swap, process count
- **GPU** - load, temperature, power, clock, VRAM, fan and power limit via
  `nvidia-smi`; several GPUs are aggregated (sums for memory and power, peaks
  for the rest) and the card says so
- **Network** - symmetric download / upload speed, interface and IPv4 address
- **Storage** - disk temperatures (NVMe and SATA), read / write activity and
  every detected filesystem with used / total space and a colour-coded fill bar
- **Top processes** - PROCESS / CPU / RAM columns, computed from CPU-time
  deltas
- **History** - CPU / RAM / GPU for the last 60 seconds with a grid, a percent
  scale, time marks and a legend
- Responsive grid: 1-3 columns depending on the window width, with scrolling
  when the window is short
- Follows the system light/dark colour scheme; toggle with `T`, double click
  or the dot in the header

Missing values are always shown as `--`, never as a trustworthy zero.

## Requirements

- Linux with a Wayland or X11 session
- Python 3.10+
- `PySide6` and `psutil`
- Optional: `nvidia-smi` for NVIDIA GPU details, `iproute2` for the IP address,
  `JetBrains Mono` for the intended look (falls back to the system monospace)

```bash
pip install -r requirements.txt
# or on Fedora:
sudo dnf install python3-pyside6 python3-psutil
```

## Install

```bash
git clone https://github.com/bess1lie/vitals.git vitals
cd vitals
./install.sh
```

The installer checks the environment, then adds the icon and a menu entry to
`~/.local/share`. Run it straight from the checkout any time:

```bash
./app/run.sh
```

Remove the menu entry again:

```bash
./uninstall.sh
```

## CPU package power

`/sys/class/powercap/intel-rapl:0/energy_uj` is root-only by default. If you
want the CPU wattage, run once:

```bash
./enable-cpu-power.sh
```

It installs a udev rule so the permission survives reboots. Without it the
field is simply hidden.

## Customization

- **Colours and themes** - `app/qml/Themes.js` holds the complete dark and
  light palettes; every colour of the UI comes from there.
- **Layout** - `app/qml/Main.qml`: `sectionIds` decides which sections exist
  and in what order, `columnCount` how many columns fit a given width, and the
  last section spans the remaining columns.
- **Metrics** - `app/backend.py` collects everything into one `snapshot`
  dictionary once per second. Add a value there and use it in any section.
- **Sizes** - `themeTokens` in `Main.qml` (`fTiny`, `fSmall`, `fValue`,
  `labelWidth`) and `scaleFactor` for the window-relative scaling.

## Hardware support and limitations

- NVIDIA GPUs are read through `nvidia-smi`; AMD and Intel GPUs are not
  queried yet, so the GPU card shows `--` on those systems.
- Temperatures and fans come from hwmon via psutil, so only chips the kernel
  exposes are shown. SATA drive temperatures need the `drivetemp` module
  (`sudo modprobe drivetemp`, optionally add it to `/etc/modules-load.d`).
- CPU power needs RAPL; on other systems the value stays hidden.
- Filesystems smaller than 4 GiB (boot, firmware) are skipped on purpose;
  bind mounts and btrfs subvolumes of the same device are shown once.

## Performance

- One timer per second for cheap procfs/sysfs reads via psutil.
- Heavy queries are rare: `nvidia-smi` every 5 s, process scan every 5 s,
  mount usage every 15 s, `ip` once a minute.
- Every timer stops while the window is minimised.
- Sparklines are small Canvas items repainted only when new data arrives, with
  a hysteretic auto-scale so the graph does not jump every second.
- History buffers are fixed-size deques; the process scan reads memory details
  only for the processes that make the list.

## Tests

```bash
python3 -m unittest discover -v
```

The tests use an offscreen Qt platform, do not touch real hardware and cover
rate calculation, history with missing values, NVIDIA parsing (single, multi
and N/A), mount detection, CPU temperatures, theme switching and timer
lifecycle. GitHub Actions runs the same command.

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
    MetricRow.qml   headline value, full-width graph, wrapping details
    Sparkline.qml   Canvas sparkline with gap handling
    SectionTile.qml tile frame
    MText.qml       themed text
    Format.js       formatting helpers
    Themes.js       dark / light palettes
docs/screenshot.png README screenshot
tests/              backend and QML loading tests
install.sh          environment check, icon and menu entry
uninstall.sh        removes icon and menu entry
enable-cpu-power.sh makes RAPL readable for the user
```

## License

MIT - see [LICENSE](LICENSE).
