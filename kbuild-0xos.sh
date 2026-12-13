#!/usr/bin/env bash
# kbuild-0xos.sh - linux-0xOS ozel cekirdek derlemesi
# BUILDER kullanicisiyla calistir (ROOT DEGIL!). 2-4 saat surer.
# Taban: calisan cekirdegin ayarlari + 1000Hz + preempt + performans governor + BBR + -0xOS
set -e
if [ "$EUID" -eq 0 ]; then echo "ROOT ile calistirma! 'su - builder' ile girip calistir."; exit 1; fi
KVFULL=$(uname -r); KV=$(echo "$KVFULL" | cut -d- -f1); MAJ=$(echo "$KV" | cut -d. -f1)
echo "=== linux-0xOS derlemesi | taban: $KV ==="
FREE=$(df -BG "$HOME" | tail -1 | awk '{print $4}' | tr -dc '0-9')
WK="$HOME/kbuild/0xos-kernel"
NEED=20
if [ -d "$WK/linux-$KV" ] && [ -n "$(find "$WK/linux-$KV" -name '*.o' -print -quit 2>/dev/null)" ]; then
  NEED=5
  echo "Onceki derleme objeleri bulundu — devam modu: ${NEED}GB bos yeter (kaldigi yerden suruyor)"
fi
if [ "${FREE:-0}" -lt "$NEED" ]; then echo "Yetersiz disk: ${FREE}GB bos (${NEED}GB lazim). clean-vm.sh calistir."; exit 1; fi
# derleme oncesi hazirlik: sudo sifresi BURADA sorulur (2-4 saat sonra SIFRESIZ ship)
sudo -v 2>/dev/null || true
sudo mkdir -p /media/sf_0xOS/repo/kernel 2>/dev/null || true
sudo mount -t vboxsf 0xOS /media/sf_0xOS 2>/dev/null || true
sudo chown "$USER:$USER" /media/sf_0xOS/repo/kernel 2>/dev/null || true
sudo chmod 775 /media/sf_0xOS/repo/kernel 2>/dev/null || true
mkdir -p "$HOME/kbuild/0xos-kernel"; cd "$HOME/kbuild/0xos-kernel"
cat > PKGBUILD <<'PKGEOF'
pkgbase=linux-0xos
pkgname=('linux-0xos' 'linux-0xos-headers')
pkgver=@@KV@@
pkgrel=2
pkgdesc='0xOS ozel cekirdegi'
arch=('x86_64')
url='https://www.kernel.org/'
license=('GPL-2.0-only')
makedepends=('bc' 'cpio' 'gettext' 'libelf' 'pahole' 'perl' 'python' 'tar' 'xz' 'zstd')
options=()
source=("https://cdn.kernel.org/pub/linux/kernel/v@@MAJ@@.x/linux-@@KV@@.tar.xz")
sha256sums=('SKIP')
_krel='@@KV@@-0xOS'
prepare() {
  cd "linux-@@KV@@"
  zcat /proc/config.gz > .config
  ./scripts/config -d HZ_300 -e HZ_1000 --set-val HZ 1000
  ./scripts/config -e PREEMPT -d PREEMPT_VOLUNTARY 2>/dev/null || true
  ./scripts/config -e CPU_FREQ_DEFAULT_GOV_PERFORMANCE 2>/dev/null || true
  ./scripts/config --set-str LOCALVERSION '-0xOS'
  ./scripts/config -e TCP_CONG_BBR 2>/dev/null || true
  # v28.1 WOW katmani: tam tepki modu + IO perdaf + zram yerlegin
  ./scripts/config -e PREEMPT_DYNAMIC -e PREEMPT_COUNT 2>/dev/null || true
  ./scripts/config -e IOSCHED_BFQ -e BFQ_CGROUP 2>/dev/null || true
  ./scripts/config -e ZRAM -e ZRAM_WRITEBACK -e ZSMALLOC 2>/dev/null || true
  make olddefconfig
}
build() {
  cd "linux-@@KV@@"
  make -j"$(nproc)" all
}
_package() {
  local pkgdir="$1"
  cd "linux-@@KV@@"
  make INSTALL_MOD_PATH="$pkgdir/usr" modules_install
  install -Dm644 arch/x86/boot/bzImage "$pkgdir/boot/vmlinuz-linux-0xos"
  install -Dm644 System.map "$pkgdir/boot/System.map-linux-0xos"
  install -Dm644 .config "$pkgdir/boot/config-linux-0xos"
  rm -f "$pkgdir/usr/lib/modules/${_krel}/build" "$pkgdir/usr/lib/modules/${_krel}/source"
  install -Dm644 /dev/stdin "$pkgdir/etc/mkinitcpio.d/linux-0xos.preset" <<PRESET
ALL_kver='/boot/vmlinuz-linux-0xos'
PRESETS=('default' 'fallback')
default_image='/boot/initramfs-linux-0xos.img'
fallback_image='/boot/initramfs-linux-0xos-fallback.img'
fallback_options='-S autodetect'
PRESET
}
package_linux-0xos() {
  pkgdesc='0xOS cekirdegi (1000Hz, full-preempt, BFQ IO, zram, BBR, performans)'
  depends=('coreutils' 'kmod' 'mkinitcpio')
  _package "$pkgdir"
}
package_linux-0xos-headers() {
  pkgdesc='0xOS cekirdek basliklari (dkms/nvidia icin)'
  depends=('pahole')
  cd "linux-@@KV@@"
  local builddir="$pkgdir/usr/lib/modules/${_krel}/build"
  install -Dt "$builddir" Makefile Module.symvers System.map .config
  install -Dt "$builddir/kernel" -m644 kernel/Makefile
  install -Dt "$builddir/arch/x86" -m644 arch/x86/Makefile
  cp -t "$builddir" -a scripts
  # v28-fix: out-of-tree modul derlemesi objtool ikilisini ister; eksigi
  # "tools/objtool/objtool: No such file or directory" Error 127 verir
  install -Dt "$builddir/tools/objtool" -m755 tools/objtool/objtool
  mkdir -p "$builddir/arch/x86/include" "$builddir/include"
  cp -t "$builddir/arch/x86/include" -a arch/x86/include/*
  cp -t "$builddir/include" -a include/*
  find "$builddir" -name '*.o' -delete
}
PKGEOF
sed -i "s/@@KV@@/$KV/g; s/@@MAJ@@/$MAJ/g" PKGBUILD
echo "=== makepkg basladi (2-4 saat) ==="
makepkg -s --noconfirm --skippgpcheck
echo "=== URETILEN PAKETLER ==="
ls -lh ./*.pkg.tar.zst
# kalici konum: repo/out her build-repo.sh kosumunda silinir; cekirdek paketleri
# repo/kernel'de durur, build-repo.sh bunlari out'a geri kopyalar.
# (sudo sifresi derleme ONCESI alindi; bu adim sifresiz calismali)
if [ -d /media/sf_0xOS/repo/kernel ] && [ -w /media/sf_0xOS/repo/kernel ]; then
  cp ./*.pkg.tar.zst /media/sf_0xOS/repo/kernel/
  chmod 644 /media/sf_0xOS/repo/kernel/*.pkg.tar.zst
  echo "[kbuild] paketler repo/kernel'e girdi:"
  ls -lh /media/sf_0xOS/repo/kernel/
else
  echo "UYARI: repo/kernel yazilamaz; el ile kopyala:"
  echo "  sudo cp $HOME/kbuild/0xos-kernel/*.pkg.tar.zst /media/sf_0xOS/repo/kernel/"
fi
