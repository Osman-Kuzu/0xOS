#!/usr/bin/env python3
# ding-tr-fix.py - DING (desktop-icons-ng) Turkce bos cevirilerini doldurur.
# Arch paketindeki ding.mo'yu indirip acar, BOS msgstr'leri doldurur,
# msgfmt ile derleyip ISO profiline gomulu .mo olarak yazar
# (airootfs katmani paket dosyasini ezer).
# Ag/arac eksikliginde sessiz gecer; build'i ASLA bozmaz (cikis her zaman 0).
# Parser CERRAHIDIR: dolgular satir-duzeyde yapilir; cogul girdiler
# (msgid_plural) ve baslik bolumu oldugu gibi aktarilir (onceki parser
# msgid_plural'i msgid sanip dosyayi bozabiliyordu).
import os
import shutil
import subprocess
import sys
import tempfile

# normalize edilmis msgid -> Turkce (sadece BOS olanlar doldurulur, mevcut korunur)
FIX = {
    "Paste": "Yapıştır",
    "Select All": "Tümünü Seç",
    "Arrange Icons": "Simgeleri Düzenle",
    "Arrange By…": "Düzenleme Ölçütü…",
    "Show Desktop in Files": "Masaüstünü Dosyalarda Göster",
    "Change Background…": "Arka Planı Değiştir…",
    "Desktop Icons Settings": "Masaüstü Simgeleri Ayarları",
    "Display Settings": "Ekran Ayarları",
    "New Folder": "Yeni Klasör",
    "Properties": "Özellikler",
    "Open in Terminal": "Terminalde Aç",
    "Open With…": "Birlikte Aç…",
    "Rename…": "Yeniden Adlandır…",
    "Cut": "Kes",
    "Copy": "Kopyala",
    "Delete": "Sil",
    "Create Link": "Bağlantı Oluştur",
    "Move to…": "Taşı…",
    "Copy to…": "Kopyala…",
    "Open in New Window": "Yeni Pencerede Aç",
    "Empty Trash…": "Çöp Kutusunu Boşalt…",
}

def norm(s):
    return s.replace("...", "…").strip()

FIXN = {norm(k): v for k, v in FIX.items()}

def warn(msg):
    print("[ding-tr] UYARI: %s (atlandi, build devam)" % msg)

def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True)

def unpo(s):
    s = s.strip()
    if len(s) >= 2 and s.startswith('"') and s.endswith('"'):
        s = s[1:-1]
    return (s.replace("\\\\", "\x00").replace('\\"', '"')
             .replace("\\n", "\n").replace("\x00", "\\"))

def poesc(s):
    return '"%s"' % (s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n"))

def fill_po(path):
    # satir-duzeyi dolgu; her sey oldugu gibi, yalniz BOS hedefler degisir
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    out = []
    i = 0
    n = len(lines)
    filled = 0
    while i < n:
        ln = lines[i]
        if ln.startswith("msgid_plural"):
            # cogul girdi: dokunma, bosluk satirina kadar oldugu gibi aktar
            while i < n and lines[i].strip() != "":
                out.append(lines[i]); i += 1
            continue
        if ln.startswith("msgid"):
            parts = [unpo(ln[5:])]
            j = i + 1
            while j < n and lines[j].startswith('"'):
                parts.append(unpo(lines[j])); j += 1
            msgid_full = "".join(parts)
            cur = []
            k = j
            if k < n and lines[k].startswith("msgstr"):
                cs = k; k += 1
                while k < n and lines[k].startswith('"'):
                    k += 1
                cur = lines[cs:k]
            nxt = k
            key = norm(msgid_full)
            if cur:
                cur_str = unpo(cur[0][7:]) + "".join(unpo(x) for x in cur[1:])
            else:
                cur_str = None
            if key in FIXN and cur_str is not None and cur_str.strip() == "":
                # doldur; ustteki fuzzy yorumlarini dusur (fuzzy ceviri yok sayilir)
                w = len(out) - 1
                while w >= 0 and out[w].startswith("#"):
                    if "fuzzy" in out[w]:
                        out[w] = None
                    w -= 1
                out = [x for x in out if x is not None]
                out.append(ln)
                out.extend(lines[i + 1:j])
                out.append("msgstr %s" % poesc(FIXN[key]))
                filled += 1
            else:
                out.append(ln)
                out.extend(lines[i + 1:j])
                out.extend(cur)
            i = nxt
            continue
        if ln.strip() == "":
            if out and out[-1] != "":
                out.append("")
            i += 1
            continue
        out.append(ln)
        i += 1
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out))
    return filled

def main():
    if len(sys.argv) < 2:
        warn("hedef .mo yolu verilmedi")
        return 0
    target = sys.argv[1]
    for tool in ("msgunfmt", "msgfmt"):
        if not shutil.which(tool):
            warn("%s yok" % tool)
            return 0
    tmp = tempfile.mkdtemp(prefix="oxding")
    try:
        r = run(["pacman", "-Sw", "--noconfirm", "--cachedir", tmp,
                 "gnome-shell-extension-desktop-icons-ng"])
        pkgs = [f for f in os.listdir(tmp) if f.endswith(".pkg.tar.zst")]
        if not pkgs:
            warn("paket indirilemedi")
            return 0
        pkg = os.path.join(tmp, pkgs[0])
        mo_rel = "usr/share/locale/tr/LC_MESSAGES/ding.mo"
        mo_dir = os.path.join(tmp, "mo")
        os.makedirs(mo_dir, exist_ok=True)
        if shutil.which("unzstd"):
            r = run(["sh", "-c", "unzstd -c '%s' | tar -x -C '%s' ./%s" % (pkg, mo_dir, mo_rel)])
        else:
            r = run(["bsdtar", "-xf", pkg, "-C", mo_dir, "./" + mo_rel])
        mo_src = os.path.join(mo_dir, mo_rel)
        if not os.path.isfile(mo_src):
            warn(".mo paketten cikarilamadi")
            return 0
        po_path = os.path.join(tmp, "ding-tr.po")
        r = run(["msgunfmt", mo_src, "-o", po_path])
        if r.returncode != 0 or not os.path.isfile(po_path):
            warn("msgunfmt basarisiz")
            return 0
        filled = fill_po(po_path)
        parent = os.path.dirname(target)
        if parent:
            os.makedirs(parent, exist_ok=True)
        r = run(["msgfmt", "-o", target, po_path])
        if r.returncode != 0:
            warn("msgfmt basarisiz")
            return 0
        print("[ding-tr] %d ceviri dolduruldu -> %s" % (filled, target))
        return 0
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

sys.exit(main())
