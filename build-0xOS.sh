#!/usr/bin/env bash
set -e
# git asla kullanici adi sormasin (olmayan repo = hizli hata, takilma yok)
export GIT_TERMINAL_PROMPT=0
U=${SUDO_USER:-builder}
H=/home/$U
AI_SRC=$H/0xOS
echo "=== 0xOS v15 tek-tus build (GNOME + alt dock + [0xos] repo) ==="
for i in 1 2 3 4 5 6; do
  mkdir -p /media/sf_0xOS 2>/dev/null || true
  mount -t vboxsf 0xOS /media/sf_0xOS 2>/dev/null || true
  if ls /media/sf_0xOS/profiledef.sh >/dev/null 2>&1; then break; fi
  echo "[build] paylasim bekleniyor ($i/6)..."
  sleep 10
done
ls /media/sf_0xOS/profiledef.sh
for i in 1 2 3; do
  rm -rf $H/0xOS-tmp; mkdir -p $H/0xOS-tmp
  if cp -r /media/sf_0xOS/airootfs /media/sf_0xOS/apps /media/sf_0xOS/assets /media/sf_0xOS/installer /media/sf_0xOS/packages /media/sf_0xOS/repo /media/sf_0xOS/src $H/0xOS-tmp/ 2>/dev/null; then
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
pacman -Sy --needed --noconfirm archiso git base-devel glib2
rm -rf $H/0xprofile
cp -r /usr/share/archiso/configs/releng $H/0xprofile
P=$H/0xprofile
cp -r $AI_SRC/airootfs/. $P/airootfs/
mkdir -p $P/airootfs/etc/0xOS $P/airootfs/usr/share/0xOS
cp $AI_SRC/apps/catalog.json $P/airootfs/etc/0xOS/catalog.json
echo "v17" > $P/airootfs/etc/0xOS/version
{
  echo "0xOS build $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "--- repo paketleri ---"
  ls /home/$U/0xrepo-local/*.pkg.tar.zst 2>/dev/null || echo "repo-yok"
} > $P/airootfs/etc/0xOS/build-info
cp $AI_SRC/assets/logo.png $P/airootfs/usr/share/0xOS/logo.png
cp $AI_SRC/assets/logo.png $P/airootfs/usr/share/0xOS/wallpaper.png
# GNOME arkaplanlari (0xOS logolu + doga)
mkdir -p $P/airootfs/usr/share/backgrounds/0xOS
cp $AI_SRC/assets/wall-dark.png $AI_SRC/assets/wall-blue.png $AI_SRC/assets/wall-black.png $P/airootfs/usr/share/backgrounds/0xOS/
cp $AI_SRC/assets/wall-doga-orman.jpg $AI_SRC/assets/wall-doga-sahil.jpg $AI_SRC/assets/wall-doga-dag.jpg $P/airootfs/usr/share/backgrounds/0xOS/
cp $AI_SRC/assets/world-map.jpg $P/airootfs/usr/share/0xOS/world-map.jpg
cp $AI_SRC/assets/wall-doga-orman.jpg $P/airootfs/usr/share/0xOS/wallpaper.png
# paket listesi: releng + GNOME + 3 surum (repo dogrulamali)
cp /usr/share/archiso/configs/releng/packages.x86_64 $P/packages.x86_64
cat $AI_SRC/packages/gnome.txt >> $P/packages.x86_64
# yalnizca iso.txt gomulur; surum setleri wizard/firstboot ile istek-uzerine gelir
for L in iso; do
  while read -r PKG; do
    case "$PKG" in ""|\#*) continue;; esac
    if pacman -Si "$PKG" >/dev/null 2>&1; then
      echo "$PKG" >> $P/packages.x86_64
    else
      echo "[build] UYARI: $PKG repoda yok, atlandi ($L)"
    fi
  done < $AI_SRC/packages/$L.txt
done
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
sort -u -o $P/packages.x86_64 $P/packages.x86_64

# --- [0xos] deposu: derlenmisse ISO'ya gom (yoksa dosya kopyalari gecerli) ---
OXOUT=/media/sf_0xOS/repo/out
OXPKGS="0xos-branding 0xos-config 0xos-wizard 0xos-tools 0xpardus-box 0xeba-webapp 0xsec-full 0xsec-tools 0xos-tema 0xos-shell-theme 0xpm"
if [ -f "$OXOUT/0xos.db.tar.gz" ]; then
  # paylasim 1 saatlik build ortasinda duserse olum olur: depoyu diske aynala
  for j in 1 2 3; do
    rm -rf /home/$U/0xrepo-local
    if cp -r "$OXOUT" /home/$U/0xrepo-local 2>/dev/null && [ -f /home/$U/0xrepo-local/0xos.db.tar.gz ]; then break; fi
    echo "[build] depo aynasi eksik, tekrar ($j/3)..."; sleep 5
  done
  printf '\n[0xos]\nSigLevel = Never\nServer = file:///home/%s/0xrepo-local\n' "$U" >> $P/pacman.conf
  echo "[build] [0xos] deposu baglandi (yerel ayna): /home/$U/0xrepo-local"
  for op in $OXPKGS; do
    if ls "$OXOUT"/$op-[0-9]*.pkg.tar.zst >/dev/null 2>&1; then
      echo "$op" >> $P/packages.x86_64
      echo "[build] ISO paketi: $op"
      # ayni dosya hem kopyada hem pakette olamaz (pacman cakismasi):
      # paket varsa kopya silinir, yoksa kopya kalir
      case "$op" in
        0xos-branding)
          rm -rf $P/airootfs/usr/share/0xOS $P/airootfs/usr/share/pixmaps/0xOS.png \
                 $P/airootfs/usr/share/backgrounds/0xOS \
                 $P/airootfs/usr/share/gnome-background-properties/0xOS.xml ;;
        0xos-config)
          rm -f $P/airootfs/usr/local/bin/0xos-defaults \
                $P/airootfs/usr/share/glib-2.0/schemas/10-0xos.gschema.override \
                $P/airootfs/etc/xdg/autostart/0x-setup.desktop \
                $P/airootfs/etc/xdg/autostart/0xos-defaults.desktop \
                $P/airootfs/etc/skel/Desktop/0xOS-Kur.desktop \
                $P/airootfs/etc/skel/Desktop/Ayarlar.desktop \
                $P/airootfs/etc/skel/Desktop/Bilgisayar.desktop \
                $P/airootfs/etc/locale.conf $P/airootfs/etc/vconsole.conf \
                $P/airootfs/etc/0xOS/keyboard.conf $P/airootfs/etc/sudoers.d/live ;;
        0xos-wizard)
          rm -f $P/airootfs/usr/local/bin/0x-kurulum ;;
        0xos-tools)
          rm -f $P/airootfs/usr/local/bin/0xlive $P/airootfs/usr/local/bin/0xopsec \
                $P/airootfs/usr/local/bin/0x-autotune $P/airootfs/usr/local/bin/0x-device-choose \
                $P/airootfs/usr/local/bin/0xfind $P/airootfs/usr/local/bin/0xfind-wofi \
                $P/airootfs/usr/local/bin/0x-install $P/airootfs/usr/local/bin/0x-setup \
                $P/airootfs/usr/local/bin/0x-setup-gtk $P/airootfs/usr/local/bin/0x-settings \
                $P/airootfs/usr/local/bin/0x-settings-hub $P/airootfs/usr/local/bin/0x-apps \
                $P/airootfs/usr/local/bin/0xboard $P/airootfs/usr/local/bin/0xctl \
                $P/airootfs/usr/local/bin/0xdesktop $P/airootfs/usr/local/bin/0xeba \
                $P/airootfs/usr/local/bin/0xeokul $P/airootfs/usr/local/bin/0x-firstboot \
                $P/airootfs/usr/local/bin/0x-karart \
                $P/airootfs/etc/0xOS/catalog.json \
                $P/airootfs/usr/share/applications/0x-magaza.desktop \
                $P/airootfs/usr/lib/systemd/system/0xos-firstboot.service ;;
        0xpardus-box)
          rm -f $P/airootfs/usr/local/bin/0xpardus-box ;;
        0xos-shell-theme)
          rm -rf $P/airootfs/usr/share/gnome-shell/extensions/0xos-theme@0xos ;;
        0xpm)
          rm -f $P/airootfs/usr/local/bin/0xpm
          echo "[build] bash 0xpm cikarildi, C 0xpm gececek" ;;
        0xos-tema)
          rm -f $P/airootfs/usr/local/bin/0x-tema \
                $P/airootfs/usr/share/applications/0x-tema.desktop ;;
        0xsec-tools)
          rm -f $P/airootfs/usr/local/bin/0x-vault \
                $P/airootfs/usr/local/bin/0x-tor-route \
                $P/airootfs/usr/local/bin/0x-netwatch ;;
      esac
    else
      echo "[build] UYARI: $op depoda yok, dosya kopyasi kullanilacak"
    fi
  done
  # depoyu ISO icine gom: canli sistemde pacman -U ile yeniden kurulabilir
  mkdir -p $P/airootfs/usr/share/0xOS/repo
  cp /home/$U/0xrepo-local/*.pkg.tar.zst /home/$U/0xrepo-local/*.tar.gz \
     $P/airootfs/usr/share/0xOS/repo/ 2>/dev/null || true
  sort -u -o $P/packages.x86_64 $P/packages.x86_64
else
  echo "[build] [0xos] deposu yok ($OXOUT), dosya kopyalari ile devam"
fi

# --- live kullanici (gdm otomatik giris, sifre: 0xos) ---
if ! grep -q '^live:' $P/airootfs/etc/passwd 2>/dev/null; then
  useradd -R $P/airootfs -m -U -s /bin/bash live || echo "[build] UYARI: live kullanici olusturulamadi"
  echo "[build] live kullanici olusturuldu"
fi
echo 'live:0xos' | chpasswd -R $P/airootfs 2>/dev/null || echo "[build] UYARI: live sifresi ayarlanamadi"

# --- servisler: gdm (masaustu) + NetworkManager ---
A=$P/airootfs
mkdir -p $A/etc/systemd/system/graphical.target.wants $A/etc/systemd/system/multi-user.target.wants
ln -sfn /usr/lib/systemd/system/gdm.service $A/etc/systemd/system/display-manager.service
ln -sfn /usr/lib/systemd/system/gdm.service $A/etc/systemd/system/graphical.target.wants/display-manager.service
ln -sfn /usr/lib/systemd/system/NetworkManager.service $A/etc/systemd/system/multi-user.target.wants/NetworkManager.service
mkdir -p $A/etc/systemd/system/sysinit.target.wants
ln -sfn /usr/lib/systemd/system/systemd-timesyncd.service $A/etc/systemd/system/sysinit.target.wants/systemd-timesyncd.service
ln -sfn /usr/lib/systemd/system/0xos-firstboot.service $A/etc/systemd/system/graphical.target.wants/0xos-firstboot.service
rm -f $A/etc/systemd/system/multi-user.target.wants/systemd-networkd.service
rm -f $A/etc/systemd/system/multi-user.target.wants/iwd.service

# --- kernel cmdline: eski donanimda hiz ---
# NOT: mitigations=off guvenlik odunu verir; siber kurulumda acilacak (ileride surume ozel giris)
for f in $P/syslinux/archiso_sys.cfg $P/syslinux/syslinux.cfg; do
  [ -f "$f" ] && sed -i 's/^\(\s*APPEND .*\)$/\1 mitigations=off nowatchdog threadirqs quiet/' "$f" || true
done
[ -f $P/grub/grub.cfg ] && sed -i 's/^\(\s*linux .*\)$/\1 mitigations=off nowatchdog threadirqs quiet/' $P/grub/grub.cfg || true
for f in $P/efiboot/loader/entries/*.conf; do
  [ -f "$f" ] && sed -i 's/^\(options .*\)$/\1 mitigations=off nowatchdog threadirqs quiet/' "$f" || true
done
# boot menuleri: Arch Linux -> 0xOS (gorunen basliklar)
grep -rl 'Arch Linux' $P/syslinux/ $P/grub/ $P/efiboot/ 2>/dev/null | while read -r bf; do
  sed -i 's/Arch Linux/0xOS/g' "$bf" || true
done
echo "[build] boot basliklari 0xOS oldu"

# CRLF + BOM temizligi - binary (png vs.) HARIC hepsi, LC_ALL=C ile byte seviyesinde
find $P/airootfs -type f ! -name '*.png' ! -name '*.jpg' ! -name '*.jpeg' ! -name '*.ico' ! -name '*.gif' ! -name '*.mo' ! -name '*.gz' ! -name '*.xz' ! -name '*.bz2' -print0 | xargs -0 -r env LC_ALL=C sed -i "s/\r//g; 1s/^\xef\xbb\xbf//"
cat > $P/profiledef.sh <<EOF2
iso_name="0xOS"
iso_label="0XOS_202610"
iso_publisher="0xOS"
iso_application="0xOS Live"
iso_version="2026.10.08"
install_dir="arch"
bootmodes=(bios.syslinux uefi.grub)
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
# zstd: xz'den buyuk ISO ama cok daha hizli acilis (eski CPU'da hissedilir)
airootfs_image_tool_options=(-comp zstd -b 1M)
# dosya modlari paketlerden gelir (0xos-*); burada sadece shadow kalir
file_permissions=(
  ["/etc/shadow"]="0:0:400"
)
EOF2
chmod +x $P/airootfs/usr/local/bin/0x* 2>/dev/null || true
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
# hizli ayna (2.4GB indirme icin sart) + timeout kapat
reflector --country Turkey,Germany --protocol https --latest 20 --sort rate --save /etc/pacman.d/mirrorlist 2>/dev/null || true
grep -q '^DisableDownloadTimeout' /etc/pacman.conf || sed -i '/^\[options\]/a DisableDownloadTimeout' /etc/pacman.conf
pacman -Sy 2>&1 | tail -1
echo "=== mkarchiso (basarisiz olursa 3 deneme) ==="
OK=0
for i in 1 2 3; do
  if mkarchiso -v -w $H/0xwork -o $P/out $P; then OK=1; break; fi
  echo "[build] mkarchiso deneme $i basarisiz, 10sn sonra tekrar..."
  sleep 10
done
[ "$OK" = "1" ] || { echo "[build] HATA: mkarchiso 3 denemede olmadi"; exit 1; }
ls -lh $P/out/
