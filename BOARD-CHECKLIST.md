# 0xOS Tahta Gunu Kontrol Listesi (cikti al, y Fontana gotur)
# Hedef: canli test + veri toplama. Kurulum SADECE canli temizse ve izin varsa.

## Cantada
- [ ] USB1: en yeni ISO (build-info tarihi bugun mu? once 0xTest'te bak)
- [ ] USB2: bir onceki surum (yedek)
- [ ] USB klavye + fare (dokunmatik olmezse giris sarti)
- [ ] Telefon (foto + bu sohbet)

## BIOS (acilmazsa ilk durak)
- [ ] Secure Boot KAPALI (imzasiz ISO reddedilir)
- [ ] USB boot acik, Fast Boot kapaliysa kapat
- [ ] BIOS sifreliyse BT sorumlusundan iste

## Canli ilk 15 dk (KURULUM YOK)
- [ ] Boot menusu 0xOS, masaustune dusuyor
- [ ] `cat /etc/0xOS/build-info` FOTO (neyi test ettigimizin kaniti)
- [ ] Taskbar + ikonlar + duvar kagidi
- [ ] Dokunmatik: dokun / surukle / uzun-bas / klavye aciliyor mu?
- [ ] OLMEDiYSE: `evtest` cihaz listesi + `lsusb` fotosu
- [ ] WiFi + Firefox EBA aciliyor mu?
- [ ] `systemd-analyze` fotosu (gercek boot suresi ilk kez olculecek)

## Diske kurulum (SADECE canli temizse + izin varsa)
- [ ] Hedef disk dogru mu? (okul Windows'u gereken tahtaya DOKUNMA)
- [ ] 0x-install bitir, reboot, kurulu sistem aciliyor mu?
- [ ] Kurulu sistemde: `0xpm install neofetch` (guncelleme dongusu kaniti)

## Eve donunce atilacaklar
- [ ] Tum anomaly fotograflari + `systemd-analyze` sayisi
- [ ] Calisan / calismayan listesi (kisa)
