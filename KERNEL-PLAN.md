# KERNEL PLANI — linux-0xos (v18 sonrasi, 1 gun)

Hedef: `uname -r` ciktisinda `-0xOS`, ayni kararlilik, olculebilir fark.
Kapsam disi (bilincli): cekirdek KAYNAGINA yama yok — config seviyesi.
Kaynak yamasi (BORE/CachyOS seti) v20+ degerlendirmesi.

## 0. Hazirlik (15 dk, Builder)
- `sudo pacman -S --needed ccache` ; `export MAKEFLAGS="-j$(nproc)"`
- `df -h /home/builder` → 20GB+ bos (script zaten kontrol ediyor)
- `cat kbuild-0xos.sh` gozden gecir, degistirme (calisan script)

## 1. Derleme (gece boyu, 2-4 sa)
- `bash /media/sf_0xOS/kbuild-0xos.sh` (builder kullanicisi, root DEGIL)
- Cikti: `linux-0xos-*.pkg.tar.zst` + `linux-0xos-headers-*.pkg.tar.zst`
- Beklenen config: HZ_1000 + PREEMPT + performans governor + BBR + LOCALVERSION=-0xOS

## 2. Depoya al (10 dk)
- 2 paketi `/media/sf_0xOS/repo/out/` kopyala, `repo-add` ile DB guncelle
- `0xpm -U` ile Builder'a kurup `uname -r` dogrula (yeniden baslatma GEREKMEZ, sadece paket testi)

## 3. ISO entegrasyonu (dikkatli adim)
- Stock `linux` paketi YANINDA DURUR (fallback; ~150MB gecici siskinlik kabul)
- Bootloader girdileri: syslinux + grub + efiboot'a `vmlinuz-linux-0xos` /
  `initramfs-linux-0xos.img` satirlari (mevcut girdiler kopyalanir, isim degisir)
- mkinitcpio preset paketin icinde (`linux-0xos.preset`) — ekstra is yok
- NOT: VirtualBox misafir modulleri stock cekirdege bagli; 0xTest'te
  0xos cekirdegiyle paylasimli klasor/grafik entegrasyonu DUSEBILIR.
  Canli testte kabul et, kuruluda headers + dkms cozulecek.

## 4. A/B dogrulama (0xTest)
- `uname -r` → `-0xOS` gorunur mu?
- `dmesg | grep -i -E "error|fail|oops|BUG" | head -20` → stock ile karsilastir
- GNOME aciliyor mu? `systemd-analyze` stock vs 0xos karsilastir (foto)
- Bozuksa: boot menusunden stock cekirdegi sec, raporla

## 5. Karar
- Stabilse: v19'da varsayilan cekirdek 0xos olur (stock 1 surum daha fallback durur)
- Sorunluysa: config farki yariya indirilir (once governor, sonra PREEMPT, tek tek)

## TUBITAK cumlesi (dogrusu)
"Vanilla cekirdek + hedef donanima ozel yapi: 1000Hz zamanlayici (etkilesim),
gonullu preemption dengesi, okul aginda BBR tikaniklik kontrolu, tahta
CPU'larinda performans governor. Kaynak yamasi yok — kararlilik kanitlanmadan
cekirdek davranisi degistirilmez."

## Riskler
- Derleme ortasinda paylasim dusmesi → gov mantigi gecerli (yerel kopya)
- Kotü config = acilmayan ISO → stock fallback her adimda durur, panik yok
- 3 CPU'da tam derleme: sabirli ol, `tail -f` ile izle, dokunma
