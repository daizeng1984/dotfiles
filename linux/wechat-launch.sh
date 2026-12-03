#!/usr/bin/env bash
# Launch WeChat in firejail with session D-Bus filtered (see installWechat.sh for why).
# Tray (SNI) name is org.kde.StatusNotifierItem-<pid>-1, with wechat's pid inside the sandbox's
# pid namespace. That pid shifts when WeChat's launcher changes (was 4, became 5) and the proxy
# can't wildcard the middle of a name, so allow pids 2-64. Each entry only allows that one tray
# name, nothing else.
TRAY_NAMES=()
for i in $(seq 2 64); do
    TRAY_NAMES+=(--dbus-user.own=org.kde.StatusNotifierItem-$i-1)
done
exec firejail --private="$HOME/Downloads/wechat" --dbus-system=none --dbus-user=filter \
    --dbus-user.talk=org.freedesktop.Notifications \
    --dbus-user.talk=org.kde.StatusNotifierWatcher "${TRAY_NAMES[@]}" \
    --dbus-user.talk=org.freedesktop.portal.Fcitx \
    --appimage "$HOME/Downloads/WeChatLinux_arm64.AppImage"
