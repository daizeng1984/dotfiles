#!/usr/bin/env bash
# Ubuntu (26.04) + KDE Plasma (Wayland) desktop setup, adapted from installAsahiDesktop.sh.
# Desktop PC: no trackpad fixes (titdb / keyd libinput quirk), no asahi bt fix, no wechat.
# Run after createSymlink.sh + installPixi.sh (or installConda.sh). Needs sudo.
DOTFILES_HOME=${DOTFILES_HOME:-$HOME/.dotfiles}
export PATH=$DOTFILES_HOME/.local/pixi/bin:$DOTFILES_HOME/.local/lib/miniconda/bin:$HOME/.cargo/bin:$PATH
_PWD=$(pwd)

sudo -v || exit 1

# KDE Plasma (skip if already installed). On a fresh install, log out and pick the
# "Plasma (Wayland)" session, then re-run this script so the KDE settings below apply.
if ! command -v plasmashell >/dev/null; then
    sudo apt update
    sudo apt install -y kde-plasma-desktop   # minimal; use kubuntu-desktop for the full Kubuntu set
fi

# build essentials + apps (fedora list mapped to apt names)
sudo apt update
sudo apt install -y build-essential automake pkg-config git \
    libinput-dev libudev-dev libpng-dev \
    clang wl-clipboard kitty expect \
    alacritty \
    pdftk-java sshfs \
    tesseract-ocr tesseract-ocr-eng tesseract-ocr-chi-tra tesseract-ocr-chi-sim tesseract-ocr-jpn \
    python3-pyqt6 qt6-tools-dev-tools \
    python3-gdbm   # dbm.gnu for setupLockscreenPin.sh, not in ubuntu's stock python3
# wkhtmltopdf: not packaged in Ubuntu 26.04
# font: Ubuntu Sans Mono already ships with Ubuntu (fonts-ubuntu)

# keyd (from source, same version as asahi)
cd /tmp
rm -rf /tmp/keyd
git clone https://github.com/rvaiya/keyd
cd keyd
git checkout v2.6.0
sudo make uninstall 2>/dev/null || true   # fails on first install, that's fine
make && sudo make install
sudo mkdir -p /etc/keyd/
sudo cp $DOTFILES_HOME/misc/keyd.conf /etc/keyd/default.conf
sudo systemctl enable keyd && sudo systemctl restart keyd

# fcitx5 + rime
sudo apt install -y fcitx5 fcitx5-chinese-addons fcitx5-rime librime-plugin-lua \
    fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 fcitx5-frontend-qt5 fcitx5-frontend-qt6 \
    fcitx5-config-qt kde-config-fcitx5
# make fcitx5 the default IM instead of ibus (writes ~/.xinputrc)
im-config -n fcitx5

# rime + rime-ice (雾凇拼音), safe to re-run: keeps *.custom.yaml, user.yaml and *.userdb
RIME_DIR=~/.local/share/fcitx5/rime
mkdir -p $RIME_DIR
rm -rf /tmp/rime-ice
git clone --depth=1 https://github.com/iDvel/rime-ice /tmp/rime-ice
(cd /tmp/rime-ice && tar --exclude=.git --exclude=./build -cf - .) | tar -xf - -C $RIME_DIR
rm -rf $RIME_DIR/build
ln -sf $DOTFILES_HOME/linux/rime/rime_ice.custom.yaml $RIME_DIR/rime_ice.custom.yaml
ln -sf $DOTFILES_HOME/linux/rime/default.custom.yaml $RIME_DIR/default.custom.yaml

# fcitx5 input method list: keyboard-us + rime (fcitx5 rewrites profile on exit, so stop it first)
pkill -x fcitx5; sleep 2
mkdir -p ~/.config/fcitx5
cat > ~/.config/fcitx5/profile <<'EOF'
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=rime

[Groups/0/Items/0]
Name=keyboard-us
Layout=

[Groups/0/Items/1]
Name=rime
Layout=

[GroupOrder]
0=Default
EOF

# KDE Wayland: use fcitx5 as the virtual keyboard
FCITX_DESKTOP=/usr/share/applications/fcitx5-wayland-launcher.desktop
[ -f $FCITX_DESKTOP ] || FCITX_DESKTOP=/usr/share/applications/org.fcitx.Fcitx5.desktop
kwriteconfig6 --file kwinrc --group Wayland --key InputMethod $FCITX_DESKTOP
kwriteconfig6 --file kwinrc --group Wayland --key VirtualKeyboardEnabled true
# XWayland apps
mkdir -p ~/.config/environment.d
echo "XMODIFIERS=@im=fcitx" > ~/.config/environment.d/fcitx5.conf
(setsid fcitx5 -d --replace >/dev/null 2>&1 &)

# multimedia codecs (ubuntu equivalent of rpmfusion ffmpeg swap)
sudo apt install -y ffmpeg gstreamer1.0-plugins-ugly gstreamer1.0-plugins-bad gstreamer1.0-libav

# Accessibility effects off
for e in zoom magnifier invert mousemark trackmouse shakecursor; do
  qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect $e
  kwriteconfig6 --file kwinrc --group Plugins --key ${e}Enabled false
done
qdbus6 org.kde.KWin /KWin reconfigure
kwriteconfig6 --file kaccessrc --group ScreenReader --key Enabled false
kwriteconfig6 --file kaccessrc --group Keyboard --key Gestures false
kwriteconfig6 --file kaccessrc --group Keyboard --key StickyKeys false
kwriteconfig6 --file kaccessrc --group Keyboard --key SlowKeys false
kwriteconfig6 --file kaccessrc --group Keyboard --key BounceKeys false
pkill kaccess; (setsid kaccess >/dev/null 2>&1 &)

# KDE global shortcuts (System Settings -> Shortcuts), incl. Meta key no longer opening the launcher.
# Copied (not symlinked) since KDE rewrites this file. To update the saved copy after changing
# shortcuts: cp ~/.config/kglobalshortcutsrc $DOTFILES_HOME/linux/kde/kglobalshortcutsrc
# Takes effect after re-login.
[ -f ~/.config/kglobalshortcutsrc ] && cp ~/.config/kglobalshortcutsrc ~/.config/kglobalshortcutsrc.bak
cp $DOTFILES_HOME/linux/kde/kglobalshortcutsrc ~/.config/kglobalshortcutsrc
# Handy voice input (Meta+H), after the copy above since it adds its shortcut to that file
$DOTFILES_HOME/misc/installHandy.sh
# keyboard: capslock disabled (asahi also sets Model=applealu_ansi, not needed on a PC keyboard)
kwriteconfig6 --file kxkbrc --group Layout --key Options caps:none
kwriteconfig6 --file kxkbrc --group Layout --key ResetOldOptions true

cd $_PWD

# rust + cargo tools
# rust comes from pixi/pixi-global.toml when installPixi.sh was used
command -v pixi >/dev/null && pixi global install rust || mamba install -y -c conda-forge rust
cargo install claude-history
cargo install tickrs
# tickrs tray popup autostart (kitty + python3-pyqt6 installed above)
mkdir -p ~/.config/autostart
ln -sf $DOTFILES_HOME/linux/tickrs-tray/tickrs-tray.desktop ~/.config/autostart/tickrs-tray.desktop

# KDE lock screen PIN, only asks with a terminal and when no PIN is set
if [ ! -f /etc/security/lockpin.db ] && [ -t 0 ]; then
    printf "Set up a KDE lock screen PIN? [y/N] "; read -r _ans
    case $_ans in [yY]*) $DOTFILES_HOME/linux/setupLockscreenPin.sh ;; esac
fi

echo "Done. Log out and back in for shortcuts, keyboard, fcitx5 and env changes."
