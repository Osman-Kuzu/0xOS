#!/usr/bin/env bash
# strip-kernel.sh v2 — linux-0xos paketinden debug agirligini atar; vboxsf kopyasini
# sha256 ile DOGRULAR. (v1'de paket paylasima yazilirken kesildi: 4.75MB'da kaldi,
# DB eski kaldigi icin pacman "corrupted" verdi ve build durdu.)
# v2: v1'in yerel cikti duruyorsa DOGRULAYIP yeniden kullanir (hizli ~2-5 dk);
# yoksa .orj yedeginden bastan uretir (~20-40 dk). Paket paylasima yalnizca sha tutunca konur.
# KULLANIM:  sudo cp -t /tmp /media/sf_0xOS/repo/strip-kernel.sh
#            sudo bash /tmp/strip-kernel.sh
set -e
[ "$(id -u)" = "0" ] || { echo "[strip] HATA: sudo ile calistir"; exit 1; }
exec > >(tee /tmp/strip.log) 2>&1
echo "[strip] $(date +%T) v2 basladi (log: /tmp/strip.log)"
for c in bsdtar zstd strip sha256sum; do command -v "$c" >/dev/null || { echo "[strip] HATA: $c yok"; exit 1; }; done
SF=/media/sf_0xOS
K=$SF/repo/kernel
W=/home/builder/kstrip
PKG="${STRIP_TARGET:-}"
if [ -z "$PKG" ]; then
  PKG=$(ls "$K"/linux-0xos-[0-9]*.pkg.tar.zst 2>/dev/null | head -1)
fi
[ -n "$PKG" ] || { echo "[strip] HATA: paket bulunamadi"; exit 1; }
mkdir -p "$W"
df -h /home | tail -1
ORIGSHA=116F991CE6AD375120B12F403767BB73AD3450F2E3E855AF0A09655FBD354594
REUSE=0
if [ -z "${STRIP_SRC:-}" ] && [ -s "$W/new.pkg.tar.zst" ]; then
  cd "$W"
  SZ=$(stat -c%s new.pkg.tar.zst)
  echo "[strip] onceki yerel cikti bulundu: $((SZ/1048576)) MB - dogrulaniyor..."
  bsdtar -tf new.pkg.tar.zst > list.txt 2>/dev/null || true
  N=$(wc -l < list.txt); M=$(grep -Ec '\.ko(\.zst)?$' list.txt || true)
  echo "[strip] giris sayisi: $N, modul sayisi: $M"
  if [ "$SZ" -ge 30000000 ] && [ "$SZ" -le 1500000000 ] && [ "${N:-0}" -ge 5000 ] && [ "${M:-0}" -ge 500 ] \
     && grep -q '^boot/vmlinuz-linux-0xos' list.txt; then
    REUSE=1
    echo "[strip] YEREL CIKTI SAGLAM - yeniden kullanilacak (hizli mod)"
    cp -f new.pkg.tar.zst new.verified.pkg.tar.zst
  else
    echo "[strip] yerel cikti uygun degil, bastan uretilecek"
  fi
fi
if [ "$REUSE" = "0" ]; then
  if [ -n "${STRIP_SRC:-}" ] && [ -f "${STRIP_SRC}" ]; then
    SRC="$STRIP_SRC"
  else
    SRC="$PKG"
    [ -f "$PKG.orj" ] && SRC="$PKG.orj"
  fi
  echo "[strip] kaynak: $SRC ($(( $(stat -c%s "$SRC") /1048576 )) MB)"
  SSZ=$(stat -c%s "$SRC")
  [ "$SSZ" -ge 1000000000 ] || { echo "[strip] HATA: kaynak 1GB'dan kucuk; orijinal kayip gorunuyor. DURDUM."; exit 1; }
  rm -rf "$W"; mkdir -p "$W"; cd "$W"
  echo "[strip] $(date +%T) paylasimdan kopyalaniyor..."
  cp "$SRC" orj.pkg.tar.zst
  if [ "$SRC" = "$PKG.orj" ]; then
    H=$(sha256sum orj.pkg.tar.zst | cut -d' ' -f1)
    if [ "$H" != "$ORIGSHA" ]; then
      echo "[strip] UYARI: orj sha tutmadi, bir kez daha kopyalaniyor..."
      cp -f "$SRC" orj.pkg.tar.zst
      H=$(sha256sum orj.pkg.tar.zst | cut -d' ' -f1)
      [ "$H" = "$ORIGSHA" ] || { echo "[strip] HATA: orj kopyasi bozuk, DURDUM."; exit 1; }
    fi
    echo "[strip] orj sha256 dogru (2.33GB orijinal yedek saglam)"
  fi
  echo "[strip] $(date +%T) aciliyor..."
  bsdtar -xf orj.pkg.tar.zst
  [ -d usr/lib/modules ] || { echo "[strip] HATA: usr/lib/modules yok"; exit 1; }
  echo "[strip] envanter ONCE:"
  du -sh usr/lib/modules boot usr 2>/dev/null || true
  ls -lh usr/lib/modules/*/vmlinux 2>/dev/null || echo "  (vmlinux yok)"
  find usr -type f -size +50M -exec du -h {} + 2>/dev/null | sort -h | tail -8 || true
  VML=$(ls usr/lib/modules/*/vmlinux 2>/dev/null || true)
  if [ -n "$VML" ]; then strip --strip-debug "$VML" || true; fi
  Z=0; P=0
  while IFS= read -r -d '' f; do
    case "$f" in
      *.ko.zst) zstd -q -d -f "$f" -o "${f%.zst}" && strip --strip-debug "${f%.zst}" && zstd -q -19 -f "${f%.zst}" -o "$f" && rm -f "${f%.zst}" && Z=$((Z+1)) ;;
      *.ko)     strip --strip-debug "$f" && P=$((P+1)) ;;
    esac
  done < <(find usr/lib/modules -type f \( -name '*.ko.zst' -o -name '*.ko' \) -print0)
  echo "[strip] $(date +%T) modul strip: $Z zstd'li + $P duz"
  du -sh usr/lib/modules 2>/dev/null || true
  echo "[strip] $(date +%T) paketleniyor..."
  MEM=".PKGINFO .BUILDINFO .MTREE"
  [ -f .INSTALL ] && MEM="$MEM .INSTALL"
  for d in etc usr boot lib opt srv var; do [ -e "$d" ] && MEM="$MEM $d"; done
  rm -f new.pkg.tar new.verified.pkg.tar.zst
  bsdtar -cf new.pkg.tar $MEM
  T=$(stat -c%s new.pkg.tar)
  echo "[strip] tar boyutu: $((T/1048576)) MB"
  # strip'lenmis cekirdek paketi ~180MB tar olur (moduller kirpilir); eski 300MB
  # esigi zaten strip'li paketleri reddediyordu. Asil garanti: boot imaji var mi.
  if [ "$T" -lt "${STRIP_MIN_TAR:-120000000}" ]; then
    echo "[strip] HATA: tar cok kucuk ($((T/1048576)) MB) - dosyalar eksik olabilir - DURDUM"
    exit 1
  fi
  if ! bsdtar -tf new.pkg.tar 2>/dev/null | grep -q '^boot/vmlinuz-linux-0xos'; then
    echo "[strip] HATA: boot/vmlinuz-linux-0xos yok - paket butun degil - DURDUM"
    exit 1
  fi
  MODN=$(bsdtar -tf new.pkg.tar 2>/dev/null | grep -c '\.ko\.zst$' || true)
  echo "[strip] tar icerik kontrolu: modül sayisi = $MODN"
  zstd -q -19 -T0 -f new.pkg.tar -o new.pkg.tar.zst
  cp -f new.pkg.tar.zst new.verified.pkg.tar.zst
fi
cd "$W"
NEW=$(stat -c%s new.verified.pkg.tar.zst)
echo "[strip] yeni paket: $((NEW/1048576)) MB"
if [ "$NEW" -lt 20000000 ] || [ "$NEW" -gt 1500000000 ]; then
  echo "[strip] HATA: boyut aralik disi - YERINE KOYULMADI. Bu ciktiyi yapistir."
  exit 1
fi
H1=$(sha256sum new.verified.pkg.tar.zst | cut -d' ' -f1)
echo "[strip] yeni sha256: $H1"
OK=0
for i in 1 2 3; do
  echo "[strip] paylasima kopya denemesi $i/3..."
  cp -f new.verified.pkg.tar.zst "$K/.strip-tmp.pkg.tar.zst"
  H2=$(sha256sum "$K/.strip-tmp.pkg.tar.zst" | cut -d' ' -f1)
  if [ "$H1" = "$H2" ]; then OK=1; break; fi
  echo "[strip] UYARI: kopya bozuk (sha tutmadi), tekrar..."
done
[ "$OK" = "1" ] || { echo "[strip] HATA: paylasima saglam kopya yapilamadi - DURDUM"; exit 1; }
mv -f "$K/.strip-tmp.pkg.tar.zst" "$PKG"
if [ -n "${STRIP_KEEP_ORJ:-}" ] && [ ! -f "$PKG.orj" ] && [ -f "$W/orj.pkg.tar.zst" ]; then cp -f "$W/orj.pkg.tar.zst" "$PKG.orj"; fi
bash -c "cd '$K' && rm -f 0xos-kernel.db* 0xos-kernel.files* && repo-add 0xos-kernel.db.tar.gz linux-0xos-*.pkg.tar.zst"
H3=$(sha256sum "$PKG" | cut -d' ' -f1)
[ "$H1" = "$H3" ] || { echo "[strip] HATA: son dosya sha tutmadi - DURDUM"; exit 1; }
echo "[strip] $(date +%T) DB tazelendi; son durum:"
ls -lh "$K" | grep -Ev '^total'
echo "=== STRIP TAMAM v2: paket $((NEW/1048576)) MB, sha $H1 ==="
cd /
rm -rf "$W"
