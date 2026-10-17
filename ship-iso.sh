#!/usr/bin/env bash
set -e
# paylasim dusmus olabilir: baglanana kadar 3 deneme
for i in 1 2 3; do
  umount /media/sf_0xOS 2>/dev/null || true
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
# atomik yayin: yari-yol kopmasinda bozuk ISO paylasilmaz
cat "$SRC" > /media/sf_0xOS/.0xOS-v24.iso.tmp
mv /media/sf_0xOS/.0xOS-v24.iso.tmp /media/sf_0xOS/0xOS-v24.iso
ls -lh /media/sf_0xOS/*.iso
echo "ISO paylasimda"
