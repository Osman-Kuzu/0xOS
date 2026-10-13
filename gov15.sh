#!/usr/bin/env bash
# 0xOS v15 tek-komut. Once paylasimdan /tmp'ye kopyala (tire/ozel karakter yok):
#   sudo cp /media/sf_0xOS/gov15.sh /tmp/gov15.sh
#   bash /tmp/gov15.sh
# Basta TEK sudo sifresi, gerisi gozetimsiz. Loglar /tmp'de.
SF=/media/sf_0xOS
echo "=== v15 basliyor ==="
date
for i in 1 2 3 4 5 6; do
  if sudo test -f "$SF/build-0xOS.sh" 2>/dev/null; then break; fi
  echo "[gov15] paylasim bekleniyor ($i/6)..."
  sudo umount "$SF" 2>/dev/null || true
  sudo mkdir -p "$SF" 2>/dev/null || true
  sudo mount -t vboxsf 0xOS "$SF" 2>/dev/null || true
  sleep 10
done
sudo test -f "$SF/build-0xOS.sh" || { echo "[gov15] HATA: paylasim gelmedi."; exit 1; }
# yetim pacman kilidi (panik/Ctrl+C arta kalani): calisan yoksa temizle
if pgrep -x pacman >/dev/null 2>&1 || pgrep -x pacstrap >/dev/null 2>&1; then
  echo "[gov15] pacman/pacstrap calisiyor gorunuyor, kilide dokunmuyorum."
else
  sudo rm -f /var/lib/pacman/db.lck 2>/dev/null || true
  echo "[gov15] yetim kilit temizlendi (yoksa zaten temizdi)."
fi
sudo -v
( while true; do sudo -n -v 2>/dev/null; sleep 200; done ) &
KEEPER=$!
trap "kill $KEEPER 2>/dev/null || true" EXIT
echo "[1/3] derleyici kopyalaniyor..."
for i in 1 2 3; do
  sudo cp "$SF/repo/build-repo.sh" /tmp/build-repo.sh 2>/dev/null || true
  [ -f /tmp/build-repo.sh ] && break
  echo "[gov15] kopya eksik, tekrar ($i/3)..."; sleep 5
done
[ -f /tmp/build-repo.sh ] || { echo "[gov15] HATA: build-repo alinamadi."; exit 1; }
echo "[2/3] depo derleniyor (yaklasik 10 dk)..."
bash /tmp/build-repo.sh > /tmp/v15-repo.log 2>&1 || echo "[UYARI] depo atlandi, dosya kopyalari ile devam"
tail -5 /tmp/v15-repo.log
echo "[3/3] ISO derleniyor (yaklasik 1 saat)..."
sudo cp /media/sf_0xOS/clean-vm.sh /media/sf_0xOS/build-0xOS.sh /media/sf_0xOS/ship-iso.sh /tmp/ 2>/dev/null || { echo "[gov15] HATA: scriptler kopyalanamadi."; exit 1; }
sudo bash -c 'bash /tmp/clean-vm.sh; bash /tmp/build-0xOS.sh; bash /tmp/ship-iso.sh' > /tmp/v15.log 2>&1
kill $KEEPER 2>/dev/null || true
echo "=== v15 bitti ==="
date
sudo ls -lh "$SF"/0xOS-v*.iso
echo "loglar: /tmp/v15-repo.log /tmp/v15.log"
