#!/usr/bin/env bash
# Restores this setup on a fresh Ubuntu. It can be run again at any time: files
# that would be replaced are moved to ~/dotfiles-replaced-<date> first.
#
#   ./install.sh                  everything
#   ./install.sh files settings   only these steps
#
# Steps: packages files fonts extensions settings timer apps
set -uo pipefail

cd "$(dirname "$(readlink -f "$0")")"
REPLACED="$HOME/dotfiles-replaced-$(date +%F-%H%M%S)"
PROBLEMS=()

say() { printf '\n\033[1m%s\033[0m\n' "$1"; }
problem() { PROBLEMS+=("$1"); echo "  ! $1"; }

install_apt() {
    local package missing=()
    for package in "$@"; do
        if apt-cache show "$package" > /dev/null 2>&1; then
            sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$package" > /dev/null < /dev/null ||
                problem "could not install $package"
        else
            missing+=("$package")
        fi
    done
    [ ${#missing[@]} -eq 0 ] || problem "not in Ubuntu's archive, install by hand: ${missing[*]}"
}

step_packages() {
    say 'Installing the programs the setup needs'
    sudo apt-get update -qq || problem 'could not refresh the package list'
    install_apt curl dconf-cli fonts-noto-core gh git gnome-shell-extension-manager \
        gnome-tweaks gtk2-engines-murrine jq kitty libnotify-bin rsync stow tmux \
        touchegg xinput xz-utils zsh zsh-autosuggestions zsh-syntax-highlighting
    if ! command -v fastfetch > /dev/null; then
        sudo add-apt-repository -y ppa:zhangsongcui3371/fastfetch > /dev/null && install_apt fastfetch
    fi
    command -v starship > /dev/null || curl -fsSL https://starship.rs/install.sh | sudo sh -s -- --yes > /dev/null ||
        problem 'could not install Starship'
    sudo snap install gtk-theme-colloid icon-theme-colloid || problem 'could not install the themes for snap apps'
    [ "$SHELL" = /usr/bin/zsh ] || sudo chsh -s /usr/bin/zsh "$USER"
}

# Moves a file out of the way, unless it already is the one from this repository
set_aside() {
    if [ -e "$HOME/$1" ] || [ -L "$HOME/$1" ]; then
        mkdir -p "$REPLACED/$(dirname "$1")"
        mv "$HOME/$1" "$REPLACED/$1"
    fi
}

step_files() {
    say 'Putting the config files in place'
    local package file target
    for package in fastfetch kitty spicetify starship vencord zsh; do
        while IFS= read -r file; do
            if [ "$(readlink -f "$HOME/$file")" != "$PWD/$package/$file" ]; then
                set_aside "$file"
            fi
        done < <(cd "$package" && git ls-files)
        stow "$package" || problem "could not link $package"
    done

    mkdir -p ~/.themes ~/.icons
    cp -r ui/.themes/. ~/.themes/
    cp -r ui/.icons/. ~/.icons/

    while IFS= read -r -d '' file; do
        file="${file#./}"
        target="$(mktemp)"
        if grep -qI '@HOME@' "backup/home/$file"; then
            sed "s#@HOME@#$HOME#g" "backup/home/$file" > "$target"
        else
            cat "backup/home/$file" > "$target"
        fi
        if ! cmp -s "$target" "$HOME/$file"; then
            set_aside "$file"
            mkdir -p "$HOME/$(dirname "$file")"
            install -m "$(stat -c %a "backup/home/$file")" "$target" "$HOME/$file"
        fi
        rm -f "$target"
    done < <(cd backup/home && find . -type f -print0)
}

step_fonts() {
    say 'Installing the terminal font'
    if fc-list | grep -q 'FiraCodeNerdFont-'; then
        return
    fi
    mkdir -p ~/.local/share/fonts/FiraCode
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.tar.xz |
        tar -xJ -C ~/.local/share/fonts/FiraCode || problem 'could not download FiraCode Nerd Font'
    fc-cache -f
}

install_extension() {
    local uuid="$1" version="$2" folder="$3" path
    path="$(curl -fsS -m 30 "https://extensions.gnome.org/extension-info/?uuid=$uuid&shell_version=$version" |
        jq -r '.download_url // empty')" 2> /dev/null
    [ -n "$path" ] && curl -fsSL -m 120 -o "$folder/$uuid.zip" "https://extensions.gnome.org$path" &&
        gnome-extensions install --force "$folder/$uuid.zip"
}

step_extensions() {
    say 'Installing the GNOME extensions'
    local uuid version folder
    version="$(gnome-shell --version | grep -oE '[0-9]+' | head -1)"
    folder="$(mktemp -d)"
    while read -r uuid; do
        if [ -d "$HOME/.local/share/gnome-shell/extensions/$uuid" ]; then
            continue
        elif install_extension "$uuid" "$version" "$folder"; then
            echo "  $uuid"
        else
            problem "no version of $uuid for GNOME $version"
        fi
    done < backup/extensions.txt
    rm -rf "${folder:?}"
}

step_settings() {
    say 'Loading the settings'
    mkdir -p "$REPLACED"
    dconf dump / > "$REPLACED/settings.dconf"
    sed "s#@HOME@#$HOME#g" backup/settings.dconf | dconf load / || problem 'could not load the settings'
}

step_timer() {
    say 'Turning on the weekly backup'
    mkdir -p ~/.config/systemd/user
    stow systemd || problem 'could not link the backup timer'
    # A fresh system has no name for commits yet
    if ! git config user.email > /dev/null; then
        git config user.name "$(git log -1 --format=%an)"
        git config user.email "$(git log -1 --format=%ae)"
    fi
    systemctl --user daemon-reload
    systemctl --user enable --now dotfiles-backup.timer || problem 'could not start the backup timer'
}

step_apps() {
    local answer=n name flags
    if [ -t 0 ]; then
        printf '\n'
        read -rp 'Install your other apps too? This can take a while. [y/N] ' answer
    fi
    [[ "$answer" == [yY]* ]] || return 0
    say 'Installing your other apps'
    mapfile -t names < backup/apps-apt.txt
    install_apt "${names[@]}"
    while read -r name flags; do
        # shellcheck disable=SC2086
        snap list "$name" > /dev/null 2>&1 || sudo snap install "$name" $flags < /dev/null || problem "could not install the snap $name"
    done < backup/apps-snap.txt
    if command -v code > /dev/null; then
        while read -r name; do
            code --install-extension "$name" > /dev/null 2>&1 < /dev/null || problem "could not install the VS Code extension $name"
        done < backup/vscode-extensions.txt
    fi
}

if [ "$EUID" -eq 0 ]; then
    echo 'Run this as your own user, not with sudo.' >&2
    exit 1
fi
if [ "$PWD" != "$HOME/dotfiles" ]; then
    echo "The repository has to be in ~/dotfiles, not $PWD." >&2
    exit 1
fi

[ $# -gt 0 ] || set -- packages files fonts extensions settings timer apps
for step in "$@"; do
    if ! declare -F "step_$step" > /dev/null; then
        echo "Unknown step: $step" >&2
        exit 1
    fi
done
for step in "$@"; do
    "step_$step"
done

say 'Finished. Log out and back in to see everything.'
[ ! -d "$REPLACED" ] || echo "Replaced files are in $REPLACED"
if [ ${#PROBLEMS[@]} -gt 0 ]; then
    printf '\nThis needs a look:\n'
    printf '  - %s\n' "${PROBLEMS[@]}"
    exit 1
fi
