#!/usr/bin/env bash
set -e
# paylasim dusmus olabilir: baglanana kadar 3 deneme
for i in 1 2 3; do
  # saglikli baglanti varsa dokunma; bozuksa temizle + yeniden bagla
  if [ -f /media/sf_0xOS/build-0xOS.sh ]; then break; fi
  while umount /media/sf_0xOS 2>/dev/null; do :; done
  mkdir -p /media/sf_0xOS 2>/dev/null || true
  mount -t vboxsf 0xOS /media/sf_0xOS 2>/dev/null || true
  if [ -f /media/sf_0xOS/build-0xOS.sh ]; then break; fi
  echo "[ship] paylasim yok, deneme $i/3..."
  sleep 10
done
[ -f /media/sf_0xOS/build-0xOS.sh ] || { echo "[ship] HATA: paylasim gelmedi"; exit 1; }
SRC=$(ls -t /home/builder/0xprofile/out/*.iso | head -1)
echo "kaynak: $SRC"
SIZE=$(stat -c%s "$SRC")
if [ "$SIZE" -lt 1500000000 ]; then echo "HATA: ISO cok kucuk ($SIZE bayt) - build yarim kalmis, kopyalanmadi!"; exit 1; fi
# vboxsf kopyasi sessizce kesilebilir: her denemede sha256 dogrula (v1 dersi)
H1=$(sha256sum "$SRC" | cut -d' ' -f1)
echo "[ship] kaynak sha256: $H1"
# HOST diski bilgisi (vboxsf 'cat: write error: Invalid argument' kok nedeni
# cunku disk dolulugunda Windows hatasi guest'e EINVAL olarak gecer); tam sayi
# daima logda kalsin, boylece kalan alani bildirir
df -m /media/sf_0xOS 2>/dev/null | tail -1 || true
OK=0; ERR=0
TMP=/media/sf_0xOS/.0xOS-v28.1.iso.tmp
rm -f "$TMP" 2>/dev/null || true
for i in 1 2 3; do
  echo "[ship] kopya denemesi $i/3 ($((SIZE/1048576)) MB)..."
  case $i in
    1) echo " yontem: cat";  cat "$SRC" > "$TMP" || ERR=1 ;;
    2) echo " yontem: dd (bs=4M)"; dd if="$SRC" of="$TMP" bs=4M status=none || ERR=1 ;;
    3) echo " yontem: cp";  cp -f "$SRC" "$TMP" || ERR=1 ;;
  esac
  if [ "$ERR" = "1" ]; then
    # v28-fix: set -e, kopya hatasinda scripti kirdigi icin oncelikli
    # 3 denemede "tekrar" imkansizdi; artik kopyayi temizle + ilerle
    echo "[ship] UYARI: kopyalama hatasi (yontem $i), tekrar..."
    rm -f "$TMP" 2>/dev/null || true
    ERR=0
    continue
  fi
  H2=$(sha256sum "$TMP" | cut -d' ' -f1)
  if [ "$H1" = "$H2" ]; then OK=1; break; fi
  echo "[ship] UYARI: kopya bozuk (sha tutmadi), tekrar..."
  rm -f "$TMP" 2>/dev/null || true
done
[ "$OK" = "1" ] || { echo "[ship] HATA: kopya 3 denemede dogrulanamadi - ISO paylasima KONMADI"; exit 1; }
# atomik yayin: dogrulanmis .tmp -> son isim
mv "$TMP" /media/sf_0xOS/0xOS-v28.1.iso
# hedef dogrulandi: VM diskini serbest birak (build ozel ISO 4.9 GB yer tutar)
rm -f "$SRC" 2>/dev/null || true
ls -lh /media/sf_0xOS/*.iso
echo "[ship] sha dogrulandi, ISO paylasimda: /media/sf_0xOS/0xOS-v28.1.iso"
echo "[ship] sha256: $H1"
# v28: build logunu paylasima tasi (host tarafinda post-build dogrulama icin;
# her calismada tazelensin - basari/basarisizlik fark etmez)
cp -f /tmp/v28-iso.log /media/sf_0xOS/v28-build.log 2>/dev/null || echo "[ship] UYARI: build logu paylasima kopyalanamadi"
echo "[ship] build logu paylasimda: /media/sf_0xOS/v28-build.log"
