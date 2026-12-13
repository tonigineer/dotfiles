# Installation of Arch Linux

Installing Arch Linux from the live system of an installation medium.

> [!IMPORTANT]
> Follow the official [Installation guide](https://wiki.archlinux.org/title/installation_guide) and [General recommendations](https://wiki.archlinux.org/title/General_recommendations) alongside these notes.

## Prerequisites

Set a larger console font if needed:

```bash
setfont ter-132n
```

Check the connection with `ping`, and connect with `iwctl` where there is none:

```text
root@archiso ~ # iwctl

# for example
device list
station wlan0 get-networks
station wlan0 connect <Network Name>
exit
```

Refresh the package databases and update the [Arch Linux](https://archlinux.org/) PGP keyring:

```bash
pacman -Sy archlinux-keyring
```

## Partitioning the disk

`lsblk` lists the drives and their partitions, and `lsblk -f` adds their UUIDs.

```text
root@archiso ~ # lsblk
NAME MAJ:MIN RM   SIZE RO TYPE MOUNTPOINTS
loop0    7:0  0 788.9M  1 loop /run/archiso/bootmnt
sr0     11:0  1   1.1G  0 rom  /run/archiso/airootfs
vda    254:0  0    20G  0 disk

root@archiso ~ # cfdisk /dev/vda
```

Partition the drive with `cfdisk`: the partition for `/boot` of type *EFI System*, and the one for `/` of type *Linux filesystem*. About 800 MB is enough for the boot partition.

Format the partitions:

```bash
mkfs.fat -F32 /dev/vda1  # boot partition
mkfs.ext4 /dev/vda2
```

Mount them:

```bash
mount /dev/vda2 /mnt
mkdir /mnt/boot
mount /dev/vda1 /mnt/boot
```

The result looks as follows:

```text
root@archiso ~ # lsblk
NAME MAJ:MIN RM   SIZE RO TYPE MOUNTPOINTS
loop0    7:0  0 788.9M  1 loop /run/archiso/bootmnt
sr0     11:0  1   1.1G  0 rom  /run/archiso/airootfs
vda    254:0  0    20G  0 disk
|-vda1 254:1  0   753M  0 part /mnt/boot
|-vda2 254:2  0  19.3G  0 part /mnt
```

> [!TIP]
> Consider partitions for `/home` and swap as well; see [Partitioning](https://wiki.archlinux.org/title/Partitioning#/home) on the ArchWiki.

## Installing the base system

Install the kernel, the firmware and the tools the next steps use:

```bash
pacstrap -i /mnt base base-devel linux linux-headers linux-firmware vim git sudo networkmanager
```

Generate the `fstab` from the mounted partitions, and check it:

```bash
genfstab -U /mnt >> /mnt/etc/fstab
cat /mnt/etc/fstab
```

## Chrooting into the new system

```bash
arch-chroot /mnt
```

Set the root password, and create a user in the `wheel` group:

```bash
passwd

useradd -m -g users -G wheel,storage,power,video,audio -s /bin/bash toni
passwd toni
```

Let the `wheel` group use `sudo` by uncommenting `%wheel ALL=(ALL:ALL) ALL` in `visudo`, then check the user:

```bash
export EDITOR=vim; visudo
su - toni
```

Set the time zone and the locale:

```bash
ln -sf /usr/share/zoneinfo/Europe/Berlin /etc/localtime
hwclock --systohc

sed -i 's/#en_US.UTF-8/en_US.UTF-8/g' /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf
```

Set the hostname and the hosts:

```bash
echo "Z790E" > /etc/hostname
echo "
127.0.0.1 localhost
::1 localhost
127.0.0.1 Z790E.localadmin Z790E" >> /etc/hosts
```

## Installing GRUB

Install GRUB and the tools it uses, then install it to the EFI system partition and write its config:

```bash
pacman -S grub efibootmgr dosfstools mtools os-prober

grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB --removable
grub-mkconfig -o /boot/grub/grub.cfg
```

## Finishing

Enable the services:

```bash
systemctl enable NetworkManager
# and bluetooth, if bluez is installed
```

Leave the chroot with `exit`, unmount the partitions with `umount -lR /mnt`, and `reboot`.
