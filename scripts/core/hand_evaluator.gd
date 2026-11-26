class_name HandEvaluator
extends RefCounted
## Oynanan kartlardan el türünü ve çarpanını bulur.
## Çarpanlar geçici (placeholder): dengeleme sonra yapılacak, hepsi bu tabloda.

const HANDS := {
	"high": {"name": "Yüksek Kart", "mult": 1.0},
	"pair": {"name": "Çift", "mult": 2.0},
	"two_pair": {"name": "İki Çift", "mult": 2.5},
	"trips": {"name": "Üçlü", "mult": 3.0},
	"straight": {"name": "Sıra", "mult": 3.0},
	"flush": {"name": "Aile Eli", "mult": 4.0},
	"dynasty": {"name": "Hanedan", "mult": 5.0},
	"straight_flush": {"name": "Saf Sıra", "mult": 6.0},
	"sabbat": {"name": "Sabbat", "mult": 6.0},
	"quads": {"name": "Dörtlü", "mult": 7.0},
}


static func _make(id: String) -> Dictionary:
	return {"id": id, "name": HANDS[id]["name"], "mult": HANDS[id]["mult"]}


static func witch_count(cards: Array) -> int:
	var n := 0
	for c in cards:
		if c.is_witch():
			n += 1
	return n


## 4 cadının tamamı oynanıyorsa Sabbat.
static func is_sabbat(cards: Array) -> bool:
	return cards.size() == Defs.PLAY_LIMIT and witch_count(cards) == Defs.PLAY_LIMIT


## Tarama yüzlerce seçimi değerlendirdiği için sayımlar sözlük ve dizi yerine bit maskeleriyle yapılır.
## Aynı çarpanlı iki tür çıkarsa önce gelen kalır (sıra: Çift, İki Çift, Üçlü, Dörtlü, Sıra, Aile Eli,
## Saf Sıra, Hanedan); testler eski ve yeni hesabın aynı sonucu verdiğini sınar.
static func evaluate(cards: Array) -> Dictionary:
	if cards.is_empty():
		return _make("high")
	if is_sabbat(cards):
		return _make("sabbat")

	var n := cards.size()
	var counts := PackedInt32Array()
	counts.resize(Defs.RANK_KING + 1)
	var by_family := PackedInt32Array([0, 0, 0, 0])
	var family_bits := 0
	var rank_bits := 0
	for c in cards:
		var bit: int = 1 << c.rank
		counts[c.rank] += 1
		by_family[c.family] |= bit
		family_bits |= 1 << c.family
		rank_bits |= bit

	var max_count := 0
	var pairs := 0
	for k in counts:
		max_count = maxi(max_count, k)
		if k == 2:
			pairs += 1

	var best_run := _run_length(rank_bits)
	var same_family := (family_bits & (family_bits - 1)) == 0 and n == Defs.PLAY_LIMIT

	var best := "high"
	var best_mult: float = HANDS["high"]["mult"]
	var found := PackedStringArray()
	if max_count >= 2: found.append("pair")
	if pairs >= 2: found.append("two_pair")
	if max_count >= 3: found.append("trips")
	if max_count == 4: found.append("quads")
	if best_run >= 3: found.append("straight")
	if same_family: found.append("flush")
	if same_family and best_run >= 4: found.append("straight_flush")
	if _has_dynasty(by_family): found.append("dynasty")
	for id in found:
		var mult: float = HANDS[id]["mult"]
		if mult > best_mult:
			best = id
			best_mult = mult
	return _make(best)


## Rank maskesindeki en uzun ardışık dizi. Lethe (1) hep en altta; Kral'dan sonrası yok.
static func _run_length(rank_bits: int) -> int:
	var best := 0
	while rank_bits != 0:
		rank_bits &= rank_bits << 1
		best += 1
	return best


## 4 kartın hepsi aynı aileden mi? (Aile Eli, Saf Sıra ve 4. kartı da aynı aileden Hanedan)
static func is_one_family(cards: Array) -> bool:
	if cards.size() != Defs.PLAY_LIMIT:
		return false
	for c in cards:
		if c.is_witch() or c.family != cards[0].family:
			return false
	return true


## Hanedan: aynı ailenin Lethe + Prenses + Kral'ı. `by_family` her ailenin elindeki rank maskesidir.
static func _has_dynasty(by_family: PackedInt32Array) -> bool:
	var needed := (1 << Defs.RANK_LETHE) | (1 << Defs.RANK_PRINCESS) | (1 << Defs.RANK_KING)
	for bits in by_family:
		if (bits & needed) == needed:
			return true
	return false
