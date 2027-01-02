#!/bin/bash
# Sticky note on KDE: tray icon at login, Meta+N, and Meta+Shift+H for a voice task (Handy). Needs kitty, nvim and PyQt6 for system python.
# Run after kde/kglobalshortcutsrc is copied, since it adds its shortcuts to that file.
here=$(dirname "$(readlink -f "$0")")
mkdir -p ~/.config/autostart ~/.local/share/applications
ln -sf "$here/sticky-note-tray.desktop" ~/.config/autostart/sticky-note-tray.desktop
ln -sf "$here/sticky-note-toggle.desktop" ~/.local/share/applications/sticky-note-toggle.desktop
kwriteconfig6 --file kglobalshortcutsrc --group services --group sticky-note-toggle.desktop --key _launch Meta+N
ln -sf "$here/sticky-note-voice.desktop" ~/.local/share/applications/sticky-note-voice.desktop
kwriteconfig6 --file kglobalshortcutsrc --group services --group sticky-note-voice.desktop --key _launch Meta+Shift+H
kbuildsycoca6
