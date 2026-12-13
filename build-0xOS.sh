#!/usr/bin/env bash
set -e
# git asla kullanici adi sormasin (olmayan repo = hizli hata, takilma yok)
export GIT_TERMINAL_PROMPT=0
U=${SUDO_USER:-builder}
H=/home/$U
AI_SRC=$H/0xOS
echo "=== 0xOS v28 tek-tus build (GNOME + alt dock + dokunmatik + gomulu DE'ler) ==="
for i in 1 2 3 4 5 6; do
  # saglikli baglanti varsa DOKUNMA; bozuksa once temizle (vboxsf'i gizlice
  # ust uste mount etmek EACCES yapar - 2026-10-18 dersi)
  if ls /media/sf_0xOS/profiledef.sh >/dev/null 2>&1; then break; fi
  mkdir -p /media/sf_0xOS 2>/dev/null || true
  while umount /media/sf_0xOS 2>/dev/null; do :; done
  mount -t vboxsf 0xOS /media/sf_0xOS 2>/dev/null || true
  if ls /media/sf_0xOS/profiledef.sh >/dev/null 2>&1; then break; fi
  echo "[build] paylasim bekleniyor ($i/6)..."
  sleep 10
done
ls /media/sf_0xOS/profiledef.sh || { echo "[build] HATA: paylasim erisilemiyor (vboxsf EACCES?). VM'i yeniden baslatip tekrar dene."; exit 1; }
for i in 1 2 3; do
  rm -rf $H/0xOS-tmp; mkdir -p $H/0xOS-tmp/repo
  if cp -r /media/sf_0xOS/airootfs /media/sf_0xOS/apps /media/sf_0xOS/assets /media/sf_0xOS/installer /media/sf_0xOS/packages /media/sf_0xOS/src $H/0xOS-tmp/ 2>/dev/null; then
    # repo/kernel (2.4GB) kopyalanmaz: ISO pacman.conf ile SF'teki repo/kernel'e dogrudan baglanir
    for d in /media/sf_0xOS/repo/*/; do b=$(basename "$d"); if [ "$b" != kernel ]; then cp -r "$d" $H/0xOS-tmp/repo/ 2>/dev/null || true; fi; done
    cp /media/sf_0xOS/repo/*.* $H/0xOS-tmp/repo/ 2>/dev/null || true
    cp /media/sf_0xOS/*.sh /media/sf_0xOS/*.md /media/sf_0xOS/profiledef.sh /media/sf_0xOS/packages.x86_64 $H/0xOS-tmp/ 2>/dev/null || true
    if [ -f $H/0xOS-tmp/profiledef.sh ] && [ -f $H/0xOS-tmp/airootfs/usr/local/bin/0x-kurulum ]; then break; fi
  fi
  echo "[build] kopya eksik, tekrar ($i/3)..."
  sleep 5
done
[ -f $H/0xOS-tmp/profiledef.sh ] || { echo "[build] HATA: kaynak kopyalanamadi"; exit 1; }
rm -rf $H/0xOS
mv $H/0xOS-tmp $H/0xOS
ls $H/0xOS/profiledef.sh
rm -f $H/0xOS/*.iso $H/0xOS-tmp/*.iso 2>/dev/null || true; chown -R $U:$U $H/0xOS
free -h
# yetim kilit: calisan pacman yoksa temizle (manuel trio gov15 nobetini tasimaz)
if pgrep -x pacman >/dev/null 2>&1 || pgrep -x pacstrap >/dev/null 2>&1; then
  echo "[build] pacman/pacstrap calisiyor, kilide dokunmuyorum."
else
  rm -f /var/lib/pacman/db.lck 2>/dev/null || true
fi
pacman -Sy --needed --noconfirm archiso git base-devel glib2 openssl
rm -rf $H/0xprofile
cp -r /usr/share/archiso/configs/releng $H/0xprofile
P=$H/0xprofile
cp -r $AI_SRC/airootfs/. $P/airootfs/
mkdir -p $P/airootfs/etc/0xOS $P/airootfs/usr/share/0xOS
cp $AI_SRC/apps/catalog.json $P/airootfs/etc/0xOS/catalog.json
  echo "v28" > $P/airootfs/etc/0xOS/version
{
  echo "0xOS build $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "--- repo paketleri ---"
  ls /media/sf_0xOS/repo/out/*.pkg.tar.zst 2>/dev/null || echo "repo-yok"
} > $P/airootfs/etc/0xOS/build-info
cp $AI_SRC/assets/logo.png $P/airootfs/usr/share/0xOS/logo.png
cp $AI_SRC/assets/logo.png $P/airootfs/usr/share/0xOS/wallpaper.png
# GNOME arkaplanlari (0xOS logolu + doga)
mkdir -p $P/airootfs/usr/share/backgrounds/0xOS
cp $AI_SRC/assets/wall-dark.png $AI_SRC/assets/wall-blue.png $AI_SRC/assets/wall-black.png $AI_SRC/assets/wall-0xos.png $P/airootfs/usr/share/backgrounds/0xOS/
cp $AI_SRC/assets/wall-doga-orman.jpg $AI_SRC/assets/wall-doga-sahil.jpg $AI_SRC/assets/wall-doga-dag.jpg $P/airootfs/usr/share/backgrounds/0xOS/
cp $AI_SRC/assets/world-map.jpg $P/airootfs/usr/share/0xOS/world-map.jpg
cp $AI_SRC/assets/wall-0xos.png $P/airootfs/usr/share/0xOS/wallpaper.png
# paket listesi: releng + GNOME + 3 surum (repo dogrulamali)
cp /usr/share/archiso/configs/releng/packages.x86_64 $P/packages.x86_64
# releng'in -nox misafir paketi, iso.txt'teki tam virtualbox-guest-utils ile
# cakisir (ayni islemde kurulamaz); tam surum kalsin diye -nox satiri dusurulur
sed -i '/^virtualbox-guest-utils-nox$/d' $P/packages.x86_64
cat $AI_SRC/packages/gnome.txt >> $P/packages.x86_64
# --- v28.1 GORUNUM WOW: acilis animasyonu (plymouth), karsilama (fastfetch),
# RAM akiciligi (zram-generator: 4-8GB RAM kartlarda sisirme kaynagi acilim)
for POLPK in plymouth fastfetch zram-generator; do
  if pacman -Si "$POLPK" >/dev/null 2>&1; then
    echo "$POLPK" >> $P/packages.x86_64
  else
    echo "[build] HATA: $POLPK repoda yok — gorunum WOW eksik kalirdi. Build iptal."
    exit 1
  fi
done
# yalnizca iso.txt gomulur; surum setleri wizard/firstboot ile istek-uzerine gelir
ADDED=0; ATLANAN=0; ATLANANLAR=""
for L in iso; do
  while read -r PKG; do
    case "$PKG" in ""|\#*) continue;; esac
    if pacman -Si "$PKG" >/dev/null 2>&1 || pacman -Sg "$PKG" >/dev/null 2>&1; then
      echo "$PKG" >> $P/packages.x86_64
      ADDED=$((ADDED+1))
    else
      echo "[build] UYARI: $PKG repoda yok, atlandi ($L)"
      ATLANAN=$((ATLANAN+1)); ATLANANLAR="$ATLANANLAR $PKG"
    fi
  done < $AI_SRC/packages/$L.txt
done
echo "[build] paket ozeti: eklenen=$ADDED atlanan=$ATLANAN"
sed -i "s/\r//g" $P/packages.x86_64

# --- GNOME eklentileri: taskbar + baslat menusu + masaustu ikonlari ---
EXTDIR=$P/airootfs/usr/share/gnome-shell/extensions
mkdir -p $EXTDIR
get_uuid(){ grep -o '"uuid"[[:space:]]*:[[:space:]]*"[^"]*"' "$1/metadata.json" | head -1 | sed 's/.*"\([^"]*\)"$/\1/'; }
grab_ext(){
  # $1=pacman paketi $2=git url $3=/tmp dizini $4=etiket
  PKG="$1"; URL="$2"; TMP="$3"; TAG="$4"
  if pacman -Si "$PKG" >/dev/null 2>&1; then
    echo "$PKG" >> $P/packages.x86_64
    echo "[build] $TAG repodan"
  else
    echo "[build] $TAG repoda yok, github'dan"
    rm -rf "$TMP"
    git clone --depth 1 "$URL" "$TMP" || true
    if [ -f "$TMP/metadata.json" ]; then
      UUID=$(get_uuid "$TMP")
      mkdir -p "$EXTDIR/$UUID"
      cp -r "$TMP"/. "$EXTDIR/$UUID/"
      glib-compile-schemas "$EXTDIR/$UUID/schemas" 2>/dev/null || true
      echo "[build] $TAG kuruldu: $UUID"
    else
      echo "[build] UYARI: $TAG indirilemedi"
    fi
  fi
}
grab_ext "gnome-shell-extension-dash-to-panel" "https://github.com/home-sweet-gnome/dash-to-panel.git" "/tmp/dtp" "dash-to-panel(taskbar)"
grab_ext "gnome-shell-extension-desktop-icons-ng" "https://github.com/Ravenholm777/desktop-icons-ng.git" "/tmp/ding" "desktop-icons-ng"
grab_ext "gnome-shell-extension-arcmenu" "https://github.com/arcmenu/ArcMenu.git" "/tmp/arc" "arcmenu(win10 menu)"
sort -u -o $P/packages.x86_64 $P/packages.x86_64

# --- v28.1 acilis animasyonu: mkinitcpio plymouth hook + sessiz splash boot ---
# Plymounth hook'unu initramfs'e basabilmesi icin builder'a da plymouth
# kurulmus olmalidir; kurulum basarisizsa UYARI basar, boot yine duzgun surer.
if ! grep -q 'plymouth' $P/mkinitcpio.conf 2>/dev/null; then
  sed -i -E 's/^HOOKS=\((.*)\)/HOOKS=(\1 plymouth)/' $P/mkinitcpio.conf \
    && echo "[build] mkinitcpio: plymouth hook eklendi"
fi
if ! pacman -S --noconfirm --needed plymouth >/dev/null 2>&1; then
  echo "[build] UYARI: builder'a plymouth kurulamadi — acilis animasyonu essiz, boot normal"
fi
GCFG=$P/grub/grub.cfg
if [ -f "$GCFG" ] && ! grep -q 'splash' "$GCFG"; then
  sed -i '/^[[:space:]]*linux[[:space:]]/s/$/ quiet splash vt.global_cursor_default=0/' "$GCFG"
  echo "[build] grub: quiet splash boot parametleri eklendi"
fi

# DING Turkce: v27'de yamalama chroot ICINDE (customize_airootfs.sh) saf Python
# ile yapilir - gettext araci, pacman indirmesi ve ag GEREKMEZ. Build tarafinda
# ek adim yoktur; AI_SRC/installer/ding-tr-fix.py artik kullanilmaz (arşiv).

# Fatih Kalem (etkilesimli tahta kalemi, Python+GTK3): build aninda sabit surumden
# alinir, depoya gomulmez (egitim amacli kullanim; kaynak: YahyaSvm/Fatih-Kalem-Source).
FK_TAG="v2.1.1"
FK_SRC=/tmp/fkalem-src
FK_OK=0
rm -rf "$FK_SRC"
if git clone --depth 1 --branch "$FK_TAG" https://github.com/YahyaSvm/Fatih-Kalem-Source.git "$FK_SRC" 2>/dev/null; then FK_OK=1
elif git clone --depth 1 https://github.com/YahyaSvm/Fatih-Kalem-Source.git "$FK_SRC" 2>/dev/null; then FK_OK=1; echo "[build] UYARI: Fatih Kalem $FK_TAG yok, main kullanildi"; fi
if [ "$FK_OK" -eq 1 ] && [ -f "$FK_SRC/linux/fatihkalem/app.py" ]; then
  FK_DST=$P/airootfs/usr/share/fatih-kalem
  mkdir -p "$FK_DST/fatihkalem" "$FK_DST/images" "$P/airootfs/usr/bin" "$P/airootfs/usr/share/applications"
  cp "$FK_SRC/linux/fatihkalem/"*.py "$FK_DST/fatihkalem/"
  cp "$FK_SRC/linux/data/images/"*.png "$FK_DST/images/" 2>/dev/null || true
  cp "$FK_SRC/linux/bin/fatih-kalem" "$P/airootfs/usr/bin/fatih-kalem"
  chmod 755 "$P/airootfs/usr/bin/fatih-kalem"
  cp "$FK_SRC/linux/data/fatih-kalem.desktop" "$P/airootfs/usr/share/applications/fatih-kalem.desktop"
  for s in 16 24 32 48 256; do
    if [ -f "$FK_SRC/linux/data/icons/$s.png" ]; then
      mkdir -p "$P/airootfs/usr/share/icons/hicolor/${s}x${s}/apps"
      cp "$FK_SRC/linux/data/icons/$s.png" "$P/airootfs/usr/share/icons/hicolor/${s}x${s}/apps/fatih-kalem.png"
    fi
  done
  if PYTHONPATH="$FK_DST" python3 -c "import fatihkalem" 2>/tmp/fkalem-import.log; then
    echo "[build] Fatih Kalem gomuldu"
  else
    echo "[build] UYARI: fatihkalem import basarisiz"; tail -3 /tmp/fkalem-import.log 2>/dev/null || true
  fi
else
  echo "[build] UYARI: Fatih Kalem alinamadi (ag?), kalem ozelligi atlandi"
fi

# MEB okul agi sertifikasi (FATIH TLS denetimi): derleme aninda MEB sitesinden
# alinir, PEM'e cevrilip capalara konur. Okulda HTTPS calismasi buna baglidir.
MEB_OK=0
if curl -sSL --max-time 60 -o /tmp/meb.cer https://sertifika.meb.gov.tr/MEB_SERTIFIKASI.cer 2>/dev/null || wget -q -T 60 -O /tmp/meb.cer https://sertifika.meb.gov.tr/MEB_SERTIFIKASI.cer 2>/dev/null; then
  [ -s /tmp/meb.cer ] && MEB_OK=1 || true
fi
if [ "$MEB_OK" -eq 1 ]; then
  mkdir -p "$P/airootfs/etc/ca-certificates/trust-source/anchors"
  if openssl x509 -inform der -in /tmp/meb.cer -out "$P/airootfs/etc/ca-certificates/trust-source/anchors/meb-kurum.crt" 2>/dev/null; then
    echo "[build] MEB sertifikasi gomuldu (DER->PEM)"
  elif head -c 27 /tmp/meb.cer 2>/dev/null | grep -q "BEGIN CERTIFICATE"; then
    cp /tmp/meb.cer "$P/airootfs/etc/ca-certificates/trust-source/anchors/meb-kurum.crt"
    echo "[build] MEB sertifikasi gomuldu (PEM)"
  else
    echo "[build] UYARI: MEB sertifikasi cevrilemedi"
  fi
else
  echo "[build] UYARI: MEB sertifikasi indirilemedi (ag?), okul HTTPS'i calismayabilir"
fi

# --- [0xos] deposu: SADECE gomulu depo olarak (eser dosyalari) ---
# KARAR: ISO icerigi repo paketlerine degil DOSYA KOPYALARINA dayanir (v12-14 modeli).
# Bayat paket tuzagi oldu; pacman kurulumu kaldirildi. Repo, canlida
# /usr/share/0xOS/repo altinda pacman -U / 0xpm icin durur.
OXOUT=/media/sf_0xOS/repo/out
if [ -f "$OXOUT/0xos.db.tar.gz" ]; then
  mkdir -p $P/airootfs/usr/share/0xOS/repo
  for j in 1 2 3; do
    if cp "$OXOUT"/*.pkg.tar.zst "$OXOUT"/*.tar.gz \
       $P/airootfs/usr/share/0xOS/repo/ 2>/dev/null; then break; fi
    echo "[build] repo eserleri eksik, tekrar ($j/3)..."; sleep 5
  done
  # v28.1-fix: 3 deneme sonrasinda bos/kismi depo sessizce ISO'ya girmesin;
  # file://usr/share/0xOS/repo bozuksa kurulu sistemde 0xpm/0xsec cokuyor.
  RPKT=$(ls $P/airootfs/usr/share/0xOS/repo/*.pkg.tar.zst 2>/dev/null | wc -l)
  if [ "${RPKT:-0}" -eq 0 ]; then
    echo "[build] HATA: gomulu [0xos] depo BOS (repo/out kopyalanamadi). Build iptal."
    echo "[build] Kontrol: host'ta repo/out/0xos.db.tar.gz + pkg'ler var mi? build-repo.sh gecildi mi?"
    exit 1
  fi
  echo "[build] [0xos] gomulu depo: /usr/share/0xOS/repo ($RPKT paket)"
else
  echo "[build] repo/out yok - gomulu depo atlandi (ISO yine dogru)"
fi

# --- live kullanici (sifre: 0xos, wheel: polkit/guc dugmesi icin sart) ---
mkdir -p $P/airootfs/etc
touch $P/airootfs/etc/passwd $P/airootfs/etc/group $P/airootfs/etc/shadow $P/airootfs/etc/gshadow
grep -q '^root:' $P/airootfs/etc/passwd 2>/dev/null || echo 'root:x:0:0::/root:/bin/bash' >> $P/airootfs/etc/passwd
grep -q '^root:' $P/airootfs/etc/group 2>/dev/null || echo 'root:x:0:' >> $P/airootfs/etc/group
grep -q '^wheel:' $P/airootfs/etc/group 2>/dev/null || echo 'wheel:x:10:' >> $P/airootfs/etc/group
grep -q '^root:' $P/airootfs/etc/shadow 2>/dev/null || echo 'root:*:19800:0:99999:7:::' >> $P/airootfs/etc/shadow
grep -q '^root:' $P/airootfs/etc/gshadow 2>/dev/null || echo 'root:!::' >> $P/airootfs/etc/gshadow
if ! grep -q '^live:' $P/airootfs/etc/passwd 2>/dev/null; then
  useradd -R $P/airootfs -m -U -G wheel -s /bin/bash live || echo "[build] UYARI: live kullanici olusturulamadi"
  echo "[build] live kullanici olusturuldu"
fi
pwconv -R $P/airootfs 2>/dev/null || true
echo 'live:0xos' | chpasswd -R $P/airootfs 2>/dev/null || echo "[build] UYARI: live sifresi ayarlanamadi"

# --- servisler: gdm (masaustu) + NetworkManager ---
A=$P/airootfs
mkdir -p $A/etc/systemd/system/graphical.target.wants $A/etc/systemd/system/multi-user.target.wants
ln -sfn /usr/lib/systemd/system/gdm.service $A/etc/systemd/system/display-manager.service
ln -sfn /usr/lib/systemd/system/gdm.service $A/etc/systemd/system/graphical.target.wants/display-manager.service
ln -sfn /usr/lib/systemd/system/NetworkManager.service $A/etc/systemd/system/multi-user.target.wants/NetworkManager.service
mkdir -p $A/etc/systemd/system/sysinit.target.wants
ln -sfn /usr/lib/systemd/system/systemd-timesyncd.service $A/etc/systemd/system/sysinit.target.wants/systemd-timesyncd.service
ln -sfn /usr/lib/systemd/system/systemd-oomd.service $A/etc/systemd/system/multi-user.target.wants/systemd-oomd.service
ln -sfn /usr/lib/systemd/system/0xos-firstboot.service $A/etc/systemd/system/graphical.target.wants/0xos-firstboot.service
# v28: masaustu secilince uygulama listesinin o D.E.ye gore degismesi
# (0x-de-appfilter: OnlyShowIn yazari; gdm'den ONCE kosmasi icin Before=gdm)
ln -sfn /usr/lib/systemd/system/0x-de-appfilter.service $A/etc/systemd/system/multi-user.target.wants/0x-de-appfilter.service
rm -f $A/etc/systemd/system/multi-user.target.wants/systemd-networkd.service
rm -f $A/etc/systemd/system/multi-user.target.wants/iwd.service

# --- kernel cmdline: eski donanimda hiz ---
# MITIG=off -> hiz (tahta/normal). Siber icin guvenlik: MITIG=on yapip build et.
# cow_spacesize=60%: canli sistem yazilabilir katmani (tmpfs) RAM'in %60'i olur;
# varsayilan 256M yetmediginden "Canli sistemde yer yok" ile kurulum yapilamiyordu.
MITIG=off
KCMD="mitigations=$MITIG nowatchdog threadirqs quiet cow_spacesize=60%"
for f in $P/syslinux/archiso_sys.cfg $P/syslinux/syslinux.cfg; do
  [ -f "$f" ] && sed -i "s/^\\(\\s*APPEND .*\\)\$/\\1 $KCMD/" "$f" || true
done
[ -f $P/grub/grub.cfg ] && sed -i "s/^\\(\\s*linux .*\\)\$/\\1 $KCMD/" $P/grub/grub.cfg || true
for f in $P/efiboot/loader/entries/*.conf; do
  [ -f "$f" ] && sed -i "s/^\\(options .*\\)\$/\\1 $KCMD/" "$f" || true
done
# boot menuleri: Arch Linux -> 0xOS (gorunen basliklar)
grep -rl 'Arch Linux' $P/syslinux/ $P/grub/ $P/efiboot/ 2>/dev/null | while read -r bf; do
  sed -i 's/Arch Linux/0xOS/g' "$bf" || true
done
# boot gorseli: vesamenu arka plani (Arch logosu yerine 0xOS logo + ad)
if [ -f $AI_SRC/assets/splash.png ] && [ -d $P/syslinux ]; then
  cp -f $AI_SRC/assets/splash.png $P/syslinux/splash.png && echo "[build] syslinux splash -> 0xOS"
fi
# boot hizi: yukleyici menuleri kisa (toplam ~5-8sn kazanir; menu tusu yine acar)
for f in $P/syslinux/*.cfg; do
  [ -f "$f" ] && sed -i 's/^TIMEOUT .*/TIMEOUT 30/' "$f" || true
done
[ -f $P/grub/grub.cfg ] && sed -i 's/^set timeout=.*/set timeout=2/' $P/grub/grub.cfg || true
[ -f $P/efiboot/loader/loader.conf ] && sed -i 's/^timeout .*/timeout 2/' $P/efiboot/loader/loader.conf || true
# modemsiz tahta/PC'de ModemManager beklemesi olmasin (hucre modem yoksa zararsiz)
ln -sfn /dev/null $A/etc/systemd/system/ModemManager.service 2>/dev/null || true
# ozel cekirdek: paketler repo/kernel'de ([0xos-kernel] DB, build-repo.sh kurar);
# yoksa repo/out'ta eski konum; hicbiri yoksa stock ile devam.
KP=
if ls /media/sf_0xOS/repo/kernel/linux-0xos-[0-9]*.pkg.tar.zst >/dev/null 2>&1 \
   && [ -f /media/sf_0xOS/repo/kernel/0xos-kernel.db.tar.gz ]; then
  KP=/media/sf_0xOS/repo/kernel
elif ls /media/sf_0xOS/repo/out/linux-0xos-[0-9]*.pkg.tar.zst >/dev/null 2>&1; then
  KP=/media/sf_0xOS/repo/out
fi
if [ -n "$KP" ]; then
  echo "[build] ozel cekirdek bulundu ($KP), ISO'ya kuruluyor..."
  # mkarchiso pacstrap'i bu repodan cekirdegi kurar (DB build-repo.sh'den gelir)
  # oncelik: [0xos-kernel] ONCE yazilir; ayni paket iki depoda varsa kernel repo kazanir
  if [ "$KP" = "/media/sf_0xOS/repo/kernel" ] && ! grep -q '^\[0xos-kernel\]' $P/pacman.conf; then
    printf '\n[0xos-kernel]\nSigLevel = Never\nServer = file://%s\n' "$KP" >> $P/pacman.conf
  fi
  # [0xos] yalniz DB hazirsa eklenir (bayat/bos depoyu pacman'e gostermeyiz)
  if [ -f /media/sf_0xOS/repo/out/0xos.db.tar.gz ] && ! grep -q '^\[0xos\]' $P/pacman.conf; then
    printf '\n[0xos]\nSigLevel = Never\nServer = file:///media/sf_0xOS/repo/out\n' >> $P/pacman.conf
  fi
  grep -qx 'linux-0xos' $P/packages.x86_64 || echo 'linux-0xos' >> $P/packages.x86_64
  echo "[build] linux-0xos paketi ISO'ya eklendi (stock default, 0xos ikinci girdi)"
  SL=$P/syslinux/archiso_sys.cfg
  if [ -f "$SL" ] && grep -Eq '^ *(KERNEL|LINUX) ' "$SL"; then
    awk 'BEGIN{n=0} /^LABEL /{n++; if(n>1) exit} n==1' "$SL" > /tmp/oxsl.blk
    cp /tmp/oxsl.blk /tmp/oxsl.new
    sed -i -e 's/^LABEL .*/LABEL oxos/' -e 's/^ *MENU LABEL .*/  MENU LABEL 0xOS (linux-0xos)/' \
           -e 's|vmlinuz-linux|vmlinuz-linux-0xos|' -e 's|initramfs-linux\.img|initramfs-linux-0xos.img|' /tmp/oxsl.new
    if grep -q 'linux-0xos' /tmp/oxsl.new; then
      cat /tmp/oxsl.new >> "$SL" && echo "[build] syslinux girdisi eklendi" || echo "[build] UYARI: syslinux girdisi atlandi"
    else
      echo "[build] UYARI: syslinux sablonu uymadi, atlandi"
    fi
  else
    echo "[build] UYARI: syslinux sablonu yok, atlandi"
  fi
  EB=$(ls $P/efiboot/loader/entries/*.conf 2>/dev/null | head -1)
  if [ -n "$EB" ]; then
    cp "$EB" /tmp/oxeb.conf
    sed -i -e 's/^title .*/title 0xOS (linux-0xos)/' -e 's|vmlinuz-linux|vmlinuz-linux-0xos|' \
           -e 's|initramfs-linux\.img|initramfs-linux-0xos.img|' /tmp/oxeb.conf
    if grep -q 'linux-0xos' /tmp/oxeb.conf; then
      cp /tmp/oxeb.conf "$P/efiboot/loader/entries/0xos.conf" && echo "[build] efiboot girdisi eklendi" || echo "[build] UYARI: efiboot girdisi atlandi"
    else
      echo "[build] UYARI: efiboot sablonu uymadi, atlandi"
    fi
  else
    echo "[build] UYARI: efiboot girdisi yok, atlandi"
  fi
  GR=$P/grub/grub.cfg
  if [ -f "$GR" ] && grep -q '^menuentry' "$GR"; then
    awk '/^menuentry/{n++; if(n>1) exit} n==1' "$GR" > /tmp/oxgr.blk
    cp /tmp/oxgr.blk /tmp/oxgr.new
    sed -i -e 's/^menuentry .*/menuentry "0xOS (linux-0xos)" {/' \
           -e 's|vmlinuz-linux |vmlinuz-linux-0xos |' -e 's|initramfs-linux\.img|initramfs-linux-0xos.img|' /tmp/oxgr.new
    if grep -q 'linux-0xos' /tmp/oxgr.new; then
      cat /tmp/oxgr.new >> "$GR" && echo "[build] grub girdisi eklendi" || echo "[build] UYARI: grub girdisi atlandi"
    else
      echo "[build] UYARI: grub sablonu uymadi, atlandi"
    fi
  else
    echo "[build] UYARI: grub sablonu yok, atlandi"
  fi
else
  echo "[build] ozel cekirdek yok, stock ile devam"
fi
# linux-0xos-headers profiline GOMULMEZ (v28): derleme chroot'tan cikarildi,
# moduller kbuild-touch.sh VM tarafinda on-derlenir (kurtarma build'den once
# calistirir); asagida touch-kit yerlesimi + dogru .ko kapisi var.
echo "[build] boot basliklari 0xOS oldu"

# CRLF + BOM temizligi - text dosyalar icin; binary'ler HARIC. v28 kritik:
# *.ko (moduller) ve */faz1-touch/* (Kit ELF'leri) sed'e sokulursa BOZULUR;
# ayni sekilde *.zst gomulu repo paketleri de bozulurdu - haric tutulurlu.
find $P/airootfs -type f ! -name '*.png' ! -name '*.jpg' ! -name '*.jpeg' ! -name '*.ico' ! -name '*.gif' ! -name '*.mo' ! -name '*.gz' ! -name '*.xz' ! -name '*.bz2' ! -name '*.zst' ! -name '*.ko' ! -path '*/faz1-touch/*' -print0 | xargs -0 -r env LC_ALL=C sed -i "s/\r//g; 1s/^\xef\xbb\xbf//"
echo "[build] CRLF temizligi bitti (binary/haric listesi korunur)"
# GDM giris ekrani veritabani (logo icin; olmazsa gri giris aynen durur)
command -v dconf >/dev/null 2>&1 || pacman -S --needed --noconfirm dconf 2>/dev/null || true
dconf compile $P/airootfs/etc/dconf/db/gdm $P/airootfs/etc/dconf/db/gdm.d 2>/dev/null || echo "[build] UYARI: gdm db derlenemedi"
cat > $P/profiledef.sh <<EOF2
iso_name="0xOS"
iso_label="0XOS_202610"
iso_publisher="0xOS"
iso_application="0xOS Live"
iso_version="2026.10.20"
install_dir="arch"
bootmodes=(bios.syslinux uefi.grub)
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
# zstd: xz'den buyuk ISO ama cok daha hizli acilis (eski CPU'da hissedilir)
airootfs_image_tool_options=(-comp zstd -b 1M)
# calistirilabilirlik mkarchiso tarafinda GARANTI edilir (squashfs +x korur,
# ama acik liste her kosulda dogru modu basar; hicbir 0x dosyasi 644 kalmaz)
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/sudoers.d/live"]="0:0:440"
  ["/etc/skel/Desktop/0xOS-Kur.desktop"]="0:0:755"
  ["/etc/skel/Desktop/Ayarlar.desktop"]="0:0:755"
  ["/etc/skel/Desktop/Bilgisayar.desktop"]="0:0:755"
  ["/usr/local/bin/0x-kurulum"]="0:0:755"
  ["/usr/local/bin/0xos-defaults"]="0:0:755"
  ["/usr/local/bin/0x-firstboot"]="0:0:755"
  ["/usr/local/bin/0xpm"]="0:0:755"
  ["/usr/local/bin/0xlive"]="0:0:755"
  ["/usr/local/bin/0xopsec"]="0:0:755"
  ["/usr/local/bin/0x-autotune"]="0:0:755"
  ["/usr/local/bin/0x-device-choose"]="0:0:755"
  ["/usr/local/bin/0xfind"]="0:0:755"
  ["/usr/local/bin/0xfind-wofi"]="0:0:755"
  ["/usr/local/bin/0x-install"]="0:0:755"
  ["/usr/local/bin/0x-setup"]="0:0:755"
  ["/usr/local/bin/0x-setup-gtk"]="0:0:755"
  ["/usr/local/bin/0x-settings"]="0:0:755"
  ["/usr/local/bin/0x-settings-hub"]="0:0:755"
  ["/usr/local/bin/0x-apps"]="0:0:755"
  ["/usr/local/bin/0xboard"]="0:0:755"
  ["/usr/local/bin/0xctl"]="0:0:755"
  ["/usr/local/bin/0xdesktop"]="0:0:755"
  ["/usr/local/bin/0xeba"]="0:0:755"
  ["/usr/local/bin/0xeokul"]="0:0:755"
  ["/usr/local/bin/0xpardus-box"]="0:0:755"
  ["/usr/local/bin/0x-vault"]="0:0:755"
  ["/usr/local/bin/0x-tor-route"]="0:0:755"
  ["/usr/local/bin/0x-netwatch"]="0:0:755"
  ["/usr/local/bin/0x-karart"]="0:0:755"
  ["/usr/local/bin/0x-tahta-panel"]="0:0:755"
  ["/usr/local/bin/0x-tahta-tani"]="0:0:755"
  ["/usr/local/bin/0x-disk-check"]="0:0:755"
  ["/usr/local/bin/0x-kalem"]="0:0:755"
  ["/usr/bin/fatih-kalem"]="0:0:755"
  ["/usr/local/bin/0x-ding-fix"]="0:0:755"
  ["/usr/share/0xOS/faz1-touch/0x-touch-kur"]="0:0:755"
  ["/usr/local/bin/0x-tema"]="0:0:755"
  ["/usr/local/bin/0x-masa"]="0:0:755"
  ["/usr/local/bin/0x-indir"]="0:0:755"
  ["/usr/local/bin/0x-ogretmen"]="0:0:755"
  ["/usr/local/bin/0x-sinav"]="0:0:755"
  ["/usr/local/bin/0x-misafir"]="0:0:755"
  ["/usr/local/bin/0x-secureboot"]="0:0:755"
  ["/etc/gshadow"]="0:0:400"
)
EOF2
chmod +x $P/airootfs/usr/local/bin/0x* 2>/dev/null || true
# mkarchiso, pacstrap SONRASI bunu chroot'ta calistirir (dokunmatik + ding.mo);
# Windows paylasiminda +x biti olmadigindan burada acikca veriyoruz
chmod 755 $P/airootfs/root/customize_airootfs.sh 2>/dev/null || true
# useradd -m skel'i /home/live'e 644 ile kopyalar; canlida ikonlar calismasi icin +x
find $P/airootfs/etc/skel/Desktop $P/airootfs/home -name '*.desktop' -exec chmod 755 {} + 2>/dev/null || true
chown -R $U:$U $P
rm -rf $H/0xwork
mkdir -p $H/0xwork
# multilib ac (wine 32-bit destegi icin sart) - builder + ISO profili
for PC in /etc/pacman.conf $P/pacman.conf; do
  [ -f "$PC" ] || continue
  if grep -q '^#\[multilib\]' "$PC"; then
    sed -i '/^#\[multilib\]/{s/^#//;n;s/^#//}' "$PC"
    echo "[build] multilib acildi: $PC"
  fi
done
# hizli ayna (reflector TR/DE); DisableDownloadTimeout kaldirildi:
# - pacman 7.x'te gecersiz + eski append [multilib] altina dusmus uyari veriyordu
# - v16 onsuz sorunsuz derlendi (kanit: gerekli degil)
reflector --country Turkey,Germany --protocol https --latest 30 --age 24 --sort rate --download-timeout 5 --connection-timeout 5 --save /etc/pacman.d/mirrorlist 2>/dev/null || true
# kotu hatlar icin: paralel indirme (tek takilan baglanti hepsini bekletmez)
for PC in /etc/pacman.conf $P/pacman.conf; do
  [ -f "$PC" ] || continue
  grep -q '^ParallelDownloads' "$PC" 2>/dev/null || sed -i '/^\[options\]/a ParallelDownloads = 8' "$PC" 2>/dev/null || true
done
sed -i '/^DisableDownloadTimeout$/d' /etc/pacman.conf $P/pacman.conf 2>/dev/null || true
pacman -Sy 2>&1 | tail -1
df -h / | tail -1
# --- dokunmatik kit yerlesimi (v28): kbuild-touch.sh on-derledi, burada DAGITIM + DOGRULAMA var ---
# Sessiz bosluk imkansiz: eksik tek .ko = build iptal (100% emin garantisi).
KT=/media/sf_0xOS/touch-kit
if [ ! -d "$KT/ko" ]; then
  echo "[build] HATA: touch-kit yok - kurtarma kbuild-touch.sh'yi calistirmadi. Build IPTAL."; exit 1
fi
TV=$(pacman -Si linux 2>/dev/null | awk '$1=="Version"{print $3}' | sed 's/\.arch1/-arch1/')
if [ -z "$TV" ]; then echo "[build] HATA: stock linux versiyonu tespit edilmedi"; exit 1; fi
KLIST=$TV
# (v28-fix) cekirdek dizin adini pkg DOSYA ADINDAN turetmek YANLIS oldugu
# icin (7.2.9-1 != gercek dizin 7.2.9-0xOS) kbuild-touch'nin YAZDIGI
# ko-target marker'i kullanilir: tek gercek kaynagi.
KV=
if [ -f "$KT/ko-target" ]; then
  KV=$(tr -d '\r\n ' < "$KT/ko-target" 2>/dev/null || true)
  if [ -n "$KV" ] && [ ! -d "$KT/ko/$KV" ]; then
    echo "[build] HATA: ko-target ($KV) ile touch-kit/ko dizini uyumsuz. Build IPTAL."; exit 1
  fi
elif [ -n "$KP" ]; then
  # ozel cekirdek ISO'ya kurulacak ama kbuild-touch onun modulunu derlemedi:
  # modulsuz custom boot sessizlikte imkansiz.
  echo "[build] HATA: linux-0xos paketi var ama touch-kit/ko-target yok (kbuild-touch'a gerekli). Build IPTAL."; exit 1
fi
for K in $KLIST $KV; do
  [ -n "$K" ] || continue
  for M in OpticalDrv OtdDrv; do
    if [ ! -f "$KT/ko/$K/$M.ko" ]; then
      echo "[build] HATA: touch-kit/ko/$K/$M.ko YOK (cekirdek $K modulu). Build IPTAL."
      exit 1
    fi
  done
done
# yerlesim 1/2: moduller -> ISO modul agaci (pacstrap ile ayni kok dizine)
for K in $KLIST $KV; do
  [ -n "$K" ] || continue
  mkdir -p $P/airootfs/usr/lib/modules/$K/extra
  cp -f "$KT/ko/$K/OpticalDrv.ko" "$KT/ko/$K/OtdDrv.ko" $P/airootfs/usr/lib/modules/$K/extra/
done
# yerlesim 2/2: kit (sunucular + kaynak agaci + kurallar + ko yedegi) -> kanit dosya seti
mkdir -p $P/airootfs/usr/share/0xOS/faz1-touch
cp -r "$KT/bin" "$KT/src" "$KT/ko" $P/airootfs/usr/share/0xOS/faz1-touch/ || { echo "[build] HATA: kit kopyalanamadi"; exit 1; }
cp -f "$KT/60-eta-touchdrv.rules" "$KT/eta-touchdrv@.service" $P/airootfs/usr/share/0xOS/faz1-touch/
chmod 755 $P/airootfs/usr/share/0xOS/faz1-touch/bin/* 2>/dev/null || true
echo "[build] dokunmatik kit yerlesti (kerneller: $KLIST $KV)"
echo "=== mkarchiso (basarisiz olursa 3 deneme) ==="
OK=0
for i in 1 2 3; do
  if mkarchiso -v -w $H/0xwork -o $P/out $P; then OK=1; break; fi
  echo "[build] mkarchiso deneme $i basarisiz, 10sn sonra tekrar..."
  sleep 10
done
[ "$OK" = "1" ] || { echo "[build] HATA: mkarchiso 3 denemede olmadi"; exit 1; }
# disk guvenligi (32GB VDI): basarili build sonrasi calisma dizini ve paket
# onbellegi bosaltilir; rapor + ship icin alan acilir
df -h / | tail -1
rm -rf $H/0xwork 2>/dev/null || true
pacman -Sc --noconfirm >/dev/null 2>&1 || true
{
  echo "0xOS build raporu $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "surum: $(cat $P/airootfs/etc/0xOS/version 2>/dev/null)"
  echo "paket-listesi-satir: $(wc -l < $P/packages.x86_64)"
  echo "eklenen: $ADDED  atlanan: $ATLANAN"
  echo "atlananlar:$ATLANANLAR"
  ls -lh $P/out/
} | tee $P/out/build-report.txt
echo "=== rapor: $P/out/build-report.txt ==="
