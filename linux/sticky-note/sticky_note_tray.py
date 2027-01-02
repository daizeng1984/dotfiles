#!/usr/bin/python3
# System tray icon that toggles the sticky note (toggle.sh).
# Needs PyQt6 (system python).
import os
import subprocess
import sys

from PyQt6.QtGui import QAction, QIcon
from PyQt6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

TOGGLE = os.path.join(os.path.dirname(os.path.realpath(__file__)), "toggle.sh")


def toggle():
    subprocess.Popen([TOGGLE, "toggle"], start_new_session=True)


def main():
    app = QApplication(sys.argv)
    app.setQuitOnLastWindowClosed(False)

    tray = QSystemTrayIcon(QIcon.fromTheme("knotes", QIcon.fromTheme("note")))
    tray.setToolTip("sticky note (Meta+N)")

    menu = QMenu()
    show = QAction("Toggle sticky note")
    show.triggered.connect(toggle)
    quit_ = QAction("Quit")
    quit_.triggered.connect(app.quit)
    menu.addAction(show)
    menu.addAction(quit_)
    tray.setContextMenu(menu)

    tray.activated.connect(
        lambda reason: toggle() if reason == QSystemTrayIcon.ActivationReason.Trigger else None
    )
    tray.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
