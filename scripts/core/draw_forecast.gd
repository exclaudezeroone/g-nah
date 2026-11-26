extends RefCounted

var ordinary: Array[CardData] = []
var shifting: Array[CardData] = []
var retained: Array
var capacities := PackedInt32Array()
var endings := {}
var min_draw := 0
var max_draw := 0
var mean_draw := 0.0
var cost := 0
var error := ""
var deck_size := 0
var solved := false
var _rank_counts := PackedInt32Array()
var _family_counts := PackedInt32Array()
var _rank_masks := PackedInt32Array()
var _family_masks := PackedInt32Array()
var _special_counts := PackedInt32Array()
var _paths := {0: 1.0}
var _next := {}
var _masks: Array = [0]
var _cursor := 0
var _drawn := 0
var _odds_by_group := {}
var _no_hit := {}
var _normal_mass := PackedFloat64Array()


func _init(state: RoundState, selection: Array, deferred := false) -> void:
	error = state.discard_error(selection)
	if not error.is_empty():
		solved = true
		return
	cost = state.discard_cost()
	retained = state.held_excluding(selection)
	_rank_counts.resize(Defs.RANK_KING + 1)
	_rank_masks.resize(Defs.RANK_KING + 1)
	_family_counts.resize(Defs.FAMILY_NAMES.size())
	_family_masks.resize(Defs.FAMILY_NAMES.size())
	for card in state.deck.draw_pile:
		if card.is_witch() and WitchEffects.hand_size_mod([card]) != 0:
			var bit := 1 << shifting.size()
			_family_masks[card.family] |= bit
			_rank_masks[card.rank] |= bit
			shifting.append(card)
		else:
			_family_counts[card.family] += 1
			_rank_counts[card.rank] += 1
			ordinary.append(card)
	deck_size = ordinary.size() + shifting.size()
	_normal_mass.resize(ordinary.size() + 1)
	for mask in (1 << shifting.size()):
		var cards := retained.duplicate()
		var specials := 0
		for i in shifting.size():
			if mask & (1 << i):
				cards.append(shifting[i])
				specials += 1
		_special_counts.append(specials)
		capacities.append(state.capacity_for(cards))
	min_draw = deck_size
	if shifting.is_empty():
		var fixed := clampi(capacities[0] - retained.size(), 0, deck_size)
		_record_end(fixed, 0, 1.0)
		solved = true
	elif not deferred:
		advance(0)

# Çekme derinliğinin aynı maskeye ulaşan yollarını birleştir. Bütçe dolduğunda
# maskenin tüm olasılık kütlesi taşınmış olur, sonraki karede iki kez işlenmez.
func advance(deadline: int) -> void:
	while not solved:
		var mask: int = _masks[_cursor]
		var weight: float = _paths[mask]
		if retained.size() + _drawn >= capacities[mask] or _drawn == deck_size:
			_record_end(_drawn, mask, weight)
		else:
			_extend(mask, weight)
		_cursor += 1
		if _cursor == _masks.size():
			_paths = _next
			_next = {}
			_masks = _paths.keys()
			_cursor = 0
			_drawn += 1
			solved = _masks.is_empty()
		if deadline > 0 and Time.get_ticks_usec() >= deadline:
			break

func _record_end(drawn: int, mask: int, weight: float) -> void:
	endings[Vector2i(drawn, mask)] = weight
	min_draw = mini(min_draw, drawn)
	max_draw = maxi(max_draw, drawn)
	mean_draw += weight * drawn
	_normal_mass[drawn - _special_counts[mask]] += weight

func _extend(mask: int, weight: float) -> void:
	var unit := weight / (deck_size - _drawn)
	var normal_left := ordinary.size() - _drawn + _special_counts[mask]
	if normal_left > 0:
		_next[mask] = float(_next.get(mask, 0.0)) + unit * normal_left
	for i in shifting.size():
		var bit := 1 << i
		if (mask & bit) == 0:
			var extended := mask | bit
			_next[extended] = float(_next.get(extended, 0.0)) + unit

func family_odds(family: int) -> Dictionary:
	return _odds(_family_counts[family], _family_masks[family])

func rank_odds(rank: int) -> Dictionary:
	return _odds(_rank_counts[rank], _rank_masks[rank])

func usable_chance(hands_left: int) -> float:
	var allowance := hands_left - WitchEffects.locked_hands(retained) - 1
	var locks := WitchEffects.locked_hands(ordinary)
	if allowance < 0:
		return 0.0
	if allowance >= locks:
		return 1.0
	var chance := 0.0
	for n in range(max_draw + 1):
		if n < _normal_mass.size() and _normal_mass[n] > 0:
			chance += _normal_mass[n] * _at_most(ordinary.size(), locks, n, allowance)
	return clampf(chance, 0, 1)

func _miss_probability(hits: int, sample: int) -> float:
	var key := Vector2i(hits, sample)
	if not _no_hit.has(key):
		_no_hit[key] = _at_most(ordinary.size(), hits, sample, 0)
	return _no_hit[key]

func _odds(ordinary_hits: int, match_mask: int) -> Dictionary:
	var group := Vector2i(ordinary_hits, match_mask)
	if _odds_by_group.has(group):
		return _odds_by_group[group]
	var probability := 0.0
	var expected := 0.0
	for end: Vector2i in endings:
		var mass: float = endings[end]
		var certain := _special_counts[end.y & match_mask]
		var sample := end.x - _special_counts[end.y]
		expected += mass * certain
		if not ordinary.is_empty():
			expected += mass * sample * ordinary_hits / ordinary.size()
		if certain > 0:
			probability += mass
		else:
			probability += mass * (1.0 - _miss_probability(ordinary_hits, sample))
	_odds_by_group[group] = {
		"available": ordinary_hits + _special_counts[match_mask],
		"chance": clampf(probability, 0, 1),
		"expected": expected,
	}
	return _odds_by_group[group]


func _at_most(pool: int, hits: int, draws: int, limit: int) -> float:
	if limit < 0:
		return 0.0
	if limit >= mini(draws, hits):
		return 1.0
	var ways := 0.0
	for k in range(maxi(0, draws - (pool - hits)), limit + 1):
		ways += _choose(hits, k) * _choose(pool - hits, draws - k)
	return ways / _choose(pool, draws)


func _choose(n: int, k: int) -> float:
	var value := 1.0
	for i in mini(k, n - k):
		value *= float(n - i) / (i + 1)
	return value
