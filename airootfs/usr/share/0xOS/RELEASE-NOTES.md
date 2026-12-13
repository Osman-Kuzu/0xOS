# 0xOS v28 Sürüm Notları

Bu pencere her yeni sürümde otomatik gelir; neler değiştiğini buradan görürsün.

## Düzeltmeler
- **Kimlik sorunu çözüldü**: açılış/Yetkilendirme ekranında artık "Arch Linux" değil **0xOS v28** yazar; canlı oturumda Yetkilendirme şifre sormaz (acil durum parolası: `0xos`)
- **Uygulamalar seçilen masaüstüne göre listelenir**: GNOME'da yalnızca GNOME'in (ve ortak) uygulamalarını görürsün; masaüstünü değiştirdiğinde liste de değişir (ortak uygulamalar — tarayıcı, ofis — her yerde kalır)
- **Dokunmatik artık tam çalışıyor (Fatih Faz 1/Faz 2)**: Pardus ETAP'ın resmi sürücü hattı gömüldü — çekirdek sürücüleri (OpticalDrv + OtdDrv) ISO'da build sırasında açıkça derlenir ve her çekirdek için doğrulanır (3 katmanlı kontrol: derleme → ISO yerleşimi → açılış öncesi son denetim); dokunmayı işleyen servis (OpticalService/OtdTouchServer) tahta açılınca otomatik başlar; kalibrasyon araçları da hazır
- **Sağ tık menüsü artık tam Türkçe**: eksik kalan 36 menü yazısı (Yapıştır, Tümünü Seç, Geri Al/Yinele, Sıralama menüleri, masaüstü ayarları...) gömülü geliyor — internet/ek kurulum gerekmez
- **Masaüstü ortamları çevrimdışı kurulur**: KDE, Cinnamon, XFCE, LXQt, Budgie, MATE, COSMIC ve Hyprland ISO'nun içinde geliyor; "Kur" artık internet istemez (GNOME zaten varsayılan)
- **Siber set paketleri gömülü**: Metasploit, OnionShare, KeePassXC, firewalld, mat2 ve diğerleri çevrimdışı hazır
- **Açılış ekranında artık 0xOS var**: önyükleme menüsündeki eski "Arch Linux" görseli kaldırıldı — yerine 0xOS logosu, adı ve kırmızı vurgusu geldi

## Not
- **ISO boyutu büyüdü (~5,3 GB)**: tüm ortamlar gömülü; USB belleğin en az **8 GB** olmalı
- Burp Suite ve gromit-mpx (kalem) AUR deposunda olduğu için ISO'ya gömülemiyor; bu araçlar internetli kurulumda sihirbazca atlanır

## Tahta Testi İpucu
USB'ye **Rufus (DD modu, GPT/UEFI)** ile yazdıktan sonra tahtayı boot edersen iki
çekirdek girdisi görürsün — günlük kullanım için **0xOS** girdisini dene.

**Sonraki sürümlerde**: imzalı uzak depo ile `[0xos]` paketleri internetten
güncellenecek; e-imza ve USB yazıcı araçları yolda.
