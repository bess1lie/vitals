import os
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("XDG_CONFIG_HOME", tempfile.mkdtemp(prefix="vitals-tests-"))

from PySide6.QtGui import QGuiApplication

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "app"))

import backend  # noqa: E402
from backend import Metrics, default_interface, parse_nvidia_smi, select_ip  # noqa: E402

_APP = QGuiApplication.instance() or QGuiApplication([])
GIB = 1024 ** 3


class HistoryTest(unittest.TestCase):
    def test_history_keeps_slots_for_missing_values(self):
        metrics = Metrics(history_length=3, autostart=False)
        metrics._history["gpu"].clear()

        self.assertEqual(metrics._push("gpu", 10.0), [10.0])
        # A missing sample keeps the time slot instead of becoming a zero.
        self.assertEqual(metrics._push("gpu", None), [10.0, None])

        self.assertEqual(metrics._push("gpu", 20.0), [10.0, None, 20.0])
        self.assertEqual(metrics._push("gpu", 30.0), [None, 20.0, 30.0])

    def test_missing_gpu_never_becomes_zero(self):
        metrics = Metrics(autostart=False)
        metrics._history["gpu"].clear()
        metrics._gpu = {}
        metrics._push("gpu", metrics._gpu.get("usage"))
        self.assertEqual(list(metrics._history["gpu"]), [None])


class RatesTest(unittest.TestCase):
    def test_rates_use_counters_delta_over_time(self):
        metrics = Metrics(autostart=False)
        metrics._previous_time = 100.0
        metrics._previous_net = (1000, 500)
        metrics._previous_disk = (2000, 800)
        counters = SimpleNamespace(bytes_recv=3000, bytes_sent=1500)
        disk = SimpleNamespace(read_bytes=6000, write_bytes=1800)

        with patch("backend.time.monotonic", return_value=102.0), \
             patch("backend.psutil.net_io_counters", return_value=counters), \
             patch("backend.psutil.disk_io_counters", return_value=disk):
            down, up, read, write = metrics._rates()

        self.assertEqual(down, 1000.0)
        self.assertEqual(up, 500.0)
        self.assertEqual(read, 2000.0)
        self.assertEqual(write, 500.0)

    def test_rates_survive_missing_counters(self):
        metrics = Metrics(autostart=False)
        metrics._previous_time = 100.0
        metrics._previous_net = (1000, 500)

        with patch("backend.time.monotonic", return_value=101.0), \
             patch("backend.psutil.net_io_counters", return_value=None), \
             patch("backend.psutil.disk_io_counters", return_value=None):
            down, up, read, write = metrics._rates()

        self.assertEqual((down, up, read, write), (0.0, 0.0, 0.0, 0.0))
        self.assertIsNone(metrics._previous_net)


class NvidiaTest(unittest.TestCase):
    def test_single_gpu(self):
        result = parse_nvidia_smi("10, 45, 30.5, 700, 6144, 1200, 20, 125")
        self.assertEqual(result["count"], 1)
        self.assertEqual(result["usage"], 10.0)
        self.assertEqual(result["temp"], 45.0)
        self.assertEqual(result["power"], 30.5)
        self.assertEqual(result["vramUsed"], 700.0)
        self.assertEqual(result["vramTotal"], 6144.0)
        self.assertEqual(result["clock"], 1200.0)
        self.assertEqual(result["fan"], 20.0)
        self.assertEqual(result["powerLimit"], 125.0)

    def test_multiple_gpus_are_aggregated(self):
        output = "10, 45, 30.5, 700, 6144, 1200, 20, 125\n90, 60, 40.0, 800, 8192, 900, 40, 150"
        result = parse_nvidia_smi(output)
        # Sums for memory and power, peaks for the rest.
        self.assertEqual(result["count"], 2)
        self.assertEqual(result["power"], 70.5)
        self.assertEqual(result["vramUsed"], 1500.0)
        self.assertEqual(result["vramTotal"], 14336.0)
        self.assertEqual(result["usage"], 90.0)
        self.assertEqual(result["temp"], 60.0)
        self.assertEqual(result["fan"], 40.0)

    def test_not_available_values_stay_missing(self):
        result = parse_nvidia_smi("N/A, 45, [N/A], 700, 6144, 1200, [N/A], 125")
        self.assertIsNone(result["usage"])
        self.assertIsNone(result["power"])
        self.assertIsNone(result["fan"])
        self.assertEqual(result["temp"], 45.0)

    def test_all_unavailable_sum_does_not_become_zero(self):
        output = "N/A, 45, [N/A], N/A, N/A, 1200, [N/A], 125\nN/A, 50, [N/A], N/A, N/A, 900, [N/A], 120"
        result = parse_nvidia_smi(output)
        self.assertIsNone(result["power"])
        self.assertIsNone(result["vramUsed"])
        self.assertIsNone(result["vramTotal"])
        self.assertEqual(result["temp"], 50.0)

    def test_no_gpu_output(self):
        self.assertEqual(parse_nvidia_smi(""), {})
        self.assertEqual(parse_nvidia_smi("\n\n"), {})


ADDR_OUTPUT = (
    "3: docker0    inet 172.17.0.1/16 brd 172.17.255.255 scope global docker0\n"
    "4: enp7s0     inet 192.168.1.108/24 brd 192.168.1.255 scope global enp7s0\n"
    "5: veth1a2b3  inet 169.254.1.1/16 scope global veth1a2b3\n"
)


class IpSelectionTest(unittest.TestCase):
    def test_default_route_interface_wins_over_docker(self):
        route = "default via 192.168.1.1 dev enp7s0 proto dhcp metric 100"
        self.assertEqual(default_interface(route), "enp7s0")
        self.assertEqual(select_ip(ADDR_OUTPUT, "enp7s0"), "enp7s0 192.168.1.108")

    def test_lowest_metric_default_route_wins(self):
        route = (
            "default via 10.0.0.1 dev eth0 proto dhcp metric 200\n"
            "default via 192.168.1.1 dev enp7s0 proto dhcp metric 100\n"
        )
        self.assertEqual(default_interface(route), "enp7s0")

    def test_physical_interface_without_default_route(self):
        self.assertEqual(select_ip(ADDR_OUTPUT, ""), "enp7s0 192.168.1.108")

    def test_no_physical_interface(self):
        self.assertEqual(default_interface(""), "")
        self.assertEqual(select_ip("3: docker0 inet 172.17.0.1/16 scope global docker0", ""), "")


class DiskTemperaturesTest(unittest.TestCase):
    def test_disk_temperatures_are_read_and_named(self):
        metrics = Metrics(autostart=False)
        root = Path(tempfile.mkdtemp(prefix="vitals-hwmon-"))
        chips = [("nvme", 41000), ("nvme", 38000), ("drivetemp", 35500), ("coretemp", 60000), ("nct6779", 48000)]
        for index, (chip, value) in enumerate(chips):
            directory = root / ("hwmon" + str(index))
            directory.mkdir()
            (directory / "name").write_text(chip)
            (directory / "temp1_input").write_text(str(value))

        temps = metrics._disk_temps(str(root))

        self.assertEqual([entry["name"] for entry in temps], ["NVME 1", "NVME 2", "SATA"])
        self.assertEqual([entry["temp"] for entry in temps], [41.0, 38.0, 35.5])

    def test_missing_hwmon_root(self):
        metrics = Metrics(autostart=False)
        self.assertEqual(metrics._disk_temps("/nonexistent/hwmon"), [])


class MountsTest(unittest.TestCase):
    def test_mounts_are_deduplicated_filtered_and_sorted(self):
        metrics = Metrics(autostart=False)
        partitions = [
            SimpleNamespace(device="/dev/nvme0n1p3", mountpoint="/home", fstype="btrfs"),
            SimpleNamespace(device="/dev/nvme0n1p3", mountpoint="/", fstype="btrfs"),
            SimpleNamespace(device="/dev/sda1", mountpoint="/mnt/DATA", fstype="ext4"),
            SimpleNamespace(device="/dev/sdb1", mountpoint="/mnt/tiny", fstype="ext4"),
            SimpleNamespace(device="/dev/loop0", mountpoint="/snap/core", fstype="squashfs"),
        ]
        usage = {
            "/": SimpleNamespace(total=500 * GIB, used=200 * GIB, free=300 * GIB, percent=40.0),
            "/home": SimpleNamespace(total=500 * GIB, used=200 * GIB, free=300 * GIB, percent=40.0),
            "/mnt/DATA": SimpleNamespace(total=490 * GIB, used=170 * GIB, free=320 * GIB, percent=34.7),
            "/mnt/tiny": SimpleNamespace(total=1 * GIB, used=0.5 * GIB, free=0.5 * GIB, percent=50.0),
        }

        def fake_usage(mount):
            if mount not in usage:
                raise OSError("gone")
            return usage[mount]

        with patch("backend.psutil.disk_partitions", return_value=partitions), \
             patch("backend.psutil.disk_usage", side_effect=fake_usage):
            metrics._poll_mounts()

        names = [item["name"] for item in metrics._mounts]
        self.assertEqual(names, ["/", "DATA"])

    def test_mounts_survive_disappearing_entries(self):
        metrics = Metrics(autostart=False)
        partitions = [SimpleNamespace(device="/dev/sda1", mountpoint="/mnt/DATA", fstype="ext4")]

        with patch("backend.psutil.disk_partitions", return_value=partitions), \
             patch("backend.psutil.disk_usage", side_effect=OSError("unplugged")):
            metrics._poll_mounts()

        self.assertEqual(metrics._mounts, [])


class CpuTemperatureTest(unittest.TestCase):
    def test_intel_package_temperature(self):
        metrics = Metrics(autostart=False)
        temperatures = {
            "coretemp": [
                SimpleNamespace(label="Package id 0", current=47.0),
                SimpleNamespace(label="Core 0", current=52.0),
            ]
        }
        self.assertEqual(metrics._cpu_temp(temperatures), 47.0)

    def test_amd_tctl_temperature(self):
        metrics = Metrics(autostart=False)
        temperatures = {"k10temp": [SimpleNamespace(label="Tctl", current=61.5)]}
        self.assertEqual(metrics._cpu_temp(temperatures), 61.5)

    def test_no_sensor(self):
        metrics = Metrics(autostart=False)
        self.assertIsNone(metrics._cpu_temp({}))


class SystemDarkTest(unittest.TestCase):
    def test_system_dark_emits_only_on_change(self):
        metrics = Metrics(autostart=False)
        events = []
        metrics.systemDarkChanged.connect(lambda: events.append(metrics.systemDark))

        metrics.set_system_dark(metrics.systemDark)
        metrics.set_system_dark(False)
        metrics.set_system_dark(False)

        self.assertEqual(events, [False])


class TimerLifecycleTest(unittest.TestCase):
    def test_pause_stops_and_resumes_every_timer(self):
        metrics = Metrics(autostart=False)
        timers = (metrics._light_timer, metrics._gpu_timer, metrics._process_timer,
                  metrics._mount_timer, metrics._ip_timer)
        self.assertTrue(metrics.is_paused())
        self.assertFalse(any(timer.isActive() for timer in timers))

        with patch.object(metrics, "_poll_gpu"), patch.object(metrics, "_poll_processes"), \
             patch.object(metrics, "_poll_mounts"), patch.object(metrics, "_poll_ip"), \
             patch.object(metrics, "_tick"):
            metrics.set_paused(False)
            self.assertTrue(all(timer.isActive() for timer in timers))

            metrics.set_paused(True)
            self.assertFalse(any(timer.isActive() for timer in timers))


if __name__ == "__main__":
    unittest.main()
