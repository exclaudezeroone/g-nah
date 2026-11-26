# Yedi Büyük Günah: Tasarım Belgesi

Balatro'dan ilham alan, tek kişilik, piksel sanat görünümlü roguelike kart oyunu.
Godot 4.7 + GDScript. "Karar" = netleşti, "Geçici" = prototip için bizim koyduğumuz, sonra dengelenecek.

## Deste (karar)
- 4 aile: **Aşk, Nefret, Korku, Utanç**; her ailede 13 kart = 52 kart.
- Her ailede: Kral (13), Prenses (12), **Lethe** (11), 2-10 (yazan sayı kadar), **Cadı** (puansız).
- **Lethe**: eski adıyla saf kart. Köşelerinde **1** yazar, ortada "Lethe". Sıralamada hep 1'dir (2'nin altı), puanı 11.
- Sıra değerleri (`rank`): Cadı 0, Lethe 1, 2..10, Prenses 11, Kral 12. Sıra 10-Prenses-Kral olarak devam eder, Lethe 10'un üstüne geçmez.

## Cadılar (karar)
- Destede tam 4 cadı (her ailenin bir tane). Her cadı en fazla **1 günaha** sahip olur; aynı günah birden fazla cadıda olabilir.
- Başlangıçta cadılar **boştur** (günahsız); günah pazardan gelir.
- Seviye **1-7**. Seviye puanı değil, günah efektini büyütür.
- **Nimet + bedel** birlikte gelir, ikisi de seviyeyle büyür. Cadı **elde olduğu sürece** aktiftir, elden çıkınca biter.
- Cadılar normalde oynanmaz (puansız). Tek istisna **Sabbat**: 4 cadı birlikte oynanırsa her biri **17** puan sayılır (taban 68). Sabbat sonrası cadılar desteye döner, seviyeleri **korunur**.

### Günah efektleri (geçici; kodda `scripts/core/witch_effects.gd`)
| Günah | Nimet | Bedel |
|---|---|---|
| Öfke | bu turdaki her atma için +seviye çarpan | her atma 1 fazla atma hakkı harcar (kalan hak yetmezse kalanı kadar) |
| Açgözlülük | her elde +seviye $ | el boyutu -1 (Sv.5+: -2) |
| Kıskançlık | elde cadılar hariç en çok kartı olan ailelerin her biri: kart başı +seviye taban | diğer aileler: kart başı -seviye |
| Tembellik | kalan (kilitsiz) el başına +seviye çarpan | 1 el hakkı kilitli |
| Oburluk | el boyutu +1..+3 | çarpan -0.25 x seviye |
| Şehvet | tek aile eli: +seviye çarpan | karışık elde çarpan x(1 - 0.07 x seviye) |
| Kibir | tek kart: +3 x seviye çarpan | çok kartta çarpan x(1 - 0.05 x seviye) |

**Lethe kalkanı:** oynanan elde Lethe varsa cadıların puan bedelleri (Kıskançlık kesintisi, Oburluk, Şehvet ve Kibir çarpan kesintisi) o el için askıya alınır; nimetler sürer. El boyutu, atma hakkı ve kilitli el bedelleri etkilenmez.

**Aile tadı** (geçici, `_apply_flavor`): Aşk her elde +$1; Nefret oynanan ele +2 x seviye taban; Korku kendi günahının puan bedellerini hep askıya alır; Utanç turun ilk elinde -1 çarpan (Lethe askıya alır), sonra oynanmış el sayısı kadar +çarpan (2. el +1, 3. el +2, 4. el +3).

## Tur (karar + geçici)
- El: **8 kart**, bir elde en fazla **4 kart** oynanır. Her turda 4 el, 3 atma (geçici).
- Puan = **Taban x Çarpan**. Taban: oynanan kartların puanları toplamı. Çarpan: el türü (+ cadı etkileri).
- **Çeşitlilik ödülü** (geçici): turda ilk kez oynanan el türü +1 çarpan (`Scoring.NEW_HAND_BONUS`). Aynı eli tekrarlamak yerine farklı el kurmayı öne çıkarır.
- Skor hedefe ulaşınca tur hemen biter (Balatro gibi). Ödül: 3 + tur kademesi + kalan kullanılabilir el başına $1 + faiz (her $5 için $1, en fazla $5) + taşırma (hedefi her %50 aşış için $1, en fazla $3) + tempo ($1-2) + **Patron ganimeti** (Patron turunu geçince $2, her 3 bölümde +$1) (geçici). Hesap `scripts/core/payout.gd`'de.
- **Tur değerlendirmesi** (`round_review.gd`): tur sonu panelinde en iyi el, tempo karnesi; kayıpta atma hakkı, kasa, tempo, el çeşitliliği gibi verilerden en fazla 3 somut ipucu.
- Tempo eşiği turun gerçek el sayısına bölünür (Tembellik Patronu 3 el bırakır: pay hedef/3).
- Bir seferde en fazla 5 kart atılabilir, 4 kart oynanabilir.
- 7 bölüm (her biri bir günah: Kibir, Açgözlülük, Şehvet, Öfke, Oburluk, Kıskançlık, Tembellik) x 3 tur (Küçük/Orta/Patron) = 21 tur.
  Hedefler `RunState.ANTE_BASE` ve `STAGE_MULT` içinde (geçici).

Patron turunda (her bölümün 3. turu) günaha göre bir kural geçerlidir: Kibir tek kart yasak, Açgözlülük her el $1, Şehvet Aile Eli/Saf Sıra yasak (4 kart aynı aileyse hangi el olursa olsun), Öfke -1 atma, Oburluk el boyutu -1, Kıskançlık Çift yasak, Tembellik -1 el.

### Ustalık ve Tempo (geçici; `Defs.MASTERY_*`, `Defs.TEMPO_*`)
- **Ustalık:** her el türü run boyunca oynandıkça seviye atlar (2, 5, 9. oynamada Sv.1-3). Seviye başına +0.5 çarpan. Çeşitlilik ödülü (turda ilk kez oynanan tür) ile uzmanlaşma birbirine karşı çalışır: aynı eli kasmak mı, tür değiştirmek mi?
- **Tempo:** bir el en az `hedef / 4` puan getirirse seri +1, yoksa seri sıfırlanır. Seri sonraki ele basamak başı +0.5 çarpan verir (en fazla +1.5). Tur kazanılırken seri 2 ise $1, 3+ ise $2 ödül.
- **Koşu özeti ve rekor:** koşu bitince en iyi el, en çok oynanan tür ve tempo serisi gösterilir; en çok kazanılan tur ve en iyi el `user://rekor.cfg` içinde saklanır, menüde görünür.

### El türleri ve çarpanlar (geçici; `scripts/core/hand_evaluator.gd`)
Yüksek Kart x1 (başka el türü oluşmayan 1-4 kart), Çift x2, İki Çift x2.5, Üçlü x3, Sıra x3 (3+ ardışık, aile fark etmez), Aile Eli x4 (4 kart aynı aile),
Hanedan x5 (aynı ailenin Lethe+Prenses+Kral), Saf Sıra x6 (4 ardışık aynı aile), **Sabbat x6**, Dörtlü x7.
Oynanan tüm kartların puanı tabana girer (tetikleyici olmayan kart da).

## Pazar (karar + geçici fiyatlar)
Her ziyarette 3 paket, yenileme $2 (aynı ziyarette her 2 yenilemede +$1). Teklifler rastgele ama güvenceli: günahsız cadı varsa ona günah veren paket çıkar, her pazarda en az bir cadı/ritüel paketi bulunur. Günahlı cadıda seviye arttıkça derinleştirme teklifi sıklaşır (Sv.3+: %80); dönüşümde başka cadıda olmayan günahlar öne çıkar. Beş paket türü:
- **Aile paketi (4)**, $4: o ailenin tüm kartlarına +1 puan (cadı dahil; cadının puanı olmadığı için etkisi şimdilik yok), üst üste biner.
- **Rol paketi (12)**, $5: tek karta (örn. Aşk Prensesi) +5 puan. Rol = Lethe, Prenses, Kral. Sayı kartları geliştirilemez.
- **Cadı paketi (28)**, $6: ailenin cadısı aynı günahtaysa +1 seviye, farklıysa günah değişir ve Sv.1'e döner.
  Cadının günahı varsa paketin yarısı o günahı derinleştirir (kalanı rastgele), böylece seviye atlamak mümkün olur.
- **Ritüel paketi (9)**, $5: seçilen el türünün ustalığını bir seviye yükseltir. Oyuncunun çok oynadığı türler daha sık çıkar; ustalığı tavandaki tür çıkmaz.
- **Arınma paketi**, $3: destedeki zayıf bir sayı kartını (2-7) kalıcı olarak çıkarır; teklifte hangi kartın gideceği yazar. Deste inceldikçe iyi kartlar (ve Lethe, Prenses, Kral) daha sık gelir. Her ailede en az 6 sayı kartı kalır (aile mührü ve Aile Eli tıkanmasın), yani koşuda en fazla 12 kart çıkar, deste en az 40 kart olur. Aynı pazarda iki teklif aynı ailenin tabanını delmesin diye paket alınırken uygunluk yeniden sınanır.

## Sonsuz Gece (karar + geçici sayılar)
21 turu geçince zafer ekranında üçüncü bir seçenek açılır: **Sonsuz Gece (C)**. Koşu, deste ve cadılar olduğu gibi sürer; önce pazar açılır, sonra yedi bölüm baştan başlar (`RunState.night`). Hedefler son bölümden başlayarak her bölümde `Defs.ENDLESS_GROWTH` (x1.34) katına çıkar: ilk Sonsuz Gece turu 4690, o gecenin Patronu ~59 bin. Tur ödülüne her gece +$1 eklenir (tavan $4), Patron ganimeti toplam bölüme göre büyür. Zafer rekora zafer ekranında işlenir; gecede düşmek koşuyu ikinci kez saymaz, yalnızca tur, en iyi el ve "Sonsuz Gece: N bölüm" rekorlarını günceller. Tur ekranının sol panelinde gece rozeti (`night_badge.gd`) görünür.

## Görsel
Piksel sanat. 640x360 mantıksal alan, 2x ölçekle 1280x720 pencere (`canvas_items` esnetme), `nearest` filtre. Kart, gravür, mühür, simge ve yarasa dokuları mantıksal pikselin 2 katı yoğunlukta üretilir (kart 56x80 alanda 112x160 doku); varsayılan pencerede bir doku pikseli bir ekran pikseline denk gelir. Küçük bit haritalar `PixelArt.upscale` (EPX) ile büyütülür.
Yedi günahın kendi mühürü var (`sin_sigil.gd`: 9x9 amblem, 24 piksel disk). Günahlı cadının gravüründe sol üst köşeye basılır, tur ekranında cadı panelinde ve bölüm başlığında, pazarda cadı paketi ve panellerinde, bölüm/Patron tanıtım bandında (`round_banner.gd`) ve bitişteki Günah Yolu'nda (`sin_path.gd`) görünür; Kurallar sayfasının ikinci sayfası (G) yedi günahı mührüyle listeler.
**Piksel cilası** (`pixel_polish.gd`, gravür / mühür / kart sırtına uygulanır): ton sınırlarında damalı geçiş (`blend_tones`), ışığa dönük kenarda parlak çizgi ve gölgede zeminden yansıyan soğuk ışık (`rim_and_bounce`), altın yüzeylerde dört kollu parıltı (`gold_glints`), soyluların boş köşesine ailenin arması (`family_crest`), figürün çevresinde ailenin biçimini taşıyan ışık tozları (`motes`: kalp, alev, göz, hilal), kart sırtında madalyonu çevreleyen inci dizisi (`bead_ring`). Mühürde amblem günahın renginde ışır; kart kâğıdı aileye göre farklı yaşlanma lekeleri ve aşınmış kenar taşır; gece gökyüzünün yıldızları dört renkte, uçlara doğru sönen kollarla parlar. Hepsi saf işlevdir (işçi iş parçacığında çalışır) ve aynı girdiyle aynı resmi üretir.
**Pixel sanat 2** (ikinci cila): el rehberinin sağ üstünde her el türünün şeması (`hand_diagram.gd`, dört minik kart; eli oluşturan kartlar altın çerçeveyle yükselir, katılmayanlar kararır; rakamlar 3x5 piksel yazı tipiyle basılır). Geliştirilmiş kartın foil yansıması (`card_foil.gd`) artık noktalı (Bayer) ışık bantlarıdır, puan artışı büyüdükçe üç kademede altından prizmaya döner. Sv.3'ten itibaren cadı kartı çerçeve alır (`witch_frame.gd`): Sv.3-4 köşe pahları, Sv.5-6 günah renginde köşe mücevherleri ve baklavalar, Sv.7 köşe kıvrımları ve ışıltılı çift çizgi. Arınma paketinin gravürü kor alevi taşır (`flame` simgesi). Sonsuz Gece rozeti hilal, yıldızlar ve gece numarasını 2x yoğunlukta çizer; halkası geceler derinleştikçe altından kızıla döner.
Şimdilik kartlar ve semboller kodla çiziliyor (`card_view.gd`, `pixel_art.gd`). Gerçek sprite'lar gelince bu iki dosya değişir.
Piksel font eklemek için `.ttf` dosyasını `assets/fonts/pixel.ttf` yoluna koymak yeterli, tema otomatik yükler.

## Ses (`scripts/ui/sfx.gd`)
Dış ses dosyası yok: her efekt birkaç sesin (sinüs, üçgen, kare, süzgeçli gürültü, çan) toplanıp 16 bit PCM'e pişirilmesiyle kodla üretilir. Efektler menü açılırken arka planda hazırlanır (`warm_up.gd`).
- Seçme / bırakma, Oyna (küçük el, büyük el), atma, reddedilen eylem, kart dağıtma, ustalık atlaması, seri bozulması, yeni mühür, pazar alışverişi, tur zaferi / yenilgisi, bölüm gongu (Patron'da gergin), düğme tıklaması ve kartın üstüne gelme sesi.
- Oynama sesinin perdesi tempo serisiyle yükselir (`streak_pitch`); son el hedefe yetmiyorken kenarın kızıl nabzı gerçek bir kalp atışıyla (`pulse`) eşleşir.
- Fon müziği: Am akoru üzerinde 8 saniyelik dikişsiz bir vızıltı + seyrek pentatonik çanlar. Perdesi bölüm ilerledikçe ve Patron turunda yükselir (`mood_pitch`), yenilgide alçalır.
- **M** tuşu, menü ve duraklatma menüsündeki düğme sesi açıp kapatır; seçim `user://ayarlar.cfg` içinde `ses` anahtarında saklanır.

## Açık konular
- Çarpan/hedef/fiyat dengesi (hepsi geçici, test edilecek)
- Aile tadı dengesi (4 aile için basit ilk sürüm eklendi; 28 tam varyasyon hâlâ açık)
- Patron kısıtları dengesi (kurallar eklendi, `RunState.boss_text`; hepsi geçici)
- Lethe kalkanı eklendi (dengesi test edilecek)
- Seçimde en fazla 4 kart sınırı atma için de geçerli (gerekirse atmada serbestleştirilir)
- Ses seviyesi ayarı (şimdilik yalnızca aç/kapa), kayıt, ayarlar menüsü
