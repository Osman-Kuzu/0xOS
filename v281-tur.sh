#!/usr/bin/env bash
# v281-tur.sh - 0xOS v28.1 tam tur.
# Asamalar: kernel (wow config) -> eski v1 kernel temizligi -> strip ->
# depo yenile -> touch on-derleme -> ISO build -> ship.
# Kullanim (VM icinde root):
#   sudo bash /media/sf_0xOS/v281-tur.sh
# Loglar: /tmp/v281-tur.log ve /media/sf_0xOS/v281-tur.log (host'tan izlenir).
set -u
if [ -z "${V281_LOG:-}" ]; then
  export V281_LOG=1
  set -o pipefail
  bash "$0" 2>&1 | tee /tmp/v281-tur.log
  exit $?
fi
if [ "$(id -u)" != "0" ]; then
  echo "[v281] HATA: root ile calistir (sudo)."
  exit 1
fi
echo "[v281] tur basladi: $(date)"
SF=/media/sf_0xOS
K=$SF/repo/kernel

# 0) log'u paylasima tasi (her asamada guncellenir)
synclog() { cp -f /tmp/v281-tur.log "$SF/v281-tur.log" 2>/dev/null || true; }
trap synclog EXIT
synclog

# --- 1) scriptleri kopyala + sha dogrula (vboxsf sessiz bozma tuzagi) ---
# kaynak yollarini tek yerde tut: kopya ve sha ayni dosyaya baksin
kaynak_yol() {
  case "$1" in
    kbuild-0xos.sh)  echo "$SF/kbuild-0xos.sh" ;;
    strip-kernel.sh) echo "$SF/repo/strip-kernel.sh" ;;
    build-repo.sh)   echo "$SF/repo/build-repo.sh" ;;
    v28-kurtarma.sh) echo "$SF/v28-kurtarma.sh" ;;
    v281-ker-tamamla.sh) echo "$SF/v281-ker-tamamla.sh" ;;
    *) return 1 ;;
  esac
}
rm -f /tmp/kbuild-0xos.sh /tmp/strip-kernel.sh /tmp/build-repo.sh /tmp/v28-kurtarma.sh /tmp/v281-ker-tamamla.sh
KOPYA=0
for deneme in 1 2 3; do
  cp -f "$SF/kbuild-0xos.sh" /tmp/ 2>/dev/null || true
  cp -f "$SF/repo/strip-kernel.sh" /tmp/ 2>/dev/null || true
  cp -f "$SF/repo/build-repo.sh" /tmp/ 2>/dev/null || true
  cp -f "$SF/v28-kurtarma.sh" /tmp/ 2>/dev/null || true
  cp -f "$SF/v281-ker-tamamla.sh" /tmp/ 2>/dev/null || true
  TAMAM=1
  for n in kbuild-0xos.sh strip-kernel.sh build-repo.sh v28-kurtarma.sh v281-ker-tamamla.sh; do
    a=$(sha256sum "$(kaynak_yol "$n")" 2>/dev/null | cut -d' ' -f1)
    b=$(sha256sum "/tmp/$n" 2>/dev/null | cut -d' ' -f1)
    if [ -z "$a" ] || [ "$a" != "$b" ]; then
      TAMAM=0
      echo "[v281] sha uymadi: $n (kaynak: $(kaynak_yol "$n"))"
    fi
  done
  if [ "$TAMAM" = "1" ]; then KOPYA=1; break; fi
  echo "[v281] kopya bozuk, deneme $deneme/3..."
  sleep 3
done
if [ "$KOPYA" != "1" ]; then
  echo "[v281] HATA: kopyalar dogrulanamadi, tur iptal."
  exit 1
fi
chmod 755 /tmp/kbuild-0xos.sh /tmp/strip-kernel.sh /tmp/build-repo.sh /tmp/v28-kurtarma.sh
echo "[v281] adim 1 (script kopyalari + sha) tamam"
synclog

# --- 2) kernel derleme (builder olarak; uzun asama) ---
# repo/kernel builder'a yazilabilir olsun; kbuild sonu paketi oraya kopyalar.
mkdir -p "$K" 2>/dev/null || true
chown -R builder:builder "$K" 2>/dev/null || true
mkdir -p /home/builder/kbuild 2>/dev/null || true
echo "[v281] adim 2: KERNEL derleme basladi $(date) (1-3 saat surebilir)"
if ! su -l builder -c 'bash /tmp/kbuild-0xos.sh'; then
  echo "[v281] HATA: kernel derleme basarisiz. Tur burada durdu."
  echo "[v281] Inceleme: su - builder sonra tail -80 ~/kbuild/0xos-kernel/son-cikti"
  exit 1
fi
echo "[v281] adim 2 (kernel) tamam: $(date)"
ls -lh "$K" || true
synclog

# --- 3) kalan zincir: yerinde strip + depo + touch on-derleme + build + ship ---
# vboxsf uzerinde chown calismaz; bu yuzden ham kernel paketi VM'de kalir ve
# strip yerinde yapilir, paylasima sadece kucuk (strip) paket konur.
if ! bash /tmp/v281-ker-tamamla.sh; then
  echo "[v281] HATA: kalan zincir basarisiz"
  exit 1
fi
synclog
echo "[v281] TUR TAMAM: $(date)"
echo "[v281] ISO: $SF/0xOS-v28.1.iso"
exit 0

