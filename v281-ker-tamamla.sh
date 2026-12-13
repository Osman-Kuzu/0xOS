#!/usr/bin/env bash
# v281-ker-tamamla.sh - kernel derlemesi bitmis durumda; kalan zinciri bitirir:
# yerinde strip -> paylasima kucuk paketler + DB -> depo yenile ->
# dokunmatik on-derleme -> ISO build -> ship.
# Kullanim (VM icinde root):  sudo bash /media/sf_0xOS/v281-ker-tamamla.sh
# Log: /tmp/v281-ker.log ve /media/sf_0xOS/v281-ker.log
set -u
if [ -z "${V281B_LOG:-}" ]; then
  export V281B_LOG=1
  set -o pipefail
  bash "$0" 2>&1 | tee /tmp/v281-ker.log
  exit $?
fi
[ "$(id -u)" = "0" ] || { echo "[ker] HATA: root ile calistir"; exit 1; }
echo "[ker] basladi: $(date)"
SF=/media/sf_0xOS
K=$SF/repo/kernel
B=/home/builder/kbuild/0xos-kernel
synclog() { cp -f /tmp/v281-ker.log "$SF/v281-ker.log" 2>/dev/null || true; }
trap synclog EXIT
synclog

# --- 1) script kopyalari + sha dogrulama ---
rm -f /tmp/strip-kernel.sh /tmp/build-repo.sh /tmp/v28-kurtarma.sh
TAMAM=0
for try in 1 2 3; do
  cp -f "$SF/repo/strip-kernel.sh" /tmp/ 2>/dev/null || true
  cp -f "$SF/repo/build-repo.sh" /tmp/ 2>/dev/null || true
  cp -f "$SF/v28-kurtarma.sh" /tmp/ 2>/dev/null || true
  OK=1
  for pair in "repo/strip-kernel.sh:strip-kernel.sh" "repo/build-repo.sh:build-repo.sh" "v28-kurtarma.sh:v28-kurtarma.sh"; do
    src="${pair%%:*}"
    dst="${pair##*:}"
    a=$(sha256sum "$SF/$src" 2>/dev/null | cut -d' ' -f1)
    b=$(sha256sum "/tmp/$dst" 2>/dev/null | cut -d' ' -f1)
    if [ -z "$a" ] || [ "$a" != "$b" ]; then OK=0; echo "[ker] sha uymadi: $dst"; fi
  done
  if [ "$OK" = "1" ]; then TAMAM=1; break; fi
  echo "[ker] kopya bozuk, deneme $try/3..."
  sleep 3
done
if [ "$TAMAM" != "1" ]; then echo "[ker] HATA: kopyalar dogrulanamadi"; exit 1; fi
chmod 755 /tmp/strip-kernel.sh /tmp/build-repo.sh /tmp/v28-kurtarma.sh
echo "[ker] adim 1 (kopya + sha) tamam"

# --- 2) derlenmis kernel paketlerini bul (EN YENI surum: sort -V) ---
KMAIN=$(ls "$B"/linux-0xos-[0-9]*.pkg.tar.zst 2>/dev/null | grep -v -- '-headers-' | grep -v -- '-debug-' | sort -V | tail -1)
KHDR=$(ls "$B"/linux-0xos-headers-*.pkg.tar.zst 2>/dev/null | sort -V | tail -1)
KDBG=$(ls "$B"/linux-0xos-debug-*.pkg.tar.zst 2>/dev/null | sort -V | tail -1)
if [ -z "$KMAIN" ]; then
  echo "[ker] HATA: $B icinde linux-0xos paketi yok"
  ls -lh "$B" 2>/dev/null || true
  exit 1
fi
echo "[ker] kernel paketi: $KMAIN"
echo "[ker] headers: ${KHDR:-yok} | debug: ${KDBG:-yok}"
synclog

# --- 3) disk alani: gerekirse derleme agacini temizle (paketler zaten uretildi) ---
df -h / | tail -1
BOS=$(df -BG / | tail -1 | awk '{print $4}' | tr -dc '0-9')
if [ "${BOS:-0}" -lt 12 ]; then
  echo "[ker] disk dar (<12GB); derleme agaci siliniyor (paketler hazir)"
  rm -rf "$B"/linux-[0-9]* 2>/dev/null || true
  df -h / | tail -1
fi

# --- 4) paylasimdaki eski kernel paketlerini temizle (sadece yeni surum kalir) ---
mkdir -p "$K" 2>/dev/null || true
NEWV=$(basename "$KMAIN" | sed -E 's/^linux-0xos-(.*)-x86_64\.pkg\.tar\.zst$/\1/')
echo "[ker] hedef surum: $NEWV"
for f in "$K"/linux-0xos-*.pkg.tar.zst "$K"/linux-0xos-*.pkg.tar.zst.orj; do
  [ -e "$f" ] || continue
  case "$(basename "$f")" in
    *"$NEWV"*) ;;
    *) echo "[ker] eski paket siliniyor: $(basename "$f")"; rm -f "$f" ;;
  esac
done

# --- 5) headers + debug paketlerini paylasima kopyala (kucuk, sha dogrulamali) ---
for f in "$KHDR" "$KDBG"; do
  [ -n "$f" ] || continue
  N=$(basename "$f")
  h1=$(sha256sum "$f" | cut -d' ' -f1)
  KOP=0
  for t in 1 2 3; do
    cp -f "$f" "$K/.tmp-$N" 2>/dev/null || true
    h2=$(sha256sum "$K/.tmp-$N" 2>/dev/null | cut -d' ' -f1)
    if [ "$h1" = "$h2" ]; then
      mv -f "$K/.tmp-$N" "$K/$N"
      KOP=1
      break
    fi
    rm -f "$K/.tmp-$N" 2>/dev/null || true
    sleep 2
  done
  if [ "$KOP" != "1" ]; then echo "[ker] HATA: $N paylasima kopyalanamadi"; exit 1; fi
  echo "[ker] paylasima: $N"
done
synclog

# --- 6) yerinde strip: 2.3GB ham paket vboxsf uzerinden tasinmaz ---
# (STRIP_SRC: VM'deki yerel ham paket, STRIP_TARGET: paylasimdaki hedef ad)
# STRIP_MIN_TAR: strip'lenmis cekirdek paketinin tar boyutu ~180MB olur;
# 300MB esigi v1'i reddediyordu; icerik kontrolu (boot imaji) asil garanti.
TGT="$K/$(basename "$KMAIN")"
echo "[ker] strip basladi (yerinde; 10-40dk)"
if ! STRIP_SRC="$KMAIN" STRIP_TARGET="$TGT" STRIP_MIN_TAR=120000000 bash /tmp/strip-kernel.sh; then
  echo "[ker] HATA: strip basarisiz"
  exit 1
fi
echo "[ker] strip tamam: $(date)"
ls -lh "$K"

# --- 6) DB tazele (tum kernel paketleri icin) ---
cd "$K" || exit 1
rm -f 0xos-kernel.db* 0xos-kernel.files*
if repo-add 0xos-kernel.db.tar.gz linux-0xos-*.pkg.tar.zst; then
  echo "[ker] kernel DB hazir"
else
  echo "[ker] HATA: repo-add basarisiz"; exit 1
fi
synclog

# --- 7) depo yenile (repo/out) ---
if ! bash /tmp/build-repo.sh; then
  echo "[ker] HATA: build-repo basarisiz"; exit 1
fi
if [ ! -f "$SF/repo/out/0xos.db.tar.gz" ]; then
  echo "[ker] HATA: repo/out/0xos.db.tar.gz yok"; exit 1
fi
echo "[ker] adim 7 (depo) tamam: $(date)"
synclog

# --- 8) kurtarma zinciri: touch on-derleme + build (~90dk) + ship ---
echo "[ker] adim 8: dokunmatik on-derleme + ISO build + ship basliyor"
if ! bash /tmp/v28-kurtarma.sh; then
  echo "[ker] HATA: kurtarma/build turu basarisiz"
  cp -f /tmp/v28-iso.log "$SF/v28-iso.log.281" 2>/dev/null || true
  tail -5 "$SF/v28-iso.log.281" 2>/dev/null || true
  exit 1
fi
cp -f /tmp/v28-iso.log "$SF/v28-iso.log.281" 2>/dev/null || true
synclog
echo "[ker] TUR TAMAM: $(date)"
echo "[ker] ISO: $SF/0xOS-v28.1.iso"
