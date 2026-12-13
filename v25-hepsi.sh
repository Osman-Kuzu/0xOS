#!/usr/bin/env bash
# 0xOS v25 hepsi-bir-arada: repo + clean + build + ship TEK KOMUT (~1sa15dk)
# Builder TTY'den iki satir (SUDO'LU ilk satir):
#   sudo cp /media/sf_0xOS/v25-hepsi.sh /tmp/v25-hepsi.sh
#   bash /tmp/v25-hepsi.sh
# SIRA: once kbuild-0xos.sh (cekirdek, 2-4 saat), sonra bu (ISO ~1sa15dk).
# Loglar: /tmp/v25-repo.log /tmp/v25-iso.log
set -u
VER="25A"
echo "=== 0xOS v25 hepsi-bir-arada (script surumu: $VER) ==="
echo "Ekranda $VER yoksa /tmp kopyan BAYAT demektir, bastaki cp satirini tekrarla."
date

# tek sudo sifresi + nobetci (build 1 saat, sudo oturumu dusmesin)
sudo -v
( while true; do sudo -n -v 2>/dev/null; sleep 200; done ) &
KEEPER=$!
trap 'kill $KEEPER 2>/dev/null || true' EXIT

SF=/media/sf_0xOS
# Aday paylasim kokleri (paylasim bazen ust klasore bagli olur)
find_share() {
  for c in /media/sf_0xOS "/media/sf_0xOS/0xOS"; do
    NPK=$(sudo bash -c "ls $c/repo/*/PKGBUILD 2>/dev/null | wc -l")
    if [ "$NPK" -gt 0 ] && sudo test -f "$c/profiledef.sh" 2>/dev/null; then
      SF="$c"; return 0
    fi
  done
  return 1
}
echo "[1/6] paylasim TAZE mount ediliyor (uyku sonrasi bayat mount ihtimaline karsi)..."
OK=0
for i in 1 2 3 4 5 6; do
  sudo umount /media/sf_0xOS 2>/dev/null || true
  sudo mkdir -p /media/sf_0xOS 2>/dev/null || true
  sudo mount -t vboxsf 0xOS /media/sf_0xOS 2>/dev/null || true
  if find_share; then OK=1; break; fi
  echo "  ...icerik saglikli gelmedi ($i/6), yeniden mount"
  sleep 5
done
[ "$OK" -eq 1 ] || {
  echo "[HATA] paylasim 6 denemede de saglikli gelmedi. Gorunen icerik:"
  sudo ls -la /media/sf_0xOS 2>/dev/null || echo "  (paylasim hic mount degil)"
  sudo ls -la /media/sf_0xOS/repo 2>/dev/null || true
  echo "  -> VirtualBox > 0xBuilder > Ayarlar > Paylasilan Klasorler:"
  echo "     '0xOS' paylasiminin host yolu = 0xOS proje klasoru olmali"
  echo "     (icinde profiledef.sh + repo/ + airootfs/ gorunur)."
  exit 1
}
echo "  kaynak: $SF"

echo "[2/6] kaynak tazelik kontrolu (pkgver=25 bekleniyor)..."
# NOT: glob KULLANICI kabugunda genisler; paylasim kullaniciya kapaliysa
# glob acilmaz. Bu yuzden genisletme KOK kabugunda yapilir (sudo bash -c).
N=$(sudo bash -c "grep -h pkgver $SF/repo/*/PKGBUILD 2>/dev/null | grep -c 'pkgver=25'")
echo "  pkgver=25 sayisi: $N / 11"
if [ "$N" -ne 11 ]; then
  echo "[HATA] Builder'in gordugu kaynak bayat ya da okunamadi. Gercek dagilim:"
  sudo bash -c "grep -h pkgver $SF/repo/*/PKGBUILD 2>/dev/null | sort | uniq -c"
  echo "  -> 'Gercek dagilim' tamamen bos ise: repo/ var ama icindekiler okunamiyor;"
  echo "     o zaman teshis icin: sudo ls -la $SF/repo/ | head -20"
  echo "  -> Build iptal (1 saat bos yere yanmaz)."
  exit 1
fi

echo "  cekirdek paketi durumu:"
sudo bash -c "ls -lh $SF/repo/kernel/ 2>/dev/null || echo '  repo/kernel yok - ISO stock kernel ile derlenecek (normal)'"

if pgrep -x pacman >/dev/null 2>&1 || pgrep -x pacstrap >/dev/null 2>&1; then
  echo "[3/6] pacman/pacstrap calisiyor, kilide dokunmuyorum."
else
  sudo rm -f /var/lib/pacman/db.lck 2>/dev/null || true
  echo "[3/6] yetim kilit temizlendi (zaten temizse etkisiz)."
fi

echo "[4/6] scriptler /tmp'ye taze kopyalaniyor..."
sudo cp "$SF/repo/build-repo.sh" "$SF/clean-vm.sh" "$SF/build-0xOS.sh" "$SF/ship-iso.sh" /tmp/ || {
  echo "[HATA] kopya alinamadi."; exit 1; }

echo "[5/6] depo derleniyor..."
bash /tmp/build-repo.sh > /tmp/v25-repo.log 2>&1 || echo "[UYARI] depo derleme hata verdi (log: /tmp/v25-repo.log), dosya kopyalari ile devam"
tail -5 /tmp/v25-repo.log

echo "[6/6] ISO derleniyor (clean + build + ship, ~1 saat)..."
sudo bash -c 'bash /tmp/clean-vm.sh; bash /tmp/build-0xOS.sh; bash /tmp/ship-iso.sh' > /tmp/v25-iso.log 2>&1
RC=$?

echo "=== bitti ==="
date
if [ "$RC" -ne 0 ]; then
  echo "[HATA] build zinciri hata kodu $RC ile dondu. Log sonu:"
  tail -15 /tmp/v25-iso.log
  exit 1
fi
ISO=""
sudo test -f "$SF/0xOS-v25.iso" && ISO="$SF/0xOS-v25.iso"
[ -z "$ISO" ] && sudo test -f /media/sf_0xOS/0xOS-v25.iso && ISO=/media/sf_0xOS/0xOS-v25.iso
if [ -n "$ISO" ]; then
  sudo ls -lh "$ISO"
  echo ""
  echo "[TAMAM] ISO hazir. Test siralamasi:"
  echo "  1) test VM: cat /etc/0xOS/build-info  -> tarih BUGUN, paketler -25-1"
  echo "  2) test VM: boot menusu stock + 0xOS (linux-0xos); linux-0xos girdisinden bir boot dene"
  echo "  3) test VM: sag-tik Turkce, Tumunu Sec, Fatih Kalem aciliyor mu"
  echo "  4) okul: kablolu ag + dokunmatik + sudo 0x-tahta-tani"
  echo "  5) Rufus ile USB (DD modu ZORUNLU, tahtada Secure Boot KAPALI)"
else
  echo "[HATA] 0xOS-v25.iso uretilmedi. Log sonu:"
  tail -15 /tmp/v25-iso.log
fi
