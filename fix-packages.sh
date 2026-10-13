# fix packages - sadece resmi repo, bugun boot eden ISO
set -e
U=${SUDO_USER:-builder}
H=/home/$U
cp /usr/share/archiso/configs/releng/packages.x86_64 $H/0xprofile/packages.x86_64
cat >> $H/0xprofile/packages.x86_64 <<EOFPK
labwc
foot
wofi
chromium
xournalpp
evince
thunar
ttf-dejavu
noto-fonts
network-manager-applet
mako
kanshi
pipewire
pipewire-pulse
wireplumber
zram-generator
btrfs-progs
snapper
grub
efibootmgr
python-gobject
gtk3
EOFPK
chown $U:$U $H/0xprofile/packages.x86_64
echo OK-packages-minimal
cat $H/0xprofile/packages.x86_64 | tail -25
