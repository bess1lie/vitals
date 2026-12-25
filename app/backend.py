#!/usr/bin/env python3
"""System metrics backend for Vitals.

Collects metrics once per second from procfs/sysfs via psutil, plus a few
rare shell queries (nvidia-smi, ip) and exposes everything as a single
QVariantMap property that QML binds to.

Missing values are reported as None, never as a trustworthy zero.
"""

from __future__ import annotations

import os
import re
import subprocess
import time
from collections import deque

import psutil
from PySide6.QtCore import Property, QObject, QTimer, Signal, Slot

HISTORY_LENGTH = 60
RAPL_PATH = "/sys/class/powercap/intel-rapl:0/energy_uj"

# nvidia-smi CSV column -> (snapshot key, aggregation across GPUs)
GPU_FIELDS = (
    (0, "usage", "peak"),
    (1, "temp", "peak"),
    (2, "power", "sum"),
    (3, "vramUsed", "sum"),
    (4, "vramTotal", "sum"),
    (5, "clock", "peak"),
    (6, "fan", "peak"),
    (7, "powerLimit", "peak"),
)

# hwmon chip names that expose a CPU package temperature.
CPU_TEMP_CHIPS = ("coretemp", "k10temp", "zenpower", "cpu_thermal", "cpu-thermal")

# Virtual interfaces never are the user's LAN address.
VIRTUAL_IFACE_PREFIXES = ("docker", "veth", "virbr", "br-", "cni", "flannel", "tunl", "lo")


def read_text(path: str) -> str:
    try:
        with open(path, encoding="utf-8") as handle:
            return handle.read().strip()
    except OSError:
        return ""


def run_command(args: list[str], timeout: float = 3.0) -> str:
    try:
        result = subprocess.run(args, capture_output=True, text=True, timeout=timeout, check=False)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    if result.returncode != 0:
        return ""
    return result.stdout


def parse_nvidia_smi(output: str) -> dict:
    """Aggregates every GPU line: sums for memory and power, peaks for the rest.

    Values the driver reports as N/A are simply left out; when no GPU reports
    a value for a field it stays None instead of becoming a fake zero.
    """
    lines = [line for line in output.strip().splitlines() if line.strip()]
    if not lines:
        return {}
    result = {}
    for index, key, mode in GPU_FIELDS:
        values = []
        for line in lines:
            parts = [part.strip() for part in line.split(",")]
            try:
                values.append(float(parts[index]))
            except (ValueError, IndexError):
                continue
        if not values:
            result[key] = None
        elif mode == "sum":
            result[key] = sum(values)
        else:
            result[key] = max(values)
    result["count"] = len(lines)
    return result



def default_interface(route_output: str) -> str:
    """Device of the lowest-metric default route, or '' when there is none."""
    best_metric = None
    best_device = ""
    for line in route_output.splitlines():
        if not line.startswith("default"):
            continue
        device = re.search(r"\bdev\s+(\S+)", line)
        if not device:
            continue
        metric_match = re.search(r"\bmetric\s+(\d+)", line)
        metric = int(metric_match.group(1)) if metric_match else 0
        if best_metric is None or metric < best_metric:
            best_metric = metric
            best_device = device.group(1)
    return best_device


def select_ip(addr_output: str, preferred_device: str = "") -> str:
    """Pick the user's LAN address, never a docker/bridge virtual one.

    ``docker0`` etc. usually come first in ``ip addr`` output, so the
    default-route device wins; otherwise the first physical interface.
    """
    candidates = []
    for line in addr_output.splitlines():
        match = re.search(r"\d+:\s+(\S+)\s+inet\s+(\d+\.\d+\.\d+\.\d+)", line)
        if not match:
            continue
        iface, address = match.group(1), match.group(2)
        if iface.startswith(VIRTUAL_IFACE_PREFIXES):
            continue
        candidates.append((iface, address))
    for iface, address in candidates:
        if iface == preferred_device:
            return iface + " " + address
    return candidates[0][0] + " " + candidates[0][1] if candidates else ""

class Metrics(QObject):
    snapshotChanged = Signal()
    systemDarkChanged = Signal()

    def __init__(self, history_length: int = HISTORY_LENGTH, autostart: bool = True) -> None:
        super().__init__()
        self._history_length = history_length
        self._history = {
            key: deque(maxlen=history_length)
            for key in ("cpu", "ram", "gpu", "netDown", "netUp", "diskRead", "diskWrite")
        }
        self._snapshot: dict = {}
        self._previous_time = None
        self._previous_net = None
        self._previous_disk = None
        self._previous_energy = None
        self._previous_energy_time = None
        self._cpu_watts = None
        self._gpu = {}
        self._top = []
        self._mounts = []
        self._ip = ""
        self._fans = []
        self._previous_process_times = {}
        self._previous_process_time = None
        self._previous_cpu_total = None
        self._previous_cpu_iowait = None
        self._cpu_wait = 0.0
        self._process_count = 0
        self._system_dark = True
        self._paused = not autostart

        psutil.cpu_percent(None)  # prime the non-blocking counter

        self._light_timer = QTimer(self)
        self._light_timer.timeout.connect(self._tick)
        self._light_timer.setInterval(1000)

        self._gpu_timer = QTimer(self)
        self._gpu_timer.timeout.connect(self._poll_gpu)
        self._gpu_timer.setInterval(5000)

        self._process_timer = QTimer(self)
        self._process_timer.timeout.connect(self._poll_processes)
        self._process_timer.setInterval(5000)

        self._mount_timer = QTimer(self)
        self._mount_timer.timeout.connect(self._poll_mounts)
        self._mount_timer.setInterval(15000)

        self._ip_timer = QTimer(self)
        self._ip_timer.timeout.connect(self._poll_ip)
        self._ip_timer.setInterval(60000)

        if autostart:
            self._paused = False
            self._start_timers()
            self._poll_gpu()
            self._poll_processes()
            self._poll_mounts()
            self._poll_ip()
            self._tick()
            # Second process sample after a second so the TOP list is not empty
            # for the first few seconds.
            QTimer.singleShot(1000, self._poll_processes)

    # Public QML API ----------------------------------------------------
    @Property("QVariantMap", notify=snapshotChanged)
    def snapshot(self) -> dict:
        return self._snapshot

    @Property(bool, notify=systemDarkChanged)
    def systemDark(self) -> bool:
        return self._system_dark

    @Slot(bool)
    def set_system_dark(self, dark: bool) -> None:
        """Tracks the desktop colour scheme so the UI can follow it live."""
        if dark != self._system_dark:
            self._system_dark = dark
            self.systemDarkChanged.emit()

    @Slot(bool)
    def set_paused(self, paused: bool) -> None:
        """Stops every periodic task while the window is minimised."""
        if self._paused == paused:
            return
        self._paused = paused
        if paused:
            self._stop_timers()
        else:
            self._start_timers()
            self._previous_time = None
            self._previous_process_time = None
            self._poll_gpu()
            self._poll_processes()
            self._poll_mounts()
            self._poll_ip()
            self._tick()

    def _start_timers(self) -> None:
        for timer in (self._light_timer, self._gpu_timer, self._process_timer, self._mount_timer, self._ip_timer):
            timer.start()

    def _stop_timers(self) -> None:
        for timer in (self._light_timer, self._gpu_timer, self._process_timer, self._mount_timer, self._ip_timer):
            timer.stop()

    def is_paused(self) -> bool:
        return self._paused

    # Data collection ---------------------------------------------------
    def _push(self, key: str, value) -> list:
        """History keeps one slot per tick; missing samples are stored as None."""
        history = self._history[key]
        history.append(float(value) if value is not None else None)
        return list(history)

    def _rates(self) -> tuple[float, float, float, float]:
        now = time.monotonic()
        net = psutil.net_io_counters()
        disk = psutil.disk_io_counters()

        delta_time = now - self._previous_time if self._previous_time else 0
        down = up = disk_read = disk_write = 0.0
        if delta_time > 0:
            if net and self._previous_net:
                down = max(0.0, (net.bytes_recv - self._previous_net[0]) / delta_time)
                up = max(0.0, (net.bytes_sent - self._previous_net[1]) / delta_time)
            if disk and self._previous_disk:
                disk_read = max(0.0, (disk.read_bytes - self._previous_disk[0]) / delta_time)
                disk_write = max(0.0, (disk.write_bytes - self._previous_disk[1]) / delta_time)

        self._previous_time = now
        self._previous_net = (net.bytes_recv, net.bytes_sent) if net else None
        self._previous_disk = (disk.read_bytes, disk.write_bytes) if disk else None
        return down, up, disk_read, disk_write

    def _tick(self) -> None:
        cpu = psutil.cpu_percent(None)
        memory = psutil.virtual_memory()
        swap = psutil.swap_memory()
        down, up, disk_read, disk_write = self._rates()

        temperatures = self._temperatures()
        self._fans = self._read_fans()
        watts = self._read_cpu_watts()

        snapshot = {
            "cpuUsage": cpu,
            "cpuWait": self._read_cpu_wait(),
            "cpuTemp": self._cpu_temp(temperatures),
            "cpuFreq": self._read_cpu_freq(),
            "cpuWatts": watts,
            "coreCount": psutil.cpu_count(logical=True),
            "ramPercent": memory.percent,
            "ramUsed": memory.used,
            "ramTotal": memory.total,
            "ramCache": memory.cached + memory.buffers,
            "swapPercent": swap.percent,
            "swapUsed": swap.used,
            "swapTotal": swap.total,
            "netDown": down,
            "netUp": up,
            "diskRead": disk_read,
            "diskWrite": disk_write,
            "diskTemps": self._disk_temps(),
            "gpuUsage": self._gpu.get("usage"),
            "gpuTemp": self._gpu.get("temp"),
            "gpuPower": self._gpu.get("power"),
            "gpuPowerLimit": self._gpu.get("powerLimit"),
            "gpuVramUsed": self._gpu.get("vramUsed"),
            "gpuVramTotal": self._gpu.get("vramTotal"),
            "gpuClock": self._gpu.get("clock"),
            "gpuFan": self._gpu.get("fan"),
            "gpuCount": self._gpu.get("count"),
            "load": os.getloadavg()[0] if hasattr(os, "getloadavg") else 0.0,
            "ioPressure": self._read_io_pressure(),
            "ip": self._ip,
            "uptime": time.time() - psutil.boot_time(),
            "processCount": self._process_count,
            "mounts": self._mounts,
            "top": self._top,
            "fans": self._fans,
            "sources": {
                "gpu": any(value is not None for value in self._gpu.values()),
                "network": bool(self._ip),
                "sensors": bool(temperatures) or bool(self._fans),
                "rapl": watts is not None,
            },
            "cpuHistory": self._push("cpu", cpu),
            "ramHistory": self._push("ram", memory.percent),
            "gpuHistory": self._push("gpu", self._gpu.get("usage")),
            "netDownHistory": self._push("netDown", down),
            "netUpHistory": self._push("netUp", up),
            "diskReadHistory": self._push("diskRead", disk_read),
            "diskWriteHistory": self._push("diskWrite", disk_write),
        }
        self._snapshot = snapshot
        self.snapshotChanged.emit()

    def _temperatures(self) -> dict:
        try:
            return psutil.sensors_temperatures()
        except Exception:
            return {}

    def _cpu_temp(self, temperatures: dict):
        best = None
        for chip in CPU_TEMP_CHIPS:
            for entry in temperatures.get(chip, []):
                if chip == "coretemp" and entry.label == "Package id 0":
                    return entry.current
                if entry.current > 0:
                    best = entry.current if best is None else max(best, entry.current)
        return best

    def _disk_temps(self, root: str = "/sys/class/hwmon") -> list:
        """Every disk hwmon chip (NVMe, SATA via drivetemp), named."""
        entries = []
        try:
            names = sorted(os.listdir(root))
        except OSError:
            return entries
        for name in names:
            directory = os.path.join(root, name)
            chip = read_text(os.path.join(directory, "name"))
            if not chip.startswith(("nvme", "drivetemp")):
                continue
            value = read_text(os.path.join(directory, "temp1_input"))
            if not value.isdigit():
                continue
            entries.append({
                "kind": "NVME" if chip.startswith("nvme") else "SATA",
                "temp": int(value) / 1000.0,
            })
        totals = {}
        for entry in entries:
            totals[entry["kind"]] = totals.get(entry["kind"], 0) + 1
        counters = {}
        for entry in entries:
            counters[entry["kind"]] = counters.get(entry["kind"], 0) + 1
            entry["name"] = entry["kind"] if totals[entry["kind"]] == 1 else entry["kind"] + " " + str(counters[entry["kind"]])
        return entries

    def _read_fans(self):
        result = []
        try:
            fans = psutil.sensors_fans()
        except Exception:
            return result
        for chip, entries in fans.items():
            for index, entry in enumerate(entries):
                if entry.current > 0:
                    result.append({"label": entry.label or chip + " fan" + str(index + 1), "rpm": entry.current})
        return result

    def _read_cpu_wait(self):
        times = psutil.cpu_times()
        total = times.user + times.nice + times.system + times.idle + times.iowait + times.irq + times.softirq + times.steal
        iowait = times.iowait
        if self._previous_cpu_total is not None:
            delta_total = total - self._previous_cpu_total
            delta_wait = iowait - self._previous_cpu_iowait
            if delta_total > 0:
                self._cpu_wait = max(0.0, delta_wait / delta_total * 100)
        self._previous_cpu_total = total
        self._previous_cpu_iowait = iowait
        return self._cpu_wait

    def _read_cpu_freq(self):
        base = "/sys/devices/system/cpu/cpufreq"
        try:
            policies = sorted(name for name in os.listdir(base) if name.startswith("policy"))
        except OSError:
            policies = []
        values = []
        for policy in policies:
            text = read_text(os.path.join(base, policy, "scaling_cur_freq"))
            if text.isdigit():
                values.append(int(text) / 1000.0)
        if values:
            return sum(values) / len(values)
        frequency = psutil.cpu_freq()
        return frequency.current if frequency else None

    def _read_cpu_watts(self):
        now = time.monotonic()
        text = read_text(RAPL_PATH)
        if not text.isdigit():
            return None
        energy = int(text)
        if self._previous_energy is not None and now > self._previous_energy_time:
            delta = energy - self._previous_energy
            if delta >= 0:
                self._cpu_watts = delta / 1_000_000 / (now - self._previous_energy_time)
        self._previous_energy = energy
        self._previous_energy_time = now
        return self._cpu_watts

    def _read_io_pressure(self):
        text = read_text("/proc/pressure/io")
        match = re.search(r"some\s+avg10=([\d.]+)", text)
        return float(match.group(1)) if match else None

    def _poll_gpu(self) -> None:
        output = run_command([
            "nvidia-smi",
            "--query-gpu=utilization.gpu,temperature.gpu,power.draw,memory.used,memory.total,clocks.sm,fan.speed,power.limit",
            "--format=csv,noheader,nounits",
        ])
        self._gpu = parse_nvidia_smi(output)

    def _poll_processes(self) -> None:
        now = time.monotonic()
        delta_time = now - self._previous_process_time if self._previous_process_time else 0
        current_times = {}
        candidates = []
        for process in psutil.process_iter(["pid", "name"]):
            try:
                times = process.cpu_times()
                total = times.user + times.system
            except psutil.Error:
                continue
            current_times[process.pid] = total
            if delta_time <= 0 or process.pid not in self._previous_process_times:
                continue
            delta = total - self._previous_process_times[process.pid]
            if delta <= 0 or process.pid == os.getpid():
                continue
            name = process.info["name"] or str(process.pid)
            if name.startswith("kworker") or name in ("kcompactd", "kswapd"):
                continue
            candidates.append((delta / delta_time * 100, process, name))
        self._previous_process_times = current_times
        self._previous_process_time = now
        self._process_count = len(current_times)

        candidates.sort(key=lambda entry: entry[0], reverse=True)
        result = []
        # Memory details are read only for the processes that make the list.
        for cpu, process, name in candidates[:12]:
            try:
                memory = process.memory_percent()
            except psutil.Error:
                memory = 0.0
            result.append({"name": name, "cpu": cpu, "memory": memory})
        self._top = result

    def _poll_mounts(self) -> None:
        result = []
        seen = set()
        for partition in sorted(psutil.disk_partitions(all=False), key=lambda item: (item.mountpoint != "/", item.mountpoint)):
            mount = partition.mountpoint
            # Bind mounts and btrfs subvolumes share the same device.
            if mount in seen or partition.device in seen or partition.fstype in ("squashfs", "tmpfs", "devtmpfs", "overlay"):
                continue
            seen.add(mount)
            seen.add(partition.device)
            try:
                usage = psutil.disk_usage(mount)
            except OSError:
                continue
            # Tiny partitions are boot or firmware areas, not interesting here.
            if usage.total < 4 * 1024 ** 3:
                continue
            label = "/" if mount == "/" else mount.rstrip("/").split("/")[-1]
            result.append({
                "name": label,
                "mount": mount,
                "percent": usage.percent,
                "used": usage.used,
                "free": usage.free,
                "total": usage.total,
            })
        result.sort(key=lambda item: (item["mount"] != "/", -item["total"]))
        self._mounts = result[:4]

    def _poll_ip(self) -> None:
        route = run_command(["ip", "-4", "route", "show", "default"])
        output = run_command(["ip", "-o", "-4", "addr", "show", "scope", "global"])
        self._ip = select_ip(output, default_interface(route))
