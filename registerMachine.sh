#!/usr/bin/env bash
# Register this machine in samples/var.def: which samples/*.def profile and tmux color scheme the
# shell loads for this user + hostname. Asks (defaults on Enter); without a terminal it just takes
# the defaults. Does nothing if this user + hostname already has an entry, so it's safe to re-run.
# Called at the end of installPixi.sh / installConda.sh; can also be run on its own.
DOTFILES_HOME=${DOTFILES_HOME:-$HOME/.dotfiles}
VAR_DEF=$DOTFILES_HOME/samples/var.def
ME=$(whoami)
HOST=$(hostname)

# Already registered? Run the existing entries against a stub with __mapToDef's matching rule
# (same user, hostname contains the given host).
existing=$(
    __mapToDef() { [ "$1" = "$ME" ] && [[ "$HOST" == *"$2"* ]] && echo "$3"; }
    eval "$(grep '^__mapToDef ' "$VAR_DEF")"
)
if [ -n "$existing" ]; then
    echo "registerMachine: $ME @ $HOST already uses $(echo "$existing" | head -1) (samples/var.def)"
    exit 0
fi

# Defaults by OS
if [ "$(uname -s)" = Darwin ]; then
    default_def=mac.def nix=homemac
elif grep -qi microsoft /proc/version 2>/dev/null; then
    default_def=wsl.def nix=homelinux
else
    default_def=linux-wayland.def nix=homelinux
fi
default_color=diamonddust

defs=()
for f in "$DOTFILES_HOME"/samples/*.def; do
    f=$(basename "$f")
    [ "$f" = var.def ] || defs+=("$f")
done
# dustline's schemes once tmux plugins are installed (prefix+I), else the ones it ships today
colors=$(ls ~/.tmux/plugins/tmux-dustline/colorscheme/ 2>/dev/null | sed -n 's/\.tmux$//p' | tr '\n' ' ')
colors=${colors:-"bluedust diamonddust dune mario midnightdust nvdust orangedust pinkdust purpledust reddust silverdust tealdust wombat yellowdust zelda"}

def=$default_def color=$default_color
if [ -t 0 ]; then
    echo "This machine ($ME @ $HOST) is not in samples/var.def yet."
    case "$HOST" in
        localhost*|ubuntu|fedora|debian|*-pc|*.local)
            echo "  Note: '$HOST' is a generic hostname and entries match by substring; consider renaming"
            echo "  it first (linux: sudo hostnamectl set-hostname <name>, mac: sudo scutil --set HostName <name>)." ;;
    esac
    echo "Profile (samples/*.def):"
    default_index=1
    for i in "${!defs[@]}"; do
        mark=""
        [ "${defs[$i]}" = "$default_def" ] && mark=" (default)" && default_index=$((i + 1))
        printf "  %2d) %s%s\n" $((i + 1)) "${defs[$i]}" "$mark"
    done
    # no `read -p`: it means something else in zsh, in case this gets sourced
    printf "Choose [%s]: " "$default_index"; read -r ans
    if [ -n "$ans" ]; then
        if [[ "$ans" =~ ^[0-9]+$ ]] && [ "$ans" -ge 1 ] && [ "$ans" -le ${#defs[@]} ]; then
            def=${defs[$((ans - 1))]}
        else
            echo "registerMachine: no profile $ans, keeping $def"
        fi
    fi
    echo "tmux color scheme: $colors"
    printf "Choose [%s]: " "$default_color"; read -r ans
    color=${ans:-$default_color}
fi

[ -n "$(tail -c1 "$VAR_DEF")" ] && echo >> "$VAR_DEF"  # keep the new entry on its own line
entry="__mapToDef '$ME' '$HOST' '$def' '$nix' '$color'"
echo "$entry" >> "$VAR_DEF"
echo "registerMachine: added to samples/var.def:"
echo "  $entry"
echo "Open a new shell to load it, and commit samples/var.def so your other machines get it."
