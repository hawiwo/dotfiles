# Wird von ~/.bashrc und ~/.zshrc geladen, muss in beiden Shells funktionieren.
# RDP-Verbindungen: Ziele stehen in ~/.config/rdp/hosts
#   rdp            Suchliste (fzf)
#   rdp x104       direkt verbinden; weitere xfreerdp3-Optionen dahinter möglich
# Passwort: GNOME-Keyring (secret-tool, Attribut rdp=SECRET), sonst ~/.pass_SECRET
unalias rdp 2>/dev/null
rdp() {
  local hosts="$HOME/.config/rdp/hosts" query="${1:-}"
  local line name host user domain secret extra pw
  (( $# )) && shift
  # zsh trennt $extra sonst nicht an Leerzeichen
  [[ -n ${ZSH_VERSION-} ]] && setopt local_options sh_word_split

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
