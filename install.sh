#!/usr/bin/env bash
# Install Arch Linux from the live USB: LUKS, btrfs, systemd-boot, base system and user.
# THE TARGET DISK IS ENTIRELY ERASED.
set -euo pipefail

die() { echo "error: $1" >&2; exit 1; }

ask_password() {
    local password again
    while true; do
        read -rsp "$1: " password; echo >&2
        read -rsp "$1 (again): " again; echo >&2
        [[ -n $password && $password == "$again" ]] && break
        echo "Empty or different, try again." >&2
    done
    printf %s "$password"
}

[[ $EUID -eq 0 ]] || die "run as root from the live USB"
[[ -d /sys/firmware/efi ]] || die "not booted in UEFI mode"
curl -fsSo /dev/null https://archlinux.org || die "no network (Wi-Fi: iwctl)"

# The LUKS passphrase is typed with this same layout at boot.
loadkeys fr

lsblk -do NAME,SIZE,MODEL,TYPE
read -rp "Target disk (e.g. nvme0n1): " name
disk=/dev/$name
[[ $(lsblk -dno TYPE "$disk" 2>/dev/null) == disk ]] || die "$disk is not a disk"
[[ -z $(lsblk -nro MOUNTPOINTS "$disk" | xargs) ]] || die "$disk is in use"
lsblk "$disk"
read -rp "Everything on $disk will be lost. Type its name again to confirm: " confirmation
[[ $confirmation == "$name" ]] || die "aborted"

read -rp "Hostname [zephyrus]: " hostname
read -rp "User [mael]: " user
hostname=${hostname:-zephyrus} user=${user:-mael}
luks_password=$(ask_password "Disk passphrase")
user_password=$(ask_password "Password for $user")

wipefs -af "$disk"
sgdisk --zap-all -n1:0:+1G -t1:ef00 -n2:0:0 -t2:8309 "$disk"
udevadm settle
mapfile -t partitions < <(lsblk -lnpo NAME,TYPE "$disk" | awk '$2 == "part" { print $1 }')
esp=${partitions[0]} luks=${partitions[1]}

printf %s "$luks_password" | cryptsetup luksFormat --batch-mode --key-file - "$luks"
printf %s "$luks_password" | cryptsetup open --allow-discards --key-file - "$luks" root
mkfs.vfat -F32 "$esp"
mkfs.btrfs -f /dev/mapper/root

mount /dev/mapper/root /mnt
btrfs subvolume create /mnt/@ /mnt/@home
umount /mnt
mount -o compress=zstd:3,subvol=@ /dev/mapper/root /mnt
mount --mkdir -o compress=zstd:3,subvol=@home /dev/mapper/root /mnt/home
mount --mkdir -o umask=0077 "$esp" /mnt/boot

ucode=intel-ucode
grep -q AuthenticAMD /proc/cpuinfo && ucode=amd-ucode

# Read by the mkinitcpio run of pacstrap.
mkdir -p /mnt/etc/mkinitcpio.conf.d
cat > /mnt/etc/mkinitcpio.conf.d/encrypt.conf <<'CONF'
HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block sd-encrypt filesystems fsck)
CONF
cat > /mnt/etc/vconsole.conf <<'CONF'
KEYMAP=fr
XKBLAYOUT=fr
XKBMODEL=pc105
XKBOPTIONS=terminate:ctrl_alt_bksp
CONF

pacstrap -K /mnt base linux linux-firmware "$ucode" btrfs-progs networkmanager sudo fish git nano zram-generator
genfstab -U /mnt >> /mnt/etc/fstab

echo "$hostname" > /mnt/etc/hostname
echo '[zram0]' > /mnt/etc/systemd/zram-generator.conf
cat > /mnt/etc/locale.conf <<'CONF'
LANG=en_US.UTF-8
LC_NUMERIC=fr_FR.UTF-8
LC_TIME=fr_FR.UTF-8
LC_MONETARY=fr_FR.UTF-8
LC_PAPER=fr_FR.UTF-8
LC_MEASUREMENT=fr_FR.UTF-8
CONF
sed -i -E 's/^#((en_US|fr_FR)\.UTF-8 )/\1/' /mnt/etc/locale.gen
echo '%wheel ALL=(ALL:ALL) ALL' > /mnt/etc/sudoers.d/wheel
chmod 440 /mnt/etc/sudoers.d/wheel

arch-chroot /mnt ln -sf /usr/share/zoneinfo/Europe/Paris /etc/localtime
arch-chroot /mnt hwclock --systohc
arch-chroot /mnt locale-gen
arch-chroot /mnt useradd -m -G wheel -s /usr/bin/fish "$user"
printf '%s:%s' "$user" "$user_password" | arch-chroot /mnt chpasswd
arch-chroot /mnt systemctl enable NetworkManager systemd-timesyncd

arch-chroot /mnt bootctl install
echo 'timeout 1' > /mnt/boot/loader/loader.conf
cat > /mnt/boot/loader/entries/arch.conf <<CONF
title   Arch Linux
linux   /vmlinuz-linux
initrd  /initramfs-linux.img
options rd.luks.name=$(cryptsetup luksUUID "$luks")=root rd.luks.options=discard root=/dev/mapper/root rootflags=subvol=@ zswap.enabled=0 rw
CONF

dotfiles=/home/$user/Documents/github.com/Couapy/dotfiles
arch-chroot /mnt runuser -u "$user" -- git clone https://github.com/Couapy/.dotfiles.git "$dotfiles"
arch-chroot /mnt runuser -u "$user" -- git -C "$dotfiles" remote set-url --push origin git@github.com:Couapy/.dotfiles.git

umount -R /mnt
cryptsetup close root

cat <<MSG

Done. Remove the USB stick, reboot, log in as $user, connect with nmtui, then run:
  ~/Documents/github.com/Couapy/dotfiles/bootstrap.sh
MSG
