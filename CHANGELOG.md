# 0xOS Changelog

## v24 (okul agi + dokunmatik surumu)
- MEB okul sertifikasi: build'de MEB sitesinden alinir; sistem deposu + Firefox
  politikasina islenir (okul aginda HTTPS + EBA calisir)
- Dokunmatik genis kapsama: I2C suruculer, linux-firmware, Xorg yedegi (GDM disli),
  IR cerceve udev etiketi (6615/0eef/0457/0408/222a), inputattach, xf86-input-wacom
- DING: takas sonrasi uzanti yeniden yuklenir + sonuc /tmp/0xos-defaults.log'da
- DING Tumunu Sec: ozel simgeler de secilir (0x-ding-fix; silme korumasi aynen durur)
- Tum 0xos paketleri v24

## v23 (tam OS + gercek kalem surumu)
- Fatih Kalem 2.1 (acik kaynak Python+GTK3, YahyaSvm): build'de sabit surumden alinir,
  taskbar sabiti; ogretmenin bildigi menu (kalemler/silgi/sekiller/perde/kaydet/PDF/QR)
- Tam masaustu eksikleri kapatildi: file-roller, hesap makinesi, metin duzenleyici,
  Loupe, sistem izleyici, ag/bluetooth araclari, simple-scan, fwupd, guc profilleri
- Dokunmatik: touchegg otomatik baslatma acik; faz1 surucu tahta USB kimligini bekliyor
- 0x-kalem sarmalayici emekli (yedek terminal araci olarak durur)
- Paket-cakisma kurali: airootfs'a Arch paketinin getirdigi yola dosya konmaz
  (touchegg.desktop pakete birakildi; ding-tr.mo calisma-aninda uygulanir)
- Tum 0xos paketleri v23

## v22 (tahta-donusu surumu)
- Tema dugmesi kokten duzeltme: sadece color-scheme ceviriyordu, gtk-theme
  Adwaita-dark'a cakiliydi; artik ikisini birlikte ceviriyor (extension.js)
- 0x-tahta-tani: tek-ziyaretlik tani toplayici (okulda 1 dk, evde analiz)
- 0x-disk-check: dual-boot oncesi guvenlik kapisi (Windows/BitLocker/EFI kesfi + onay)
- 0x-install artik [0xos] depo anlik goruntusunu hedefe tasiyor (kurulu sistemde kirik repo bitti)
- v22-hepsi.sh: zorunlu taze mount + surum damgasi (bayat mount ve bayat /tmp kopyasi tarihe karisti)
- 0x-kalem: Fatih Kalem tarzi ekran cizim (gromit-mpx sarmalayici) + taskbar sabiti
  + Kalem v2: klavyesiz 3-durum dongusu (ciz/durdur/temizle) + bildirim; gromit-mpx live ISO'ya gomuldu
- DING sag-tik Turkce yamasi: upstream ding.mo'daki bos ceviriler build'de doldurulur
- Harf duzeltmeleri: Karanlik/Aydinlik, Masaustu, Surum, Gorunum ve ~60 ASCII-Turkce dize duzgun harflere cevrildi
- Tum 0xos paketleri v22
- v23 yon: tahta verisine gore dokunmatik quirk + kablolu ag (MAC random suphesi) + ISO diyeti

## v21
- Kurulum motoru: gomulu repo otomatik baglanir, grup paketleri (xfce4/lxqt/mate) kurulur,
  Si iki denemeli, kurulum tek tek + retry (tek bozuk paket hepsini oldurmez)
- 0x-settings GTK panel oldu (terminal CLI degildi); sudo/yetki durumunu gosterir
- Bu Bilgisayar simgesi 0xOS logosu
- Tum 0xos paketleri v21

## v20
- 0xpm install-file (yerel .pkg kurulumu; repo testi icin)
- Ozel cekirdek boot girdileri (veri-odakli uretim; paket yoksa sessiz atlama, grub elle v21)
- BOARD-CHECKLIST.md (tahta gunu proseduru)
- Canli yonetici: live wheel grubunda + sifreli (polkit/guc dugmesi/sudo hepsi ayni kokten duzeldi)
- Kurulum tam ekran devralma + sudo oz-denetimi (sessiz basarisizlik bitti)
- 0x-ogretmen araci (sifreli ogretmen hesabi; GDM listesi otomatik)
- ArcMenu (Win10 tarzi menu + ic arama; ince ayar canli dconf ile kilitlenecek)
- file_permissions tam liste (calistirma biti mkarchiso garantisinde) + gshadow
- siber: firewalld + MAC randomizasyon + opsec hosts guard
- xorg-xrandr teshis icin ISO'da
- Tum 0xos paketleri v20
- v21 yon: gromit-mpx + deja-dup sette; 0x-sinav (temel kilit), 0x-misafir (sifirli+sifirlanabilir);
  wireshark grubu otomatik; tam ekran karartma + panel zaten icerde

## v19 — FINAL surum adayi
- KRITIK: masaustu sayfasi kayitli degildi (sihirbaz acilista cokerdi) — duzeltildi
- firstboot: toplu kurulum patlarsa tek tek dener, olabileni kurar, kalani kuyrukta tutar
- 0x-install: wizard secimleri (uygulama/surum/dil/masaustu) kurulu sisteme tasinir
- Tum 0xos paketleri v19; sihirbaz + firstboot + kurulum cift gozden gecti

## v18 (2026-10-14)
- Kurulum: ozel baslik cubugu (yuvarlak dugmeler), nav alti bosluk (taskbar cakismaz),
  program kartlarinda simgeler; YENI Masaustu Ortami sayfasi (9 DE, reboot ile degisir)
- 0x-masa degistirici arac; calistirilabilirlik mkarchiso tarafinda garantili (file_permissions)
- Performans paketi: sysctl (swappiness/BBR/sessiz kernel), zram=ram+zstd, oomd acik
- Kurtarma ozellikleri: aria2 (kaldigi yerden indirme), GNOME oturum geri yukleme
- Surumler: tum 0xos paketleri v18

## v17 (2026-10-13)
### Siber guvenlik
- 0x-vault: tek komutla LUKS2 kasalar (AES-256-XTS + argon2id)
- 0x-tor-route: seffaf Tor yonlendirme (opt-in; UDP/IPv6 sizinti korumasi)
- 0x-netwatch: dinleyen port alarm monitoru
- 0xsec-tools paketi; siber setine + kataloga eklendi
### Akıllı tahta (Pardus ETAP paritesi)
- 0x-tahta-panel: ETA Panel benzeri 8 dugmeli hizli panel
- 0x-karart: tam ekran karartma (sinif dikkati)
- GNOME ekran klavyesi acik (dokunmatikte otomatik)
### Normal kullanim
- Tema Magazasi (0x-tema): vurgu rengi + duvar kagidi + acik/koyu
- Uygulama Magazasi app grid'de; gnome-software normal sette
- Firefox EBA acilis sayfasi + yer imleri
### Kurulum sihirbazi
- Acik/koyu tema dugmesi, 14 dil + gercek locale-gen, sehir arama, WinUtil tarzi program secici
- Bitir gercekten uyguluyor (klavye/saat/tarayici/locale)
### Sistem / marka
- Boot menuleri + os-release + issue: 0xOS; hostname 0xos
- timesyncd acik; kalici loglar /var/log/0xOS
- 0xpm: aur-kur (yay bootstrap), Ingilizce + Turkce es komutlar
### Build / altyapi
- KARAR: ISO icerigi DOSYA KOPYALARINDAN gelir; repo yalnizca /usr/share/0xOS/repo olarak gomulur (bayat paket tuzagi ortadan kalkti)
- MITIG degiskeni (siber icin on), AMD surucu satiri duzeltildi (mesa)
- build-info manifesti; CRLF temizligi + .gitattributes; GitHub: Osman-Kuzu/0xOS

## v16
- Duvar kagidi zoom + siyah dolgu (kenar bosluklari), kucult/buyut/kapat dugmeleri
- Uzantilar sistem-geneli gschema default (taskbar + ikonlar boot'ta garanti)
- firstboot servisi kendi script'iyle (0x-firstboot), once-guard kilitlenme fix
- Dokunmatik initramfs modulleri; wine seti + multilib; Firefox EBA politikasi
- hostname 0xos; timesyncd; 0xpm aur-kur
