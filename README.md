# dotfiles

My Arch Linux setup (GNOME on Wayland): configuration files managed with
[chezmoi](https://www.chezmoi.io/), and the scripts that rebuild the whole system.

The previous i3 setup lives on the [`archive/i3-2022`](https://github.com/Couapy/.dotfiles/tree/archive/i3-2022) branch.

| Path | Content |
|---|---|
| `home/` | Dotfiles, in chezmoi's source format |
| `gnome/`, `vscode/` | GNOME settings, GNOME and VS Code extension lists |
| `packages/` | Packages to install, curated by hand |
| `system/` | Files copied to `/`; `g14/` only on the ROG Zephyrus G14 |

This repository is public: no secret, key or work-related value goes in it. Those stay in
unmanaged files, `~/.config/git/local` and `~/.config/fish/conf.d/local.fish`.

## Save

```bash
./save.sh   # then review the diff and commit
```

## Reinstall

Personal data is not covered: restore it from a backup.

1. Boot the [Arch live USB](https://archlinux.org/download/) with Secure Boot disabled, and connect
   to the network (`iwctl` for Wi-Fi).
2. Install the base system. **This erases the whole target disk**, after asking for its name twice.

   ```bash
   curl -fsSLO https://raw.githubusercontent.com/Couapy/.dotfiles/main/install.sh
   bash install.sh
   ```

3. Reboot, log in, connect with `nmtui`, and install everything else:

   ```bash
   ~/Documents/github.com/Couapy/dotfiles/bootstrap.sh
   ```

4. Follow the list of manual steps it prints: keys, local files, Claude Code configuration.

`bootstrap.sh` can be run again after a failure.

## Use on an existing system

```bash
sudo pacman -S chezmoi
chezmoi init --source ~/Documents/github.com/Couapy/dotfiles
chezmoi diff
chezmoi apply
```
