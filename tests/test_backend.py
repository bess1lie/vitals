import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

from PySide6.QtCore import QCoreApplication

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "app"))

import backend  # noqa: E402
from backend import Metrics  # noqa: E402

_APP = QCoreApplication.instance() or QCoreApplication([])


class HistoryTest(unittest.TestCase):
    def test_history_keeps_newest_values_and_skips_missing(self):
        metrics = Metrics(history_length=3)
        metrics._history["cpu"].clear()

        self.assertEqual(metrics._push("cpu", 10.0), [10.0])
        self.assertEqual(metrics._push("cpu", None), [10.0])

        for value in (20.0, 30.0, 40.0, 50.0):
            metrics._push("cpu", value)
        self.assertEqual(metrics._push("cpu", 60.0), [40.0, 50.0, 60.0])


class RatesTest(unittest.TestCase):
    def test_rates_use_counters_delta_over_time(self):
        metrics = Metrics()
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


class SystemDarkTest(unittest.TestCase):
    def test_system_dark_emits_only_on_change(self):
        metrics = Metrics()
        events = []
        metrics.systemDarkChanged.connect(lambda: events.append(metrics.systemDark))

        metrics.set_system_dark(metrics.systemDark)
        metrics.set_system_dark(False)
        metrics.set_system_dark(False)

        self.assertEqual(events, [False])


if __name__ == "__main__":
    unittest.main()
