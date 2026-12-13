# 0xOS Changelog

## v28.1 (guvenlik mandalari + gorunum polish + kernel wow)
Kod incelemesi (expert-reviewer, 17 dosya) sonrasi P1 sinif duzeltmeler:
- 0x-vault: "ac" komutunda mount basarisizsa artik sessizce bicimlemez.
  Imza varsa once fsck; acilmazsa kasa dokunulmadan kapanir. Bicimleme
  ayri komut oldu: "0x-vault bicimle <dosya>" (EVET onayi ister).
- v28-kurtarma.sh: paylasimdan calistirma yasagi eklendi. Script
  /media altindan kosulursa umount kendi altini soyar; /tmp kopya zorunlu.
- build-0xOS.sh: gomulu repo bos kalirsa build IPTAL (sessiz bozuk ISO yok).
- 0x-install: archinstall hedefi dogrulanir; hedef yoksa kurulum IPTAL.
  Final mesaj sadece hedef yerindeyse yazilir.
- 0x-ogretmen: ogretmen artik wheel'e girmez. Eski halinde wheel NOPASSWD
  ile ogrenci-oturumundan sifresiz root alinabiliyordu. Kural: wheel
  yalnizca ana yoneticide. Sinif hesabi: audio,video.
- 0x-touch-kur + 0x-install: modules-load.d sadece mevcut modulleri yazar.

GORUNUM WOW:
- plymouth 0xOS acilis animasyonu: spinner klonu, logo filigran,
 plymouthd.conf varsayilan tema, grub quiet splash, mkinitcpio hook.
- fastfetch ASCII karsilama: /etc/fastfetch/0xos.ascii + skel/root .bashrc.
- zram-generator: ram/2 ve en fazla 8GiB, zstd sikistirma.

KERNEL WOW (sonraki kbuild turu): full preemption, BFQ IO, ZRAM yerlesik,
PREEMPT_DYNAMIC. pkgdesc guncellendi.

## v28 (masaustu ortamlari gomulu + tam Turkce sag tik menusu + dokunmatik 3-katman mimarisi)
- Sag tik menusu TAM Turkce: ding.mo artik chroot icinde saf Python
  yamalayiciyla guncellenir (airootfs/usr/share/0xOS/ding-mo-patch.py);
  eski gettext+indirme zinciri kaldirildi (sessiz basarisizlik kokten bitti);
  36 eksik dize eklendi (Yapistir, Tumunu Sec, Geri Al/Yinele, siralamalar,
  masaustu ayarlari, Uygulama sablonu hatalari...)
- 8 masaustu ortami ISO'ya gomuldu (plasma-desktop, cinnamon, xfce4, lxqt,
  budgie-desktop, mate, cosmic-session, hyprland): canlida "Kur" cevrimdisi
  calisir; kurulunca dugme "Varsayilan Yap" olur. pantheon-session cikarildi:
  Arch'ta Elementary icin mutter49 uyumluluk paketi GNOME 51'in mutter'iyla
  cakisiyor (ayni pacman isleminde kurulamaz); upstream duzelince geri doner
- Sihirbaz/siber paketleri gomuldu: deja-dup, firewalld, mat2, keepassxc,
  onionshare, metasploit, vulkan-intel, vulkan-radeon, intel-media-driver,
  virtualbox-guest-utils, gst-plugins-ugly, gst-libav
  (burpsuite + gromit-mpx AUR'da: gomulemez; base-devel customize'de silindigi
  icin bilincli eklenmedi)
- Dokunmatik v28: Pardus ETAP resmi hatti (pardus/eta-touchdrv, pin
  ebb65da6). Kok neden bulundu: v27'de modul derlemesi chroot'un icindeydi ve
  sessizce basarisiz oluyordu (tahta testi kaniti: "Module OtdDrv not found",
  /dev node yok). Yeni mimari: kbuild-touch.sh derlemeyi VM'de acikca yapar
  (kurtarma her build'den once calistirir, make ciktisi log'a dusar); chroot'ta
  derleme ve ag erisimi tamamen kaldirildi. Uc katmanli garanti:
  (1) on-derleme basarisiz -> build baslamaz; (2) build'de kit/.ko hedef-
  cekirdek uyumu kontrol edilir -> eksik tek dosya ISO'yu durdurur; (3)
  customize chroot'ta son kontrol yapar ve depmod gunceller. Vestel userspace
  sunuculari (OpticalService, OtdTouchServer.x86_64), kalibrasyon araclari,
  touchdrv_launcher, udev kurali ve systemd sablonu ISO kit'inden gelir (ag
  GEREKMEZ). Uretici-genis udev tetikleme eklendi: sahada gorulen 2621:4501
  gibi urun kimlikleri kesin servis baslatir. modules-load.d acilista yukler;
  0x-install hedefe tasir, 0x-touch-kur iki modulu kapsar, 0x-tahta-tani
  kit/servis/daemon teshisi ekler (yeni: touch-kit .ko listesi)
- Dokunmatik cekirdek adlari duzeltildi: ozel kernel'in modul dizini pkg dosya
  adindan FARKLI (pkg "linux-0xos-7.2.9-1" ama makine dizini "/usr/lib/modules/
  7.2.9-0xOS" - EXTRAVERSION "-0xOS"tir; kanit: 0xos-kernel.files metadata).
  kbuild-touch artik modul dizinini pkg dosya adindan CIRPMAK YERINE headers
  paketinin acilim sonrasi YENI gorunen build/Makefile'li dizinden kesfeder
  (snapshot diff + fallback), touch-kit/ko-target marker'ina yazlar;
  build-0xOS.sh bu marker'i okur: ozel cekirdek icin moduller IGDECE
  (7.2.9-0xOS) ISO modul agacina tasir (v27'de "7.2.9-1"e bakinca ayarlarda
  uydurma ve hatali "build agaci yok" hatasi eklendi - artik   hem on-derleme
  hem yerlesim dogru hedefe gider). bash -n + 4-senaryo simulasyon dogrulandi
- Dokunmatik objtool egsigi: custom headers paketinde tools/objtool ikilisi
  YOKTU (0xos-kernel.files kaniti: 823 scripts dosyasi, objtool sifir) ve
  derleme "objtool: No such file or directory" Error 127 ile patliyordu.
  Iki katmanli fix: (1) kbuild-touch VM'de stock headers'in derlenmis
  objtool'unu custom build agacina kopyalar (host binary, patch-level surum
  farki zararsiz); (2) kbuild-0xos.sh headers PKGBUILD'i artik objtool ikili-
  sini de paketler (gelecek kernel derlemelerinde bu acik dogmaz)
- Polkit sifresiz canli oturum: Authenticate ekranindan sifre istemez (canli
  oturumda sifre gerekirse: 0xos). /etc/polkit-1/rules.d/00-0xos-live.rules
  sadece "live" kullanicisina izin verir; kurulu sistemde kural etkisizdir
- Kimlik tamirat: "Authenticate" ekranindaki "Arch Linux" yazisi bitirildi;
  os-release 0xOS v28 (customize sifirdan garanti yazar, PRETTY_NAME sabit)
- Uygulama listesi D.E. farkındalıklı (0x-de-appfilter + systemd unit): GNOME
  seciliyken XFCE/MATE/Plasma uygulama girdileri gizlidir; D.E. degisince
  listenin icerigi degisir; ortak uygulamalar her oturumda. Yontem:
  D.E.-sahibi paketlerin .desktop dosyalarina OnlyShowIn=<DE-kodu> yazilir;
  boot'ta bir kez calisir, idempotenttir
- Boot menusu markasi: syslinux vesamenu arka planindaki kocaman "Arch Linux"
  gorseli 0xOS splash ile degistirilir (assets/splash.png 640x480: logo + 0xOS
  adi + "okullar icin linux"); build-0xOS.sh profildeki splash.png'i kopyalar
- build-0xOS.sh paket dogrulamasi grup adlarini da kabul eder (pacman -Sg):
  xfce4/lxqt/mate grup olarak listelenir
- Disk guvenligi: build oncesi (kurtarma) ve sonrasi (build) 0xwork + pacman
  onbellegi temizligi + df loglari (32GB Builder VDI buyuk ISO'da tashmaz)
- ship-iso.sh + latest-version.json + surum damgasi v28

## v26 (canli test fixleri + dokunmatik surucu)
- Canli yazilabilir katman (cowspace) 256M varsayilanindan cikarildi: cekirdek
  komut satirina cow_spacesize=60% eklendi (tum boot girdileri); "Canli
  sistemde yer yok" yuzunden paket/DE kurulamama sorunu bitti (201MB -> GB'lar)
- 0x-masa: Kur hatalarinda son 2 stderr satiri gosterilir (depo/internet/yer
  ayrimi gorunur); "Varsayilan Yap" artik dil (Language) ayarini da korur + sudo -n
- Faz 1 dokunmatik (IRTOUCH 6615:0c20): uhcal-oss/faz1-touch-driver pinli
  commit (77a68c6) kaynagindan ISO'daki her cekirdek icin derlenir
  (customize_airootfs.sh); OpticalDrv.ko extra/ altina kurulur, modules-load.d
  ile acilista hazir (tahtada internet/derleme GEREKMEZ); 0x-install kurulu
  sisteme tasir; eslesmeyen cekirdek icin 0x-touch-kur fallback; surucunun
  udev/service dosyalari BILINCLI alinmadi (eksik /usr/bin/touchdrv_install'e
  bagli, gereksiz)
- DING Turkce kapatma: gettext eksikse build kendisi kurar; uretilen .mo
  boyut dogrulamasiyla kontrol edilir (sessiz basarisizlik tarihe karisti);
  pacstrap sonrasi customize adiminda /usr/share/locale/tr/LC_MESSAGES/ding.mo
  yerlesir -> canli oturum ILK gunden tam Turkce; sozluge Yeni Klasor,
  Ozellikler, Terminalde Ac ve diger Nautilus eylemleri eklendi
- Dil paketleri ISO'ya gomuldu: firefox-i18n-tr, libreoffice-still-tr,
  thunderbird-i18n-tr (menu + uygulama arayuzleri Turkce acilir)
- 0x-tahta-tani: optik dokunmatik bolumu (6615 lsusb, OpticalDrv lsmod/modinfo,
  extra/ dosyasi, /proc/bus/input/devices eslesmesi)
- 0xos repo paketleri degismedi (repo/out aynen); ISO surumu v26
- ship-iso.sh v26 adiyla dogrulanmis kopya (sha256) yayinlar
- linux-0xos ozel cekirdegi (config seviyesi): 1000Hz, full preempt, performans
  governor, BBR, -0xOS etiketi; kbuild-0xos.sh Builder'da derler, paketler
  repo/kernel'e birakilir; build-repo.sh depoya, build-0xOS.sh ISO'ya gomar
- ISO'da iki boot girdisi: stock default + 0xOS (linux-0xos); kurulu sisteme
  otomatik gecis YOK (istekle: 0xpm install linux-0xos)
- Kurulum sihirbazi done-bayragi: autostart on-touch kaldirildi; sihirbaz
  basarili bitis / x-kapat / kurulum-tamam durumlarinda kendisi yazar
  (crash'de bir daha acilmama bugi bitti)
- Dokunmatik jest profili: touchegg.conf (2-parmak tik = orta tus, 4-parmak
  surukle = masaustu degisir) /usr/share/0xOS altinda data; 0xos-defaults
  calisma aninda /etc/touchegg'a uygular + daemon acar (paket dosyasi korunur)
- BOARD-CHECKLIST v25 akisi (Rufus DD, cekirdek A/B, 0x-tahta-tani, EBA HTTPS)
- pacman-0xos.conf: uzak depo v26+ notu netlesti (GPG sarti)
- Kod inceleme fixleri: 0x-ding-fix regex sablonuna gecti (girinti degisimine
  dayanikli, idempotent); 0x-firstboot ag-yok erken cikis + yetim pacman kilidi
  temizligi; ding-tr-fix cogul girdi (msgid_plural) parser bozugu giderildi;
  sihirbaz touchegg'i kuruldugu oturumda hemen uygular; KURULU sistemde
  0xos-defaults otostarti + [0xos] depo baglama + multilib acma + wheel
  NOPASSWD + touchegg.conf/world-map tasinmasi (kurulu sistemde tema/DING/
  jest fixleri artik calisir)
- Gorunum polish: 0x-settings / 0x-tema / 0x-masa marka temasina gecti (koyu
  zemin + kirmizi vurgu + baslik cubugu + logo ikonu + kart duzeni);
  0x-setup-gtk "Magaza" basligi + ikon; tahta paneli dokunmatik boyutlar
- Masaustu degisimi reboot DEGIL cikis ile: sihirbaz ve 0x-masa degisimden
  sonra "hemen cikis yapilsin mi?" teklif eder; Hyprland (Wayland tiling)
  seceneklere eklendi; wayland-sessions oturumlari (cosmic/hyprland) artik
  dogru algilanir
- Guncellemeler uygulamasi (0x-guncelle): RELEASE-NOTES.md ISO'ya gomulu, her
  surum kendi notlarini gosterir; oturum acilisinda sessiz online kontrol
  (latest-version.json @ Osman-Kuzu/0xOS) yeni surum varsa bildirim verir;
  pkexec ile pacman -Syu butonu (v26'da imzali uzak [0xos] repo devredeyken
  0xpm paketlerimiz de ayni kaptan gider); tahta paneline "Guncelle" karti
- Tum 0xos paketleri v25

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
