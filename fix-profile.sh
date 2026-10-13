# fix-profile v2 - BOM yok, sudo-safe
set -e
U=${SUDO_USER:-builder}
H=/home/$U
rm -rf $H/0xprofile
cp -r /usr/share/archiso/configs/releng $H/0xprofile
sed -i "s/\r$//" $H/0xOS/profiledef.sh || true
cp -r $H/0xOS/airootfs/* $H/0xprofile/airootfs/ 2>/dev/null || true
mkdir -p $H/0xprofile/airootfs/etc/0xOS $H/0xprofile/airootfs/usr/share/0xOS
cp $H/0xOS/apps/catalog.json $H/0xprofile/airootfs/etc/0xOS/catalog.json 2>/dev/null || true
cp $H/0xOS/assets/logo.png $H/0xprofile/airootfs/usr/share/0xOS/logo.png 2>/dev/null || true
cp $H/0xOS/assets/logo.png $H/0xprofile/airootfs/usr/share/0xOS/wallpaper.png 2>/dev/null || true
cat $H/0xOS/packages.x86_64 >> $H/0xprofile/packages.x86_64
cat > $H/0xprofile/profiledef.sh <<EOF2
iso_name="0xOS"
iso_label="0XOS_202610"
iso_publisher="0xOS"
iso_application="0xOS Live Fatih Board"
iso_version="2026.10.07"
install_dir="arch"
bootmodes=(bios.syslinux.mbr bios.syslinux.eltorito uefi-ia32.grub.esp uefi-x64.grub.esp uefi-x64.refind.esp)
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=(-comp xz -Xbcj x86 -b 1M)
file_permissions=(
  ["/etc/shadow"]="0:0:400"
)
EOF2
chown -R $U:$U $H/0xprofile
echo OK-fixed
ls $H/0xprofile
