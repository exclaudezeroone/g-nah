# Hedefler, Araştırma İlkeleri, Kilometre Taşları
> Yalnızca gerektiğinde oku (tüm görevler için gerekmez).

## 1. Kuzey Yıldızı ve Ölçülebilir Hedefler

**Tek cümle (taslak, F1'de kesinleşir):** "Cadıların nimetini bedelle ödediğin, her elde hesap yapıp kumar oynadığın, 40 dakikalık gotik bir kart roguelike."

**Üç sütun (taslak):**
1. **Bedelin tadı:** Her güç bir bedel taşır; en iyi anlar riski doğru aldığın andır.
2. **Okunur kudret:** Karmaşık build'ler bile tek bakışta anlaşılır; skor sayma anı sinema gibidir.
3. **Bir tur daha:** Ölüm öğretir, yeniden başlamak saniyeler sürer, her koşuda yeni bir şey keşfedersin.

### Ölçülebilir hedefler (başlangıç hipotezi, F3 ve playtest ile ayarlanır)
| Alan | Hedef |
|---|---|
| İlk eğlence anı | Menüden ilk puan animasyonuna **≤ 90 sn** |
| Koşu uzunluğu | Tam koşu **35–50 dk**; erken ölüm **8–15 dk** |
| Yeniden başlama | Ölümden yeni koşuya **≤ 3 sn, ≤ 2 girdi** |
| Kazanma oranı (Derece 0) | Orta bot ~%20, güçlü bot ~%40, uzman insan **≥ %50**; ilk zafere ortalama 5–8 koşu |
| Karar yoğunluğu | Tur başına anlamlı karar ≥ 6; "hiç karar yok" sahnesi yok |
| Kare hızı | 1080p'de **60 FPS sabit** (p99 kare ≤ 20 ms), Steam Deck'te 60 FPS |
| Yükleme | Açılış ≤ 4 sn, ekran geçişi ≤ 0,5 sn |
| Bellek | ≤ 1 GB |
| Öğretici | İlk kez oynayanların ≥ %85'i öğreticiyi bitirir, ≥ %70'i ilk koşuyu bitirir (playtest) |
| Okunabilirlik | Test oyuncusu "neden kazandım/kaybettim" sorusuna doğru cevap verir (≥ %80) |
| Demo | Demo oynayanlardan wishlist'e dönüşüm ≥ %20 (kıyas medyanı ~%16) |
| Wishlist | Steam Next Fest öncesi **≥ 2.000**, lansmanda **≥ 10.000** (ideal) |
| Erişilebilirlik | Game Accessibility Guidelines "temel" katmanı %100 |
| Kalite çıtası | Steam'de hedef: "Çok Olumlu" (%80+ olumlu), Steam Deck "Doğrulandı" |

---

## 2. Araştırma Bulguları ve Tasarım İlkeleri

Kaynaklar Ek G'de. Bulguların bir kısmı ikinci el özet; **birincil kaynak doğrulaması** `docs/arastirma/` altında yapılmalı (F1.5).

### 2.1 Balatro'dan dersler
- Geliştirici, eğlencenin "karmaşık bir kombo kurmak, tetiklemek ve yetip yetmeyeceğini beklemek" olduğunu söylüyor. Skor sayımı yalnızca süs değil, **çekirdek tasarım**: joker sırası, sayaç ve sarsıntı puanlamayla birlikte tasarlanmış.
- Geliştirmeye döndüğünde ilk iş, kartların üzerine gelince ve puan alınca **dönme/ölçek sallanması** olmuş. Küçük "jiggle" bile hissi belirliyor.
- Geç oyunda poker bırakılıp **efekt sıralamasına** geçiliyor. Okunabilir sıra, derinliğin kendisi.
- Eleştiri: Gizli puan değerleri oyunu slot makinesine yaklaştırıyor. **Bizim ilkemiz: kurallar şeffaf, sonuç dalgalı.**
- Çıkarım: Bizde puanlama bir "sıralı olay listesi" olmalı (F2.3); animasyon bu listeyi oynatmalı (F7.3).

### 2.2 Slay the Spire'dan dersler
- Denge **ölçüme** dayanıyor: her kart ve yadigârın seçilme ve kazanma oranları milyonlarca koşuda izleniyor (GDC 2019 "Metrics Driven Design and Balance").
- Hedef "her şey eşit güçlü" değil, "her seçeneğin anlamlı bir yeri olması".
- Güçlü sinerjiler tek oyunculu oyunda sorun değil, **tasarım hedefi**.
- Yüzlerce kart fikri kesilmiş ("kasap gibi"): kalite için acımasız eleme.
- Çıkarım: Telemetri ve sim altyapısı (F0.2, F3) içeriğin önünde gelir. Her yadigâr için "seçilme/kazanma" tablosu çıkar.

### 2.3 Meta-ilerleme ve ilk deneyim
- Başarılı roguelike'lar meta-ilerlemeyi **güç yerine çeşitlilik** olarak veriyor (yeni seçenekler açılır). Güç sıçraması tasarımı bozar.
- Erken açılımlar **öğretici** işlevi görür: oyuncu sistemleri kademeli öğrenir.
- Zorluk **seçilebilir** olmalı (Ascension tarzı), kilit kilit açılan merdiven yerine.
- Çıkarım: Kefaret dereceleri 0–20 olarak genişler (F10.4), açılan her şey yeni seçenek olur. Yeni oyuncu için ilk koşular kademeli sistem tanıtır (F5.1).

### 2.4 "Bir koşu daha" psikolojisi (etik çerçeveyle)
Kaynaklardaki ortak bulgular:
- **Değişken ödül:** Beklenti, ödülün kendisinden güçlü. Pazar teklifleri, paket açma, patron ödülü bunun için var.
- **Akış:** Beceri ile zorluk dengesi. Çok kolay sıkar, çok zor yıldırır. (Şu an oyun fazla zor: 0 zafer.)
- **Kısa geri dönüş:** Kayıptan sonra ne kadar çabuk oyuna dönülürse "bir tur daha" ihtimali artar. Uzun koşunun kötü şansla bitmesi tükenmişlik yaratır.
- **Ölümde kazanım:** Koşu kaybedilse bile bir şey açılır, bir şey öğrenilir.
- **Açık döngü:** Tamamlanmaya yakın koleksiyon ve ilerleme çubukları merak yaratır.
- **Net çıkış noktası:** Tatmin edici bir bitişten sonra "kaydet ve çık" kolay olmalı. Bağlılık, tuzağa düşürme değil, **memnuniyetten doğan dönüş** olmalı.

### 2.5 Etik sınırlar (bu oyunun "dokunulmaz" kuralları)
Bu oyun **premium** (tek seferlik satın alma). Bu yüzden:
- Yok: loot box, günlük giriş cezası, sahte aciliyet (FOMO zamanlayıcısı), kayıp korkusu serisi (streak kaybı), rahatsız edici bildirimler.
- Yok: gizli olasılık, hileli "kıl payı kaçırma" (near-miss) manipülasyonu. Sonuçlar dürüst; sistem oyuncuya karşı ayarlanmaz.
- Var: tüm olasılıklar kodeks ekranında görünür; kötü şans koruması (bad-luck protection) şeffaf ve belgeli.
- Var: opsiyonel "mola hatırlatıcısı" ve "kaydet ve çık" her yerde.
- Dürüst hedef: "kimse kalkamasın" değil, **"oyuncu kalkınca bile geri dönmek istesin"**.

### 2.6 Oyun hissi (juice)
- Etki, **animasyon ve ses** üzerinden gelir: easing, ekran sarsıntısı, duraklama (hit-stop), parçacık, ses perdesi.
- Vlambeer'in "Art of Screenshake" dersi: aynı oyun, her katmanda biraz daha geri bildirimle bambaşka hissettirir. Ama **orantı** gerekir: küçük olay küçük, büyük olay büyük efekt.
- Çıkarım: Hareket dili ve yoğunluk ayarı (F7.1, F7.8).

### 2.7 Pixel art, yüksek çözünürlük
- Rampalar yalnızca parlaklık değil **ton kaydırmalı (hue-shift)** olmalı; sabit palet, sabit piksel boyutu tutarlılık verir.
- Yüksek çözünürlükte (hi-bit) yumuşatma (anti-aliasing) elle yerleştirilir; araçlara bırakılmaz.
- Çıkarım: Palet, rampalar, ışık yönü ve çözünürlük ızgarası **sanat kitabında** sabitlenir (F8.1); bir palet denetleme aracı yazılır (F8.3).

### 2.8 Steam ve pazarlama gerçekleri
- Next Fest öncesi wishlist sayısı, fest sırasındaki kazançla en güçlü ilişkili metrik (≈0,83 korelasyon, küçük ve öz-bildirimli örnek). Öneri: **≥ 2.000 wishlist ile** fest'e gir.
- Demo'dan wishlist dönüşümü medyanı ~%16; 30. yüzdelik ~%12, 70. yüzdelik ~%20.
- Wishlist'ten satışa dönüşüm, <5.000 wishlist'te medyan ~%15, çok yüksek wishlist'te ~%25 (tahmini).
- Demo'yu **lansmandan önceki son Next Fest'te** göstermek önerilir.
- Steam, oyuncunun gördüğü **üretken yapay zekâ içeriğini** mağaza sayfasında bildirmeyi şart koşuyor; arka plandaki yardımcı araçlar (kod yardımı) bildirim gerektirmiyor. Bildirim Steamworks içerik anketiyle yapılır (F13).
- Steam Deck "Doğrulandı" için: tüm işlev varsayılan denetleyici düzeniyle erişilebilir, metin girişi ekran klavyesi açar, bulut kaydı olmalı (F12, F13).

### 2.9 Denge yöntemi
- Bot ile yüzlerce koşu: hedef kazanma oranını bir "kadran" gibi okuyup ayarlamak. Bot, **sürümler arası karşılaştırma** için iyi, "mutlak zorluk" için kötü.
- Bot insan davranışını birebir yansıtmaz: bot sonuçları **insan playtest** ile kalibre edilir (F3.6).
- Çıkarım: Başsız, deterministik, seed'li simülasyon (F0.3, F0.2).

### 2.10 Erişilebilirlik
Game Accessibility Guidelines üç katman: temel, orta, ileri. **Temel katman zorunlu**: tuş atama, okunur varsayılan yazı boyutu, kontrol boyutu. Orta: oyun hızı, ayrı ses seviyeleri, arayüz özelleştirme. İleri: ekran okuyucu, engelli test oyuncuları.

---

## 3. Kilometre Taşları ve Kapılar

Bir kapı geçilmeden sonraki kilometre taşının işi "tamamlandı" sayılmaz. Her kapı bir kontrol listesidir (fazın sonunda).

| Kilometre taşı | Fazlar | Anlamı |
|---|---|---|
| **M0 Sağlam Zemin** | F0–F2 | Ölçülebilir, deterministik, veri-güdümlü, test edilebilir temel |
| **M1 Kazanılabilir Oyun** | F3–F4 | Denge çalışıyor, build çeşitliliği var, "ilk 20 dk" eğlenceli |
| **M2 Dikey Dilim** | F5–F7 + F8 pilot | Bir bölüm, tam cilalı: UI, animasyon, sanat, ses |
| **M3 Demo** | F8–F10 kısmen, F12, F13 kısmen | Next Fest'e hazır demo (2 bölüm) |
| **M4 Yayın Adayı** | F8–F14 | Tam içerik, tam sanat/ses, Deck uyumu, QA |
| **M5 Lansman** | F15–F16 | Mağaza, topluluk, lansman, ilk yama |
