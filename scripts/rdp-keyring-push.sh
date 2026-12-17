#!/usr/bin/env bash
# Überträgt rdp-Passwörter aus dem hiesigen GNOME-Keyring per SSH in den Keyring
# eines anderen PCs. Dort muss derselbe SSH-Benutzer am Desktop angemeldet sein.
# Verwendung: rdp-keyring-push.sh BENUTZER@PC [NAME ...]
#   ohne NAME: alle Passwortnamen aus ~/.config/rdp/hosts
set -euo pipefail

if (( $# < 1 )) || [[ $1 == -* ]]; then
    sed -n '2,5s/^# //p' "${BASH_SOURCE[0]}" >&2
    exit 2
fi
ziel=$1
shift
namen=("$@")
if (( ! $# )); then
    mapfile -t namen < <(awk '!/^#/ && NF { print $5 }' "$HOME/.config/rdp/hosts" | sort -u)
fi

# Läuft auf dem anderen PC, liest je Zeile "NAME BASE64". Passwörter kommen nur
# über stdin und erscheinen weder in ps noch in einer Datei.
read -r -d '' empfaenger <<'REMOTE' || true
command -v secret-tool >/dev/null || { echo "secret-tool fehlt (Paket libsecret)" >&2; exit 1; }
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}"
fehler=0
while read -r name wert; do
    if printf %s "$wert" | base64 -d | secret-tool store --label="RDP $name" rdp "$name" &&
       [ "$(secret-tool lookup rdp "$name" | base64 -w0)" = "$wert" ]; then
        echo "ok:     $name"
    else
        echo "FEHLER: $name"
        fehler=1
    fi
done
exit $fehler
REMOTE

daten=
for name in "${namen[@]}"; do
    if pw=$(secret-tool lookup rdp "$name") && [[ -n $pw ]]; then
        daten+="$name $(printf %s "$pw" | base64 -w0)"$'\n'
    else
        printf 'fehlt hier im Keyring, übersprungen: %s\n' "$name" >&2
    fi
done
[[ -n $daten ]] || { echo "Nichts zu übertragen." >&2; exit 1; }

# sh -c, damit es unabhängig von der Login-Shell (zsh, fish) funktioniert
printf %s "$daten" | ssh "$ziel" "sh -c $(printf "'%s'" "${empfaenger//\'/\'\\\'\'}")"
