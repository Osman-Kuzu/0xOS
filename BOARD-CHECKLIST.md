# 0xOS Tahta Gunu Kontrol Listesi (cikti al, yanina gotur)
# Hedef: canli test + veri toplama. Kurulum SADECE canli temizse ve izin varsa.

## Cantada
- [ ] USB1: en yeni ISO (build-info tarihi bugun mu? once 0xTest'te bak)
- [ ] USB2: bir onceki surum (yedek)
- [ ] USB klavye + fare (dokunmatik olmezse giris sarti)
- [ ] Telefon (foto + bu sohbet)
- [ ] USB yazma: Rufus - DD modu, GPT/UEFI (Normal yazma degil!)

## BIOS (acilmazsa ilk durak)
- [ ] Secure Boot KAPALI (imzasiz ISO reddedilir)
- [ ] USB boot acik; Fast Boot kapaliysa kapat
- [ ] BIOS sifreliyse BT sorumlusundan iste

## Canli ilk 15 dk (KURULUM YOK)
- [ ] Boot menusu 0xOS, masaustune dusuyor (stock girdi default)
- [ ] `cat /etc/0xOS/build-info` FOTO (neyi test ettigimizin kaniti)
- [ ] Taskbar + ikonlar + duvar kagidi
- [ ] Dokunmatik: dokun / surukle / uzun-bas / klavye aciliyor mu?
- [ ] 2-parmak tik (orta tus) + 4-parmak saga/sola surukle (masaustu degisir) var mi?
- [ ] Masaustu sag-tik menusu TAM Turkce mi? (v26: Yapistir, Tumunu Sec, Yeni Klasor, Ozellikler)
- [ ] OLMEDiYSE: `0x-tahta-tani` calistir (cihaz/log tarball'i) + `lsusb` fotosu
- [ ] WiFi + Firefox EBA aciliyor mu? (MEB sertifikasi gomulu; HTTPS hata verirse log al)
- [ ] `systemd-analyze` fotosu (gercek boot suresi ilk kez olculuyor)
- [ ] Canli yer testi (v26): `df -h /` > 2GB bos mu? Sihirbaz "Secilenleri Canli'ya Kur" hatasiz? (cowspace fix)
- [ ] DE degistirme (v26): 0x-masa > hata olursa mesajdaki SON SATIRI foto (depo/internet/yer ayrimi)
- [ ] Dokunmatik v26: `lsusb | grep 6615` + `lsmod | grep -i optical` foto; parmakla surukleme/cizim testi

## Cekirdek A/B (v25) - once VM'de veya bosta bir PC'de
- [ ] Boot menusu: stock (default) + `0xOS (linux-0xos)` ikinci girdi
- [ ] linux-0xos girdisinden bir kez boot: masaustune duser mi, touch/WiFi duruyor mu?
- [ ] TAHtada cekirdek gecisi YAPMA (stock kalmaya devam; v26 karari)
- [ ] Kurulu sisteme ozel cekirdek SADECE istekle: `0xpm install linux-0xos`

## Diske kurulum (SADECE canli temizse + izin varsa)
- [ ] Hedef disk dogru mu? (okul Windows'u gereken tahtaya DOKUNMA)
- [ ] Once `0x-disk-check` (disk adlari/buyuklukleri kaniti)
- [ ] 0x-install bitir, reboot, kurulu sistem aciliyor mu?
- [ ] Kurulu sistemde: `0xpm install neofetch` (guncelleme dongusu kaniti)

## Eve donunce atilacaklar
- [ ] Tum anomaly fotograflari + `systemd-analyze` sayisi
- [ ] Calisan / calismayan listesi (kisa)
- [ ] `0x-tahta-tani` tarball'i (dokunmatik fix calismasi icin veri)
