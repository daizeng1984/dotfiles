#!/bin/sh
# Installed as /usr/local/bin/dotool by misc/installHandy.sh, ahead of /usr/bin/dotool in PATH.
# Handy pastes with `echo key shift+insert | dotool` as soon as transcription is done. If Option is
# still held then (Option+H is the KDE shortcut, physical Option is Meta through keyd), the app gets
# Meta+Shift+Insert and nothing is pasted. So first wait until no Ctrl/Alt/Meta key is held on any
# keyboard (at most 5s), then run dotool unchanged. Reading key state needs group input, which
# dotool needs anyway.
python3 - <<'EOF'
import fcntl, glob, time
EVIOCGKEY = 0x80604518  # _IOR('E', 0x18, 96): bitmap of keys currently down on an input device
MODS = (29, 97, 56, 100, 125, 126)  # KEY_LEFTCTRL/RIGHTCTRL/LEFTALT/RIGHTALT/LEFTMETA/RIGHTMETA
def held():
    for dev in glob.glob("/dev/input/event*"):
        try:
            with open(dev, "rb") as f:
                state = bytearray(96)
                fcntl.ioctl(f, EVIOCGKEY, state)
        except OSError:
            continue
        if any(state[k // 8] >> (k % 8) & 1 for k in MODS):
            return True
    return False
end = time.time() + 5
while held() and time.time() < end:
    time.sleep(0.02)
EOF
exec /usr/bin/dotool "$@"
