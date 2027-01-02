#!/bin/bash
# Dictate a task into the sticky note: shows the note and starts Handy, run again to stop. The text
# becomes a new "- [ ]" line, see "voice task" in init.lua. Bound to Meta+Shift+H
# (sticky-note-voice.desktop). Needs handy (misc/installHandy.sh) and pactl.
here=$(dirname "$(readlink -f "$0")")
nvim=$HOME/.dotfiles/.local/pixi/bin/nvim
[ -x "$nvim" ] || nvim=nvim
voice() {
    "$nvim" --server "$XDG_RUNTIME_DIR/sticky-note.sock" --remote-expr 'v:lua.StickyVoice()' >/dev/null 2>&1
}

voice && exit
# the note isn't running yet
"$here/toggle.sh" &
for _ in {1..25}; do
    sleep 0.2
    voice && exit
done
notify-send "sticky note" "voice: the note didn't start"
