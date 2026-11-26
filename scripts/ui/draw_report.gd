extends ColorRect

const DrawForecast := preload("res://scripts/core/draw_forecast.gd")

const FrameBudget := preload("res://scripts/core/frame_budget.gd")
var _state: RoundState
var _revision := -1
var _forecast: DrawForecast
var _cache := {}
var _row := 0
var _count := 0
var _displayed := -1
var _key := -1

var heading: Label
var summary: Label
var footer: Label
var family_rows: Array[Control] = []
var rank_rows: Array[Control] = []
var columns: Array[Control] = []
var back: Button


func _ready() -> void:
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.03, 0.02, 0.05, 0.95)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := Panel.new()
	panel.position = Vector2(12, 8)
	panel.size = Vector2(616, 344)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD))
	add_child(panel)
	heading = _label(panel, Rect2(12, 6, 440, 24), 16)
	heading.text = "Atma hesabı"
	heading.modulate = UITheme.GOLD
	back = Button.new()
	back.position = Vector2(486, 8)
	back.size = Vector2(117, 23)
	back.text = "Masaya dön (Esc)"
	back.pressed.connect(hide)
	panel.add_child(back)
	summary = _label(panel, Rect2(12, 36, 592, 48), 11)
	panel.add_child(UITheme.rule(Rect2(12, 86, 592, 1)))
	for i in 3:
		var column := Control.new()
		column.position = Vector2(12 + i * 199, 94)
		column.size = Vector2(190, 196)
		panel.add_child(column)
		columns.append(column)
		var title := _label(column, Rect2(0, 0, 194, 16), 11)
		title.text = ["Aile", "Değer (C–6)", "Değer (7–K)"][i]
		title.modulate = UITheme.GOLD
		var headers := _fields(column, 20, 9)
		for j in headers.get_child_count():
			headers.get_child(j).text = ["Kart", "Kalan", "Şans", "Ort."][j]
		headers.modulate = UITheme.DIM.lightened(0.3)
	for family in Defs.FAMILY_NAMES.size():
		var row := _fields(columns[0], 38 + family * 21, 10)
		row.modulate = Defs.FAMILY_COLORS[family].lightened(0.38)
		family_rows.append(row)
	for rank in range(Defs.RANK_KING + 1):
		var col := 1 if rank < 7 else 2
		rank_rows.append(_fields(columns[col], 38 + (rank % 7) * 21, 10))
	panel.add_child(UITheme.rule(Rect2(12, 286, 592, 1)))
	footer = _label(panel, Rect2(12, 292, 592, 47), 10)
	UITheme.tune_buttons(self)


func _label(parent: Control, bounds: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _fields(parent: Control, y: int, font_size: int) -> Control:
	var row := Control.new()
	row.position.y = y
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var starts := [0, 54, 89, 145, 190]
	for i in 4:
		var field := _label(row, Rect2(starts[i], 0, starts[i + 1] - starts[i], 19), font_size)
		if i > 0:
			field.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return row


func open(state: RoundState, selection: Array) -> void:
	if _state != state or _revision != state.revision:
		_cache.clear()
		_displayed = -1
		_state = state
		_revision = state.revision
	show()
	move_to_front()
	set_process(false)
	var error := state.discard_error(selection)
	if not error.is_empty():
		_displayed = -1
		_set_columns(false)
		summary.text = error
		footer.text = "Masada atmak istediğin kartları seçip bu hesabı yeniden açabilirsin."
		return
	_count = selection.size()
	_key = _group_key(selection)
	if _key == _displayed:
		return
	if not _cache.has(_key):
		_cache[_key] = DrawForecast.new(state, selection, true)
	_forecast = _cache[_key]
	_displayed = -1
	_row = 0
	_set_columns(false)
	summary.text = "%d kart için çekiş olasılıkları hesaplanıyor…" % _count
	footer.text = "Esc ile masaya dönebilirsin."
	set_process(true)

# Aynı sayıda sıradan kart değiştirilirse olasılıklar da aynıdır. Çekme
# kapasitesini ve el kilidini etkileyen cadıları aile bitiyle ayır.
func _group_key(selection: Array) -> int:
	var witches := 0
	for card: CardData in selection:
		if card.is_witch():
			witches |= 1 << card.family
	return (selection.size() << Defs.FAMILY_NAMES.size()) | witches

func _set_columns(shown: bool) -> void:
	for column in columns:
		column.visible = shown

func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		set_process(false)
		return
	var deadline := FrameBudget.deadline(false)
	if deadline < 0:
		return
	var start := Time.get_ticks_usec()
	_forecast.advance(deadline)
	if _forecast.solved:
		_fill_rows(deadline)
	FrameBudget.account(start)

func _fill_rows(deadline: int) -> void:
	var total := family_rows.size() + rank_rows.size()
	while _row < total:
		if _row < family_rows.size():
			var odds := _forecast.family_odds(_row)
			_write(family_rows[_row], Defs.FAMILY_NAMES[_row], odds)
		else:
			var rank := _row - family_rows.size()
			var card := _state.run.get_card(0, rank)
			var caption := card.corner_label()
			if card.role != Defs.Role.NUMBER:
				caption = Defs.ROLE_NAMES[card.role]
			_write(rank_rows[rank], caption, _forecast.rank_odds(rank))
		_row += 1
		if Time.get_ticks_usec() >= deadline:
			return
	_displayed = _key
	_present(_state, _forecast, _count)
	_set_columns(true)
	set_process(false)

func _present(state: RoundState, forecast: DrawForecast, count: int) -> void:
	var quantity := str(forecast.min_draw)
	if forecast.min_draw != forecast.max_draw:
		quantity = "%d–%d (ortalama %.2f)" % [forecast.min_draw, forecast.max_draw, forecast.mean_draw]
	summary.text = "%d kart atarsan %d hak harcarsın, %d atma hakkın kalır." % [
		count, forecast.cost, state.discards_left - forecast.cost]
	summary.text += "\nÇekilecek kart: %s   ·   Çekiş sonunda en az bir kilitsiz el hakkı: %s" % [
		quantity, _percent(forecast.usable_chance(state.hands_left))]
	if forecast.deck_size == 0:
		footer.text = "Deste tükendi. Atılan kartların yerine yeni kart gelmez."
	elif forecast.max_draw == 0:
		footer.text = "Atma sonrası el sınırı dolu. Bu seçimle kart çekilmez."
	else:
		footer.text = "Şans: seçimi atınca o türden en az bir kart çekme olasılığı. Ort.: beklenen kart sayısı."
		footer.text += "\nKalan destedeki her sıra eşit olasılıklıdır. Çekilen cadılar el sınırını değiştirebilir."


func _write(row: Control, caption: String, odds: Dictionary) -> void:
	row.get_child(0).text = caption
	row.get_child(1).text = str(odds["available"])
	row.get_child(2).text = _percent(odds["chance"])
	row.get_child(3).text = "%.2f" % odds["expected"]


func _percent(chance: float) -> String:
	if chance > 0 and chance < 0.0005:
		return "<%0,1"
	if chance < 1.0 - 0.00000001 and chance > 0.9995:
		return ">%99,9"
	return "%%%s" % Defs.fmt(snappedf(chance * 100, 0.1)).replace(".", ",")
