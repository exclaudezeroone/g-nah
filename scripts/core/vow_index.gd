extends RefCounted

# Aynı anda 32 adayı sorgular. Puan sırasındaki blokta kalan en düşük bit,
# açılışta harcanan kartlara dokunmadan kurulabilen en güçlü devam elidir.
const WIDTH := 32
const Vow := preload("res://scripts/core/hand_vow.gd")

class Block:
	var rows: Array[Dictionary] = []
	var of_size := PackedInt64Array()
	var of_high := PackedInt64Array()
	var of_rank := PackedInt64Array()
	var using_card := PackedInt64Array()
	var of_kind := {}
	var all := 0

	func _init(hand_size: int) -> void:
		using_card.resize(hand_size)
		of_size.resize(Defs.PLAY_LIMIT + 1)
		of_high.resize(Defs.RANK_KING + 1)
		of_rank.resize(Defs.RANK_KING + 1)

	func insert(row: Dictionary) -> void:
		var bit := 1 << rows.size()
		rows.append(row)
		all |= bit
		of_size[row.count] |= bit
		of_high[row.highest] |= bit
		of_kind[row.id] = int(of_kind.get(row.id, 0)) | bit
		var mask: int = row.mask
		while mask != 0:
			var i := lowest_index(mask)
			using_card[i] |= bit
			mask &= mask - 1
		mask = row.ranks
		while mask != 0:
			var i := lowest_index(mask)
			of_rank[i] |= bit
			mask &= mask - 1

	func for_count(count: int) -> int:
		return all if count == 0 else of_size[count]

	func linked_bits(route: int, ranks: int, high: int, count: int, kind: String) -> int:
		match route:
			Vow.Path.STAIR:
				if high > 0 and high < Defs.RANK_KING:
					return of_high[high + 1]
			Vow.Path.MIRROR:
				return of_size[count] & ~int(of_kind.get(kind, 0))
			Vow.Path.ECHO:
				var matching := 0
				while ranks != 0:
					matching |= of_rank[lowest_index(ranks)]
					ranks &= ranks - 1
				return matching
		return 0

	func continuation(route: int, opening: Dictionary) -> int:
		var matches := linked_bits(route, opening.ranks, opening.highest, opening.count, opening.id)
		var spent: int = opening.mask
		while matches != 0 and spent != 0:
			matches &= ~using_card[lowest_index(spent)]
			spent &= spent - 1
		return matches

	# Yalnızca dolu kümelerde çağrılır; 32 aday için en fazla beş kaydırma.
	static func lowest_index(bits: int) -> int:
		var index := 0
		if (bits & 0xffff) == 0:
			bits >>= 16
			index += 16
		if (bits & 0xff) == 0:
			bits >>= 8
			index += 8
		if (bits & 0xf) == 0:
			bits >>= 4
			index += 4
		if (bits & 3) == 0:
			bits >>= 2
			index += 2
		if (bits & 1) == 0:
			index += 1
		return index

var blocks: Array[Block] = []
var kinds_by_size := {}
var ready := false
var _rows: Array[Dictionary]
var _hand_size: int
var _order := PackedInt32Array()
var _next_order := PackedInt32Array()
var _initialized := 0
var _width := 1
var _run_start := 0
var _middle := 0
var _run_end := 0
var _left := 0
var _right := 0
var _write := 0
var _indexed := 0

func _init(rows: Array[Dictionary], hand_size: int) -> void:
	_rows = rows
	_hand_size = hand_size
	_order.resize(rows.size())
	_next_order.resize(rows.size())
	ready = rows.is_empty()

func advance(deadline: int) -> void:
	while not ready:
		if _initialized < _rows.size():
			var stop := mini(_initialized + WIDTH, _rows.size())
			while _initialized < stop:
				_order[_initialized] = _initialized
				_initialized += 1
		elif _width < _rows.size():
			_merge_batch()
		else:
			_index_block()
		if deadline > 0 and Time.get_ticks_usec() >= deadline:
			return

func _merge_batch() -> void:
	# Açık defterin çizimini bekletmeden sıralama turlarını kaldığı yerden sürdür.
	for i in WIDTH:
		if _write == _run_end:
			_run_start = _run_end
			if _run_start == _rows.size():
				var swap := _order
				_order = _next_order
				_next_order = swap
				_width *= 2
				_run_start = 0
				if _width >= _rows.size():
					return
			_middle = mini(_run_start + _width, _rows.size())
			_run_end = mini(_middle + _width, _rows.size())
			_left = _run_start
			_right = _middle
			_write = _run_start
		var take_left := _right == _run_end
		if not take_left and _left < _middle:
			take_left = _stronger(_rows[_order[_left]], _rows[_order[_right]])
		if take_left:
			_next_order[_write] = _order[_left]
			_left += 1
		else:
			_next_order[_write] = _order[_right]
			_right += 1
		_write += 1

func _stronger(a: Dictionary, b: Dictionary) -> bool:
	if a.score != b.score:
		return a.score > b.score
	if a.seals != b.seals:
		return a.seals > b.seals
	if a.count != b.count:
		return a.count < b.count
	return a.mask < b.mask

func _index_block() -> void:
	var block := Block.new(_hand_size)
	blocks.append(block)
	var stop := mini(_indexed + WIDTH, _rows.size())
	while _indexed < stop:
		var row := _rows[_order[_indexed]]
		block.insert(row)
		if not kinds_by_size.has(row.count):
			kinds_by_size[row.count] = {}
		kinds_by_size[row.count][row.id] = true
		_indexed += 1
	ready = _indexed == _rows.size()
	if ready:
		_order.clear()
		_next_order.clear()
