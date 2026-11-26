#!/usr/bin/env python3
"""Plan yardımcısı: plan dosyalarını okumadan sıradaki PAKETİ bulur ve tik atar.

Plan, sohbet başına bir **paket** olacak şekilde bölünmüştür (`#### 📦 PAKET Pxxx` başlıkları).
Bir sohbet yalnızca bir paketi yapar; paket bitince durur, yeni sohbet sıradaki paketi alır.

Kullanım:
  python3 tools/plan.py sonraki            sıradaki paket: görevleri, durumları, dosya:satır
  python3 tools/plan.py paket Pxxx         belirli bir paketin görevleri
  python3 tools/plan.py durum              faz ve paket ilerlemesi
  python3 tools/plan.py tik ID "kanıt"     görevi [x] yapar ve sonuna " — ✓ kanıt" ekler
  python3 tools/plan.py yarim ID "kalan"   görevi [~] yapar ve kalanı yazar
  python3 tools/plan.py engel ID "neden"   görevi [!] yapar ve nedenini yazar
  python3 tools/plan.py kapi FAZ           fazın kapı (K) kontrol listesini yazdırır, örn: kapi F3
  ID yerine DOSYA:SATIR (örn. F03.md:12) da verilebilir; kimliği olmayan (+) görevler için.

Not: Sıra önemlidir. Paket, tüm görevleri [x] ya da [!] olunca biter; bir sonraki pakete aynı sohbette geçilmez.
"""
import os
import re
import sys

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAN = os.path.join(KOK, "docs", "plan")
GOREV = re.compile(r"^(\s*- )\[([ x~!])\]( .*)$")


def faz_dosyalari():
    return sorted(f for f in os.listdir(PLAN) if re.fullmatch(r"F\d+\.md", f))


def oku(dosya):
    with open(os.path.join(PLAN, dosya), encoding="utf-8") as f:
        return f.read().split("\n")


def yaz(dosya, satirlar):
    with open(os.path.join(PLAN, dosya), "w", encoding="utf-8") as f:
        f.write("\n".join(satirlar))


def gorevler(dosya):
    """(satır_no, durum, metin) listesi; satır_no 1 tabanlı."""
    cikti = []
    for i, satir in enumerate(oku(dosya), 1):
        m = GOREV.match(satir)
        if m:
            cikti.append((i, m.group(2), m.group(3).strip()))
    return cikti


def kisalt(metin, n=260):
    metin = metin.replace("**", "")
    return metin if len(metin) <= n else metin[: n - 1] + "…"


PAKET = re.compile(r"^#### 📦 PAKET (P\d+) · (.*)$")


def paketler():
    """Sıralı paket listesi: {id, baslik, dosya, satir, gorevler:[(no, durum, metin)]}."""
    cikti = []
    for dosya in faz_dosyalari():
        mevcut = None
        for i, satir in enumerate(oku(dosya), 1):
            m = PAKET.match(satir)
            if m:
                mevcut = {"id": m.group(1), "baslik": m.group(2), "dosya": dosya, "satir": i, "gorevler": []}
                cikti.append(mevcut)
                continue
            g = GOREV.match(satir)
            if g and mevcut is not None:
                mevcut["gorevler"].append((i, g.group(2), g.group(3).strip()))
    return cikti


def acik(paket):
    return any(d in (" ", "~") for _, d, _ in paket["gorevler"])


def paket_yaz(p):
    bitti = sum(1 for _, d, _ in p["gorevler"] if d == "x")
    print("PAKET %s · %s" % (p["id"], p["baslik"]))
    print("Dosya: docs/plan/%s (paket başlığı satır %d) · %d/%d görev bitti" % (p["dosya"], p["satir"], bitti, len(p["gorevler"])))
    print()
    for no, durum, metin in p["gorevler"]:
        print("%s:%d  [%s] %s" % (p["dosya"], no, durum, kisalt(metin)))


def sonraki(_adet=None):
    liste = paketler()
    for n, p in enumerate(liste):
        if acik(p):
            paket_yaz(p)
            print()
            print("KURAL: Yalnızca bu paketi yap. Her görevi bitince hemen tikle. Hepsi [x]/[!] olunca DUR; sonraki pakete geçme.")
            for q in liste[n + 1:]:
                if acik(q):
                    print("Sonraki paket (yeni sohbette): %s · %s" % (q["id"], q["baslik"]))
                    break
            return
    print("Açık paket kalmadı (ya da hepsi [!] engelli). `durum` komutuna bak.")


def paket_goster(pid):
    for p in paketler():
        if p["id"] == pid.upper():
            paket_yaz(p)
            return
    sys.exit("Paket bulunamadı: %s" % pid)


def durum():
    toplam_t = toplam_b = 0
    for dosya in faz_dosyalari():
        g = gorevler(dosya)
        b = sum(1 for _, d, _ in g if d == "x")
        e = sum(1 for _, d, _ in g if d == "!")
        y = sum(1 for _, d, _ in g if d == "~")
        t = len(g)
        toplam_t += t
        toplam_b += b
        ad = oku(dosya)[0].lstrip("# ")
        print("%-4s %3d/%-3d  engelli:%-2d yarım:%-2d  %s" % (dosya[:-3], b, t, e, y, ad))
    liste = paketler()
    bitenp = sum(1 for p in liste if not acik(p))
    print("TOPLAM görev %d/%d · paket %d/%d" % (toplam_b, toplam_t, bitenp, len(liste)))


def ara(gid):
    m = re.fullmatch(r"(F\d+\.md):(\d+)", gid)
    if m:
        satirlar = oku(m.group(1))
        i = int(m.group(2)) - 1
        if 0 <= i < len(satirlar) and GOREV.match(satirlar[i]):
            return m.group(1), satirlar, i
        sys.exit("Görev bulunamadı: %s" % gid)
    desen = re.compile(r"^(\s*- )\[[ x~!]\]( \**%s\b)" % re.escape(gid))
    for dosya in faz_dosyalari():
        satirlar = oku(dosya)
        for i, s in enumerate(satirlar):
            if desen.match(s):
                return dosya, satirlar, i
    sys.exit("Görev bulunamadı: %s" % gid)


def isaretle(gid, isaret, ek):
    dosya, satirlar, i = ara(gid)
    m = GOREV.match(satirlar[i])
    govde = re.sub(r" — (✓|devam|ENGEL).*$", "", m.group(3))
    etiket = {"x": "✓", "~": "devam", "!": "ENGEL"}[isaret]
    satirlar[i] = "%s[%s]%s%s" % (m.group(1), isaret, govde, (" — %s %s" % (etiket, ek)) if ek else "")
    yaz(dosya, satirlar)
    print("%s:%d -> [%s]" % (dosya, i + 1, isaret))


def kapi(faz):
    dosya = "%s.md" % faz.upper() if re.fullmatch(r"F\d{2}", faz.upper()) else "F%02d.md" % int(faz.upper().lstrip("F"))
    satirlar = oku(dosya)
    yaz_ = False
    for s in satirlar:
        if s.startswith("### Kapı"):
            yaz_ = True
        if yaz_:
            print(s)


def main():
    a = sys.argv[1:]
    if not a or a[0] in ("-h", "--help"):
        print(__doc__)
    elif a[0] == "sonraki":
        sonraki()
    elif a[0] == "paket" and len(a) >= 2:
        paket_goster(a[1])
    elif a[0] == "durum":
        durum()
    elif a[0] == "tik" and len(a) >= 2:
        isaretle(a[1], "x", a[2] if len(a) > 2 else "")
    elif a[0] == "yarim" and len(a) >= 2:
        isaretle(a[1], "~", a[2] if len(a) > 2 else "")
    elif a[0] == "engel" and len(a) >= 2:
        isaretle(a[1], "!", a[2] if len(a) > 2 else "")
    elif a[0] == "kapi" and len(a) >= 2:
        kapi(a[1])
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
