#!/usr/bin/env bash
# Gleicht ~/dotfiles mit GitHub ab: erst committen, dann mergen, dann pushen.
# Verwendung: dotsync.sh [-n] [COMMIT-NACHRICHT]
#   -n  nicht pushen
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
cd "$REPO_DIR"

push=1
if [[ ${1-} == -n ]]; then
    push=0
    shift
fi
nachricht="${*:-Update ${HOSTNAME%%.*} $(date '+%F %H:%M')}"

if [[ -n $(git ls-files --unmerged) || -f $(git rev-parse --git-path MERGE_HEAD) ]]; then
    printf 'Ein Merge ist noch offen. Erst abschließen:\n' >&2
    printf '  cd %q && git status\n' "$REPO_DIR" >&2
    exit 1
fi

# 1. Lokale Änderungen sichern (nur Dateien, die Git schon kennt).
git add -u
if ! git diff --cached --quiet; then
    git diff --cached --stat
    git commit -q -m "$nachricht"
    printf 'Committet: %s\n' "$nachricht"
fi

neu=$(git ls-files --others --exclude-standard)
if [[ -n $neu ]]; then
    printf 'Hinweis: neue Dateien, nicht übernommen (bei Bedarf "git add"):\n%s\n' "$neu"
fi

# 2. Stand von GitHub holen und zusammenführen.
if ! git pull --no-rebase --no-edit; then
    if [[ -n $(git ls-files --unmerged) ]]; then
        printf '\nKonflikt in:\n' >&2
        git diff --name-only --diff-filter=U >&2
        printf 'Die Stellen mit <<<<<<< und >>>>>>> bearbeiten, dann:\n' >&2
        printf '  cd %q && git add -u && git commit --no-edit\n' "$REPO_DIR" >&2
        printf 'Danach dieses Skript erneut starten. Abbrechen: git merge --abort\n' >&2
    else
        printf 'Pull fehlgeschlagen. Lokale Änderungen sind committet, nichts gepusht.\n' >&2
    fi
    exit 1
fi

# 3. Syntax prüfen, bevor andere Rechner den Stand bekommen.
if ! bash -n bash/.bashrc; then
    printf 'Syntaxfehler in bash/.bashrc, nicht gepusht.\n' >&2
    exit 1
fi

# 4. Hochladen.
if (( push )); then
    git push
    printf 'Fertig: abgeglichen.\n'
else
    printf 'Fertig: zusammengeführt, nicht gepusht.\n'
fi
