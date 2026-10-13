# 0x-gnome - Ubuntu bar + setup fork plani
## Kaynaklar
- gnome-shell: gitlab.gnome.org/GNOME/gnome-shell (top bar burada)
- gnome-initial-setup: gitlab.gnome.org/GNOME/gnome-initial-setup (acilis wizard)
- yaru: github.com/ubuntu/yaru (Ubuntu temasi, catalliyoruz)
## Degisen SADECE 3 sey
1. Logo: paneldeki Ubuntu logosu -> /usr/share/0xOS/logo.png
2. Renk: Yaru turuncu (#E95420) -> 0x kirmizi (#e30613)
3. Backend: 2 yeni sayfa
   a) "Cihaz Gucu" - /etc/0xOS/tier oku, low/mid/high goster, degistirilebilir
   b) "Uygulamalar" - apps/catalog.json oku, secilenleri /etc/0xOS/pending-apps yaz
## Neden fork degil yama?
gnome-initial-setup 40k satir. Fork = aylarca rebase cehennemi.
Dogru yol: 2 sayfayi ayri yardimci (0x-device-choose + 0x-setup-gtk zaten var),
setup bitince otomatik ac. Kullanici farki anlamaz.
## PC kurulum (tahtaya DEGIL)
0xpm kur $(cat packages/gnome-pc.txt)
systemctl enable gdm
