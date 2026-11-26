# Yedi Büyük Günah: Ajan Kılavuzu

Godot 4.7 + GDScript ile yazılmış, Balatro'dan ilham alan günah temalı tek kişilik kart roguelike. Hedef: Steam'de çıkacak profesyonel bir oyun.
Kullanıcıyla **Türkçe** konuş. Oyun içi metinler, kod yorumları ve belgeler Türkçe.

## Çalışma düzeni (önce bunu oku)
- Tüm iş [plan.md](plan.md) üzerinden yürür. **Plan dosyalarını baştan sona okuma** (token tasarrufu): yalnızca `plan.md` indeksini oku, sonra `python3 tools/plan.py sonraki` çalıştır.
- **Bir sohbet = bir paket.** `sonraki` sıradaki paketi verir (175 paketten biri, tek sohbette bitecek boyutta). Görevleri sırayla yap, **her görev bitince hemen** `python3 tools/plan.py tik <ID> "kanıt"` ile işaretle (yarımsa `yarim`, kullanıcı/hesap gerekiyorsa `engel`).
- Paketteki her görev `[x]` ya da `[!]` olunca **dur**. Sonraki pakete geçme; kullanıcı yeni sohbet açar. Son mesaj: `plan.py durum` sonucu + "Paket Pxxx bitti, sıradaki Pyyy" (ayrıntı `plan.md` protokolünde).
- Plan dışı iş istenirse önce kullanıcıya söyle; plana ait olmayan fikirler `docs/plan/ek-F-fikir-havuzu.md` dosyasına gider.

## Komutlar
```
godot --path .                                    # oyunu aç (godot: ~/.local/bin/godot veya PATH)
godot --headless --path . -s tests/run_tests.gd   # mantık testleri (şu an 1122 kontrol, 0 hata olmalı)
godot --headless --path . -s tests/ui_smoke.gd    # arayüz duman testi
godot --path . -s tests/screenshot.gd -- <klasör> # ekran görüntüsü (pencere gerekir, başsız çalışmaz)
./baslat.sh [--editor|--test]                     # başlatıcı
python3 tools/plan.py sonraki                     # sıradaki paket (bu sohbetin işi)
python3 tools/plan.py durum                       # görev ve paket ilerlemesi
```
Geçici betik ve çıktıları (simülasyon, ekran görüntüsü) proje klasörüne değil oturumun geçici klasörüne yaz.

## Yapı
- `scripts/core/` oyun kuralları, **arayüzden bağımsız** (RunState, RoundState, Scoring, HandEvaluator, WitchEffects, ShopPack, Payout, Penance).
- `scripts/data/` kart verisi · `scripts/ui/` ekranlar ve görsel kod · `scripts/main.gd` ekran akışı · `scenes/main.tscn`.
- `tests/` testler · `tools/` yardımcı araçlar · `docs/` tasarım belgesi ve plan (`docs/plan/`).
- `.godot/` Godot'un önbelleği: elle düzenleme.

## Kod kuralları
- Girinti **TAB**. `class_name` ve `##` Türkçe belge yorumları kullanılır; mevcut stile uy.
- Çekirdek mantık UI'ya bağımlı olmamalı; yeni kural `scripts/core/` içine ve testiyle birlikte girer.
- Rastgelelik oyun mantığında tek kaynaktan (seed'li) gelmeli; görsel/VFX rastgeleliği mantığa karışmaz (plan F0.3).
- Mevcut kodu sıfırdan yazma; parçala ve taşı. Satır sayısı hedefi yok, ölü kodu sil.
- Görsel/ses/metin değişikliklerinde piksel sanat kuralları: `nearest` filtre, palet dışı renk yok (plan F8).
- Hata ya da uyarı bırakma: konsol temiz olmalı.

## Sınırlar
- Kullanıcı istemedikçe **push yok**. Yerel commit yalnızca plan protokolünün izin verdiği şekilde (F0.1.1 sonrası, görev başına).
- Dış araç, MCP, hesap, ödeme, yeni kütüphane: kendi başına kurma; görevi `engel` işaretle ve `docs/plan/ek-A-kullanici.md`'ye yaz.
- Doğrulamadan "çalışıyor" deme; başarısız testi gizleme. Ana oyun fikrini plan kararı olmadan değiştirme.
- Etik sınır: loot box, sahte "kıl payı", FOMO, gizli olasılık, cezalandırıcı seri, rahatsız edici bildirim eklenmez.

## Bilinen durum
- Denge bozuk: kayıtta 15 koşu 0 zafer; botla ortanca 5 tur (plan F3 bunu çözer).
- `assets/fonts/` boş, yazı tipi varsayılan font; tüm sanat kodla üretiliyor (plan F6, F8).
- Git deposu henüz yok (plan F0.1.1 kurar).
