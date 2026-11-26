# YEDİ BÜYÜK GÜNAH: STEAM'İN EN İYİ KART OYUNU OLMA PLANI (İNDEKS)

> Hedef: Prototipi Balatro ve Slay the Spire ile aynı vitrine çıkabilecek, stüdyo kalitesinde,
> bırakması zor ama **dürüst** bir oyuna dönüştürmek. 481 görev, 175 paket, 17 faz.
>
> **ÇALIŞMA BİÇİMİ: Her sohbet tam olarak BİR PAKET yapar, sonra durur.**
> Paket = tek sohbette bitebilecek boyutta, sıralı görev grubu (`#### 📦 PAKET Pxxx` başlıkları).
> Kullanıcı paket bitince yeni sohbet açar. Bir sonraki pakete **geçme**, sohbet bağlamı yeterli olsa bile.
>
> **TOKEN TASARRUFU:** Plan dosyalarını baştan sona okuma. Yalnızca bu indeksi oku, sonra `python3 tools/plan.py sonraki` çalıştır.

## Oturum Protokolü

1. Bu indeksi oku (sadece bu sayfa).
2. `python3 tools/plan.py sonraki` çalıştır: sıradaki **paketi**, görevlerini, durumlarını ve dosya:satır konumlarını verir.
3. Paketteki görevleri **sırayla** yap. **Her görev bitince hemen tikle** (sohbet sonunu bekleme).
4. Bağlam gerekirse yalnızca o faz dosyasını `Read` ile **offset/limit** vererek oku (paket başlığının çevresi). Diğer fazlara bakma.
5. **Kanıt kuralı** (aşağıda) ile doğrula, sonra tik at:
   - `python3 tools/plan.py tik F3.2.1 "ne yapıldı, ne ile doğrulandı"`
   - Yarım kaldıysa: `python3 tools/plan.py yarim F3.2.1 "ne kaldı"`
   - Kullanıcı/hesap/ödeme gerekiyorsa: `python3 tools/plan.py engel F8.2.1 "neden"` ve paketteki sonraki göreve geç.
6. **Paket bitiş kuralı:** paketteki her görev `[x]` ya da `[!]` olunca **dur**. Paket bitmeden bağlam dolarsa: biten görevleri tikle, yarımı `yarim` ile işaretle, dur.
7. Karar verdiysen tek satır ekle: `echo "GG.AA.YYYY · F?.?.? · karar · gerekçe" >> docs/plan/ek-E-karar-defteri.md`. Karar defterini **yalnızca karar verirken ya da bir kararı ararken** oku (`tail`).
8. Görev yeni iş doğurduysa ilgili grubun sonuna `- [ ] (+) ...` ekle (aynı pakete bağlanır). Planı yeniden düzenleme.
9. **Kapanış mesajı (zorunlu):** `python3 tools/plan.py durum` çalıştır ve kullanıcıya şunu yaz: *"Paket Pxxx bitti: N görev yapıldı, M engelli. İlerleme X/481. Yeni sohbette devam edin; sıradaki paket: Pyyy · başlık."* Başka iş başlatma.

### Durum işaretleri
`[ ]` yapılmadı · `[~]` yarım · `[x]` bitti **ve doğrulandı** · `[!]` engelli (kullanıcı/hesap/ödeme/dış bağımlılık)
Görev metninde `[!]` yazıyorsa o iş kullanıcı gerektirir: önce `engel` işaretle, atla.

### Kanıt kuralı (tik için zorunlu)
- **Mantık/çekirdek:** `godot --headless --path . -s tests/run_tests.gd` 0 hata (+ gerekiyorsa yeni test).
- **UI/görsel/animasyon:** oyunu aç, ekran görüntüsü al (`tests/screenshot.gd`), gerçekten bak. Konsolda ERROR/WARNING yok.
- **Denge:** `tools/sim` raporu (F0.2 sonrası), önce/sonra sayılarıyla.
- **Performans:** `tools/perf_probe.gd` çıktısı bütçe içinde (hedefler: `docs/plan/00-hedefler-ilkeler.md`, yalnızca gerekirse oku).
- **Araştırma görevi:** çıktı `docs/arastirma/<konu>.md`; plana yalnızca karar özeti girer.
- **Varlık görevi:** F8 kalite kapısı + `palette_lint` + oyunda ekran görüntüsü.
- Faz sonu kapısı: `python3 tools/plan.py kapi F3` kontrol listesini yazdırır; hepsi `[x]` olmadan sonraki faza geçilmez (`sonraki` paketleri sırayla verdiği için bu kendiliğinden uygulanır; kapı maddeleri kendi paketindedir).

### Kurallar
- **Ana fikri koru:** günah temalı, Balatro tarzı tek kişilik kart roguelike. Temel kural (denge, cadı kalıcılığı, yardımcı sistemler) ancak F1/F3/F4 kararlarıyla ve karar defteri kaydıyla değişir.
- Sıfırdan yazma yok; parçala ve taşı. Testler yeşil kalmalı. **Satır sayısı hedefi yok**, sadeleştirmek başarıdır, ölü kodu sil.
- Kapsam disiplini: yeni fikir plana girmez, `docs/plan/ek-F-fikir-havuzu.md` dosyasına eklenir.
- Dürüstlük: doğrulamadan "çalışıyor" deme; başarısız testi gizleme.
- Dış araç/MCP/hesap/ödeme gerektiren işi kendi başına satın alma: `engel` + `docs/plan/ek-A-kullanici.md`'ye ekle.
- Commit: F0.1.1'den sonra her biten görev için yerel commit (`F3.2.1: ...`). Push yok. Kullanıcı aksini söylerse atma.
- Telemetri varsayılan kapalı, yalnızca yerel. Yapay zekâ üretimi varlık `docs/sanat/uretim-kaydi.md`'ye işlenir (Steam bildirimi için).
- Yeni testler ilgili alan dosyasına gider; tek dev test dosyasını şişirme.
- Etik sınır (dokunulmaz): loot box, sahte "kıl payı", FOMO, gizli olasılık, cezalandırıcı seri, rahatsız edici bildirim **yok**. Ayrıntı: `00-hedefler-ilkeler.md` §2.5.

## Dosya haritası (yalnızca gerektiğinde aç)

| Dosya | İçerik | Ne zaman |
|---|---|---|
| `docs/plan/F00.md` … `F16.md` | Fazların görevleri ve kapıları | Yalnızca `sonraki`'nin gösterdiği faz |
| `docs/plan/00-hedefler-ilkeler.md` | Ölçülebilir hedefler, araştırma ilkeleri, kilometre taşları | Hedef/ilke gerekince |
| `docs/plan/ek-A-kullanici.md` | Kullanıcıdan gerekenler | Bir görev `engel` olunca |
| `docs/plan/ek-B-araclar.md` | Araç ve MCP seçenekleri | F8.2 ve F9 |
| `docs/plan/ek-C-envanter.md` | Varlık envanteri | F8/F9/F11 |
| `docs/plan/ek-D-risk.md` | Risk kaydı | Faz kapılarında |
| `docs/plan/ek-E-karar-defteri.md` | Kararlar (yalnızca ekleme) | Karar verirken |
| `docs/plan/ek-F-fikir-havuzu.md` | Plan dışı fikirler | Fikir eklerken |
| `docs/plan/ek-G-kaynaklar.md` | Araştırma kaynakları | F1.5 |

## Fazlar (sıra bağlayıcı)

F0 Temel · F1 Vizyon/kararlar · F2 Mimari · F3 Denge · F4 Çekirdek derinlik · F5 İlk deneyim · F6 UI/UX sistemi ·
F7 Animasyon/juice/derinlik · F8 Pixel art · F9 Ses/müzik · F10 Bağlılık/geri dönüş · F11 İçerik · F12 Platform/erişilebilirlik/yerelleştirme ·
F13 Steam · F14 QA · F15 Mağaza/pazarlama · F16 Lansman.

Kilometre taşları: **M0** F0–F2 sağlam zemin · **M1** F3–F4 kazanılabilir oyun · **M2** F5–F7 + F8 pilot dikey dilim ·
**M3** demo (Next Fest) · **M4** yayın adayı · **M5** lansman.

İlerleme: `python3 tools/plan.py durum`
