# fix bootmodes for new archiso
set -e
U=${SUDO_USER:-builder}
H=/home/$U
# releng orijinal bootmodes ne? onu al
grep -n bootmodes /usr/share/archiso/configs/releng/profiledef.sh || true
# modern degerlere cevir
sed -i "s/^bootmodes=.*/bootmodes=(bios.syslinux uefi.grub)/" $H/0xprofile/profiledef.sh
cat $H/0xprofile/profiledef.sh
echo OK-bootmodes-fixed
