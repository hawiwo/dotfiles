# Dotfiles

Persönliche Konfigurationen für Bash, Zsh, Git und Neovim. Das Repository verwendet
[GNU Stow](https://www.gnu.org/software/stow/), um die Dateien als symbolische
Links im Home-Verzeichnis bereitzustellen. `bootstrap.sh` installiert die
benötigten Pakete und richtet die Links ein.

## Unterstützte Systeme

Das Bootstrap-Skript erkennt den ersten verfügbaren Paketmanager:

| Paketmanager | Typisches System | Paketliste |
| --- | --- | --- |
| `apt-get` | Debian, Ubuntu | `packages/apt` |
| `dnf` | Fedora | `packages/dnf` |
| `pacman` | Arch Linux | `packages/pacman` |
| `brew` | macOS, Linuxbrew | `packages/brew` |

Erforderlich sind Bash und – außer bei Homebrew – ein Benutzer mit
`sudo`-Berechtigung.

## Installation

Repository klonen und Bootstrap-Skript ausführen:

```bash
git clone https://github.com/hawiwo/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./bootstrap.sh
```

Das Skript führt folgende Schritte aus:

1. Pakete aus der zum System passenden Paketliste installieren.
2. `~/.ssh` mit sicheren Verzeichnisrechten anlegen.
3. Optional vorhandene `id_ed25519`-Dateien installieren.
4. Die GitHub-SSH-Authentifizierung unverbindlich prüfen.
5. `bash`, `neovim`, `zsh` und `tmux` mit Stow in `$HOME` verlinken.

Bestehende Dateien wie `~/.bashrc` können einen Stow-Konflikt verursachen.
Sie sollten vor der Installation gesichert oder in das Repository übernommen
werden.

## FAQ

### Wie update ich einen Remote-PC?

Wenn der Remote-PC per SSH erreichbar ist, können Repository und Stow-Links so
aktualisiert werden:

```bash
ssh user@remote-pc
cd ~/dotfiles
git pull
stow --dir="$PWD" --target="$HOME" bash git neovim zsh tmux
```

Falls auch Pakete aktualisiert werden sollen, hängt der passende Befehl vom
System ab:

```bash
# Debian/Ubuntu
sudo apt update && sudo apt upgrade

# Fedora
sudo dnf upgrade

# Arch
sudo pacman -Syu
```

Wenn der Remote-PC das Dotfiles-Repository noch nicht hat, kann es zuerst
geklont und eingerichtet werden:

```bash
ssh user@remote-pc
git clone https://github.com/hawiwo/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash ./bootstrap.sh
```

### Warum bricht Stow wegen einer vorhandenen Neovim-Konfiguration ab?

Wenn `~/.config/nvim/init.lua` bereits als normale Datei vorhanden ist,
überschreibt Stow sie nicht. Die bestehende Konfiguration sollte zuerst
gesichert und Stow danach erneut ausgeführt werden:

```bash
mkdir -p "$HOME/.config/nvim-backup"
mv "$HOME/.config/nvim/init.lua" "$HOME/.config/nvim-backup/init.lua"

cd "$HOME/dotfiles"
stow --dir="$PWD" --target="$HOME" bash git neovim zsh
```

Anschließend können die alte und die neue Konfiguration verglichen werden:

```bash
diff "$HOME/.config/nvim-backup/init.lua" \
    "$HOME/dotfiles/neovim/.config/nvim/init.lua"
```

Das Bootstrap-Skript sollte nicht mit `sudo` gestartet werden, da es für die
Paketinstallation selbst `sudo` verwendet. Der Hinweis, dass die
GitHub-SSH-Authentifizierung nicht eingerichtet ist, verursacht den
Stow-Abbruch nicht und kann bei einem über HTTPS geklonten Repository ignoriert
werden.

`stow --adopt` kann bestehende Dateien alternativ in das Repository übernehmen,
dabei aber die dort gespeicherte Konfiguration verändern. Das vorherige Sichern
ist daher die sicherere Vorgehensweise.

## Manuelle Einrichtung mit Stow

Einzelne Konfigurationen lassen sich unabhängig installieren:

```bash
stow --dir="$HOME/dotfiles" --target="$HOME" bash
stow --dir="$HOME/dotfiles" --target="$HOME" git
stow --dir="$HOME/dotfiles" --target="$HOME" neovim
stow --dir="$HOME/dotfiles" --target="$HOME" zsh
```

Links eines Pakets können entsprechend entfernt werden:

```bash
stow --delete --dir="$HOME/dotfiles" --target="$HOME" bash
```

## Neue Dotfiles aufnehmen

Neue Konfigurationsdateien werden als Stow-Paket in das Repository verschoben.
Für `~/.dialogrc` wird beispielsweise ein Paket namens `dialog` angelegt:

```bash
cd "$HOME/dotfiles"
mkdir -p dialog
mv "$HOME/.dialogrc" dialog/.dialogrc
stow --dir="$PWD" --target="$HOME" dialog
git add dialog/.dialogrc
```

Danach ist `~/.dialogrc` ein symbolischer Link auf die Datei im Repository. Das
lässt sich wie folgt prüfen:

```bash
ls -l "$HOME/.dialogrc"
```

Damit das Paket bei einer Neuinstallation automatisch eingerichtet wird, muss
es außerdem am Ende von `bootstrap.sh` in den Stow-Aufruf aufgenommen werden:

```bash
stow --dir="$REPO_DIR" --target="$HOME" bash dialog git neovim zsh tmux
```

Vor dem Commit sollten die Änderungen geprüft werden:

```bash
git diff --check
stow --simulate --dir="$PWD" --target="$HOME" dialog
git status
```

Konfigurationsdateien mit Passwörtern oder anderen Geheimnissen dürfen nicht in
das Repository aufgenommen werden.

## RDP-Verbindungen

Die Ziele stehen in `bash/.config/rdp/hosts` (Link: `~/.config/rdp/hosts`), eine
Zeile pro PC: Name, Host, Benutzer, Domäne (`-` für keine), Passwortname und
weitere `xfreerdp3`-Optionen.

```bash
rdp          # Suchliste (fzf)
rdp x104     # direkt verbinden
x104 /f      # Kurzname, hier mit Vollbild
```

Die Liste enthält keine Passwörter. `rdp` liest sie aus dem GNOME-Keyring und
nutzt ersatzweise `~/.pass_NAME`, wenn es dort keinen Eintrag gibt:

```bash
secret-tool store --label="RDP hwolf" rdp hwolf   # fragt verdeckt
```

Benötigt werden `xfreerdp3`, `fzf` und `secret-tool` (Arch: `freerdp`, `fzf`,
`libsecret`). Neue Kurznamen gelten in neuen
Terminals. Funktion und Kurznamen stehen in `bash/.config/rdp/rdp.sh` und gelten
in bash und zsh.

### Auf einem weiteren Arch-PC einrichten

Auf dem neuen PC (`--needed` überspringt Vorhandenes):

```bash
sudo pacman -S --needed git stow freerdp fzf libsecret gnome-keyring openssh
sudo systemctl enable --now sshd                              # für die Passwortübertragung
git clone https://github.com/hawiwo/dotfiles.git ~/dotfiles   # sonst: git pull
mv ~/.bashrc ~/.bashrc.bak                                    # falls normale Datei
mkdir -p ~/.config/rdp
stow --dir="$HOME/dotfiles" --target="$HOME" bash
```

Passwörter vom eingerichteten PC aus übertragen. Auf dem neuen PC muss `sshd`
laufen und derselbe Benutzer am Desktop angemeldet sein:

```bash
~/dotfiles/scripts/rdp-keyring-push.sh BENUTZER@NEUER-PC          # alle aus der Hostliste
~/dotfiles/scripts/rdp-keyring-push.sh BENUTZER@NEUER-PC hwolf    # nur einzelne
```

Die Hostliste gleicht `scripts/dotsync.sh` ab. Geänderte Passwörter müssen
erneut übertragen werden.

## Paketlisten pflegen

Jede Datei unter `packages/` enthält einen Paketnamen pro Zeile. Neue Pakete
müssen unter dem Namen eingetragen werden, den der jeweilige Paketmanager
verwendet.

Beispiel:

```text
git
stow
neovim
```

Das Pacman-Setup verwendet `pacman -Syu`, um eine nicht unterstützte partielle
Arch-Linux-Aktualisierung zu vermeiden.

## Verzeichnisstruktur

```text
.
├── bash/.bashrc       Bash-Konfiguration, Aliase und Hilfsfunktionen
├── bash/.config/rdp/  Zielliste für rdp
├── git/.gitconfig     Git-Konfiguration
├── neovim/.config/    Neovim-Konfiguration und Plugin-Lockfile
├── zsh/.zshrc         Zsh-Konfiguration
├── packages/          Paketlisten je Paketmanager
└── bootstrap.sh       Installation und Stow-Einrichtung
```

Die Verzeichnisse `bash`, `git`, `neovim` und `zsh` sind Stow-Pakete. Ihre interne
Struktur entspricht der späteren Struktur in `$HOME`.

## Prüfung vor einem Commit

Die Shell-Syntax und typische Patch-Fehler lassen sich ohne Änderungen am
System prüfen:

```bash
bash -n bootstrap.sh
bash -n bash/.bashrc
git diff --check
stow --simulate --dir="$PWD" --target="$HOME" bash git neovim zsh
```

## Sicherheit

- Passwörter, private SSH-Schlüssel und andere Geheimnisse gehören nicht in
  dieses Repository.
- Passwortdateien sollten ausschließlich für den Benutzer lesbar sein
  (`chmod 600 ~/.pass_*`).
- Optional vom Bootstrap-Skript erkannte SSH-Schlüssel sind nur für lokale,
  nicht versionierte Kopien gedacht.
- Falls ein Geheimnis bereits committed wurde, reicht das Löschen aus der
  aktuellen Datei nicht aus: Das Geheimnis muss geändert und gegebenenfalls
  aus der Git-Historie entfernt werden.
