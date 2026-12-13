#!/usr/bin/env python3
# 0xOS v28: GNOME masaustu (ding) Turkce .mo yamalayici - saf Python.
# gettext araclari, ag ve pacman GEREKMEZ; ding surumunden bagimsiz calisir.
#
# Kullanim: ding-mo-patch.py <kaynak-ding.mo> <cikti-ding.mo>
#   - Kaynaktaki TUM mevcut ceviriler aynen korunur (ust taraf kazanir).
#   - DICT'te olup kaynakta olmayan dizeler EKLENIR, bos olanlar doldurulur.
#   - Cikti: glib/gettext uyumlu .mo (msgid sirali, hash tablosuz).
import struct
import sys

MAGIC = 0x950412DE

DICT = {
    "${VisibleName} Application": "${VisibleName} Uygulaması",
    "${VisibleName} Application Selected": "${VisibleName} Uygulaması Seçili",
    "${VisibleName} Drive Selected": "${VisibleName} Sürücüsü Seçili",
    "${VisibleName} File Selected": "${VisibleName} Dosyası Seçili",
    "${VisibleName} Folder Selected": "${VisibleName} Klasörü Seçili",
    "Arrange By...": "Sıralama Ölçütü...",
    "Arrange Icons": "Simgeleri Düzenle",
    "Change Background…": "Arka Planı Değiştir…",
    "Desktop Icons Settings": "Masaüstü Simgeleri Ayarları",
    "Display Settings": "Görüntü Ayarları",
    "Don't use sandboxing": "Korumalı alan kullanma",
    "Error while trying to create a Document": "Belge oluşturulurken hata oluştu",
    "GnomeDesktop-4.0 GIR file not found": "GnomeDesktop-4.0 GIR dosyası bulunamadı",
    "GnomeDesktop-4.0.gir file is missing. Please, install the required package in your system.": "GnomeDesktop-4.0.gir dosyası eksik. Lütfen gerekli paketi sisteminize kurun.",
    "Invalid Permissions on AppImage File": "AppImage Dosyasında Geçersiz İzinler",
    "Keep Arranged...": "Otomatik Düzenle...",
    "Keep Stacked by type...": "Türe Göre Grupla...",
    "New Document": "Yeni Belge",
    "New filename": "Yeni dosya adı",
    "Paste": "Yapıştır",
    "Redo": "Yinele",
    "Rename file": "Dosyayı yeniden adlandır",
    "Rename folder": "Klasörü yeniden adlandır",
    "Select All": "Tümünü Seç",
    "Show Desktop in Files": "Masaüstünü Dosyalarʼda Göster",
    "Sort Home/Drives/Trash...": "Ev/Sürücüler/Çöp Sırala...",
    "Sort by Modified Time": "Değiştirilme Zamanına Göre Sırala",
    "Sort by Name": "Ada Göre Sırala",
    "Sort by Name Descending": "Ada Göre Azalan Sırala",
    "Sort by Size": "Boyuta Göre Sırala",
    "Sort by Type": "Türe Göre Sırala",
    "Template Creation Failed": "Şablon Oluşturulamadı",
    "This .appimage File has incorrect Permissions. Right Click to edit Properties, then:\n": "Bu .appimage Dosyasının İzinleri yanlış. Özellikleri düzenlemek için Sağ Tıklayın, ardından:\n",
    'This .appimage file is not trusted, it can not be launched. To enable launching, right-click, then:\n\n<b>Enable "Allow Launching"</b>': 'Bu .appimage dosyası güvenilir değil, başlatılamıyor. Başlatmayı etkinleştirmek için sağ tıklayın, ardından:\n\n<b>"Başlatmaya İzin Ver"i etkinleştirin</b>',
    "Undo": "Geri Al",
    "Use sandboxing if available": "Kullanılabilirse korumalı alan kullan",
}


def mo_oku(yol):
    b = open(yol, "rb").read()
    magic, _rev = struct.unpack_from("<II", b, 0)
    if magic != MAGIC:
        raise ValueError("gecersiz .mo dosyasi: %s" % yol)
    n, oo, to = struct.unpack_from("<III", b, 8)
    d = {}
    for i in range(n):
        ol, oof = struct.unpack_from("<II", b, oo + 8 * i)
        tl, tof = struct.unpack_from("<II", b, to + 8 * i)
        d[b[oof:oof + ol].decode("utf-8")] = b[tof:tof + tl].decode("utf-8")
    return d


def mo_yaz(yol, d):
    ogeler = sorted(d.items(), key=lambda kv: kv[0].encode("utf-8"))
    n = len(ogeler)
    o_off = 28
    t_off = o_off + 8 * n
    blob = t_off + 8 * n
    idb = b""
    ot = b""
    for k, _v in ogeler:
        kb = k.encode("utf-8")
        ot += struct.pack("<II", len(kb), blob + len(idb))
        idb += kb + b"\x00"
    strb = b""
    tt = b""
    str_base = blob + len(idb)
    for _k, v in ogeler:
        vb = v.encode("utf-8")
        tt += struct.pack("<II", len(vb), str_base + len(strb))
        strb += vb + b"\x00"
    son = str_base + len(strb)
    with open(yol, "wb") as f:
        f.write(struct.pack("<IIIIIII", MAGIC, 0, n, o_off, t_off, 0, son))
        f.write(ot)
        f.write(tt)
        f.write(idb)
        f.write(strb)


def main():
    if len(sys.argv) != 3:
        print("kullanim: ding-mo-patch.py <kaynak.mo> <cikti.mo>")
        return 2
    d = mo_oku(sys.argv[1])
    eklenen = doldurulan = 0
    for k, v in DICT.items():
        if k not in d:
            d[k] = v
            eklenen += 1
        elif not d[k].strip():
            d[k] = v
            doldurulan += 1
    if "" not in d:
        d[""] = "Content-Type: text/plain; charset=UTF-8\n"
    mo_yaz(sys.argv[2], d)
    print("[ding-mo] eklenen=%d doldurulan=%d toplam=%d -> %s (v28)" % (eklenen, doldurulan, len(d), sys.argv[2]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
