# 0xOS BUILD — Live ISO + Installer

Windows’ta ISO buildlenmez. Arch Linux VM / gerçek makinede:

```bash
sudo pacman -S archiso
git clone <bu-klasor> 0xOS && cd 0xOS
sudo mkarchiso -v -w /tmp/0xwork -o ./out .
# -> out/0xOS-*.iso çıkar
# Ventoy / Balena ile USB’ye yaz, tahtada Live dene, sonra Calamares ile Kur
```

## Test planı (Fatih tahta)
1. Ventoy USB’den boot — 30sn altı mı?
2. Touch: parmak + kalem Xournal++’da takılma var mı?
3. WiFi: Fatih ağı + MEB sertifikası
4. `0xctl perf` ile zram aktif mi?
5. Calamares ile btrfs + snapper kurulum, reboot sonrası snapshot rollback dene

## Sıradaki adımlar
- [ ] labwc + wofi grid tema (büyük butonlu tablet launcher)
- [ ] wvkbd otomatik açılma + TR F klavye
- [ ] EBA / E-Okul webapp kısayolları
- [ ] Distrobox `pardus-compat` kutusu
- [ ] Calamares branding 0xOS
