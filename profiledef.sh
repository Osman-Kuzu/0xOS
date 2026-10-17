#!/usr/bin/env bash
# 0xOS archiso profiledef.sh
iso_name="0xOS"
iso_label="0XOS_$(date +%Y%m)"
iso_publisher="0xOS <https://0xos.local>"
iso_application="0xOS Live/Install — Fatih Board Edition"
iso_version="$(date +%Y.10.07)"
install_dir="arch"
bootmodes=('bios.syslinux.mbr' 'bios.syslinux.eltorito' 'uefi-ia32.grub.esp' 'uefi-x64.grub.esp' 'uefi-x64.refind.esp')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/usr/local/bin/0xctl"]="0:0:755"
  ["/usr/local/bin/0xboard"]="0:0:755"
)
