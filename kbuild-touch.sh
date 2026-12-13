#!/usr/bin/env bash
# 0xOS v28 dokunmatik on-derleyici (VM tarafinda, mkarchiso chroot'unun DISINDA).
# Neden var: v27'de derleme chroot icindeydi ve sessizce calismamisti; ISO modulsuz
# cikti (tahta kaniti: "Module OtdDrv not found" + /dev/IRTouchOptical* yok).
# Yapi: kurtarma her build'den once bunu calistirir; her hedef cekirdek icin
# OpticalDrv + OtdDrv derlenir ve /media/sf_0xOS/touch-kit altina yazilir.
# build-0xOS.sh touch-kit veya herhangi bir .ko eksikse BUILD PATLAR
# (sessiz bos ISO imkansiz). Hata halinde log'a make ciktisi dusar (dede kesin).
set -e
SHARE=/media/sf_0xOS
PIN=ebb65da6c425b4e9cd4f3ed296a91e7f2914f4d3
RC=/tmp/etd-src
echo "=== kbuild-touch: dokunmatik moduller ON-derleniyor (VM tarafi) ==="

[ -d "$SHARE" ] && [ -f "$SHARE/build-0xOS.sh" ] || { echo "HATA: paylasim erisilemiyor"; exit 1; }

# --- 1) insaat araclari + GUNCEL stock headers (ISO'nun pacstrap'i ile ayni repodan):
# ISO'nun stock cekirdegi build saatindeki repo-current linux'tur; headers'i o saatte
# kurarak vermagic birebir eslesmesini garanti ederiz.
pacman -Sy --needed --noconfirm base-devel git linux-headers || { echo "HATA: insaat araclari kurulamadi (pacman lock?)"; exit 1; }
KVSTOCK=$(pacman -Q linux-headers | awk '{print $2}' | sed 's/\.arch1/-arch1/')
if [ -z "$KVSTOCK" ] || [ ! -d "/usr/lib/modules/$KVSTOCK" ]; then
  echo "HATA: stock modules dizini yok: $KVSTOCK"; exit 1
fi
ls "/usr/lib/modules/$KVSTOCK/build/Makefile" >/dev/null 2>&1 || { echo "HATA: $KVSTOCK build agaci yok (Makefile)"; exit 1; }
echo "kbuild-touch: stock hedef cekirdek: $KVSTOCK"

# --- 2) 0xOS cekirdegi (linux-0xos): repo/kernel'daki kendi headers paketini ac,
# /usr/lib/modules/7.2.9-1/build agacini hazir et (eski chroot ilacinin ayni hareketi).
KP=
if [ -f "$SHARE/repo/kernel/0xos-kernel.db.tar.gz" ] && ls "$SHARE"/repo/kernel/linux-0xos-[0-9]* >/dev/null 2>&1; then
  KP="$SHARE/repo/kernel"
elif ls "$SHARE"/repo/out/linux-0xos-[0-9]* >/dev/null 2>&1; then
  KP="$SHARE/repo/out"
fi
KVELEM=
if [ -n "$KP" ]; then
  HP=$(ls "$KP"/linux-0xos-headers-*.pkg.tar.zst 2>/dev/null | head -1) || true
  if [ -n "$HP" ]; then
    # KRITIK (v28-fix): modul dizini adini pkg DOSYA ADINDAN turetmeyiz!
    # pkg = linux-0xos-7.2.9-1 ama modul dizini EXTRAVERSION'dan gelir:
    # /usr/lib/modules/7.2.9-0xOS (kanit: 0xos-kernel.files metadata).
    # Dogru hedef: acilim sonrasi YENI gorunen + build/Makefile iceren dizin.
    BEFORE=$(ls /usr/lib/modules 2>/dev/null || true)
    bsdtar -xf "$HP" -C / || { echo "HATA: headers paketi acilamadi: $HP"; exit 1; }
    mkdir -p /usr/lib/modules
    while IFS= read -r dk; do
      [ -n "$dk" ] || continue
      [ "$dk" = "$KVSTOCK" ] && continue
      echo "$BEFORE" | grep -qx "$dk" && continue
      if [ -f "/usr/lib/modules/$dk/build/Makefile" ]; then KVELEM="$dk"; break; fi
    done < <(ls /usr/lib/modules 2>/dev/null)
    if [ -z "$KVELEM" ]; then
      # onceki calismadan kalmis olabilir (yeni dizin cikmadi): Makefile'lu
      # herhangi bir non-stock dizin kullanilir
      while IFS= read -r dk; do
        [ -n "$dk" ] || continue
        [ "$dk" = "$KVSTOCK" ] && continue
        if [ -f "/usr/lib/modules/$dk/build/Makefile" ]; then KVELEM="$dk"; break; fi
      done < <(ls /usr/lib/modules 2>/dev/null)
    fi
    [ -n "$KVELEM" ] || { echo "HATA: headers paketinin build agacina ulasilamadi"; exit 1; }
    ls "/usr/lib/modules/$KVELEM/build/Makefile" >/dev/null 2>&1 || { echo "HATA: $KVELEM build agaci yok (headers paketi yetersiz)"; exit 1; }
    # v28-fix: custom headers pkg'de tools/objtool YOK (0xos-kernel.files
    # metadata kaniti: 823 scripts dosyasi ama tools/objtool bos). objtool bir
    # HOST binary'sidir; stock headers'taki derlenmis binary kullanilir
    # (patch-level surum farki modul derlemesini etkilemez).
    OT="/usr/lib/modules/$KVELEM/build/tools/objtool/objtool"
    ST="/usr/lib/modules/$KVSTOCK/build/tools/objtool/objtool"
    if [ ! -x "$OT" ] && [ -x "$ST" ]; then
      mkdir -p "/usr/lib/modules/$KVELEM/build/tools/objtool"
      cp -f "$ST" "$OT"
      echo "kbuild-touch: UYARI: objtool stock headers'tan kopyalandi ($KVSTOCK)"
    fi
    [ -x "$OT" ] || { echo "HATA: objtool ikilisi bulunamadi: $OT (stock headers kontrol: $ST)"; exit 1; }
    echo "kbuild-touch: 0xOS hedef cekirdek: $KVELEM (pkg: $(basename "$HP"))"
  else
    echo "HATA: [0xos-kernel] deposu var ama linux-0xos-headers paketi yok ($KP)"; exit 1
  fi
else
  echo "kbuild-touch: ozel cekirdek yok, yalniz stock $KVSTOCK icin derlenecek"
fi

# --- 3) kaynak: resmi ETAP deposu, pinli commit (v27'dekiyle ayni) ---
rm -rf "$RC"
git clone --quiet https://github.com/pardus/eta-touchdrv.git "$RC" || { echo "HATA: git clone basarisiz (VM interneti?)"; exit 1; }
( cd "$RC" && git checkout --quiet "$PIN" ) || echo "UYARI: pin bulunamadi, main kullaniliyor"
[ -f "$RC/touch2/kernelSrc/Makefile" ] || { echo "HATA: touch2/kernelSrc yok"; exit 1; }
[ -f "$RC/touch4/kernel/Makefile" ] || { echo "HATA: touch4/kernel yok"; exit 1; }

# --- 4) touch-kit'i hazirla (once temizle) ---

rm -rf "$SHARE/touch-kit"
mkdir -p "$SHARE/touch-kit/ko" "$SHARE/touch-kit/bin" "$SHARE/touch-kit/src"
# build-0xOS.sh'nin .ko'yu IGDECE modul dizinine tasimasi icin GERCEK cekirdek
# dizini adi (pkg dosya adiyla karisir: 7.2.9-1 != 7.2.9-0xOS)
[ -n "$KVELEM" ] && echo "$KVELEM" > "$SHARE/touch-kit/ko-target"
for F in touch2/opticServer/OpticalService touch4/otdServer/OtdTouchServer.x86_64 \
         touch2/calibrationTools/calibrationTools touch4/calibration/OtdCalibrationTool \
         touchdrv_launcher; do
  if [ ! -f "$RC/$F" ]; then
    echo "HATA: kaynak dosya eksik: $RC/$F (reposu beklendigi gibi degil, pin degismis?)"; exit 1
  fi
  install -m744 "$RC/$F" "$SHARE/touch-kit/bin/$(basename "$F")"
done
cp -r "$RC/touch2" "$RC/touch4" "$SHARE/touch-kit/src/" || { echo "HATA: kaynak agaci kopyalanamadi"; exit 1; }
cp -f "$RC/debian/eta-touchdrv.udev" "$SHARE/touch-kit/60-eta-touchdrv.rules" || { echo "HATA: udev kural paketi yok"; exit 1; }
cp -f "$RC/debian/eta-touchdrv@.service" "$SHARE/touch-kit/eta-touchdrv@.service" || { echo "HATA: systemd sablonu yok"; exit 1; }
# urun kimliginden bagimsiz tetikleme: herhangi bir 2621/6615 cihaz servisi baslatir
# (gercek tahtada 2621:4501 gorduk; vendor-genis kurallar kesin tetikler, vurgu zararsiz)
cat >> "$SHARE/touch-kit/60-eta-touchdrv.rules" <<'EOF'

# 0xOS: uretici-genis tetikleme (urun kimligi 2621:4501 gibi farkli olsa da servis
# garantili baslar; ayni vendor'a ait ozel kurallarla cakisnca zararsizdir)
ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="2621", TAG+="systemd", ENV{SYSTEMD_WANTS}+="eta-touchdrv@otd.service"
ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="6615", TAG+="systemd", ENV{SYSTEMD_WANTS}+="eta-touchdrv@optical.service"
EOF

# --- 5) her hedef cekirdek icin optical + otd DERLE ---
compile_for() { # $1=kernel-versiyonu
  K="$1"; OKO=0; OKT=0
  make -C "$RC/touch2/kernelSrc" clean >/dev/null 2>&1 || true
  make -C "$RC/touch4/kernel" clean >/dev/null 2>&1 || true
  echo "kbuild-touch: $K -> OpticalDrv (touch2)"
  if make -C "$RC/touch2/kernelSrc" KVER="$K" && [ -f "$RC/touch2/kernelSrc/OpticalDrv.ko" ]; then OKO=1; fi
  echo "kbuild-touch: $K -> OtdDrv (touch4)"
  if make -C "$RC/touch4/kernel" KVER="$K" && [ -f "$RC/touch4/kernel/OtdDrv.ko" ]; then OKT=1; fi
  if [ "$OKO" = "1" ] && [ "$OKT" = "1" ]; then
    mkdir -p "$SHARE/touch-kit/ko/$K"
    cp -f "$RC/touch2/kernelSrc/OpticalDrv.ko" "$SHARE/touch-kit/ko/$K/OpticalDrv.ko"
    cp -f "$RC/touch4/kernel/OtdDrv.ko" "$SHARE/touch-kit/ko/$K/OtdDrv.ko"
    echo "kbuild-touch: $K tamam (iki modul de derlendi)"
  else
    echo "HATA: $K icin dokunmatik modul derlenemedi (OpticalDrv=$OKO OtdDrv=$OKT)"
    if [ "$OKO" != "1" ]; then
      echo "--- touch2 (OpticalDrv) make ciktisi son 25 satir:"
      make -C "$RC/touch2/kernelSrc" KVER="$K" 2>&1 | tail -25 || true
    fi
    if [ "$OKT" != "1" ]; then
      echo "--- touch4 (OtdDrv) make ciktisi son 25 satir:"
      make -C "$RC/touch4/kernel" KVER="$K" 2>&1 | tail -25 || true
    fi
    exit 1
  fi
}
compile_for "$KVSTOCK"
if [ -n "$KVELEM" ]; then compile_for "$KVELEM"; fi

# --- 6) final kontrol: kit bilesenleri + ko'lar ---
echo "kbuild-touch: son kontrol..."
MISS=0
for K in "$KVSTOCK" "$KVELEM"; do
  [ -n "$K" ] || continue
  for M in OpticalDrv OtdDrv; do
    if [ ! -f "$SHARE/touch-kit/ko/$K/$M.ko" ]; then echo "HATA: ko/$K/$M.ko yok"; MISS=1; fi
  done
done
for F in OpticalService OtdTouchServer.x86_64 touchdrv_launcher; do
  if [ ! -s "$SHARE/touch-kit/bin/$F" ]; then echo "HATA: kit/bin/$F yok"; MISS=1; fi
done
[ -f "$SHARE/touch-kit/60-eta-touchdrv.rules" ] || MISS=1
[ -f "$SHARE/touch-kit/eta-touchdrv@.service" ] || MISS=1
if [ -n "$KVELEM" ]; then
  [ -s "$SHARE/touch-kit/ko-target" ] || { echo "HATA: ko-target marker yok"; MISS=1; }
fi
if [ "$MISS" != "0" ]; then exit 1; fi
echo "kbuild-touch: TAMAM -> $SHARE/touch-kit"
echo "kbuild-touch: icerik:"; find "$SHARE/touch-kit" -maxdepth 2 -type f | sort
