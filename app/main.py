#!/usr/bin/env python3
"""Vitals application entry point."""

import sys
from pathlib import Path

from PySide6.QtCore import Qt, QUrl
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine

from backend import Metrics


def main() -> int:
    application = QGuiApplication(sys.argv)
    application.setApplicationName("vitals")
    application.setApplicationDisplayName("Vitals")
    application.setOrganizationName("Vitals")
    application.setOrganizationDomain("vitals.local")
    application.setDesktopFileName("vitals")

    base = Path(__file__).resolve().parent
    application.setWindowIcon(QIcon(str(base / "icons" / "vitals.svg")))

    engine = QQmlApplicationEngine()
    metrics = Metrics()
    engine.rootContext().setContextProperty("backend", metrics)

    hints = application.styleHints()
    metrics.set_system_dark(hints.colorScheme() != Qt.ColorScheme.Light)
    hints.colorSchemeChanged.connect(
        lambda: metrics.set_system_dark(hints.colorScheme() != Qt.ColorScheme.Light)
    )

    qml_file = base / "qml" / "Main.qml"
    engine.load(QUrl.fromLocalFile(str(qml_file)))
    if not engine.rootObjects():
        return 1
    return application.exec()


if __name__ == "__main__":
    sys.exit(main())
