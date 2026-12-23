#!/usr/bin/env bash
# Turn a fresh Arch installation into my desktop. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")"

[[ $EUID -ne 0 ]] || { echo "error: run as your user, not root" >&2; exit 1; }

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }
warn() { warnings+=("$1"); echo "warning: $1" >&2; }
list() { sed 's/#.*//' "$@" | xargs -n1; }
warnings=()

system=(system/common)
packages=(packages/pacman.txt)
if [[ $(</sys/class/dmi/id/product_name) == *GA402* ]]; then
    system+=(system/g14)
    packages+=(packages/g14.txt)
fi

step "Packages"
sudo cp system/common/etc/pacman.conf /etc/pacman.conf
list "${packages[@]}" | sudo pacman -Syu --needed --noconfirm -

step "System files and services"
for dir in "${system[@]}"; do
    sudo cp -rT "$dir" /
done
sudo mkinitcpio -P
printf '[daemon]\nAutomaticLoginEnable=True\nAutomaticLogin=%s\n' "$USER" | sudo tee /etc/gdm/custom.conf >/dev/null
sudo usermod -aG docker "$USER"
sudo systemctl enable avahi-daemon bluetooth docker gdm power-profiles-daemon paccache.timer
if [[ " ${system[*]} " == *" system/g14 "* ]]; then
    sudo systemctl enable nvidia-suspend nvidia-hibernate nvidia-resume
fi

step "AUR packages"
if ! command -v yay >/dev/null; then
    build=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/yay.git "$build"
    (cd "$build" && makepkg -sirc --noconfirm)
    rm -rf "$build"
fi
for package in $(list packages/aur.txt); do
    yay -S --needed --noconfirm --sudoloop "$package" || warn "AUR package $package failed"
done
sudo pacman -Fy

step "Flatpak"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
list packages/flatpak.txt | xargs sudo flatpak install -y --noninteractive flathub || warn "a Flatpak application failed"

step "Dotfiles"
chezmoi init --apply --source "$PWD"
fish -c 'fisher update'
fish -c 'tide configure --auto --style=Lean --prompt_colors="True color" --show_time=No \
    --lean_prompt_height="Two lines" --prompt_connection=Solid --prompt_connection_andor_frame_color=Light \
    --prompt_spacing=Sparse --icons="Many icons" --transient=Yes'

step "VS Code extensions"
for extension in $(list vscode/extensions.txt); do
    code --install-extension "$extension" || warn "VS Code extension $extension failed"
done

step "GNOME"
icons=~/.local/share/icons
mkdir -p "$icons"/{Conflux,Qogir-cursors}
curl -fsSL https://github.com/MoshiurRahmanAdib/Conflux-Icon-Theme/archive/HEAD.tar.gz |
    tar -xz --strip-components=1 -C "$icons/Conflux"
curl -fsSL https://github.com/vinceliuice/Qogir-icon-theme/archive/HEAD.tar.gz |
    tar -xz --strip-components=4 -C "$icons/Qogir-cursors" --wildcards '*/src/cursors/dist/*'

shell_version=$(gnome-shell --version | grep -oE '[0-9]+' | head -1)
install_extension() (
    set -e
    zip=$(mktemp --suffix .zip)
    trap 'rm -f "$zip"' EXIT
    url=$(curl -fsS "https://extensions.gnome.org/extension-info/?uuid=$1&shell_version=$shell_version" | jq -er .download_url)
    curl -fsSL "https://extensions.gnome.org$url" -o "$zip"
    gnome-extensions install --force "$zip"
)
for uuid in $(list gnome/extensions.txt); do
    # Not "install_extension || warn": bash ignores set -e inside a tested command.
    set +e; install_extension "$uuid"; status=$?; set -e
    [[ $status -eq 0 ]] || warn "GNOME extension $uuid failed"
done
dconf load / < gnome/dconf.ini

step "Done"
[[ ${#warnings[@]} -eq 0 ]] || printf 'warning: %s\n' "${warnings[@]}"
cat <<'MSG'
Still to do by hand:
  - restore the SSH and GPG keys from Vaultwarden
  - recreate ~/.config/git/local and ~/.config/fish/conf.d/local.fish
  - clone the Claude Code configuration into ~/.claude
  - reboot
MSG
