#!/bin/bash
# Show/hide the sticky note: nvim in a kitty quick-access terminal docked to the right edge.
#   toggle.sh         show it and give it the focus, never hides: Meta+N (sticky-note-toggle.desktop)
#   toggle.sh toggle  show it, or hide it if it is on the screen: tray icon, `q` in the note
# It also hides when another window gets the focus. The first run starts it, later runs use the
# same window.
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

# kitty's remote control socket, for show(); kitty adds -<pid> to the name
kitty_socket=$XDG_RUNTIME_DIR/sticky-note-kitty
show() {
    local s
    for s in "$kitty_socket"-*; do
        [ -S "$s" ] || continue
        if kitten @ --to "unix:$s" resize-os-window --action=show 2>/dev/null; then
            focus "$s"
            return 0
        fi
        rm -f "$s" # left over from a killed kitty
    done
    return 1
}
focused() { kitten @ --to "unix:$1" ls | grep -m1 '"is_focused"' | grep -q true; } # 1st: the window
focus() {
    focused "$1" && return
    kitten @ --to "unix:$1" focus-window
    for _ in {1..10}; do
        sleep 0.05
        focused "$1" && return
    done
    # kwin can refuse that, e.g. when the note never had the focus; a window that appears gets it.
    # The pause: a late focus loss from hiding would hide it again (hide_on_focus_loss)
    kitten @ --to "unix:$1" resize-os-window --action=hide
    sleep 0.2
    kitten @ --to "unix:$1" resize-os-window --action=show
}

# layer=top, not the default overlay: fcitx5's candidate window would be hidden behind it.
# shift+insert is what Cmd+V sends (keyd); kitty pastes the primary selection on it by default
start() { kitten quick-access-terminal \
    --instance-group sticky-note \
    -o "kitty_override=allow_remote_control=socket-only" \
    -o "kitty_override=listen_on=unix:$kitty_socket" \
    -o edge=right -o columns=56 -o margin_top=40 -o margin_bottom=40 \
    -o layer=top -o focus_policy=on-demand -o hide_on_focus_loss=yes -o background_opacity=1 \
    -o "kitty_override=background=#fdf3b4" \
    -o "kitty_override=foreground=#3d3a2a" \
    -o "kitty_override=cursor=#9a5b00" \
    -o "kitty_override=window_padding_width=10 14" \
    -o "kitty_override=map shift+insert paste_from_clipboard" \
    "$nvim" -u "$here/init.lua" "$STICKY_NOTE_FILE"; }

if [ "$1" = toggle ]; then
    start
    exit
fi
show && exit
# not running: start it once, also when Meta+N is pressed several times meanwhile
exec 9>"$XDG_RUNTIME_DIR/sticky-note.lock"
flock -w 5 9
show && exit
start 9>&- &
# a new window gets the focus by itself, only wait until the next show() can find it
for _ in {1..50}; do
    sleep 0.1
    for s in "$kitty_socket"-*; do [ -S "$s" ] && break 2; done
done
sleep 0.5
exec 9>&-
wait
