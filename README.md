# dotfiles

My Arch Linux setup (GNOME on Wayland), managed with [chezmoi](https://www.chezmoi.io/).

The previous i3 setup lives on the [`archive/i3-2022`](https://github.com/Couapy/.dotfiles/tree/archive/i3-2022) branch.

## Usage

```bash
sudo pacman -S chezmoi
git clone git@github.com:Couapy/.dotfiles.git ~/Documents/github.com/Couapy/dotfiles
chezmoi init --source ~/Documents/github.com/Couapy/dotfiles
chezmoi diff   # preview
chezmoi apply
```

After editing a managed file in place, bring the change back with `chezmoi re-add`.

This repository is public: no secret, key or work-related value goes in it.
