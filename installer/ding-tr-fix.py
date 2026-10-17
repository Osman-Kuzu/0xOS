#!/usr/bin/env python3
# ding-tr-fix.py - DING (desktop-icons-ng) Turkce bos cevirilerini doldurur.
# Arch paketindeki ding.mo'yu indirip acar, BOS msgstr'leri doldurur,
# msgfmt ile derleyip ISO profiline gomulu .mo olarak yazar
# (airootfs katmani paket dosyasini ezer).
# Ag/arac eksikliginde sessiz gecer; build'i ASLA bozmaz (cikis her zaman 0).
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
        with open(po_path, encoding="utf-8") as f:
            lines = f.read().split("\n")
        entries = []
        comments, msgid, msgstr, in_what = [], None, None, None
        def push():
            if msgid is not None:
                entries.append({"c": comments[:], "id": msgid, "str": msgstr or "",
                                "fuzzy": any("fuzzy" in c for c in comments)})
        for ln in lines + [""]:
            if ln.startswith("#"):
                if msgid is not None and msgstr is not None:
                    push()
                    comments, msgid, msgstr = [], None, None
                comments.append(ln)
            elif ln.startswith("msgid"):
                if msgid is not None and msgstr is not None:
                    push()
                    comments, msgid, msgstr = [], None, None
                in_what = "id"
                msgid = unpo(ln[5:])
            elif ln.startswith("msgstr"):
                in_what = "str"
                msgstr = unpo(ln[6:])
            elif ln.startswith('"') and in_what:
                if in_what == "id":
                    msgid = (msgid or "") + unpo(ln)
                else:
                    msgstr = (msgstr or "") + unpo(ln)
            elif ln.strip() == "":
                if msgid is not None:
                    push()
                    comments, msgid, msgstr, in_what = [], None, None, None
        filled = 0
        for e in entries:
            if e["id"] == "":
                continue
            key = norm(e["id"])
            if key in FIXN and e["str"].strip() == "":
                e["str"] = FIXN[key]
                e["c"] = [c for c in e["c"] if "fuzzy" not in c]
                filled += 1
        with open(po_path, "w", encoding="utf-8") as f:
            for e in entries:
                for c in e["c"]:
                    f.write(c + "\n")
                f.write("msgid %s\n" % poesc(e["id"]))
                f.write("msgstr %s\n\n" % poesc(e["str"]))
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
