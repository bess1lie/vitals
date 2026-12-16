import os
import sys
import tempfile
import unittest
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("XDG_CONFIG_HOME", tempfile.mkdtemp(prefix="vitals-tests-"))

from PySide6.QtCore import QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "app"))

from backend import Metrics  # noqa: E402

MAIN_QML = Path(__file__).resolve().parents[1] / "app" / "qml" / "Main.qml"


class QmlLoadTest(unittest.TestCase):
    def test_main_qml_loads_without_warnings(self):
        app = QGuiApplication.instance() or QGuiApplication([])
        app.setApplicationName("vitals")
        app.setOrganizationName("Vitals")
        app.setOrganizationDomain("vitals.local")
        engine = QQmlApplicationEngine()
        warnings = []
        engine.warnings.connect(lambda items: warnings.extend(item.toString() for item in items))

        metrics = Metrics(autostart=False)
        engine.rootContext().setContextProperty("backend", metrics)
        engine.load(QUrl.fromLocalFile(str(MAIN_QML)))

        self.assertEqual(len(engine.rootObjects()), 1, "Main.qml failed to load")
        self.assertEqual(warnings, [], "QML warnings:\n" + "\n".join(warnings))
        self.assertTrue(app is not None)


if __name__ == "__main__":
    unittest.main()
