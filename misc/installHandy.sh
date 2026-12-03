#!/usr/bin/env bash
# Handy (https://github.com/cjpais/Handy): local, offline speech-to-text that pastes into the
# focused app. Safe to re-run (also upgrades). Called from the mac/asahi desktop installers.
#
# Also downloads the Whisper Turbo model and sets Handy to it, Chinese recognition and simplified
# output (Parakeet models don't do Chinese). Other settings are left as they are; worth knowing:
#   - Linux: keep Advanced -> Paste Method = "Clipboard (Shift+Insert)". It puts the text on both
#     the clipboard and the primary selection, so it pastes in kitty/alacritty/konsole/tmux too,
#     and pasting bypasses fcitx5/rime. "Direct" typing gets eaten by rime in Chinese mode.
#   - macOS: set the shortcut in Handy itself (Cmd+Space is free: Spotlight's hotkey is off), and
#     allow Handy under Privacy & Security -> Microphone and Accessibility.
set -euo pipefail
DOTFILES_HOME=${DOTFILES_HOME:-$(cd "$(dirname "$0")/.." && pwd)}

# Model as listed in Handy's catalog (src-tauri/src/managers/model.rs): id, file, url, sha256
MODEL_ID=turbo
MODEL_FILE=ggml-large-v3-turbo.bin
MODEL_URL=https://blob.handy.computer/ggml-large-v3-turbo.bin
MODEL_SHA256=1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69

install_linux() {
    # latest release package for this arch
    local RPM_ARCH DEB_ARCH ASSETS URL
    case "$(uname -m)" in
        aarch64|arm64) RPM_ARCH=aarch64 DEB_ARCH=arm64 ;;
        x86_64|amd64)  RPM_ARCH=x86_64  DEB_ARCH=amd64 ;;
        *) echo "Handy: no Linux build for $(uname -m)"; exit 1 ;;
    esac
    ASSETS=$(curl -fsSL https://api.github.com/repos/cjpais/Handy/releases/latest | grep -o '"browser_download_url": *"[^"]*"' | cut -d'"' -f4)
    if command -v dnf >/dev/null; then
        URL=$(echo "$ASSETS" | grep "\.${RPM_ARCH}\.rpm$")
        # dotool sends the paste key on Wayland. wtype (README's pick) doesn't work on KWin, whose
        # virtual keyboard protocol is reserved for the input method (fcitx5 here).
        sudo dnf install -y "$URL" gtk-layer-shell dotool
    else
        URL=$(echo "$ASSETS" | grep "_${DEB_ARCH}\.deb$")
        curl -fL -o /tmp/handy.deb "$URL"
        sudo apt install -y /tmp/handy.deb libgtk-layer-shell0 dotool
    fi

    # dotool writes to /dev/uinput, which its udev rule gives to group input. Needs re-login.
    if ! id -nG "$USER" | grep -qw input; then
        sudo usermod -aG input "$USER"
        echo "Handy: added $USER to group input, log out and back in"
    fi
    sudo udevadm control --reload-rules
    sudo udevadm trigger --name-match=uinput || true
    # paste only after Option/Meta etc. are released, else apps get Meta+Shift+Insert (see wrapper)
    sudo install -m 755 $DOTFILES_HOME/linux/dotool-wrapper.sh /usr/local/bin/dotool

    # start in the tray at login
    mkdir -p ~/.config/autostart
    sed 's|^Exec=.*|Exec=handy --start-hidden|' /usr/share/applications/Handy.desktop > ~/.config/autostart/Handy.desktop

    # KDE: on Wayland Handy can't grab a global shortcut itself, so KDE runs the toggle command.
    # Meta+H (physical Option+H through keyd), tap to start, tap again to stop and paste. Meta+Space
    # stays fcitx5's input method switch. Takes effect after re-login.
    if command -v kwriteconfig6 >/dev/null; then
        mkdir -p ~/.local/share/applications
        cp $DOTFILES_HOME/linux/handy-toggle.desktop ~/.local/share/applications/handy-toggle.desktop
        kbuildsycoca6
        kwriteconfig6 --file kglobalshortcutsrc --group services --group handy-toggle.desktop --key _launch Meta+H
    fi
}

if [ "$(uname)" = "Darwin" ]; then
    brew install --cask handy
    HANDY_DATA="$HOME/Library/Application Support/com.pais.handy"
    SHA256="shasum -a 256"
else
    install_linux
    HANDY_DATA=$HOME/.local/share/com.pais.handy
    SHA256=sha256sum
fi

# Whisper model, where Handy's own downloader puts it. ~1.5 GB, resumes if interrupted.
mkdir -p "$HANDY_DATA/models"
MODEL_PATH="$HANDY_DATA/models/$MODEL_FILE"
if ! echo "$MODEL_SHA256  $MODEL_PATH" | $SHA256 -c --status 2>/dev/null; then
    curl -fL -C - -o "$MODEL_PATH.partial" "$MODEL_URL"
    if ! echo "$MODEL_SHA256  $MODEL_PATH.partial" | $SHA256 -c --status; then
        rm -f "$MODEL_PATH.partial"
        echo "Handy: $MODEL_FILE checksum mismatch, deleted it; re-run to download again"; exit 1
    fi
    mv "$MODEL_PATH.partial" "$MODEL_PATH"
fi

# Settings: select the model, recognize Chinese, output simplified, and on Linux hide the
# recording overlay. Merged into Handy's store
# (missing keys fall back to Handy's defaults). Handy rewrites the store on exit, so quit it first.
if pgrep -x handy >/dev/null; then pkill -x handy; sleep 2; fi
python3 - "$HANDY_DATA/settings_store.json" "$MODEL_ID" "$(uname)" <<'EOF'
import json, os, sys
path, model, os_name = sys.argv[1:4]
store = json.load(open(path)) if os.path.exists(path) else {}
s = store.setdefault("settings", {})
s.setdefault("settings_schema_version", 3)  # absent = pre-0.10 store, which would get migrated
s.update(selected_model=model, selected_language="zh", chinese_script="simplified")
if os_name == "Linux":
    # recording overlay can take focus on KWin, then Shift+Insert pastes into the overlay
    s["overlay_style"] = "none"
s["spoken_languages"] = sorted(set(s.get("spoken_languages", [])) | {"zh", "en"})
json.dump(store, open(path, "w"), indent=2)
EOF

if [ "$(uname)" = "Darwin" ]; then
    open -a Handy
else
    (setsid handy --start-hidden >/dev/null 2>&1 &)
fi
