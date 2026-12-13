#!/usr/bin/env bash
# 0xOS v28 kurtarma+derleme: paylasimi tazeler, scriptleri SHA dogrulamali
# kopyalar, build + ship'i baslatir.
# Kullanim:  sudo bash /tmp/v28-kurtarma.sh   (log kendiliginden /tmp/v28-iso.log'a yazilir)
set -u
if [ -z "${KURTARMA_LOG:-}" ]; then
  export KURTARMA_LOG=1
  set -o pipefail
  bash "$0" 2>&1 | tee /tmp/v28-iso.log
  exit $?
fi
echo "[kurtarma] basliyor"

# v28.1-fix: script paylasimdan calistirilirsa umount+vboxsf modprobe-r kendi
# betigini altindan soyur. /tmp kopyasi disinda calistirmayi yasakla.
KUTU=$(realpath "$0" 2>/dev/null)
case "$KUTU" in
  /media/sf_*|/run/media/*)
    echo "[kurtarma] HATA: script paylasimdan calistirilmis: $KUTU"
    echo "  Dogru kullanum:  sudo cp /media/sf_0xOS/v28-kurtarma.sh /tmp/ && sudo bash /tmp/v28-kurtarma.sh"
    exit 1 ;;
esac

mount_ok() { head -1 /media/sf_0xOS/build-0xOS.sh 2>/dev/null | grep -q '#!/usr/bin/env bash'; }

# --- 1) eski/tasmis vboxsf katmanlarini bosalt, modulu tazele ---
while umount /media/sf_0xOS 2>/dev/null; do :; done
umount -a -t vboxsf 2>/dev/null || true
modprobe -r vboxsf 2>/dev/null || true
sleep 2
modprobe vboxsf 2>/dev/null || true
mkdir -p /media/sf_0xOS

# --- 2) saglikli baglanti (varsa dokunma; yoksa 3 deneme) ---
OK=0
for i in 1 2 3; do
  if mount_ok; then OK=1; break; fi
  mount -t vboxsf 0xOS /media/sf_0xOS 2>/dev/null || true
  sleep 2
  if mount_ok; then OK=1; break; fi
  echo "[kurtarma] paylasim yok/bozuk, deneme $i/3..."
  while umount /media/sf_0xOS 2>/dev/null; do :; done
  sleep 3
done
if [ "$OK" != "1" ]; then
  echo "[kurtarma] HATA: paylasim erisilemiyor (vboxsf EACCES?)."
  echo "  Cozum: sudo reboot  ->  boot sonrasi: sudo mount -t vboxsf 0xOS /media/sf_0xOS"
  echo "  Sonra bu scripti tekrar calistir."
  exit 1
fi
echo "[kurtarma] paylasim saglikli"

# --- 3) scriptleri SHA dogrulamali kopyala (vboxsf sessizce bozar!) ---
rm -f /tmp/build-0xOS.sh /tmp/ship-iso.sh /tmp/kbuild-touch.sh
KP=0
for i in 1 2 3 4 5; do
  cp -f /media/sf_0xOS/build-0xOS.sh /media/sf_0xOS/ship-iso.sh /media/sf_0xOS/kbuild-touch.sh /tmp/ 2>/dev/null || true
  A=$(sha256sum /media/sf_0xOS/build-0xOS.sh 2>/dev/null | cut -d' ' -f1)
  B=$(sha256sum /tmp/build-0xOS.sh 2>/dev/null | cut -d' ' -f1)
  C=$(sha256sum /media/sf_0xOS/ship-iso.sh 2>/dev/null | cut -d' ' -f1)
  D=$(sha256sum /tmp/ship-iso.sh 2>/dev/null | cut -d' ' -f1)
  E=$(sha256sum /media/sf_0xOS/kbuild-touch.sh 2>/dev/null | cut -d' ' -f1)
  F=$(sha256sum /tmp/kbuild-touch.sh 2>/dev/null | cut -d' ' -f1)
  if [ -n "$A" ] && [ "$A" = "$B" ] && [ -n "$C" ] && [ "$C" = "$D" ] && [ -n "$E" ] && [ "$E" = "$F" ]; then
    KP=1; echo "[kurtarma] kopya sha OK: $A / $E"; break
  fi
  echo "[kurtarma] kopya bozuk, tekrar $i/5..."; sleep 3
done
if [ "$KP" != "1" ]; then echo "[kurtarma] HATA: kopya 5 denemede dogrulanamadi (kbuild-touch.sh paylasimda var mi?)"; exit 1; fi
chmod 755 /tmp/build-0xOS.sh /tmp/ship-iso.sh /tmp/kbuild-touch.sh

# --- 4) build oncesi disk hijyeni (32GB VDI: buyuk ISO rahat sigsin) ---
# onbellek tamamen bosaltilir; build paketleri taze indirir (~ek sure, guvenli)
pacman -Scc --noconfirm >/dev/null 2>&1 || true
U=${SUDO_USER:-builder}
rm -rf /home/$U/0xwork 2>/dev/null || true
df -h / | tail -1

# --- 4.5) dokunmatik ON-derleme (v28): touch-kit'i VM'de tazele -------------
# v27'de chroot icindeki derleme sessizce basarisiz olabildigi kritik taniyla
# bulundu; artik derleme acikca burada yapilarak log'a make ciktisi dusar ve
# hata halinde build BASLATILMAZ.
echo "[kurtarma] kbuild-touch: dokunmatik moduller on-derleniyor..."
if ! bash /tmp/kbuild-touch.sh; then
  echo "[kurtarma] HATA: dokunmatik on-derleme basarisiz - build BASLATILMADI."
  echo "[kurtarma] son 60 satir:"; tail -60 /tmp/v28-iso.log
  exit 1
fi

# --- 5) build + ship ---
echo "[kurtarma] build basliyor (~60-90 dk; gomulu DE'ler yuzunden uzun)..."
if ! bash /tmp/build-0xOS.sh; then
  echo "[kurtarma] HATA: build basarisiz - ISO YOK, ship ATLANDI."
  echo "[kurtarma] son 60 satir:"; tail -60 /tmp/v28-iso.log
  exit 1
fi
echo "[kurtarma] build bitti; ship basliyor..."
if ! bash /tmp/ship-iso.sh; then
  echo "[kurtarma] HATA: ship basarisiz - ISO paylasima KONMADI."
  echo "[kurtarma] son 60 satir:"; tail -60 /tmp/v28-iso.log
  exit 1
fi
echo "[kurtarma] TAMAM. Kontrol: tail -30 /tmp/v28-iso.log"
