#!/bin/sh
# prefix+[ in a Claude Code fullscreen pane (see .tmux.conf): Ctrl+o opens its transcript mode,
# [ there dumps the conversation into native scrollback, then enter vi copy-mode on it.
# Claude leaves the alternate screen when it dumps, so wait for that (a short conversation fits on
# one screen and adds no history), then for the history to stop growing. Gives up after ~3s.
PANE=$1
get() { tmux display -p -t "$PANE" "$1"; }

# already on the normal screen (dumped before, or classic renderer): nothing to do
if [ "$(get '#{alternate_on}')" = 1 ]; then
    tmux send-keys -t "$PANE" C-o
    sleep 0.2  # let Claude switch into transcript mode before [ arrives
    tmux send-keys -t "$PANE" '['

    i=0
    while [ "$(get '#{alternate_on}')" = 1 ] && [ $i -lt 40 ]; do sleep 0.05; i=$((i + 1)); done
    if [ $i -ge 40 ]; then
        tmux display-message "claude: transcript dump didn't start (was it already in transcript mode? press q and retry)"
    else
        last=-1 stable=0
        while [ $stable -lt 3 ] && [ $i -lt 60 ]; do
            sleep 0.05
            now=$(get '#{history_size}')
            if [ "$now" = "$last" ]; then stable=$((stable + 1)); else stable=0; fi
            last=$now
            i=$((i + 1))
        done
    fi
fi
tmux copy-mode -t "$PANE"
