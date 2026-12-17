set -o vi


export ANDROID_HOME=$HOME/Android/Sdk
export PATH=$ANDROID_HOME/emulator:$ANDROID_HOME/tools:$ANDROID_HOME/tools/bin:$ANDROID_HOME/platform-tools:$HOME/.local/bin:/home/harry/Dokumente/exp:$PATH
export EDITOR=nvim
export VISUAL=nvim
export HISTSIZE=10000
export HISTFILESIZE=10000
export HISTCONTROL=ignoredups
export FZF_DEFAULT_OPTS="
--height 40%
--layout=reverse
--border
--preview-window=right:60%
--bind=ctrl-u:preview-up,ctrl-d:preview-down
--color=bg+:#1e1e2e,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc
--color=marker:#f5e0dc,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8"
export FZF_DEFAULT_COMMAND="fd --type f --hidden --follow --exclude .git"
export FZF_CTRL_T_OPTS="
--preview 'bat --style=numbers --color=always {}'
"

source /etc/profile
alias ..="cd .."
alias restartgnome="killall -3 gnome-shell"
alias feh="feh -ZF"
alias fzfqv="fzf --preview 'bat --style=numbers --color=always {}' | xargs -n 1 nvim"
alias lspass='find "$HOME" -maxdepth 1 -type f -name ".pass_*" -printf "%f\n"'
alias lsdot='find "$HOME" -maxdepth 1 -type f -name ".*" -printf "%f\n"'
alias lsdotl='find "$HOME" -maxdepth 1 -type f -name ".*" -printf "%f\0" | env -C "$HOME" xargs -0r ls -l --color=auto'
alias lslink='find "$HOME" -maxdepth 1 -type l -name ".*" -printf "%f\n"'
alias lslinkl='find "$HOME" -maxdepth 1 -type l -name ".*" -printf "%f\0" | env -C "$HOME" xargs -0r ls -ld --color=auto'
alias xc22='vncviewer 192.168.2.157'
alias xc650='vncviewer 192.168.2.188'
alias xspinner='vncviewer 192.168.2.192'
alias fpdeploy='cd /home/harry/Dokumente/rs && make deploy'
alias phono="pactl load-module module-loopback source=alsa_input.pci-0000_00_1f.3.analog-stereo"

# Öffnet die zuletzt geänderte Datei (einschließlich Unterordnern).
# Verwendung: letzte [-l [ANZAHL]] [ORDNER ...]
letzte() {
  local eintrag datei ordner
  local auflisten=0 anzahl=10 gefunden=0

  if [[ ${1-} == -l || ${1-} == --list ]]; then
    auflisten=1
    shift
    if [[ ${1-} =~ ^[0-9]+$ ]]; then
      anzahl=$1
      shift
      if [[ ! $anzahl =~ [1-9] ]]; then
        printf 'Die Anzahl muss größer als 0 sein.\n' >&2
        return 2
      fi
    fi
  fi
  [[ ${1-} == -- ]] && shift
  local -a ordnerliste=("$@")

  if (( $# == 0 )); then
    ordnerliste=("$HOME/Downloads" "$HOME/Bilder/Bildschirmfotos")
  fi

  for ordner in "${!ordnerliste[@]}"; do
    [[ ${ordnerliste[$ordner]} == /* ]] || ordnerliste[$ordner]="$PWD/${ordnerliste[$ordner]}"
    if [[ ! -d ${ordnerliste[$ordner]} ]]; then
      printf 'Ordner nicht gefunden: %s\n' "${ordnerliste[$ordner]}" >&2
      return 1
    fi
  done

  if (( auflisten )); then
    while IFS= read -r -d '' eintrag; do
      printf '%s\n' "${eintrag#*$'\t'}"
      gefunden=1
    done < <(
      find "${ordnerliste[@]}" -type f -printf '%T@\t%p\0' |
        LC_ALL=C sort -z -nr |
        { head -z -n "$anzahl"; cat > /dev/null; }
    )
    if (( ! gefunden )); then
      printf 'Keine Datei gefunden.\n' >&2
      return 1
    fi
    return 0
  fi

  if ! IFS= read -r -d '' eintrag < <(
    find "${ordnerliste[@]}" -type f -printf '%T@\t%p\0' |
      LC_ALL=C sort -z -nr |
      { head -z -n 1; cat > /dev/null; }
  ); then
    printf 'Keine Datei gefunden.\n' >&2
    return 1
  fi

  datei=${eintrag#*$'\t'}
  printf '%s\n' "$datei"
  xdg-open "$datei"
}

# Weiterer Name für die bestehende Funktion.
neueste() {
  letzte "$@"
}

# Wählt eine der neuesten Dateien aus und öffnet sie.
# Verwendung: last [ANZAHL] [ORDNER ...]
neueste_auswahl() {
  local dateien datei
  dateien=$(neueste -l "$@") || return
  datei=$(printf '%s\n' "$dateien" |
    fzf --no-sort --prompt='Neueste Datei: ' \
      --header='Enter: öffnen · Esc: abbrechen') || return
  [[ -n $datei ]] || return
  xdg-open "$datei"
}
alias last='neueste_auswahl'

# Listet alle definierten Aliase und Funktionen alphabetisch sortiert auf.
listdefs() {
      printf '=== Aliase ===\n'
      alias | LC_ALL=C sort

      printf '\n=== Funktionen ===\n'
      compgen -A function | LC_ALL=C sort
  }


# Öffnet eine vorhandene tmux-Sitzung oder erstellt eine neue.
attach() {
  if (( $# > 1 )); then
    printf 'Verwendung: attach [SESSION]\n' >&2
    return 2
  fi

  local session="$1"
  local -a sessions menu
  local i

  if [[ -z "$session" ]]; then
    mapfile -t sessions < <(tmux list-sessions -F '#S' 2>/dev/null)

    if (( ${#sessions[@]} == 0 )); then
      session="meinserver"
    else
      for i in "${!sessions[@]}"; do
        menu+=("${sessions[$i]}" "")
      done

      session=$(
        /usr/bin/dialog \
          --keep-tite \
          --stdout \
          --title "tmux" \
          --menu "Sitzung auswählen:" \
          20 70 12 \
          "${menu[@]}"
      ) || return
    fi
  fi

  tmux new-session -A -D -s "$session"
}

# Sucht am Anfang bereinigter Einträge im Bash-Verlauf nach einem Begriff.
hgrep()
{
    local suchbegriff="$1"

    history |
        sed -E 's/^[[:space:]]*[0-9]+[[:space:]]*//;
                s/[[:space:]]+/ /g;
                s/^ //;
                s/ $//' |
        awk -v begriff="$suchbegriff" '
            index($0, begriff) == 1 &&
            (length($0) == length(begriff) ||
             substr($0, length(begriff) + 1, 1) == " ")
        ' |
        sort -u
}

# Speichert den vorherigen Befehl mit Speicherzeitpunkt als Markdown-Eintrag.
hsave() {
    local command_text
    local target="$HOME/Dokumente/bashhistory.md"

    command_text=$(builtin fc -ln -1 2>/dev/null)
    command_text=${command_text#$'\t '}
    if [[ -z "$command_text" ]]; then
        printf 'Kein vorheriger Befehl im Bash-Verlauf vorhanden.\n' >&2
        return 1
    fi

    mkdir -p -- "$HOME/Dokumente" || return
    printf '\n## %(%Y-%m-%d %H:%M:%S %z)T\n\n    %s\n' \
        -1 "${command_text//$'\n'/$'\n    '}" >> "$target" || return
    printf 'Gespeichert in %s\n' "$target"
}

# RDP-Verbindungen: Ziele stehen in ~/.config/rdp/hosts
#   rdp            Suchliste (fzf)
#   rdp x104       direkt verbinden; weitere xfreerdp3-Optionen dahinter möglich
# Passwort: GNOME-Keyring (secret-tool, Attribut rdp=SECRET), sonst ~/.pass_SECRET
unalias rdp 2>/dev/null
rdp() {
  local hosts="$HOME/.config/rdp/hosts" query="${1:-}"
  local line name host user domain secret extra pw
  (( $# )) && shift

  line=$(awk -v n="$query" '$1 == n { print; exit }' "$hosts") || return
  if [[ -z $line ]]; then
    line=$(grep -vE '^[[:space:]]*(#|$)' "$hosts" |
           fzf --query="$query" --select-1 --exit-0) || return
  fi
  read -r name host user domain secret extra <<<"$line"

  pw=$(secret-tool lookup rdp "$secret" 2>/dev/null)
  if [[ -z $pw && -r "$HOME/.pass_$secret" ]]; then
    pw=$(<"$HOME/.pass_$secret")
  fi
  if [[ -z $pw ]]; then
    printf 'Kein Passwort für "%s" (Keyring oder ~/.pass_%s)\n' "$secret" "$secret" >&2
    return 1
  fi

  local -a args=("/v:$host" "/u:$user" "/p:$pw" /kbd:layout:0x00000407
                 /w:3300 /h:1300 +dynamic-resolution)
  [[ $domain != - ]] && args+=("/d:$domain")
  [[ -n $extra ]] && args+=($extra)
  args+=("$@")

  printf 'Verbinde: %s (%s@%s)\n' "$name" "$user" "$host"
  # Argumente über einen Dateideskriptor, damit das Passwort nicht in ps auftaucht
  xfreerdp3 /args-from:fd:3 3< <(printf '%s\n' "${args[@]}")
}

# Kurznamen (x104, xdc01, ...) aus der Hostliste als Aliase bereitstellen
if [[ -r ~/.config/rdp/hosts ]]; then
  while read -r _rdp_name _; do
    [[ -z $_rdp_name || $_rdp_name == \#* ]] || alias "$_rdp_name=rdp $_rdp_name"
  done < ~/.config/rdp/hosts
  unset _rdp_name
fi
alias bsv="gvncviewer 192.168.178.70"
alias vpnon="nmcli connection up id Ulmer"
alias vpnoff="nmcli connection down id Ulmer"
alias rename=perl-rename
alias sshpi="ssh harry@192.168.178.55"
alias sshhome="ssh harry@192.168.178.52"
alias dockprune="docker system prune -a --volumes"
alias chksums="find . -type f -print0 | xargs -0 sha256sum > chksums.txt"
alias win10="qemu-system-x86_64 \
  -enable-kvm \
  -machine q35,accel=kvm \
  -cpu host \
  -smp 4 \
  -m 8G \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
  -drive if=pflash,format=raw,file=OVMF_VARS.4m.fd \
  -device ich9-ahci,id=sata \
  -drive file=windows10.qcow2,if=none,id=disk \
  -device ide-hd,drive=disk,bus=sata.0 \
  -device virtio-vga \
  -boot menu=on"
alias lsempty="find . -maxdepth 1 -type d -empty"
alias vim="nvim"
alias vi="nvim"
alias sda3="sudo mount /dev/sda3 /home/harry/sda3 && cd /home/harry/sda3/home/harry"
alias sdb1="sudo mount /dev/sdb1 /home/harry/sdb1 && cd /home/harry/sdb1/"
alias anrufliste="fb_tools preis2938@fritz.box anrufliste"
alias dlfticker="curl -s https://www.deutschlandfunk.de \
| hxnormalize -x \
| hxselect 'article.b-news-item' \
| hxnormalize -x \
| hxselect -c article \
| hxunent \
| tr '\n' ' ' \
| sed 's/  */ /g' \
| sed 's/>/>\n/g' \
| sed 's/<[^>]*>//g' \
| sed ':a;N;\$!ba;s/\n\n/\n/g'"

alias func="declare -f"
alias arch-test="echo \"3xCtrl+AltGr+9\";sudo systemd-nspawn -D /var/lib/machines/test1"
alias arch-test-tmp="echo \"3xCtrl+AltGr+9\";sudo systemd-nspawn -D /var/lib/machines/test1 --ephemeral"
alias lastpdf='xdg-open "$(fd -e pdf -d 1 . -0 | xargs -0 stat --format "%Y %n" | sort -nr | cut -d" " -f2- | fzf)"'
alias mkentry='python3 /home/harry/Dokumente/info/Aktuell/Tagebuch/mkentry.py'
alias agenda='python3 /home/harry/Dokumente/info/Aktuell/Tagebuch/agenda.py'
alias clever-tanken='python3 /home/harry/Dokumente/info/Programmieren/Python/clever-tanken.py'
alias playvid="mpv --speed=12 --keep-open=no --idle=no --loop-file=no --loop-playlist=no --osd-msg1='${filename}' --osd-align-y=top RecM*.mp4"

#alias fzfp="fzf --preview 'bat --style=numbers --color=always {}'"
#alias fzfvim="nvim $(fzf)"

# Wechselt in das Verzeichnis, das die angegebene ausführbare Datei enthält.
cdgo()
{
    local file
    file=$(type -P "$1")

    if [[ -z "$file" ]]; then
        echo "Nicht im PATH gefunden: $1"
        return 1
    fi

    cd "$(dirname "$file")" || return
}

# Wechselt in das Verzeichnis, das die angegebene ausführbare Datei enthält.
pushdgo()
{
    local file
    file=$(type -P "$1")

    if [[ -z "$file" ]]; then
        echo "Nicht im PATH gefunden: $1"
        return 1
    fi

    cd "$(dirname "$file")" || return
}

# Öffnet den ersten von whereis gefundenen Pfad in Neovim.
nvimgo()
{
    local file
    file=$(whereis "$1" | cut -d: -f2- | xargs -n1 | head -n1)

    if [[ -z "$file" ]]; then
        echo "Nicht gefunden: $1"
        return 1
    fi

    nvim "$file"
}

# Wählt einen Git-Commit mit fzf aus und zeigt ihn mit git show an.
fshow() {
  git log --oneline | fzf | awk '{print $1}' | xargs git show
}

# Wählt einen Prozess mit fzf aus und beendet ihn mit SIGKILL.
fkill() {
  ps -ef | fzf | awk '{print $2}' | xargs kill -9
}

# Durchsucht Dateien mit ripgrep und öffnet einen fzf-Treffer in Neovim.
frg() {
  rg --line-number --no-heading --color=always "$@" |
  fzf --ansi \
      --preview 'bat --color=always {1} --highlight-line {2}' \
      --delimiter ':' \
      --bind 'enter:become(nvim {1} +{2})'
}

# Prüft, ob die NetworkManager-Verbindung "Ulmer" aktiv ist.
vpn_active() {
    nmcli -t -f NAME,TYPE,STATE connection show --active 2>/dev/null |
        grep -q "Ulmer:.*:activated"
}

# Erzeugt den Bash-Prompt abhängig von Host, VPN-Status und letztem Exit-Code.
set_prompt() {
    local exit_status=$?
    local prefix
    local prompt_host
    local status_color

    case "${HOSTNAME%%.*}" in
        arch-home)
            prompt_host="178.52"
            ;;
        arch-ul)
            prompt_host="2.97"
            ;;
        *)
            prompt_host="\h"
            ;;
    esac

    if vpn_active; then
        prefix="\[\e[42m\e[30m\]VPN AKTIV\[\e[0m\] "
    else
        prefix=""
    fi

    if (( exit_status == 0 )); then
        status_color="\[\e[1;32m\]"
    else
        status_color="\[\e[1;31m\]"
    fi

    PS1="${prefix}\[\e[1;37m\]\u@\[\e[1;36m\]${prompt_host}\[\e[1;37m\]:\w ${status_color}\$ \[\e[0m\]"
}


# Durchsucht ~/.ALLFILES ohne Beachtung der Groß- und Kleinschreibung.
unalias ff 2>/dev/null
ff() {
  grep -i "$@" "$HOME/.ALLFILES"
}

# Wählt mit fd und fzf ein Unterverzeichnis aus und wechselt dorthin.
fcd() {
  cd "$(fd --type d | fzf)"
}

# Wechselt anhand eines festgelegten Kurzschlüssels in ein Zielverzeichnis.
qcd ()
{
    # Nimmt 1 Argument entgegen, das ein String-Schlüssel ist, und
    # führt für jeden Schlüssel eine andere "cd"-Operation aus.
    case "$1" in
        haraldwolf)
            cd /home/harry/Dokumente/data/01_Person/01_HaraldWolf
            ;;
        helenewolf)
            cd /home/harry/Dokumente/data/01_Person/06_HeleneWolf
            ;;
        erbe)
            cd /home/harry/Dokumente/data/64_IT/10_ErbeAufteilung/10_finance_viewer
            ;;
        *)
            # Das angegebene Argument gehörte nicht zu den unterstützten Schlüsseln.
            echo "qcd: unknown key '$1'"
            return 1
            ;;
    esac
    # Der aktuelle Verzeichnisname wird ausgegeben, damit man weiß, wo man ist.
    pwd
}
# Einrichten einer Tab-Ergänzung
complete -W "haraldwolf helenewolf erbe" qcd

# Führt deutsche OCR für die angegebenen PDF-Dateien direkt an Ort und Stelle aus.
ocrpdf() {
    for f in "$@"; do
        /usr/bin/ocrmypdf -l deu --skip-text --rotate-pages --optimize 3 "$f" "$f"
    done
}

docview() {
  doc search "$@" |
    fzf --bind 'enter:execute-silent(xdg-open {})' \
        --header '↑↓ Auswählen · Enter PDF öffnen · Esc Beenden'
}

datentraeger() {
    lsblk -J -d -p -o TYPE,ROTA,MODEL,NAME,SERIAL | python3 -c '
import json, sys, re

rows = [("MODELL", "GERÄT", "SERIENNUMMER", "KURZNAME")]
for d in json.load(sys.stdin)["blockdevices"]:
    model = (d["model"] or "").strip()
    serial = (d["serial"] or "").strip()
    short = "-"
    if d["type"] == "disk" and d["rota"] is False and model and serial:
        brand = re.split(r"[\s_-]+", model)[0]
        short = f"SSD-{brand}-{serial[-4:]}"
    rows.append((model or "-", d["name"], serial or "-", short))

widths = [max(len(row[i]) for row in rows) for i in range(4)]
for row in rows:
    print("  ".join(value.ljust(width) for value, width in zip(row, widths)).rstrip())
'
}

PROMPT_COMMAND=set_prompt

eval "$(direnv hook bash)"

# Generate a QR code and display it at its original pixel size.
qrcode() (
    if (( $# != 1 )) || [[ -z $1 ]]; then
        printf 'Aufruf: qrcodd "dein String"\n' >&2
        return 2
    fi
    local qr_file
    qr_file=$(mktemp --suffix=.png) || return
    trap 'rm -f -- "$qr_file"' EXIT
    printf '%s' "$1" | command qrencode -s 8 -m 4 -o "$qr_file" || return
    command feh --zoom 100 --title 'QR-Code' -- "$qr_file"
)

# Gespeicherte Befehle mit Strg+X, Strg+H in die Eingabezeile übernehmen.
if [[ $- == *i* ]]; then
    _hpick_readline() {
        local selected
        if selected=$(command hpick); then
            READLINE_LINE=$selected
            READLINE_POINT=${#READLINE_LINE}
        fi
    }
    bind -m emacs-standard -x '"\C-x\C-h":_hpick_readline'
    bind -m vi-insert -x '"\C-x\C-h":_hpick_readline'
    bind -m vi-command -x '"\C-x\C-h":_hpick_readline'
fi
