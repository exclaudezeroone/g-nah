extends RefCounted

const Index := preload("res://scripts/core/vow_index.gd")
const Vow := preload("res://scripts/core/hand_vow.gd")

var done := false
var result := {}
var _index: Index
var _state: RoundState
var _route: int
var _count: int
var _target_gap: int
var _closing := false
var _block := 0
var _candidates := 0
var _opening := {}
var _fallback := {}
var _next_block := 0

func _init(index: Index, state: RoundState, route: int, count: int) -> void:
	_index = index
	_state = state
	_route = route
	_count = count
	_target_gap = state.target - state.score
	_closing = not state.vow.anchor.is_empty()
	done = index.blocks.is_empty() or (not _closing and state.hands_left <= 1)

func advance(deadline: int) -> void:
	while not done:
		if _closing:
			_find_closing()
		elif not _opening.is_empty():
			_find_retained()
		elif _candidates != 0:
			_take_opening()
		elif _block < _index.blocks.size():
			_candidates = _index.blocks[_block].for_count(_count)
			_block += 1
		else:
			if not _fallback.is_empty():
				_finish(_fallback, {}, false)
			done = true
		if deadline > 0 and Time.get_ticks_usec() >= deadline:
			return

func _find_closing() -> void:
	var block := _index.blocks[_block]
	var anchor := _state.vow.anchor
	var bits := block.linked_bits(_route, anchor.ranks, anchor.highest, anchor["size"], anchor.id)
	bits &= block.for_count(_count)
	if bits != 0:
		_finish(block.rows[Index.Block.lowest_index(bits)], {}, true)
		return
	_block += 1
	if _block == _index.blocks.size():
		_block = 0
		_closing = false
		done = _state.hands_left <= 1

func _take_opening() -> void:
	var row := _index.blocks[_block - 1].rows[Index.Block.lowest_index(_candidates)]
	_candidates &= _candidates - 1
	if row.score >= _target_gap:
		return
	match _route:
		Vow.Path.ECHO:
			if row.ranks == 0:
				return
		Vow.Path.STAIR:
			if row.highest == 0 or row.highest == Defs.RANK_KING:
				return
		Vow.Path.MIRROR:
			if row.count < 2:
				return
	if _fallback.is_empty():
		_fallback = row
	_opening = row
	_next_block = 0

func _find_retained() -> void:
	var block := _index.blocks[_next_block]
	var bits := block.continuation(_route, _opening)
	if bits != 0:
		_finish(_opening, block.rows[Index.Block.lowest_index(bits)], false)
		return
	_next_block += 1
	if _next_block == _index.blocks.size():
		_opening = {}

func _finish(play: Dictionary, retained: Dictionary, closes: bool) -> void:
	result = {
		"play": _entry(play),
		"held": {} if retained.is_empty() else _entry(retained),
		"closes": closes,
	}
	done = true

func _entry(row: Dictionary) -> Dictionary:
	var cards: Array[CardData] = []
	for i in _state.hand.size():
		if int(row.mask) & (1 << i):
			cards.append(_state.hand[i])
	return {
		"mask": row.mask, "score": row.score, "seals": row.seals,
		"mark": Vow.imprint(cards, row.id),
	}
