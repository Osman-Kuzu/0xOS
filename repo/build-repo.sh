#!/usr/bin/env bash
# [0xos] depo derleme: repo/<paket>/PKGBUILD -> ~/0xrepo-build/out (DB + paketler)
# Builder TTY'den SUDO'SUZ calistir (makepkg root sevmez):
#   bash /media/sf_0xOS/repo/build-repo.sh
# NOT: paylasim klasoru vboxsf'te root-sahipli baglanir; okuma/yazma
# adimlari sudo+chown ile asilir (build-0xOS.sh ile ayni yontem).
set -e
SF=/media/sf_0xOS
ME=${SUDO_USER:-$USER}
if [ "$ME" = "root" ]; then ME=builder; fi
if [ ! -d "$SF/repo" ]; then
  sudo mkdir -p "$SF"
  sudo mount -t vboxsf 0xOS "$SF" || true
fi
# yayindaki eski/bozuk depo ciktisi hemen temizlenir: surec herhangi bir noktada
# yarida kalsa bile ISO'ya bayat DB sizmaz (build-0xOS.sh yoklugu gorup [0xos]'u atlar)
sudo rm -rf "$SF/repo/out"
echo "[repo] eski repo/out temizlendi"
# root baglaminda (hepsi sudo ile cagirir) makepkg builder'a devredilir; builder
# SF'yi okuyamayacagi icin HER ZAMAN builder-okunur anlik goruntu kullanilir
# (repo/kernel haric - 2.4GB cekirdek paketleri kopyalanmaz).
if [ "$(id -u)" -ne 0 ] && ls "$SF/repo/build-repo.sh" >/dev/null 2>&1; then
  SRC="$SF"
else
  echo "[repo] anlik goruntu aliniyor (builder-okunur kopya, ~7MB)..."
  SRC=/home/$ME/0xsf-repo
  sudo rm -rf "$SRC"; sudo mkdir -p "$SRC"
  sudo tar -C "$SF" -cf - repo airootfs apps assets packages installer src --exclude='repo/out' --exclude='repo/kernel' --exclude='*.iso' 2>/dev/null | sudo tar -xf - -C "$SRC" || { echo "[repo] HATA: anlik goruntu alinamadi"; exit 1; }
  sudo chown -R "$ME:$ME" "$SRC"
  [ -f "$SRC/repo/build-repo.sh" ] && [ -f "$SRC/airootfs/usr/local/bin/0x-kurulum" ] || { echo "[repo] HATA: anlik goruntu eksik"; exit 1; }
fi
sudo -v
W=/home/$ME/0xrepo-build
rm -rf "$W"; mkdir -p "$W/out"
sudo chown -R "$ME:$ME" "$W"
PKGS="0xos-branding 0xos-config 0xos-wizard 0xos-tools 0xpardus-box 0xeba-webapp 0xsec-full 0xsec-tools 0xos-tema 0xos-shell-theme 0xpm"
# makepkg root ile CALISMAZ: root baglaminda (hepsi) derlemeyi builder'a devret
MKU=""
if [ "$(id -u)" -eq 0 ]; then MKU="sudo -u $ME -H"; fi
for p in $PKGS; do
  echo "=== $p ==="
  rm -rf "$W/$p"
  sudo cp -r "$SRC/repo/$p" "$W/$p"
  sudo chown -R "$ME:$ME" "$W/$p"
  if ( cd "$W/$p" && $MKU env REPO_SRC="$SRC" makepkg -f --nodeps --noconfirm ); then
    mv "$W/$p"/*.pkg.tar.zst "$W/out/"
  else
    echo "!!! $p DERLENEMEDI, atlaniyor (digerleri devam)"
  fi
done
# linux-0xos cekirdek paketleri: kbuild-0xos.sh bunlari repo/kernel'e birakir.
# Paket (2.6GB) HOME'A KOPYALANMAZ (diskoldurur, ISO pacstrap'i bogar); DB
# dogrudan repo/kernel uzerinde root ile kurulur -> [0xos-kernel] mini-depo.
KDB="$SF/repo/kernel/0xos-kernel.db.tar.gz"
if sudo bash -c "ls '$SF/repo/kernel'/linux-0xos-*.pkg.tar.zst" >/dev/null 2>&1; then
  # DB paketlerden daha yeni ise 2.4GB uzerinde repo-add tekrarlanmaz (~12 dk tasarruf)
  if sudo test -f "$KDB" \
     && ! sudo bash -c "for f in '$SF/repo/kernel'/linux-0xos-*.pkg.tar.zst; do [ \"\$f\" -nt '$KDB' ] && exit 9; done"; then
    echo "[repo] [0xos-kernel] DB zaten guncel, repo-add atlandi (paketler SF'te)"
  else
    sudo bash -c "cd '$SF/repo/kernel' && rm -f 0xos-kernel.db* 0xos-kernel.files* && repo-add 0xos-kernel.db.tar.gz linux-0xos-*.pkg.tar.zst" \
      && echo "[repo] [0xos-kernel] DB hazir (paketler SF'te) ($(sudo bash -c "ls '$SF/repo/kernel'/linux-0xos-*.pkg.tar.zst | wc -l") adet)" \
      || echo "!!! [0xos-kernel] DB kurulamadi (repo-add yok?)"
  fi
else
  echo "[repo] repo/kernel bos - cekirdek yok, stock ile derlenebilir"
fi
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
