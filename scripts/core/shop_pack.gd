class_name ShopPack
extends RefCounted
## Pazar paketleri.
##  AILE  (4):  ailenin her kartına (cadı dahil) +1 taban puan, üst üste biner
##  ROL   (12): tek bir karta (örn. Aşk Prensesi) +5 puan
##  CADI  (28): ailenin cadısı o günahtaysa +1 seviye, değilse günahı değiştirir (Sv.1)
##  RITUEL (9): bir el türünün ustalığını bir seviye yükseltir (oynamadan)
##  ARINMA (3): destedeki zayıf bir sayı kartını (2-7) kalıcı olarak çıkarır; deste inceldikçe iyi kartlar sık gelir

enum Kind { FAMILY, ROLE, WITCH, RITUAL, PURGE }

const COST_FAMILY := 4
const COST_ROLE := 5
const COST_WITCH := 6
const COST_RITUAL := 5
const COST_PURGE := 3
# Sabbat dışındaki el türleri ritüelle güçlenebilir (Sabbat çok nadir oynanır).
const RITUAL_HANDS := ["high", "pair", "two_pair", "trips", "straight", "flush", "dynasty", "straight_flush", "quads"]
const ROLE_BONUS := 5
const ROLES := [Defs.RANK_LETHE, Defs.RANK_PRINCESS, Defs.RANK_KING]
const DEEPEN_CHANCE_LOW := 0.5     # günahlı cadı Sv.1-2: paketin günahı mevcut günah olma ihtimali
const DEEPEN_CHANCE_HIGH := 0.8    # Sv.3 ve üstü
const DEEPEN_SURE_LEVEL := 3
const FRESH_SIN_CHANCE := 0.7      # dönüşüm/boş cadıda, başka cadıda olmayan günahı seçme ihtimali

var kind: Kind = Kind.FAMILY
var family: int = 0
var rank: int = 0          # ROL paketi için
var sin: Defs.Sin = Defs.Sin.NONE   # CADI paketi için
var hand_id: String = ""   # RİTÜEL paketi için
var cost: int = 0


## Cadı paketi: `fam` ailesinin cadısına günah verir, derinleştirir ya da dönüştürür.
static func witch_pack(run: RunState, fam: int) -> ShopPack:
	var p := ShopPack.new()
	p.kind = Kind.WITCH
	p.family = fam
	p.sin = _pick_sin(run, fam)
	p.cost = COST_WITCH
	return p


## Cadı paketi için günah seçer.
##  - Günahlı cadıda seviye yükseldikçe derinleştirme ihtimali artar (Sv.1-2: %50, Sv.3+: %80):
##    emek verilmiş bir cadıyı sıfırlayan "dönüşüm" teklifleri seyrekleşir.
##  - Dönüşümde ya da boş cadıda, öteki cadılarda henüz bulunmayan günahlar öne çıkar (%70):
##    dört cadı aynı günaha yığılmaz, her biri yeni bir nimet/bedel getirir.
static func _pick_sin(run: RunState, fam: int) -> Defs.Sin:
	var w := run.get_witch(fam)
	if w.sin != Defs.Sin.NONE and w.level < Defs.MAX_WITCH_LEVEL:
		if randf() < (DEEPEN_CHANCE_LOW if w.level < DEEPEN_SURE_LEVEL else DEEPEN_CHANCE_HIGH):
			return w.sin
	var taken := {}
	for c in run.cards:
		if c.is_witch() and c != w and c.sin != Defs.Sin.NONE:
			taken[c.sin] = true
	var fresh: Array[int] = []
	var any: Array[int] = []
	for id in range(1, Defs.SIN_NAMES.size()):
		if id == w.sin:
			continue
		any.append(id)
		if not taken.has(id):
			fresh.append(id)
	var pool := fresh if not fresh.is_empty() and randf() < FRESH_SIN_CHANCE else any
	var pick: int = pool[randi() % pool.size()]
	return pick as Defs.Sin


## Boş (günahsız) cadıların aileleri.
static func empty_witch_families(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for fam in 4:
		if run.get_witch(fam).sin == Defs.Sin.NONE:
			out.append(fam)
	return out


## Arınma teklifi: çıkarılabilir kartlardan biri rastgele seçilir (hepsi tükendiyse null).
## Havuza yalnızca `RunState.can_purge` diyen kartlar girer: ailesi tabana inmiş kartlar teklif edilmez.
static func purge_pack(run: RunState) -> ShopPack:
	var pool: Array[CardData] = []
	for c in run.cards:
		if run.can_purge(c.family, c.rank):
			pool.append(c)
	if pool.is_empty():
		return null
	var pick: CardData = pool[randi() % pool.size()]
	var p := ShopPack.new()
	p.kind = Kind.PURGE
	p.family = pick.family
	p.rank = pick.rank
	p.cost = COST_PURGE
	return p


## Paket şu an alınabilir mi? Arınmada hedef kart hâlâ çıkarılabilir olmalı (aynı pazarda iki paket
## aynı ailenin tabanını delmesin); öteki paketler her zaman alınabilir.
func available(run: RunState) -> bool:
	return kind != Kind.PURGE or run.can_purge(family, rank)


static func random_pack(run: RunState) -> ShopPack:
	for _try in 50:
		var roll := randf()
		var family := randi() % 4
		if roll < 0.38:
			return witch_pack(run, family)
		var p := ShopPack.new()
		p.family = family
		if roll < 0.60:
			p.kind = Kind.ROLE
			p.rank = ROLES[randi() % 3]
			p.cost = COST_ROLE
		elif roll < 0.74:
			p.kind = Kind.FAMILY
			p.cost = COST_FAMILY
		elif roll < 0.86:
			var purge := purge_pack(run)
			if purge == null:
				continue   # çıkarılacak kart kalmadı
			return purge
		else:
			p.kind = Kind.RITUAL
			p.hand_id = _pick_ritual_hand(run)
			if p.hand_id == "":
				continue   # bütün el türleri ustalık tavanında
			p.family = RITUAL_HANDS.find(p.hand_id) % 4
			p.cost = COST_RITUAL
		return p
	# Yedek: yukarıdaki denemeler tükenirse bedava paket çıkmasın.
	var fallback := ShopPack.new()
	fallback.family = randi() % 4
	fallback.cost = COST_FAMILY
	return fallback


## Bir pazar ziyaretinin paketleri (fiyatlar Kefaret zammı olmadan, taban fiyattır).
## Rastgele çekilir ama iki güvenceyle:
##  1. Günahsız bir cadı varsa paketlerden biri ona günah verir (oyunun ana mekaniği ilk pazarda tıkanmasın).
##  2. Hiç ilerleme paketi (cadı ya da ritüel) çıkmadıysa sonuncu onunla değişir; pazar boş gitmez.
static func roll_offers(run: RunState, count: int = Defs.SHOP_OFFERS) -> Array[ShopPack]:
	var offers: Array[ShopPack] = []
	var empty := empty_witch_families(run)
	if not empty.is_empty():
		offers.append(witch_pack(run, empty[randi() % empty.size()]))
	var guard := 0
	while offers.size() < count and guard < 80:
		guard += 1
		var p := random_pack(run)
		if not _contains_same(offers, p):
			offers.append(p)
	while offers.size() < count:
		offers.append(random_pack(run))   # çok nadir: benzersiz paket bulunamadı
	if not _has_progress(offers):
		var extra := witch_pack(run, randi() % 4)
		if not _contains_same(offers, extra):
			offers[offers.size() - 1] = extra
	offers.shuffle()
	return offers


static func _contains_same(list: Array[ShopPack], pack: ShopPack) -> bool:
	for q in list:
		if q.same_as(pack):
			return true
	return false


static func _has_progress(list: Array[ShopPack]) -> bool:
	for q in list:
		if q.kind == Kind.WITCH or q.kind == Kind.RITUAL:
			return true
	return false


## Ritüel için el türü seçer: oyuncunun çok oynadığı türler öne çıkar (uzmanlaşmak ödüllenir),
## hiç oynanmamış türler de şansını korur. Hepsi tavandaysa "" döner.
static func _pick_ritual_hand(run: RunState) -> String:
	var weights := {}
	var total := 0
	for id: String in RITUAL_HANDS:
		if run.mastery_maxed(id):
			continue
		var w := 1 + run.plays_of(id) * 2
		weights[id] = w
		total += w
	if total == 0:
		return ""
	var roll := randi() % total
	for id: String in weights:
		roll -= weights[id]
		if roll < 0:
			return id
	return ""


func same_as(o: ShopPack) -> bool:
	return kind == o.kind and family == o.family and rank == o.rank and sin == o.sin and hand_id == o.hand_id


func title() -> String:
	var fam: String = Defs.FAMILY_NAMES[family]
	match kind:
		Kind.PURGE:
			return "Arınma: %s %d" % [fam, rank]
		Kind.FAMILY:
			return "%s Paketi" % fam
		Kind.ROLE:
			return "%s %s Paketi" % [fam, Defs.ROLE_NAMES[CardData.make(family as Defs.Family, rank).role]]
		Kind.RITUAL:
			return "Ritüel: %s" % HandEvaluator.HANDS[hand_id]["name"]
		_:
			return "%s %s Cadısı" % [fam, Defs.SIN_NAMES[sin]]


func description(run: RunState) -> String:
	match kind:
		Kind.PURGE:
			if not available(run):
				return "Bu aileden daha fazla kart çıkarılamaz\n(en az %d sayı kartı kalır)" % Defs.PURGE_FAMILY_FLOOR
			return "%s %d desteden kalıcı çıkar\n(deste %d → %d kart)" % [Defs.FAMILY_NAMES[family], rank,
				run.cards.size(), run.cards.size() - 1]
		Kind.FAMILY:
			return "%s ailesinin tüm kartlarına +1 puan\n(şu an +%d)" % [Defs.FAMILY_NAMES[family], run.family_level[family]]
		Kind.ROLE:
			var c := run.get_card(family, rank)
			return "%s +%d puan\n(şu an +%d)" % [c.display_name(), ROLE_BONUS, c.bonus_points]
		Kind.RITUAL:
			var level := run.mastery_level(hand_id)
			return "%s ustalığı Sv.%d -> Sv.%d\n(+%s çarpan, %d kez oynadın)" % [HandEvaluator.HANDS[hand_id]["name"],
				level, level + 1, Defs.fmt(Defs.MASTERY_MULT), run.plays_of(hand_id)]
		_:
			var w := run.get_witch(family)
			if w.sin == sin:
				return "Derinleş: Sv.%d -> Sv.%d" % [w.level, w.level + 1]
			if w.sin == Defs.Sin.NONE:
				return "Cadıya günah ver: Sv.1"
			return "Dönüş: %s (Sv.%d) -> %s (Sv.1)" % [Defs.SIN_NAMES[w.sin], w.level, Defs.SIN_NAMES[sin]]


func apply(run: RunState) -> void:
	match kind:
		Kind.PURGE:
			run.purge_card(family, rank)
		Kind.FAMILY:
			run.family_level[family] += 1
		Kind.ROLE:
			run.get_card(family, rank).bonus_points += ROLE_BONUS
		Kind.RITUAL:
			run.raise_mastery(hand_id)
		Kind.WITCH:
			var w := run.get_witch(family)
			if w.sin == sin:
				w.level = mini(w.level + 1, Defs.MAX_WITCH_LEVEL)
			else:
				w.sin = sin
				w.level = 1
