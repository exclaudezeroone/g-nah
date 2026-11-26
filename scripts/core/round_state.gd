class_name RoundState
extends RefCounted
## Tek bir turun durumu ve kuralları. UI'dan bağımsız: testle çalıştırılabilir.

const HandVow := preload("res://scripts/core/hand_vow.gd")
var vow := HandVow.new()
var run: RunState
var deck: Deck
var hand: Array[CardData] = []
var target: int = 0
var score: int = 0
var hands_left: int = Defs.HANDS_PER_ROUND
var discards_left: int = Defs.DISCARDS_PER_ROUND
var discards_used: int = 0
var hands_played: int = 0
var hands_total: int = Defs.HANDS_PER_ROUND   # turun başındaki el hakkı (Patron kuralı düşürmüş olabilir)
var hand_log: Array[Dictionary] = []   # oynanan eller: {id, name, total, cards, on_pace} (tur değerlendirmesi okur)
var cards_discarded: int = 0
var seen_hands := {}   # bu turda oynanmış el türleri (id -> true): yeni tür çarpan ödülü alır
var sealed_families := {}
var streak: int = 0        # tempo serisi: art arda kaç el el başı hedef payını tutturdu
var best_streak: int = 0
var last_result: Dictionary = {}
var finished := false
var won := false
var reward: Dictionary = {}
var revision := 0   # el ya da durum her değiştiğinde artar; önbellekler buna bakar
const PlayScan := preload("res://scripts/core/play_scan.gd")
var _scan: PlayScan
var _report := {}                       # analyze() sonucu
var _report_key := PackedInt64Array()   # sonucun hangi seçim için üretildiği
var _report_revision := -1


func _init(run_state: RunState) -> void:
	run = run_state


func start() -> void:
	target = run.target_score()
	deck = Deck.new(run.cards)
	if run.is_boss():
		match run.boss_sin():
			Defs.Sin.OFKE:
				discards_left = maxi(0, discards_left - 1)
			Defs.Sin.TEMBELLIK:
				hands_left = maxi(1, hands_left - 1)
	hands_total = hands_left
	_refill()
	revision += 1


# --- Sorgular ---

func witches_in_hand() -> Array:
	var out: Array = []
	for c in hand:
		if c.is_witch():
			out.append(c)
	return out


func held_excluding(sel: Array) -> Array:
	var out: Array = []
	for c in hand:
		if not (c in sel):
			out.append(c)
	return out


func hand_limit() -> int:
	return capacity_for(hand)


func capacity_for(cards: Array) -> int:
	var boss_mod := -1 if run.is_boss() and run.boss_sin() == Defs.Sin.OBURLUK else 0
	return maxi(Defs.PLAY_LIMIT, Defs.HAND_SIZE + WitchEffects.hand_size_mod(cards) + boss_mod)


## Bir atmanın harcayacağı hak. Öfke bedeli kalan haktan fazlaysa kalan hak kadar alınır
## (3 hakta 2+1 atma yapılabilsin, tek hak boşa gitmesin).
func discard_cost() -> int:
	return mini(WitchEffects.discard_cost(hand), maxi(1, discards_left))


## Tempo eşiği: hedefin turdaki el sayısına bölünmüş payı. Bu puana ulaşan el seriyi sürdürür.
## Patron kuralı el hakkını düşürdüyse (Tembellik) pay da o kadar büyür: eşik, gerçekten
## oynanabilecek el sayısına göre adil kalır.
func pace() -> int:
	return ceili(target / float(maxi(1, hands_total)))


## Bu puanlık elden sonra hedef için kalan her ele düşen ortalama puan. Hedef bu elle tamamlanıyorsa
## ya da sonra el kalmıyorsa 0 (önizlemede "sonraki eller X+" diye gösterilir).
func required_after(points: int) -> int:
	var left := hands_left - 1
	var need := target - score - points
	if need <= 0 or left <= 0:
		return 0
	return ceili(need / float(left))


## Bu turda oynanan en yüksek elin puanı.
func best_total() -> int:
	var best := 0
	for entry in hand_log:
		best = maxi(best, int(entry["total"]))
	return best


## Verilen puanlık bir el seriyi sürdürür mü?
func keeps_pace(total: int) -> bool:
	return total >= pace()


## Önizleme ve rehber için tempo durumu: "continue" (seri uzar), "break" (seri bozulur), "none" (seri başlamaz).
func tempo_outcome(total: int) -> String:
	if keeps_pace(total):
		return "continue"
	return "break" if streak > 0 else "none"


## Bu puanlık el kalan SON eli harcayıp hedefi tutturamıyor mu? Arayüz yanlışlıkla
## tur kaybedilmesin diye önce uyarır. Kilitli el hakkı olsa da bakılan şey toplam el hakkıdır:
## cadı atılıp kilit açılabileceği için `usable_hands` değil `hands_left` sayılır.
func is_losing_play(total: int) -> bool:
	return not finished and hands_left == 1 and score + total < target


func usable_hands() -> int:
	return maxi(0, hands_left - WitchEffects.locked_hands(hand))


func _selection_error(sel: Array) -> String:
	if finished:
		return "Tur bitti."
	if sel.is_empty():
		return "Kart seç."
	for i in sel.size():
		if not hand.has(sel[i]):
			return "Seçilen kart elde değil."
		if sel.find(sel[i]) != i:
			return "Aynı kart iki kez seçilemez."
	return ""


## Oynanamıyorsa nedenini, oynanabiliyorsa "" döner.
func play_error(sel: Array) -> String:
	var err := _selection_error(sel)
	if err != "":
		return err
	if sel.size() > Defs.PLAY_LIMIT:
		return "En fazla %d kart oynanır." % Defs.PLAY_LIMIT
	if HandEvaluator.witch_count(sel) > 0 and not HandEvaluator.is_sabbat(sel):
		return "Cadılar tek başına oynanmaz. 4 cadı = Sabbat."
	if usable_hands() <= 0:
		return "Kullanılabilir el hakkı yok (Tembellik kilidi?)."
	return _boss_play_error(sel)


## Patron kuralı bu eli yasaklıyorsa nedenini, yoksa "" döner.
func _boss_play_error(sel: Array) -> String:
	if not run.is_boss():
		return ""
	match run.boss_sin():
		Defs.Sin.KIBIR:
			if sel.size() == 1:
				return "Patron: tek kart oynanamaz."
		Defs.Sin.SEHVET:
			if HandEvaluator.is_one_family(sel):
				return "Patron: Aile Eli ve Saf Sıra oynanamaz."
		Defs.Sin.KISKANCLIK:
			if HandEvaluator.evaluate(sel)["id"] == "pair":
				return "Patron: Çift eli oynanamaz."
	return ""


func discard_error(sel: Array) -> String:
	var err := _selection_error(sel)
	if err != "":
		return err
	if sel.size() > Defs.DISCARD_LIMIT:
		return "En fazla %d kart atılır." % Defs.DISCARD_LIMIT
	if discards_left < discard_cost():
		return "Yeterli atma hakkı yok (gerekli: %d)." % discard_cost()
	return ""


func new_seals(sel: Array) -> Array[int]:
	var families: Array[int] = []
	for card: CardData in sel:
		if not sealed_families.has(card.family) and not families.has(card.family):
			families.append(card.family)
	return families


func _apply_seals(res: Dictionary) -> void:
	for family in res["new_seals"]:
		sealed_families[family] = true
	if res["seal_reward"]:
		discards_left += 1


## `quiet` açıksa yalnızca puan, el türü ve mühürler hesaplanır: açıklama satırları, ahit adımı ve
## ustalık uyarısı atlanır. Yüzlerce seçimi gezen tarama böyle çalışır; en iyi adaylar sonradan tam
## önizlemeyle yeniden kurulur.
func preview(sel: Array, quiet := false) -> Dictionary:
	var result := Scoring.score_hand(run, sel, held_excluding(sel), hand, discards_used, usable_hands(), hands_played, seen_hands, streak, quiet)
	var seals := new_seals(sel)
	var completed := not seals.is_empty() and sealed_families.size() + seals.size() == Defs.FAMILY_NAMES.size()
	result["new_seals"] = seals
	result["seal_reward"] = completed
	if quiet:
		return result
	if completed:
		result["notes"].append("Dört aile mührü: +1 atma hakkı")
	if run.plays_to_next(result["hand_id"]) == 1:
		result["notes"].append("Ustalık: bu eli oynarsan %s seviye atlar" % result["hand_name"])
	result["vow"] = vow.inspect(sel, result["hand_id"])
	return result


## Ekranın her seçim değişiminde sorduğu üç şey tek yerde: oynanabilir mi, atılabilir mi ve oynanırsa
## ne getirir. Düğmeler, önizleme metni ve mühür işaretleri aynı kareden aynı cevabı alır; sonuç el ya da
## tur durumu (`revision`) ve seçim değişene kadar saklanır. Dönen sözlük yalnızca okunmalıdır:
## {"play_error": String, "discard_error": String, "preview": Dictionary (oynanamıyorsa boş)}.
func analyze(sel: Array) -> Dictionary:
	var key := PackedInt64Array()
	for card in sel:
		key.append(card.get_instance_id())
	if _report_revision == revision and _report_key == key:
		return _report
	var play_message := play_error(sel)
	_report = {
		"play_error": play_message,
		"discard_error": discard_error(sel),
		"preview": preview(sel) if play_message == "" else {},
	}
	_report_revision = revision
	_report_key = key
	return _report


## Eldeki oynanabilir seçimlerden her el türü için en iyi örnek: id -> {"cards", "result"}.
## El rehberi kullanır. Sonuç `revision` değişene kadar saklanır (rehberi tekrar açmak anındadır).
## Cadılar yalnız Sabbat'ta oynanabildiği için arama yalnız cadı olmayan kartlar üstünde yapılır
## (cadı içeren yüzlerce geçersiz seçim hiç denenmez), Sabbat ayrıca sınanır.
func best_plays() -> Dictionary:
	var scan := play_scan()
	scan.advance(self, 0)
	return scan.best

func play_scan() -> PlayScan:
	if _scan == null or _scan.revision != revision:
		_scan = PlayScan.new(self)
	return _scan


## Aynı el türünde önce puanı yüksek, sonra mühür ödüllü, sonra daha çok yeni mühürlü, sonra
## daha az kartlı seçim tercih edilir.
func _better_play(result: Dictionary, count: int, previous: Dictionary) -> bool:
	var other: Dictionary = previous["result"]
	if result["total"] != other["total"]:
		return result["total"] > other["total"]
	if result["seal_reward"] != other["seal_reward"]:
		return result["seal_reward"]
	if result["new_seals"].size() != other["new_seals"].size():
		return result["new_seals"].size() > other["new_seals"].size()
	return count < previous["cards"].size()


# --- Eylemler ---

func choose_vow(path: int) -> bool:
	if not vow.choose(path, hands_played, finished):
		return false
	revision += 1
	return true


func play(sel: Array) -> Dictionary:
	var err := play_error(sel)
	if err != "":
		return {"error": err}
	var res := preview(sel)
	vow.commit(res["vow"])
	run.money += int(res["vow"].get("reward", 0))
	_apply_seals(res)
	hands_left -= 1
	hands_played += 1
	seen_hands[res["hand_id"]] = true
	score += res["total"]
	_update_tempo(res)
	hand_log.append({"id": res["hand_id"], "name": res["hand_name"], "total": res["total"],
		"cards": sel.size(), "on_pace": res["on_pace"]})
	res["mastery_up"] = run.record_play(res["hand_id"], res["total"])
	run.money += res["money"]
	if run.is_boss() and run.boss_sin() == Defs.Sin.ACGOZLULUK:
		run.money = maxi(0, run.money - 1)
	_move_to_discard(sel)
	# Tur kazanıldıysa yeni kart çekilmez: çekilecek bir Tembellik cadısı ödüldeki kalan el
	# sayısını rastgele düşürmesin.
	if score < target:
		_refill()
	last_result = res
	_check_end()
	revision += 1
	return res


## Eli puanına göre seriye işler: tempo tutturulduysa seri uzar, yoksa sıfırlanır.
func _update_tempo(res: Dictionary) -> void:
	res["streak_before"] = streak
	res["on_pace"] = keeps_pace(res["total"])
	streak = streak + 1 if res["on_pace"] else 0
	best_streak = maxi(best_streak, streak)
	run.best_streak = maxi(run.best_streak, streak)
	res["streak"] = streak


func discard(sel: Array) -> bool:
	if discard_error(sel) != "":
		return false
	discards_left -= discard_cost()
	discards_used += 1
	cards_discarded += sel.size()
	_move_to_discard(sel)
	_refill()
	_check_end()
	revision += 1
	return true


func sort_hand(by_family: bool) -> void:
	revision += 1
	hand.sort_custom(func(a: CardData, b: CardData) -> bool:
		if a.is_witch() != b.is_witch():
			return b.is_witch()           # cadılar sona
		if by_family:
			if a.family != b.family:
				return a.family < b.family
			return a.rank > b.rank
		if a.rank != b.rank:
			return a.rank > b.rank
		return a.family < b.family)


# --- İç ---

func _move_to_discard(sel: Array) -> void:
	for c in sel.duplicate():
		hand.erase(c)
		deck.discard(c)


func _refill() -> void:
	while hand.size() < hand_limit() and not deck.is_empty():
		hand.append(deck.draw_one())


## Oynanabilecek en az bir el kaldı mı? (Cadılar yalnız Sabbat'ta oynanır.)
func _can_play_any() -> bool:
	if usable_hands() <= 0:
		return false
	var need := 2 if run.is_boss() and run.boss_sin() == Defs.Sin.KIBIR else 1
	var witches := HandEvaluator.witch_count(hand)
	return hand.size() - witches >= need or witches == Defs.PLAY_LIMIT


func _can_discard_any() -> bool:
	return not hand.is_empty() and discards_left >= discard_cost()


func _check_end() -> void:
	if finished:
		return
	if score >= target:
		_finish(true)
	elif hands_left <= 0 or hand.is_empty():
		_finish(false)
	elif not _can_play_any() and not _can_discard_any():
		_finish(false)   # oynayacak el ya da atacak hak yok: çıkış yok


## Turu kapatır: kazanıldıysa ödülü kasaya yazar, her durumda koşu günlüğüne işler.
func _finish(victory: bool) -> void:
	finished = true
	won = victory
	if victory:
		# kilitli el hakkı para etmez
		reward = Payout.compute(run, score, target, usable_hands(), streak)
		run.money += reward["total"]
		run.rounds_won += 1
	run.log_round(self)
