extends RefCounted

# İmleç derinlik öncelikli sırayı korur. Eşit puanlı rehber örnekleri eski
# sıradaki ilk eli seçer, iki kare arasında yalnızca dört indis saklanır.
var revision := -1
var finished := false
var checked := 0
var possible := 0
var best := {}
var samples: Array[Dictionary] = []
var _plain: Array[CardData] = []
var _witches: Array[CardData] = []
var _card_bits := {}
var _path := PackedInt32Array()
var _cards: Array[CardData] = []
var _sabbat_pending := false

func _init(state: RoundState) -> void:
	revision = state.revision
	if state.finished or state.usable_hands() <= 0:
		finished = true
		return
	for i in state.hand.size():
		var card := state.hand[i]
		_card_bits[card] = 1 << i
		if card.is_witch():
			_witches.append(card)
		else:
			_plain.append(card)
	var combinations := 1
	for count in range(1, mini(_plain.size(), Defs.PLAY_LIMIT) + 1):
		combinations = floori(float(combinations * (_plain.size() - count + 1)) / count)
		possible += combinations
	_sabbat_pending = _witches.size() == Defs.PLAY_LIMIT
	if _sabbat_pending:
		possible += 1
	if not _plain.is_empty():
		_path.append(0)
		_cards.append(_plain[0])
	finished = possible == 0

func advance(state: RoundState, deadline: int) -> void:
	while not finished:
		if _path.is_empty():
			_consider(state, _witches)
			_sabbat_pending = false
		else:
			_consider(state, _cards)
			_next_plain()
		checked += 1
		finished = _path.is_empty() and not _sabbat_pending
		if deadline > 0 and Time.get_ticks_usec() >= deadline:
			return

func _next_plain() -> void:
	var depth := _path.size() - 1
	var sibling := _path[depth] + 1
	if sibling < _plain.size() and _path.size() < Defs.PLAY_LIMIT:
		_path.append(sibling)
		_cards.append(_plain[sibling])
		return
	while depth >= 0:
		sibling = _path[depth] + 1
		if sibling < _plain.size():
			_path[depth] = sibling
			_cards[depth] = _plain[sibling]
			return
		_path.resize(depth)
		_cards.pop_back()
		depth -= 1

func _consider(state: RoundState, cards: Array[CardData]) -> void:
	# Üyelik, tekrarsız seçim, cadı sayısı ve el hakkı imleç kurulurken sağlandı.
	if not state._boss_play_error(cards).is_empty():
		return
	var result := state.preview(cards, true)
	var id: String = result.hand_id
	var seals: int = result.new_seals.size()
	var mask := 0
	var ranks := 0
	var highest := 0
	for card in cards:
		mask |= int(_card_bits[card])
		if not card.is_witch():
			ranks |= 1 << card.rank
			highest = maxi(highest, card.rank)
	samples.append({
		"mask": mask, "ranks": ranks, "highest": highest,
		"count": cards.size(), "id": id, "score": result.total, "seals": seals,
	})
	if not best.has(id) or state._better_play(result, cards.size(), best[id]):
		# Taramanın geri kalanı sessiz çalıştı; rehberin göstereceği örnek tam açıklamalarla kurulur.
		best[id] = {"cards": cards.duplicate(), "result": state.preview(cards)}

func progress_text() -> String:
	return "%d / %d seçim incelendi" % [checked, possible]
