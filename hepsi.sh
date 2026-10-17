#!/usr/bin/env bash
# 0xOS hepsi-bir-arada: repo + clean + build + ship (gozetimsiz ~1sa15dk)
# Builder TTY'den TEK satirla /tmp'ye al (SUDO'SUZ calistir):
#   sudo cp /media/sf_0xOS/hepsi.sh /tmp/hepsi.sh
# sonra:
#   bash /tmp/hepsi.sh
# Basta TEK sudo sifresi. Loglar: /tmp/hepsi-repo.log /tmp/hepsi-iso.log
SF=/media/sf_0xOS
echo "=== hepsi basliyor ==="
date
for i in 1 2 3 4 5 6; do
  if sudo test -f "$SF/build-0xOS.sh" 2>/dev/null; then break; fi
  echo "[hepsi] paylasim bekleniyor ($i/6)..."
  sudo umount "$SF" 2>/dev/null || true
  sudo mkdir -p "$SF" 2>/dev/null || true
  sudo mount -t vboxsf 0xOS "$SF" 2>/dev/null || true
  sleep 10
done
sudo test -f "$SF/build-0xOS.sh" || { echo "[hepsi] HATA: paylasim gelmedi."; exit 1; }
if pgrep -x pacman >/dev/null 2>&1 || pgrep -x pacstrap >/dev/null 2>&1; then
  echo "[hepsi] pacman/pacstrap calisiyor gorunuyor, kilide dokunmuyorum."
else
  sudo rm -f /var/lib/pacman/db.lck 2>/dev/null || true
  echo "[hepsi] yetim kilit temizlendi (yoksa zaten temizdi)."
fi
sudo -v
( while true; do sudo -n -v 2>/dev/null; sleep 200; done ) &
KEEPER=$!
trap "kill $KEEPER 2>/dev/null || true" EXIT
echo "[1/3] scriptler tazeleniyor (/tmp kopyalari her zaman taze)..."
sudo cp "$SF/repo/build-repo.sh" "$SF/clean-vm.sh" "$SF/build-0xOS.sh" "$SF/ship-iso.sh" /tmp/ 2>/dev/null || { echo "[hepsi] HATA: kopya alinamadi."; exit 1; }
echo "[2/3] depo derleniyor..."
bash /tmp/build-repo.sh > /tmp/hepsi-repo.log 2>&1 || echo "[UYARI] depo atlandi, dosya kopyalari ile devam"
tail -5 /tmp/hepsi-repo.log
echo "[3/3] ISO derleniyor (yaklasik 1 saat)..."
sudo bash -c 'bash /tmp/clean-vm.sh; bash /tmp/build-0xOS.sh; bash /tmp/ship-iso.sh' > /tmp/hepsi-iso.log 2>&1
kill $KEEPER 2>/dev/null || true
echo "=== hepsi bitti ==="
date
sudo ls -lh "$SF"/0xOS-v*.iso
echo "loglar: /tmp/hepsi-repo.log /tmp/hepsi-iso.log"
