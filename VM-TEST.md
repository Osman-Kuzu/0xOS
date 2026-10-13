# 0xOS VM-TEST — sen test etmeden önce checklist (VirtualBox / QEMU)

## Hazırlık (Arch VM’de)
```bash
sudo pacman -S archiso
cd 0xOS
sudo mkarchiso -v -w /tmp/0xwork -o ./out .
# VM’de ./out/0xOS-*.iso’yu boot et (RAM 2GB + 1 CPU ver, eski tahtayı simüle et)
```

## Beklenen (ince ayar sonrası)
1. [ ] greetd’de 0xDesktop / 0xBoard görünüyor mu? Logo `/usr/share/0xOS/logo.png` var mı?
2. [ ] 0xDesktop açılış <35sn mi? `systemd-analyze blame | head`
3. [ ] Üst bar + wofi (Super+Space) büyük kartlar mı? Dokunmatik-klavye `wvkbd` açılıyor mu?
4. [ ] TR-F klavye default mu? `localectl` → tr, `locale` → tr_TR.UTF-8
5. [ ] EBA / E-Okul / Beyaz Tahta menüde mi? `0xeba` tam ekran mı açıyor?
6. [ ] İlk kurulum: `python3 /usr/local/bin/0x-setup-gtk` logolu grid mi? WiFi + pending-apps yazıyor mu? `cat /etc/0xOS/pending-apps`
7. [ ] `0xpardus-box run bash` Debian kutusu açılıyor mu?
8. [ ] `0xctl perf` → zram aktif mi? `zramctl`, `free -h`
9. [ ] Eski Intel flag: `cat /sys/module/i915/parameters/enable_psr` → 0 mı?
10. [ ] `0x-apps install vlc` çalışıyor mu?

## Log topla (bize yapıştır)
```bash
systemd-analyze blame | head -20 > /tmp/boot.txt
free -h > /tmp/ram.txt; zramctl >> /tmp/ram.txt
localectl > /tmp/locale.txt
cat /tmp/boot.txt /tmp/ram.txt /tmp/locale.txt
```
Bozulursa: btrfs snapshot’tan dön — `snapper list`, `snapper rollback`.
