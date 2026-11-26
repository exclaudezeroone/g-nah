class_name RunState
extends RefCounted
## Bir run'ın kalıcı durumu: para, ilerleme, deste ve geliştirmeler.

const ANTE_COUNT := 7
const ANTE_BASE := [150, 340, 650, 1100, 1700, 2500, 3500]   # placeholder
const STAGE_MULT := [1.0, 1.5, 2.2]
const STAGE_NAMES := ["Küçük", "Orta", "Patron"]
const TIGHT_WIN_RATIO := 1.15   # son tur hedefin bu oranından azıyla geçildiyse pazar uyarır

var tier: int = 0     # Kefaret derecesi (0..Penance.MAX_TIER)
var money: int = Defs.START_MONEY
var ante: int = 0     # 0..6 (bölüm = günah)
var stage: int = 0    # 0 küçük, 1 orta, 2 patron
var night: int = 0    # Sonsuz Gece sayacı: 0 = ilk yedi bölüm, her tam döngüde +1 (bölüm günahları yeniden başlar)
var endless := false  # zaferden sonra Sonsuz Gece'ye devam edildi mi
var victory_recorded := false   # zafer rekora zaten işlendi (Sonsuz Gece'deki düşüş koşuyu ikinci kez saymaz)
var purged: int = 0   # Arınma paketleriyle desteden çıkarılan kart sayısı
var cards: Array[CardData] = []
var family_level: Array[int] = [0, 0, 0, 0]   # aile paketleri: ailenin her kartına +1/seviye
var hand_plays := {}          # el türü id -> run boyunca oynanma sayısı (ustalık buna bağlı)
var rounds_won: int = 0
var best_hand_total: int = 0
var best_hand_name: String = ""
var best_streak: int = 0
var money_spent: int = 0       # pazarda harcanan toplam para (paket + yenileme)
var interest_earned: int = 0   # tur ödüllerindeki faizden gelen toplam
var bounty_earned: int = 0     # Patron ganimetlerinden gelen toplam
var round_log: Array[Dictionary] = []   # biten her tur: {title, score, target, won, boss, hands, best}


func _init(penance_tier: int = 0) -> void:
	tier = Penance.clamp_tier(penance_tier)
	money = Penance.start_money(tier, Defs.START_MONEY)
	cards = CardData.standard_deck()


func card_points(c: CardData) -> int:
	if c.is_witch():
		return 0
	return c.base_points + c.bonus_points + family_level[c.family]


func get_witch(fam: int) -> CardData:
	for c in cards:
		if c.is_witch() and c.family == fam:
			return c
	return null


func get_card(fam: int, rank: int) -> CardData:
	for c in cards:
		if c.family == fam and c.rank == rank:
			return c
	return null


func target_score() -> int:
	return target_for(ante, stage)


## Verilen bölüm/tur için hedef (Kefaret derecesi dahil). Pazar sıradaki turu bununla gösterir.
## Sonsuz Gece'de (`night_index` > 0) taban hedef son bölümden başlayarak her bölümde ENDLESS_GROWTH katına çıkar.
## `night_index` verilmezse koşunun şimdiki gecesi kullanılır.
func target_for(ante_index: int, stage_index: int, night_index := -1) -> int:
	var n := night if night_index < 0 else night_index
	var base: float = ANTE_BASE[ante_index]
	if n > 0:
		var beyond := n * ANTE_COUNT + ante_index - (ANTE_COUNT - 1)
		base = float(ANTE_BASE[ANTE_COUNT - 1]) * pow(Defs.ENDLESS_GROWTH, beyond)
	return int(base * STAGE_MULT[stage_index] * Penance.target_mult(tier, stage_index == 2))


## Koşunun başından beri kaçıncı bölümde olduğu (Sonsuz Gece'de 7'yi geçer).
func total_ante() -> int:
	return night * ANTE_COUNT + ante


## Sonsuz Gece'de geçilen bölüm sayısı (ilk yedi bölüm sayılmaz).
func endless_antes_cleared() -> int:
	return maxi(0, total_ante() - ANTE_COUNT)


## Pazarın bir sonraki turu: {"ante", "stage", "night", "target", "boss_text"}; son turdaysa boş sözlük.
## Sonsuz Gece'de yedinci bölümden sonra bölüm 0'a döner ve gece bir artar.
func next_round() -> Dictionary:
	if is_last_round():
		return {}
	var next_stage := stage + 1
	var next_ante := ante
	var next_night := night
	if next_stage > 2:
		next_stage = 0
		next_ante += 1
	if next_ante >= ANTE_COUNT:
		next_ante = 0
		next_night += 1
	return {
		"ante": next_ante,
		"stage": next_stage,
		"night": next_night,
		"target": target_for(next_ante, next_stage, next_night),
		"boss_text": boss_rule(Defs.ANTE_SINS[next_ante]) if next_stage == 2 else "",
	}


## Pazarın tek satırlık "sıradaki tur" özeti.
func next_round_text() -> String:
	var nxt := next_round()
	if nxt.is_empty():
		return ""
	var text := "Sıradaki: %s%s Bölümü, %s Tur  ·  Hedef %d" % [night_prefix(nxt["night"]),
		Defs.SIN_NAMES[Defs.ANTE_SINS[nxt["ante"]]], STAGE_NAMES[nxt["stage"]], nxt["target"]]
	if nxt["boss_text"] != "":
		text += "  ·  " + nxt["boss_text"]
	return text


## Pazarda alınan paketin ve yenilemenin bu koşudaki fiyatı.
func pack_price(base_cost: int) -> int:
	return base_cost + Penance.price_extra(tier)


func reroll_cost(base: int) -> int:
	return Penance.reroll_cost(tier, base)


## Aynı pazar ziyaretinde `rerolls` yenileme yapıldıktan sonra sıradaki yenilemenin fiyatı:
## Kefaret fiyatına, her REROLL_RAMP_EVERY yenilemede +$1 eklenir (sonsuz yenileme para eritir).
func reroll_price(rerolls: int) -> int:
	return reroll_cost(Defs.REROLL_BASE_COST) + floori(maxi(0, rerolls) / float(Defs.REROLL_RAMP_EVERY))


## Pazarda para harcar; toplam harcama koşu özetinde görünür.
func spend(cost: int) -> void:
	money -= cost
	money_spent += cost


func interest_cap() -> int:
	return Penance.interest_cap(tier, Defs.INTEREST_CAP)


## Para `amount` iken tur kazanılırsa ödenecek faiz.
func interest_for(amount: int) -> int:
	return mini(floori(maxi(0, amount) / float(Defs.INTEREST_STEP)), interest_cap())


## `cost` harcanırsa tur ödülündeki faiz ne kadar azalır? (Pazar bunu fiyat ipucunda gösterir.)
func interest_loss(cost: int) -> int:
	return interest_for(money) - interest_for(money - cost)


func ante_name() -> String:
	return Defs.SIN_NAMES[Defs.ANTE_SINS[ante]]


## "Sonsuz Gece 2 · " gibi bölüm adının önüne gelen ek; ilk yedi bölümde boş.
static func night_prefix(night_index: int) -> String:
	return "Sonsuz Gece %d · " % night_index if night_index > 0 else ""


## `with_night` kapalıysa Sonsuz Gece öneki yazılmaz (tur ekranında gece ayrı bir rozetle gösterilir).
func round_title(with_night := true) -> String:
	if night > 0:
		return "%s%s Bölümü, %s Tur" % [night_prefix(night) if with_night else "", ante_name(), STAGE_NAMES[stage]]
	return "%s Bölümü, %s Tur (%d/%d)" % [ante_name(), STAGE_NAMES[stage], ante * 3 + stage + 1, ANTE_COUNT * 3]


## Normal koşunun son turu: kazanılınca zafer ekranı açılır. Sonsuz Gece'de son tur yoktur.
func is_last_round() -> bool:
	return not endless and ante == ANTE_COUNT - 1 and stage == 2


## Patron turu: her bölümün son turunda o bölümün günahına göre bir kural geçerli olur.
func is_boss() -> bool:
	return stage == 2


func boss_sin() -> Defs.Sin:
	return Defs.ANTE_SINS[ante]


## Kısa açıklama; Patron turu değilse "".
func boss_text() -> String:
	return boss_rule(boss_sin()) if is_boss() else ""


## Bir günahın Patron kuralı (tek satır).
static func boss_rule(sin: Defs.Sin) -> String:
	match sin:
		Defs.Sin.KIBIR: return "PATRON: Tek kart oynanamaz"
		Defs.Sin.ACGOZLULUK: return "PATRON: Her el $1 öder"
		Defs.Sin.SEHVET: return "PATRON: Aile Eli ve Saf Sıra yok"
		Defs.Sin.OFKE: return "PATRON: 1 atma hakkı eksik"
		Defs.Sin.OBURLUK: return "PATRON: El boyutu -1"
		Defs.Sin.KISKANCLIK: return "PATRON: Çift eli oynanamaz"
		Defs.Sin.TEMBELLIK: return "PATRON: 1 el hakkı eksik"
	return ""


## --- Ustalık ---

func plays_of(hand_id: String) -> int:
	return int(hand_plays.get(hand_id, 0))


func mastery_level(hand_id: String) -> int:
	var plays := plays_of(hand_id)
	var level := 0
	for need: int in Defs.MASTERY_STEPS:
		if plays >= need:
			level += 1
	return level


func mastery_bonus(hand_id: String) -> float:
	return Defs.MASTERY_MULT * mastery_level(hand_id)


func mastery_maxed(hand_id: String) -> bool:
	return mastery_level(hand_id) >= Defs.MASTERY_STEPS.size()


## Sonraki seviyeye kaç oynama kaldı? Tavandaysa -1.
func plays_to_next(hand_id: String) -> int:
	if mastery_maxed(hand_id):
		return -1
	return int(Defs.MASTERY_STEPS[mastery_level(hand_id)]) - plays_of(hand_id)


## Oynanan eli kaydeder; ustalık seviyesi atladıysa true döner.
func record_play(hand_id: String, total: int) -> bool:
	var before := mastery_level(hand_id)
	hand_plays[hand_id] = plays_of(hand_id) + 1
	if total > best_hand_total:
		best_hand_total = total
		best_hand_name = HandEvaluator.HANDS[hand_id]["name"]
	return mastery_level(hand_id) > before


## Ritüel paketi: ustalığı bir sonraki seviyenin eşiğine çeker (oynamadan seviye atlatır).
func raise_mastery(hand_id: String) -> void:
	if not mastery_maxed(hand_id):
		hand_plays[hand_id] = int(Defs.MASTERY_STEPS[mastery_level(hand_id)])


## Run boyunca en çok oynanan el türünün id'si ("" = hiç oynanmadı).
func favorite_hand() -> String:
	var best := ""
	for id: String in hand_plays:
		if best == "" or plays_of(id) > plays_of(best):
			best = id
	return best


## Biten turu günlüğe yazar (RoundState bir tur kapanırken çağırır; ödül ve ilerleme güncel olmalı).
func log_round(rs: RoundState) -> void:
	round_log.append({"title": round_title(), "score": rs.score, "target": rs.target, "won": rs.won,
		"boss": is_boss(), "hands": rs.hands_played, "best": rs.best_total()})
	if rs.won:
		interest_earned += int(rs.reward.get("interest", 0))
		bounty_earned += int(rs.reward.get("boss", 0))


## Pazar için uyarı: son tur hedefe TIGHT_WIN_RATIO'dan az farkla geçildiyse gücü artırmak gerekir.
## "" = son tur rahat geçildi (ya da henüz tur yok).
func last_round_warning() -> String:
	if round_log.is_empty() or not round_log[-1]["won"]:
		return ""
	var last: Dictionary = round_log[-1]
	var ratio := float(last["score"]) / maxf(1.0, float(last["target"]))
	if ratio >= TIGHT_WIN_RATIO:
		return ""
	return "Son turu hedefin %%%d'iyle geçtin: cadı ya da ritüel paketiyle gücünü artır." % roundi(ratio * 100.0)


## Kazanılan turlar arasında hedefe en az farkla geçilen tur ({} = henüz kazanılan tur yok).
## Koşunun nerede ipten döndüğünü gösterir: oyuncu güçlendirmesi gereken yeri görür.
func tightest_win() -> Dictionary:
	var tight := {}
	var tight_ratio := INF
	for entry in round_log:
		if not entry["won"]:
			continue
		var ratio := float(entry["score"]) / maxf(1.0, float(entry["target"]))
		if ratio < tight_ratio:
			tight_ratio = ratio
			tight = entry
	return tight


## Koşu sonu ekranı için kısa özet.
func summary_text() -> String:
	var lines: Array[String] = ["%d tur kazanıldı" % rounds_won]
	if tier > 0:
		lines.append("Kefaret: %s" % Penance.label(tier))
	if best_hand_total > 0:
		lines.append("En iyi el: %s, %d puan" % [best_hand_name, best_hand_total])
	var fav := favorite_hand()
	if fav != "":
		var fav_name: String = HandEvaluator.HANDS[fav]["name"]
		var level := mastery_level(fav)
		lines.append("En çok oynanan: %s (%d kez%s)" % [fav_name, plays_of(fav),
			", Ustalık Sv.%d" % level if level > 0 else ""])
	if best_streak >= 2:
		lines.append("En uzun tempo serisi: %d" % best_streak)
	if endless:
		lines.append("Sonsuz Gece: %d bölüm geçildi" % endless_antes_cleared())
	if purged > 0:
		lines.append("Arınma: %d kart çıkarıldı (deste %d kart)" % [purged, cards.size()])
	var tight := tightest_win()
	if not tight.is_empty() and rounds_won >= 2:
		lines.append("En çetin tur: %s, hedefin %%%d'i" % [tight["title"], roundi(100.0 * tight["score"] / maxf(1.0, float(tight["target"])))])
	if money_spent > 0 or interest_earned > 0:
		lines.append("Pazar: $%d harcandı, faizden $%d kazanıldı" % [money_spent, interest_earned])
	return "\n".join(lines)


func advance() -> void:
	stage += 1
	if stage > 2:
		stage = 0
		ante += 1
	if ante >= ANTE_COUNT:
		ante = 0
		night += 1


## Zafer ekranından "Sonsuz Gece"ye devam: koşu sürer, bölümler baştan ama hedefler çok daha ağırdır.
func begin_endless() -> void:
	endless = true


## --- Arınma (deste inceltme) ---

## Ailenin destede kalan sayı kartı (2-10) adedi.
func number_cards_of(fam: int) -> int:
	var n := 0
	for c in cards:
		if c.family == fam and c.role == Defs.Role.NUMBER:
			n += 1
	return n


## Bu kart Arınma ile çıkarılabilir mi? Yalnızca zayıf sayı kartları (2..PURGE_MAX_RANK) ve ailesinde
## PURGE_FAMILY_FLOOR'dan fazla sayı kartı kaldıysa.
func can_purge(fam: int, rank: int) -> bool:
	if rank < 2 or rank > Defs.PURGE_MAX_RANK or get_card(fam, rank) == null:
		return false
	return number_cards_of(fam) > Defs.PURGE_FAMILY_FLOOR


## Kartı desteden kalıcı olarak çıkarır; çıkarılamıyorsa false döner.
func purge_card(fam: int, rank: int) -> bool:
	if not can_purge(fam, rank):
		return false
	cards.erase(get_card(fam, rank))
	purged += 1
	return true
