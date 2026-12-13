# Post-installation of Arch Linux

Things to do after the installation of [Arch Linux](https://archlinux.org/).

> [!IMPORTANT]
> Use `nmtui` to set up network connections from the [console](https://wiki.archlinux.org/title/Linux_console).

## Mandatory

Install [paru](https://github.com/Morganamilo/paru) for the [Arch User Repository (AUR)](https://wiki.archlinux.org/title/Arch_User_Repository):

```bash
sudo pacman -S base-devel git vim
cd /opt
sudo git clone https://aur.archlinux.org/paru.git
sudo chown -R "$USER": ./paru
cd paru
makepkg -si
```

Set up the [pacman](https://wiki.archlinux.org/title/pacman) package manager in `/etc/pacman.conf`: uncomment `Color` and set `ParallelDownloads = 10`, add `ILoveCandy` for a Pac-Man progress bar (all three under `[options]`), and uncomment the `[multilib]` section:

```ini
[options]
Color
ParallelDownloads = 10
ILoveCandy

[multilib]
Include = /etc/pacman.d/mirrorlist
```

Then refresh the package databases and upgrade:

```bash
paru -Syu
```

Vim's settings are in [`.vimrc`](../.vimrc). Until the dotfiles are linked into `$HOME`, fetch a copy:

```bash
curl -fsSL -o ~/.vimrc https://raw.githubusercontent.com/tonigineer/dotfiles/main/.vimrc
```

## Enable hibernation

Create a swap file and add it to the file system table. See [Swap](https://wiki.archlinux.org/title/Swap) on the ArchWiki for more.

```bash
sudo mkswap -U clear --size 4G --file /swapfile
sudo swapon /swapfile
sudo chmod 600 /swapfile
```

Append the following to `/etc/fstab`:

```text
# swapfile
/swapfile none swap defaults 0 0
```

Add the resume parameters to `/etc/default/grub`:

```sh
GRUB_CMDLINE_LINUX="resume=UUID=<swap_device_UUID> resume_offset=<swap_file_offset>"
```

Get the two values with:

```bash
# swap_device_UUID
findmnt -no UUID -T /swapfile
# swap_file_offset
sudo filefrag -v /swapfile | awk '$1=="0:" {print substr($4, 1, length($4)-2)}'
```

Regenerate GRUB's config with `sudo grub-mkconfig -o /boot/grub/grub.cfg`.

Add the `resume` hook to `HOOKS` in `/etc/mkinitcpio.conf` as below, and rebuild the initramfs with `sudo mkinitcpio -P`. Its position in the list matters.

```sh
HOOKS=(base udev resume autodetect modconf block filesystems keyboard fsck)
```

After a reboot, `systemctl hibernate` works.

## System specifics

### Lenovo ThinkPad X13 Gen 5

> [!CAUTION]
> Without the following, no audio device is recognised.

Add `snd_hda_intel.dmic_detect=0` to the kernel parameters in `/etc/default/grub`:

```sh
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash snd_hda_intel.dmic_detect=0"
```

Then regenerate GRUB's config with `sudo grub-mkconfig -o /boot/grub/grub.cfg`.

> [!TIP]
> A larger font for the console.

Add the following to `/etc/vconsole.conf`:

```sh
# This is the fallback vconsole configuration provided by systemd.

KEYMAP=us
FONT=ter-132n
```

The font comes with the [terminus-font](https://archlinux.org/packages/extra/any/terminus-font/) package:

```bash
sudo pacman -S terminus-font
```
