#!/usr/bin/env bash
# 0xOS: mkarchiso pacstrap SONRASI chroot adimi (v28).
# Burada yapilan her sey ISO'nun icindeki sistemde KALICIDIR.
# Pacstrap bittikten sonra calistigi icin paket dosyalarini ezmek
# "exists in filesystem" cakismasi YARATMAZ (v23'te bu yuzden yapilamadi).
set -u
echo "[0xos-chroot] ozel ayarlar (v28) basliyor..."

# --- 0) Kimlik (v28): "Authenticate" ekranindaki "Arch Linux" yazisini bitir --
# polkit/oturum bastligi /etc/os-release PRETTY_NAME'den okur. Profil dosyasi
# pacstrandan kalanlarla eziyet olmasin diye BURADA garantili yazilir:
# NAME="0xOS" yoksa dosya sifirdan 0xOS v28 olur; PRETTY_NAME hep v28'e sabitlenir.
if [ -f /etc/os-release ] && ! grep -q 'NAME="0xOS"' /etc/os-release 2>/dev/null; then
  cat > /etc/os-release <<'EOF0'
NAME="0xOS"
PRETTY_NAME="0xOS v28"
ID=0xos
ID_LIKE=arch
BUILD_ID="2026.10"
ANSI_COLOR="0;31"
HOME_URL="https://0xos.local/"
LOGO=0xos
EOF0
  echo "[0xos-chroot] os-release 0xOS v28 olarak yenilendi"
else
  sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="0xOS v28"/' /etc/os-release 2>/dev/null || true
fi
cp -f /etc/os-release /usr/lib/os-release 2>/dev/null || true
# appfilter calistirilabilir + canli polkit kurallari (exec/paylasim biti koruması)
chmod 755 /usr/local/bin/0x-de-appfilter 2>/dev/null || true
chmod 644 /etc/polkit-1/rules.d/00-0xos-live.rules 2>/dev/null || true

# --- 1) DING Turkce: eksik cevirileri yamala, sistem ding.mo'suna isle -------
# v27'den beri: yamalama chroot ICINDE saf Python ile yapilir (ding-mo-patch.py).
# gettext araci, pacman indirmesi ve ag GEREKMEZ. Paketin kurdugu orijinal
# ding.mo baz alinir; eksik dizeler EKLENIR, mevcut ceviriler korunur.
DING_SYS=/usr/share/locale/tr/LC_MESSAGES/ding.mo
DING_PAT=/usr/share/0xOS/ding-mo-patch.py
if [ -f "$DING_PAT" ] && [ -f "$DING_SYS" ] && command -v python3 >/dev/null 2>&1; then
  if python3 "$DING_PAT" "$DING_SYS" /usr/share/0xOS/ding-tr.mo; then
    if cp -f /usr/share/0xOS/ding-tr.mo "$DING_SYS"; then
      echo "[0xos-chroot] ding.mo yamalandi (masaustu menusu tam Turkce)"
    else
      echo "[0xos-chroot] UYARI: ding.mo sisteme yazilamadi"
    fi
  else
    echo "[0xos-chroot] UYARI: ding.mo yamalama basarisiz"
  fi
else
  echo "[0xos-chroot] UYARI: ding.mo yamalama atlandi (kaynak dosya/arac eksik)"
fi

# --- 2) Dokunmatik (v28): derleme chroot'ta YOK. kbuild-touch.sh VM tarafinda
# on-derledi; build-0xOS.sh touch-kit'i profile yerlestirdi. Burada yalniz
# kurulum + SON KONTROL var: eksik tek .ko burada da build'i dusurur.
# Vestel sunuculari (OpticalService/OtdTouchServer.x86_64) + udev kurali +
# systemd sablonu ISO'dan gelir (ag erisimi GEREKMEZ). ONEMLI: modul tek
# basina yetmez; koordinatlar userspace daemon tarafindan ioctl ile enjekte
# edilir; udev kurali cihaz takilinca eta-touchdrv@optical/otd.service'i
# baslatir (uretici-genis 2621/6615 kurallari dahil: 2621:4501 gibi
# urun kimlikleri kesin tetiklenir).
KIT=/usr/share/0xOS/faz1-touch
if [ ! -d "$KIT/bin" ] || [ ! -f "$KIT/bin/OtdTouchServer.x86_64" ] || [ ! -f "$KIT/60-eta-touchdrv.rules" ]; then
  echo "[0xos-chroot] HATA: dokunmatik kit eksik ($KIT) - touch-kit stagelenmemis"
  exit 1
fi
install -m744 "$KIT/bin/OpticalService" /usr/bin/OpticalService
install -m744 "$KIT/bin/OtdTouchServer.x86_64" /usr/bin/OtdTouchServer.x86_64
install -m744 "$KIT/bin/calibrationTools" /usr/bin/calibrationTools 2>/dev/null || true
install -m744 "$KIT/bin/OtdCalibrationTool" /usr/bin/OtdCalibrationTool 2>/dev/null || true
install -m744 "$KIT/bin/touchdrv_launcher" /usr/bin/touchdrv_launcher
install -Dm644 "$KIT/60-eta-touchdrv.rules" /etc/udev/rules.d/60-eta-touchdrv.rules
install -Dm644 "$KIT/eta-touchdrv@.service" /etc/systemd/system/eta-touchdrv@.service
printf 'OpticalDrv\nOtdDrv\n' > /etc/modules-load.d/eta-touchdrv.conf
echo "[0xos-chroot] dokunmatik kit kuruldu (sunucular + udev + systemd)"
# modul dogrulama: ISO'daki HER cekirdek icin extra/*.ko olmali; eksik tek
# modul burada da build'i dusurur (sessiz modulsuz ISO imkansiz).
for kv in /usr/lib/modules/*; do
  [ -d "$kv" ] || continue
  [ -f "$kv/modules.alias" ] || continue
  K=$(basename "$kv")
  for M in OpticalDrv OtdDrv; do
    if [ ! -f "$kv/extra/$M.ko" ]; then
      echo "[0xos-chroot] HATA: $K icin extra/$M.ko yok - build IPTAL"
      exit 1
    fi
  done
  depmod -a "$K" 2>/dev/null || true
  echo "[0xos-chroot] $K: OpticalDrv + OtdDrv yerinde, depmod guncellendi"
done

# --- 3) (v28) temizlik: chroot'ta insaat araclari/basliklar kurulmuyor -------
# Onceki v27 akisi chroot'ta linux-headers + base-devel kurup temizliyordu;
# derleme VM tarafina tasindigindan bu adim tamamen kaldi. Her sey kit
# dosyalarindan kurulur; son kontrol yukarida yapilir.

# --- 3.5) GORUNUM WOW (v28.1) -------------------------------------------------
# a) Plymouth acilis animasyonu: spinner temasindan 0xos varyanti uret; filigran
#    0xOS logoyla degistirilir; varsayilan tema /etc/plymouth/plymouthd.conf
PYT=/usr/share/plymouth/themes/0xos
if [ -d /usr/share/plymouth/themes/spinner ] && [ -f /usr/share/0xOS/logo.png ]; then
  rm -rf "$PYT"
  cp -a /usr/share/plymouth/themes/spinner "$PYT"
  cp -f /usr/share/0xOS/logo.png "$PYT/watermark.png"
  mv "$PYT/spinner.plymouth" "$PYT/0xos.plymouth" 2>/dev/null || true
  mkdir -p /etc/plymouth
  if [ -f /etc/plymouth/plymouthd.conf ]; then
    sed -i 's/^Theme=.*/Theme=0xos/' /etc/plymouth/plymouthd.conf
  else
    printf '[Daemon]\nTheme=0xos\n' > /etc/plymouth/plymouthd.conf
  fi
  echo "[0xos-chroot] plymouth 0xos teması hazır (logo filigran)"
else
  echo "[0xos-chroot] UYARI: plymouth/spinner teması veya logo yok — acilis animasyonu atlandi"
fi
# b) fastfetch karsilama: terminal acilir acmaz 0xOS kimligi (skel + root)
FF="/etc/fastfetch/0xos.ascii"
if [ -f "$FF" ]; then
  mkdir -p /etc/skel/.config/fastfetch /root/.config/fastfetch
  cat > /etc/skel/.config/fastfetch/config.jsonc <<'FFF'
{ "logo": { "type": "file-ansi", "source": "/etc/fastfetch/0xos.ascii" } }
FFF
  cp -f /etc/skel/.config/fastfetch/config.jsonc /root/.config/fastfetch/
  for rc in /etc/skel/.bashrc /root/.bashrc; do
    [ -f "$rc" ] || : > "$rc"
    grep -q '^# 0xOS karsilama' "$rc" || printf '\n# 0xOS karsilama\n[[ $- == *i* ]] && command -v fastfetch >/dev/null 2>&1 && fastfetch\n' >> "$rc"
  done
  echo "[0xos-chroot] fastfetch karsilama (skel+root) hazir"
fi

# --- 4) ozet -----------------------------------------------------------------
echo "[0xos-chroot] dokunmatik moduller (kerneller):"
ls -l /usr/lib/modules/*/extra/OpticalDrv.ko /usr/lib/modules/*/extra/OtdDrv.ko 2>/dev/null || echo "[0xos-chroot] HICBIR cekirdek icin derlenemedi!"
echo "[0xos-chroot] dokunmatik bilesenler:"
ls -l /usr/bin/OpticalService /usr/bin/OtdTouchServer.x86_64 /usr/bin/touchdrv_launcher /etc/udev/rules.d/60-eta-touchdrv.rules /etc/systemd/system/eta-touchdrv@.service 2>/dev/null || echo "[0xos-chroot] UYARI: bazi bilesenler eksik"
if [ -f /usr/share/locale/tr/LC_MESSAGES/ding.mo ]; then
  echo "[0xos-chroot] ding.mo yerinde: $(stat -c%s /usr/share/locale/tr/LC_MESSAGES/ding.mo) bayt"
fi
echo "[0xos-chroot] bitti."
exit 0
