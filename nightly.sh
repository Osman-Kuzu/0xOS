#!/usr/bin/env bash
# nightly.sh - ROOT olarak calistir: v10 build + ship + kernel derlemesi (sabaha hazir)
set -e
set -o pipefail
LOG=/home/builder/nightly.log
U=${SUDO_USER:-builder}
echo "=== nightly basladi $(date) ===" | tee "$LOG"
FREE=$(df -BG /home | tail -1 | awk '{print $4}' | tr -dc '0-9')
if [ "${FREE:-0}" -lt 15 ]; then echo "HATA: diskte ${FREE}GB bos (15GB lazim) - clean-vm.sh calistir!" | tee -a "$LOG"; exit 1; fi
bash /media/sf_0xOS/build-0xOS.sh 2>&1 | tee -a "$LOG"
bash /media/sf_0xOS/ship-iso.sh 2>&1 | tee -a "$LOG"
rm -rf /home/builder/0xwork
echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/99-builder-nightly
chmod 440 /etc/sudoers.d/99-builder-nightly
pacman -Sy --needed --noconfirm base-devel 2>&1 | tail -2 | tee -a "$LOG"
su - builder -c 'bash /media/sf_0xOS/kbuild-0xos.sh' 2>&1 | tee -a "$LOG"
echo "=== nightly bitti $(date) ===" | tee -a "$LOG"
