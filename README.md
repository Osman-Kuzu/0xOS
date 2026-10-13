# 0xOS

Arch tabanli, akilli tahta + siber guvenlik + gunluk kullanim odakli Linux dagitimi.
Kendi paket yoneticisi (**0xpm**, C + libalpm) ve kendi deposu (**[0xos]**) ile gelir.

Arch-based Linux distro for smart boards, security and daily use.
Ships its own package manager (**0xpm**, C + libalpm) and its own repo (**[0xos]**).

## Icerik / Layout

- `airootfs/` — ISO canli sistem dosyalari (wizard, tema, varsayilanlar, araclar)
- `packages/` — surum paket listeleri (`tahta.txt`, `normal.txt`, `siber.txt`)
- `repo/` — `[0xos]` depo kaynaklari (PKGBUILD + `build-repo.sh`)
- `apps/` — uygulama katalogu (`catalog.json`)
- `assets/` — logo, duvar kagitlari, harita
- `src/` — ek kaynaklar
- `*.sh` — build scriptleri (`build-0xOS.sh`, `ship-iso.sh`, `clean-vm.sh`, `gov*.sh`)

## Derleme / Build (0xBuilder VM, Arch)

```bash
bash /media/sf_0xOS/repo/build-repo.sh   # [0xos] depoyu derle (sudosuz)
sudo bash /tmp/clean-vm.sh
sudo bash /tmp/build-0xOS.sh             # ~1 saat
sudo bash /tmp/ship-iso.sh
```

Detayli akis icin `VM-TEST.md` (test) ve `repo/pacman-0xos.conf` (depo kurulumu).

## Surumler / Releases

ISO'lar ve ikili depo GitHub Releases'te (`*.iso` ve `repo/out/*` buraya YUKLENIR,
repoya commitlenmez — bkz. `.gitignore`).

## Lisans / License

0xOS ozgun dosyalari: CC0. Arch paketleri kendi lisanslarina tabidir.
Own 0xOS files: CC0. Upstream Arch packages keep their licenses.
