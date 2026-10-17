#!/usr/bin/env bash
# [0xos] depo derleme: repo/<paket>/PKGBUILD -> ~/0xrepo-build/out (DB + paketler)
# Builder TTY'den SUDO'SUZ calistir (makepkg root sevmez):
#   bash /media/sf_0xOS/repo/build-repo.sh
# NOT: paylasim klasoru vboxsf'te root-sahipli baglanir; okuma/yazma
# adimlari sudo+chown ile asilir (build-0xOS.sh ile ayni yontem).
set -e
SF=/media/sf_0xOS
ME=${SUDO_USER:-$USER}
if [ ! -d "$SF/repo" ]; then
  sudo mkdir -p "$SF"
  sudo mount -t vboxsf 0xOS "$SF" || true
fi
# paylasim root-only bagliysa builder okuyamaz: diske anlik goruntu al
if ls "$SF/repo/build-repo.sh" >/dev/null 2>&1; then
  SRC="$SF"
else
  echo "[repo] paylasim dogrudan okunamiyor, anlik goruntu aliniyor..."
  SRC=/tmp/0xsf-repo
  sudo rm -rf "$SRC"; sudo mkdir -p "$SRC"
  sudo tar -C "$SF" -cf - repo airootfs apps assets packages installer src --exclude='repo/out' --exclude='*.iso' 2>/dev/null | sudo tar -xf - -C "$SRC" || { echo "[repo] HATA: anlik goruntu alinamadi"; exit 1; }
  sudo chown -R "$ME:$ME" "$SRC"
  [ -f "$SRC/repo/build-repo.sh" ] && [ -f "$SRC/airootfs/usr/local/bin/0x-kurulum" ] || { echo "[repo] HATA: anlik goruntu eksik"; exit 1; }
fi
sudo -v
W=/home/$ME/0xrepo-build
rm -rf "$W"; mkdir -p "$W/out"
sudo chown -R "$ME:$ME" "$W"
PKGS="0xos-branding 0xos-config 0xos-wizard 0xos-tools 0xpardus-box 0xeba-webapp 0xsec-full 0xsec-tools 0xos-tema 0xos-shell-theme 0xpm"
for p in $PKGS; do
  echo "=== $p ==="
  rm -rf "$W/$p"
  sudo cp -r "$SRC/repo/$p" "$W/$p"
  sudo chown -R "$ME:$ME" "$W/$p"
  if ( cd "$W/$p" && REPO_SRC="$SRC" makepkg -f --nodeps --noconfirm ); then
    mv "$W/$p"/*.pkg.tar.zst "$W/out/"
  else
    echo "!!! $p DERLENEMEDI, atlaniyor (digerleri devam)"
  fi
done
cd "$W/out"
ls *.pkg.tar.zst >/dev/null 2>&1 || { echo "HIC PAKET DERLENEMEDI"; exit 1; }
rm -f 0xos.db* 0xos.files*
# dagitim oncesi: OXGPG=anahtar-id ile imzali DB (anahtar yoksa imzasiz devam).
# Anahtar uretimi (Builder'da bir kez): gpg --full-generate-key  (suresiz signing subkey onerilir)
if [ -n "${OXGPG:-}" ] && gpg --list-secret-keys "$OXGPG" >/dev/null 2>&1; then
  repo-add -s -k "$OXGPG" 0xos.db.tar.gz *.pkg.tar.zst && echo "[repo] imzali DB"
else
  repo-add 0xos.db.tar.gz *.pkg.tar.zst
fi
sudo rm -rf "$SF/repo/out"; sudo mkdir -p "$SF/repo/out"
sudo cp "$W/out"/* "$SF/repo/out/"
sudo ls -lh "$SF/repo/out/"
echo "--- /etc/pacman.conf sonuna ekle ---"
sudo cat "$SF/repo/pacman-0xos.conf"
echo "=== DEPO HAZIR: $W/out + $SF/repo/out ==="
