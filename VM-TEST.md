# 0xOS VM-TEST — v17 canlı ISO checklist

Not: eski labwc/greetd/wofi yigini artik YOK — v17 GNOME tabanli.
Bu dosya v17 gercegiyle senkron: yalniz asagidakiler gecerli.

## Hazirlik
0xTest VM: EFI, 3GB RAM, 3 CPU, 3D KAPALI. ISO'yu IDE'ye tak, boot et.

## 1) Boot (ilk 2 dk)
- [ ] Boot menusunde "0xOS" yaziyor (Arch Linux degil)
- [ ] GDM otomatik giris -> MASAUSTU (Overview'a dusmuyor)
- [ ] Alttaki taskbar: solda 0xOS logo dugmesi, ortada saat; ust bar YOK
- [ ] Masaustunde ikonlar: Kur + Ayarlar + Bilgisayar + Ev + Cop (X rozeti yok)
- [ ] Kurulum sihirbazi otomatik aciliyor (sadece ilk oturumda)

## 2) Sihirbaz (0x-kurulum)
- [ ] Pencere maximized + baslik cubugu + kapatma dugmesi
- [ ] Sol ust tema dugmesi: koyu <-> acik gecisiyor
- [ ] Dil listesi 14 dil; saat sayfasinda "Sehir ara" kutusu calisiyor
- [ ] Uygulamalar sayfasi: kategori kutulari + [AUR]/[0xos] rozetleri
- [ ] Bitir: pencere kapaniyor, tekrar otomatik acilmiyor

## 3) Urunler
- [ ] Uygulama Magazasi (0x-setup-gtk) app grid'de aciliyor
- [ ] Tema Magazasi: vurgu rengi + duvar kagidi degisiyor
- [ ] Tahta Araclari: 8 buyuk dugme; Karartma tam ekran siyah, tikla kapan
- [ ] Terminal: `0xpm yardim`, `0xpm aur-kur` (internet varsa)
- [ ] Firefox: EBA acilis sayfasi + yer imleri
- [ ] `live@0xos` prompt; saat dogru (timesyncd)

## 4) Siber (siber secildiyse)
- [ ] `0x-vault kur ~/test.kasa 100` -> ac -> kapat akisi
- [ ] `sudo 0x-tor-route ac` -> `durum` ACIK -> `kapat` (EBA'yi bozar, isin bitince kapay)
- [ ] `0x-netwatch durum` portlari listeliyor

## 5) Teshis (canli terminalden foto/log)
```bash
cat /etc/0xOS/version /etc/0xOS/build-info
gsettings get org.gnome.shell enabled-extensions
gnome-extensions list --enabled
free -h
systemd-analyze | head -3
```
Kalici loglar: /var/log/0xOS/

## Sorun goruntuleme
- Loglar: `/tmp/0xos-defaults.log`, `/var/log/0xOS/defaults.log`
- Uzantilar acilmadiysa: yukaridaki gsettings satiriyla listeyi yaz
- Mavi/siyah serit varsa: pencereyi seridin ustune surukle + Ekranlar sayfasi foto
