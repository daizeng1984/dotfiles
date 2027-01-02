#!/bin/bash
# Show/hide the sticky note: nvim in a kitty quick-access terminal docked to the right edge.
# Run by the tray icon (sticky_note_tray.py), Meta+N (sticky-note-toggle.desktop) and `q` in
# the note itself. The first run starts it, later runs toggle the same window.
# Needs kitty >= 0.42 and nvim.
here=$(dirname "$(readlink -f "$0")")
# the notes live outside this (public) repo
export STICKY_NOTE_FILE=${STICKY_NOTE_FILE:-$HOME/.local/share/sticky-note/notes.md}
# own shada/undo/swap dirs, so it doesn't mix with the normal nvim
export NVIM_APPNAME=sticky-note
export STICKY_NOTE_TOGGLE=$here/toggle.sh
export STICKY_NOTE_SOCKET=$XDG_RUNTIME_DIR/sticky-note.sock # for voice.sh

# started by KDE, PATH doesn't have the pixi tools
nvim=$HOME/.dotfiles/.local/pixi/bin/nvim
[ -x "$nvim" ] || nvim=$(command -v nvim) || {
    notify-send "sticky note" "nvim not found"
    exit 1
}

mkdir -p "$(dirname "$STICKY_NOTE_FILE")"
cd "$(dirname "$STICKY_NOTE_FILE")" || exit 1

# layer=top, not the default overlay: fcitx5's candidate window would be hidden behind it.
# shift+insert is what Cmd+V sends (keyd); kitty pastes the primary selection on it by default
exec kitten quick-access-terminal \
    --instance-group sticky-note \
    -o edge=right -o columns=56 -o margin_top=40 -o margin_bottom=40 \
    -o layer=top -o focus_policy=on-demand -o background_opacity=1 \
    -o "kitty_override=background=#fdf3b4" \
    -o "kitty_override=foreground=#3d3a2a" \
    -o "kitty_override=cursor=#9a5b00" \
    -o "kitty_override=window_padding_width=10 14" \
    -o "kitty_override=map shift+insert paste_from_clipboard" \
    "$nvim" -u "$here/init.lua" "$STICKY_NOTE_FILE"
