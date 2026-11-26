extends RefCounted

const Vow := preload("res://scripts/core/hand_vow.gd")

const Index := preload("res://scripts/core/vow_index.gd")
const Search := preload("res://scripts/core/vow_search.gd")

var state: RoundState
var built_revision := -1
var index: Index
var choices := {}
var _pending: Search
var _key := Vector2i(-1, -1)

func update(round_state: RoundState) -> void:
	if state == round_state and built_revision == state.revision:
		return
	state = round_state
	built_revision = state.revision
	index = null
	_pending = null
	choices.clear()

func prepare(route: int, count: int, deadline: int) -> bool:
	var key := Vector2i(route, count)
	if choices.has(key):
		return true
	if state.finished or state.vow.paid > 0:
		choices[key] = {}
		return true
	var scan := state.play_scan()
	if not scan.finished:
		scan.advance(state, deadline)
		if not scan.finished or (deadline > 0 and Time.get_ticks_usec() >= deadline):
			return false
	if index == null:
		index = Index.new(scan.samples, state.hand.size())
	if not index.ready:
		index.advance(deadline)
		if not index.ready or (deadline > 0 and Time.get_ticks_usec() >= deadline):
			return false
	if _pending == null or _key != key:
		_key = key
		_pending = Search.new(index, state, route, count)
	_pending.advance(deadline)
	if not _pending.done:
		return false
	choices[key] = _pending.result
	_pending = null
	return true

func status_text() -> String:
	var scan := state.play_scan()
	if not scan.finished:
		return scan.progress_text()
	if index == null or not index.ready:
		return "Oynanabilir eller puana göre sıralanıyor."
	return "İlk elden sonra elde kalacak kartlar karşılaştırılıyor."

func example(route: int, count: int) -> Dictionary:
	prepare(route, count, 0)
	return choices[Vector2i(route, count)]

func missing_text(route: int, count: int) -> String:
	if state.usable_hands() <= 0:
		return "Tembellik el hakkını kilitledi. Cadıyı atabilirsen yeni bir yol açılır."
	if index == null or index.blocks.is_empty():
		return "Elde oynanabilir kart grubu yok. Atma hakkın varsa kart değiştir."
	if count > 0 and not index.kinds_by_size.has(count):
		return "%d kartlık yasal bir el yok. Başka bir kart sayısı seç." % count
	if route == Vow.Path.MIRROR and count == 1:
		return "Tek kartla yalnızca Yüksek Kart oynanır. Ayna için iki, üç veya dört kart seç."
	if state.hands_left == 1:
		return "Son elindesin. Bu kartlarla ahdi kapatan bir seçim bulunamadı."
	return "Bu seçimle iki ele yayılan bir ahit kurulamıyor. Kart sayısını değiştir veya masada başka kartlar ara."

func draw_clue(route: int) -> String:
	var anchor := state.vow.anchor
	if anchor.is_empty() or state.discards_left < state.discard_cost():
		return ""
	if not Vow.can_open(route, anchor):
		return ""
	match route:
		Vow.Path.ECHO, Vow.Path.STAIR:
			var mask := state.vow.wanted_ranks()
			var matching := 0
			for card in state.deck.draw_pile:
				if not card.is_witch() and (mask & (1 << card.rank)):
					matching += 1
			if matching == 0:
				return "Aranan değerden çekme destesinde kart kalmadı."
			return "Çekme destesinde aranan değere uyan %d kart var." % matching
		Vow.Path.MIRROR:
			var types := {}
			for id: String in index.kinds_by_size.get(anchor["size"], {}):
				if id != anchor.id:
					types[HandEvaluator.HANDS[id].name] = true
			if types.is_empty():
				return "Atarken %d kartlık başka bir el türüne hazırlan." % anchor["size"]
			return "Eldeki uygun türler: " + ", ".join(types.keys())
	return ""
