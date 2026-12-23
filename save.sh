#!/usr/bin/env bash
# Bring the current state of this machine back into the repository.
set -euo pipefail
cd "$(dirname "$0")"

# Allowlist: dconf also holds device certificates, locations and account ids,
# which must never reach this public repository.
gnome_sections='org/gnome/(TextEditor|mutter|desktop/(calendar|datetime|input-sources|interface|peripherals/(mouse|touchpad)|privacy|session|sound|wm/keybindings|wm/preferences|applications/terminal)|nautilus/(compression|list-view|preferences)|settings-daemon/plugins/(color|media-keys(/custom-keybindings/custom[0-9]+)?|power)|shell|shell/keybindings|shell/extensions/(appindicator|auto-move-windows|azwallpaper|blur-my-shell(/[a-z-]+)?|caffeine|dash-to-dock|pip-on-top|vitals))|system/locale'
# Runtime state stored next to the settings.
gnome_state='^(mru-sources|app-picker-layout|disabled-extensions|last-selected-power-profile|welcome-dialog-last-shown-version|bing-last-data-fetch|bing-wallpapers-downloaded|slideshow-(current-.*|queue|time-of-slide-start|timer-remaining|wallpaper-queue)|migrated-gtk-settings|prefs-visible-page|update-notifier-project-version|user-enabled)='

chezmoi re-add

dconf dump / | awk -v sections="^\\\\[($gnome_sections)\\\\]$" -v state="$gnome_state" '
    /^\[/ { header = $0; keep = $0 ~ sections; next }
    keep && NF && $0 !~ state {
        if (header) { print (count++ ? "\n" : "") header; header = "" }
        print
    }
' > gnome/dconf.ini

gnome-extensions list --user --enabled | LC_ALL=C sort > gnome/extensions.txt
code --list-extensions | LC_ALL=C sort > vscode/extensions.txt

# The package lists are curated by hand: only report what they miss.
echo "Installed but not listed in packages/:"
LC_ALL=C comm -23 <(pacman -Qqe | LC_ALL=C sort) <(sed 's/#.*//' packages/{pacman,g14,aur}.txt | xargs -n1 | LC_ALL=C sort) | column

git status --short
