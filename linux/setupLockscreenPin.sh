#!/usr/bin/env bash
# KDE lock screen PIN (in addition to the normal password). Login (SDDM), sudo and polkit
# still require the real password; KWallet keeps unlocking from the login password.
#
# How: pam_userdb (part of the pam package) checks the typed secret against a crypt hash in a
# gdbm file, as "sufficient" in front of the regular stack of /etc/pam.d/kde (the PAM service
# kscreenlocker uses). If the PIN check fails, the same input falls through to pam_unix, so the
# real password still works and there's still only one prompt.
#
# kscreenlocker_greet runs as the user, so the db must be readable by the user: root:$USER 0640.
# Anyone with your user account could brute-force a short PIN offline from that hash, but they
# would already have your session anyway. pam_faildelay (2s per failure) throttles guessing at
# the lock screen itself.
#
# Usage: linux/setupLockscreenPin.sh           set / change the PIN (safe to re-run)
#        linux/setupLockscreenPin.sh --remove  remove the PIN, password only again
set -euo pipefail

DB=/etc/security/lockpin.db
PAM=/etc/pam.d/kde
LINE="auth        sufficient    pam_userdb.so db=$DB crypt=crypt"

if [[ ${1:-} == --remove ]]; then
    sudo sed -i "\|pam_userdb.so db=$DB|d" "$PAM"
    sudo rm -f "$DB"
    echo "Lock screen PIN removed."
    exit 0
fi

read -rsp "New lock screen PIN: " PIN; echo
read -rsp "Repeat PIN: " PIN2; echo
[[ "$PIN" == "$PIN2" ]] || { echo "PINs don't match." >&2; exit 1; }
[[ ${#PIN} -ge 4 ]] || { echo "PIN must be at least 4 characters." >&2; exit 1; }

HASH=$(printf '%s' "$PIN" | /usr/bin/openssl passwd -6 -stdin)
unset PIN PIN2

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
# key = username, value = crypt hash (no trailing NUL), which is what pam_userdb crypt=crypt expects
/usr/bin/python3 -I -c 'import dbm.gnu, sys; d = dbm.gnu.open(sys.argv[1], "n"); d[sys.argv[2]] = sys.argv[3]; d.close()' \
    "$TMP/lockpin.db" "$USER" "$HASH"

sudo install -o root -g "$USER" -m 0640 "$TMP/lockpin.db" "$DB"
sudo restorecon "$DB" 2>/dev/null || true

if ! grep -qF "pam_userdb.so db=$DB" "$PAM"; then
    sudo cp -n "$PAM" "$PAM.bak-before-pin"
    sudo sed -i "0,/^auth/s||$LINE\n&|" "$PAM"
fi

echo "Lock screen PIN set. $PAM now starts with:"
grep -m3 '^auth' "$PAM"
