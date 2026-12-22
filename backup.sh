#!/usr/bin/env bash
# Saves this setup to the repository. Runs every week from dotfiles-backup.timer.
#
#   ./backup.sh            save, check for private data, commit and push
#   ./backup.sh --no-push  save only, to look at the result with git diff
set -Eeuo pipefail
shopt -s nullglob

cd "$(dirname "$(readlink -f "$0")")"
PATH="$PATH:/snap/bin"
export GIT_SSH_COMMAND='ssh -o BatchMode=yes'

# Everything the backup may commit
SAVED=(backup fastfetch kitty spicetify starship vencord zsh)

# Copied as they are, because the programs that own them replace the files
HOME_FILES=(
    .config/autostart
    .config/burn-my-windows
    .config/gtk-3.0/settings.ini
    .config/gtk-4.0
    .config/mimeapps.list
    .config/mpv
    .config/paperwm/user.css
    .config/rofi
    .config/touchegg/touchegg.conf
    .tmux.conf
    set-touchpad-scroll-sensitivity.sh
)

fail() {
    echo "Backup failed: $1" >&2
    notify-send -u critical 'Setup backup failed' "$1" 2>/dev/null || true
    exit 1
}
trap 'fail "line $LINENO of backup.sh"' ERR

save_settings() {
    dconf dump / | python3 lib/filter_settings.py > backup/settings.dconf
}

save_extensions() {
    local file
    for file in ~/.local/share/gnome-shell/extensions/*/metadata.json; do
        basename "$(dirname "$file")"
    done | sort > backup/extensions.txt
}

save_apps() {
    # Only what was added by hand, without the base system, drivers and libraries
    comm -12 \
        <(apt-mark showmanual | sort) \
        <(dpkg-query -W -f='${Priority} ${Package}\n' | awk '$1 !~ /^(required|important|standard)$/ {print $2}' | sort) |
        grep -vE '^(lib|linux-|nvidia-|grub-|shim|language-pack-|ibus-table-|ubuntu-(desktop|minimal|standard))|-dev$' \
        > backup/apps-apt.txt
    snap list | awk 'NR > 1 && $1 !~ /^(bare|core|snapd|gnome-[0-9]|gnome-core|mesa-|gtk-common)/ {
        print $1, ($NF ~ /classic/ ? "--classic" : "")}' | sed 's/ *$//' > backup/apps-snap.txt
    if command -v flatpak > /dev/null; then
        flatpak list --app --columns=application | sort > backup/apps-flatpak.txt
    fi
    if command -v code > /dev/null; then
        code --list-extensions 2>/dev/null | sort > backup/vscode-extensions.txt
    fi
}

save_files() {
    local path
    rm -rf backup/home
    mkdir -p backup/home
    for path in "${HOME_FILES[@]}"; do
        if [ -e "$HOME/$path" ]; then
            rsync -aL --relative --exclude='*.lock' "$HOME/./$path" backup/home/
        fi
    done

    # Wallpapers the settings point to
    { grep -oE "@HOME@/[^']+\.(jpe?g|png|webp|svg)" backup/settings.dconf || true; } | sort -u | while read -r path; do
        path="$(printf '%b' "${path//%/\\x}")"
        path="${path#@HOME@/}"
        if [[ -f "$HOME/$path" && "$path" != *gnome-shell/extensions* ]]; then
            rsync -aL --relative "$HOME/./$path" backup/home/
        fi
    done

    { grep -rlIZ "$HOME" backup/home || true; } | xargs -0r sed -i "s#$HOME#@HOME@#g"
}

commit_and_push() {
    local private try
    [ "$(git branch --show-current)" = main ] || fail 'the repository is not on the main branch'

    git add -A -- "${SAVED[@]}"
    if ! private="$(git diff --cached -U0 --no-color -- "${SAVED[@]}" | python3 lib/check_private.py)"; then
        git reset -q -- "${SAVED[@]}"
        fail "nothing was uploaded, because this looks private:"$'\n'"$private"
    fi
    if ! git diff --cached --quiet -- "${SAVED[@]}"; then
        git commit -q -m "backup: $(date +%F)" -- "${SAVED[@]}"
    fi

    # After login the network can take a moment
    for try in 1 2 3 4 5 6; do
        if git push -q 2>/dev/null; then
            echo 'Backup finished.'
            return
        fi
        sleep "${RETRY_SECONDS:-20}"
    done
    fail 'could not upload to GitHub. The backup is saved on this computer and is uploaded next time'
}

mkdir -p backup
save_settings
save_extensions
save_apps
save_files
if [ "${1:-}" != --no-push ]; then
    commit_and_push
fi
