extends RefCounted

enum Path { NONE, ECHO, STAIR, MIRROR }
const PATHS := [Path.ECHO, Path.STAIR, Path.MIRROR]
const TITLES := ["", "Yankı", "Basamak", "Ayna"]
const REWARDS := [0, 1, 2, 2]
const RULES := [
	"",
	"Art arda iki elde aynı değerden birer kart oyna.",
	"İkinci elin en yüksek değeri ilk elinkinden tam bir üstte olsun.",
	"Aynı sayıda kartla art arda iki farklı el türü oyna.",
]

var path := Path.NONE
var anchor := {}
var closing := {}
var paid := 0

static func imprint(cards: Array, hand_id: String) -> Dictionary:
	var ranks := 0
	var highest := 0
	for card: CardData in cards:
		if not card.is_witch():
			ranks |= 1 << card.rank
			highest = maxi(highest, card.rank)
	return {
		"ranks": ranks,
		"highest": highest,
		"size": cards.size(),
		"id": hand_id,
		"cards": cards.duplicate(),
	}

static func linked(route: int, first: Dictionary, second: Dictionary) -> bool:
	if first.is_empty() or second.is_empty():
		return false
	match route:
		Path.ECHO:
			return (int(first.ranks) & int(second.ranks)) != 0
		Path.STAIR:
			return first.highest > 0 and second.highest == first.highest + 1
		Path.MIRROR:
			return first["size"] == second["size"] and first.id != second.id
	return false

static func rank_name(rank: int) -> String:
	match rank:
		Defs.RANK_LETHE:
			return "Lethe"
		Defs.RANK_PRINCESS:
			return "Prenses"
		Defs.RANK_KING:
			return "Kral"
	return str(rank)

static func rank_names(mask: int) -> String:
	var values := PackedStringArray()
	for rank in range(Defs.RANK_LETHE, Defs.RANK_KING + 1):
		if mask & (1 << rank):
			values.append(rank_name(rank))
	return ", ".join(values)

static func can_open(route: int, mark: Dictionary) -> bool:
	match route:
		Path.ECHO:
			return mark.ranks != 0
		Path.STAIR:
			return mark.highest > 0 and mark.highest < Defs.RANK_KING
		Path.MIRROR:
			return mark["size"] >= 2
	return false

static func next_step(route: int, first: Dictionary) -> String:
	if first.is_empty():
		return RULES[route]
	if not can_open(route, first):
		match route:
			Path.STAIR:
				return "Yeni bir iz bırak. En yüksek kartın Lethe ile Prenses arasında olsun."
			Path.ECHO:
				return "Yeni bir iz bırak. En az bir değer kartı oyna."
			Path.MIRROR:
				return "Yeni bir iz bırak. Farklı bir tür kurabilmek için en az iki kart oyna."
	match route:
		Path.ECHO:
			return "Şu değerlerden birini yeniden oyna: %s." % rank_names(first.ranks)
		Path.STAIR:
			return "En yüksek kartı %s olan bir el oyna." % rank_name(first.highest + 1)
		Path.MIRROR:
			return "%d kart oyna. El türünü %s dışında seç." % [
				first["size"], HandEvaluator.HANDS[first.id].name]
	return ""

static func link_text(route: int, first: Dictionary, second: Dictionary) -> String:
	match route:
		Path.ECHO:
			return "Ortak değer: %s" % rank_names(int(first.ranks) & int(second.ranks))
		Path.STAIR:
			return "En yüksek kart: %s → %s" % [rank_name(first.highest), rank_name(second.highest)]
		Path.MIRROR:
			return "%d kart: %s → %s" % [first["size"], HandEvaluator.HANDS[first.id].name,
				HandEvaluator.HANDS[second.id].name]
	return ""

func choose(route: int, played: int, finished: bool) -> bool:
	if played > 0 or finished or (route != Path.NONE and not PATHS.has(route)):
		return false
	path = route as Path
	return true

func inspect(cards: Array, hand_id: String) -> Dictionary:
	if path == Path.NONE or paid > 0 or cards.is_empty():
		return {}
	var mark := imprint(cards, hand_id)
	return {"mark": mark, "reward": REWARDS[path] if linked(path, anchor, mark) else 0}

func commit(step: Dictionary) -> void:
	if step.is_empty() or paid > 0:
		return
	if step.reward > 0:
		closing = step.mark
		paid = step.reward
	else:
		anchor = step.mark

func wanted_ranks() -> int:
	if anchor.is_empty() or paid > 0:
		return 0
	match path:
		Path.ECHO:
			return int(anchor.ranks)
		Path.STAIR:
			if can_open(path, anchor):
				return 1 << (anchor.highest + 1)
	return 0

func discard_hint(hand: Array, discarded: Array) -> String:
	var mask := wanted_ranks()
	if mask == 0:
		return ""
	var lost := 0
	var kept := 0
	for card: CardData in hand:
		if (mask & (1 << card.rank)) == 0:
			continue
		if discarded.has(card):
			lost += 1
		else:
			kept += 1
	if lost == 0:
		return ""
	if kept == 0:
		return "Ahde uyan son değeri de atıyorsun. İz kalır, yeni kart araman gerekir."
	return "Ahde uyan %d kartı atıp %d kartı elinde tutarsın." % [lost, kept]

func forecast(step: Dictionary, final_hand: bool) -> String:
	if step.is_empty():
		return ""
	if step.reward > 0:
		return "%s tamamlanır · +$%d" % [TITLES[path], step.reward]
	if final_hand:
		return "%s bu turda yarım kalır." % TITLES[path]
	if not anchor.is_empty():
		return "İz değişir. Sonraki el: " + next_step(path, step.mark)
	return "Sonraki el: " + next_step(path, step.mark)
