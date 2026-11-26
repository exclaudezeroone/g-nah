extends ColorRect

signal chosen(cards: Array[CardData])

const RULES := {
	"high": "Daha yüksek bir el türü oluşturmayan kartları birlikte oynayabilirsin. Her kart taban puana katılır.",
	"pair": "Aynı değerden iki kart topla. Aileleri farklı olabilir.",
	"two_pair": "İki farklı değerin her birinden ikişer kart oyna.",
	"trips": "Aynı değerden üç kartı bir araya getir.",
	"straight": "En az üç ardışık değer oyna. Lethe 1 sayılır, Prenses 10’dan sonra, Kral da Prenses’ten sonra gelir.",
	"flush": "Aynı aileden dört kart oyna. Değerlerin ardışık olması gerekmez.",
	"dynasty": "Aynı ailenin Lethe, Prenses ve Kral kartlarını birlikte oyna.",
	"straight_flush": "Aynı ailenin ardışık dört değerini oyna.",
	"sabbat": "Dört ailenin cadısını birlikte oyna. Sabbat sırasında her cadı %d taban puan verir." % Defs.SABBAT_POINTS,
	"quads": "Tek bir değerin dört ailesini birlikte oyna.",
}

const HandDiagram := preload("res://scripts/ui/hand_diagram.gd")
var state: RoundState
const FrameBudget := preload("res://scripts/core/frame_budget.gd")
var entries := {}
var _initial_id := ""
var _navigated := false
var _next_status := 0
var ids := HandEvaluator.HANDS.keys()
var active := 0
var rows: Array[Button] = []
var detail: Control
var heading: Label
var diagram: TextureRect
var rule: Label
var bonus: Label
var example_title: Label
var card_list: Label
var estimate: Label
var distance: Label
var apply_button: Button
var panel: Panel


func open(round_state: RoundState, selection: Array[CardData]) -> void:
	state = round_state
	entries = {}
	_initial_id = ""
	_navigated = false
	_next_status = 0
	if state.play_error(selection).is_empty():
		_initial_id = state.preview(selection).hand_id
	active = maxi(0, ids.find(_initial_id))
	show()
	move_to_front()
	var scan := state.play_scan()
	if scan.finished:
		_show_results()
	else:
		set_process(true)
		_refresh_detail()

func _process(_delta: float) -> void:
	if not is_visible_in_tree() or state == null:
		set_process(false)
		return
	var deadline := FrameBudget.deadline(false)
	if deadline < 0:
		return
	var start := Time.get_ticks_usec()
	var scan := state.play_scan()
	scan.advance(state, deadline)
	FrameBudget.account(start)
	if scan.finished:
		_show_results()
	elif start >= _next_status:
		_next_status = start + 90000
		distance.text = scan.progress_text()

func _show_results() -> void:
	set_process(false)
	entries = state.play_scan().best
	if not _navigated and _initial_id.is_empty():
		for i in ids.size():
			if entries.has(ids[i]):
				active = i
				break
	_refresh_detail()

func _ready() -> void:
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.025, 0.015, 0.05, 0.91)
	mouse_filter = Control.MOUSE_FILTER_STOP
	panel = Panel.new()
	panel.position = Vector2(16, 8)
	panel.size = Vector2(608, 344)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD))
	add_child(panel)
	_label(panel, Rect2(14, 8, 240, 24), 17, UITheme.GOLD).text = "El rehberi"
	var close := _button(panel, Rect2(493, 8, 102, 23), "Kapat (Esc)")
	close.pressed.connect(hide)
	panel.add_child(UITheme.rule(Rect2(14, 39, 580, 1)))
	_label(panel, Rect2(14, 44, 174, 16), 10, UITheme.TEXT).text = "El türü  /  eldeki en iyi puan"
	for i in ids.size():
		var row := _button(panel, Rect2(14, 63 + i * 25, 164, 24), "")
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.pressed.connect(_set_active.bind(i))
		rows.append(row)
	detail = Control.new()
	detail.position = Vector2(194, 48)
	detail.size = Vector2(400, 260)
	panel.add_child(detail)
	heading = _label(detail, Rect2(0, 0, 400, 22), 15, UITheme.GOLD)
	diagram = TextureRect.new()
	diagram.position = Vector2(398.0 - HandDiagram.SIZE.x, 1.0)
	diagram.size = HandDiagram.SIZE
	diagram.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	diagram.stretch_mode = TextureRect.STRETCH_SCALE
	diagram.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	diagram.mouse_filter = Control.MOUSE_FILTER_PASS
	detail.add_child(diagram)
	rule = _label(detail, Rect2(0, 28, 396, 38), 11, UITheme.TEXT)
	bonus = _label(detail, Rect2(0, 67, 396, 32), 10, UITheme.GOOD)
	detail.add_child(UITheme.rule(Rect2(0, 100, 398, 1)))
	example_title = _label(detail, Rect2(0, 109, 396, 19), 12, UITheme.GOLD)
	card_list = _label(detail, Rect2(0, 135, 396, 40), 11, UITheme.TEXT)
	estimate = _label(detail, Rect2(0, 181, 396, 22), 13, UITheme.TEXT)
	distance = _label(detail, Rect2(0, 207, 396, 25), 10, UITheme.GOOD)
	apply_button = _button(detail, Rect2(0, 239, 206, 25), "Bu kartları seç (Enter)")
	apply_button.pressed.connect(_apply)
	panel.add_child(UITheme.rule(Rect2(14, 317, 580, 1)))
	var keys := _label(panel, Rect2(14, 321, 580, 18), 9, UITheme.TEXT)
	keys.text = "↑ ↓  El türünü incele       Enter  Kartları masada seç       Esc  Seçimi koruyarak dön"
	UITheme.tune_buttons(self)


func _label(parent: Control, rect: Rect2, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _button(parent: Control, rect: Rect2, caption: String) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = caption
	parent.add_child(button)
	return button


func handle_key(key: int) -> void:
	match key:
		KEY_ESCAPE, KEY_H:
			hide()
		KEY_UP:
			_set_active(posmod(active - 1, ids.size()))
		KEY_DOWN:
			_set_active((active + 1) % ids.size())
		KEY_HOME:
			_set_active(0)
		KEY_END:
			_set_active(ids.size() - 1)
		KEY_ENTER, KEY_KP_ENTER:
			_apply()


func _set_active(index: int) -> void:
	_navigated = true
	active = index
	_refresh_detail()


func _refresh_detail() -> void:
	for i in ids.size():
		var id: String = ids[i]
		var caption: String = HandEvaluator.HANDS[id]["name"]
		var level := state.run.mastery_level(id)
		if level > 0:
			caption += "  Sv.%d" % level
		elif state.run.plays_of(id) > 0:
			caption += "  (%d/%d)" % [state.run.plays_of(id), Defs.MASTERY_STEPS[0]]
		var row := rows[i]
		if entries.has(id):
			caption += "   %d" % entries[id]["result"]["total"]
		else:
			caption += "   …" if is_processing() else "   —"
		row.text = ("› " if i == active else "   ") + caption
		row.modulate = UITheme.GOLD if i == active else Color.WHITE
	var id: String = ids[active]
	var kind: Dictionary = HandEvaluator.HANDS[id]
	var mastery_bonus := state.run.mastery_bonus(id)
	heading.text = "%s   ×%s" % [kind["name"], Defs.fmt(kind["mult"] + mastery_bonus)]
	diagram.texture = HandDiagram.texture(id)
	diagram.tooltip_text = "Altın çerçeveli, yukarıdaki %d kart eli oluşturur; kararan kartlar desene katılmaz." % HandDiagram.hot_count(id)
	rule.text = RULES[id]
	if state.seen_hands.has(id):
		bonus.text = "Bu turda oynadın · İlk oynama bonusu kullanıldı."
	else:
		bonus.text = "Bu turda ilk kez oynarsan +%s çarpan." % Defs.fmt(Scoring.NEW_HAND_BONUS)
	bonus.text += "\n" + _mastery_text(id)
	var available := entries.has(id)
	apply_button.disabled = not available
	if is_processing():
		example_title.text = "Eldeki seçimler karşılaştırılıyor"
		card_list.text = "Hesap sürerken el türlerini inceleyebilirsin."
		estimate.text = ""
		distance.text = state.play_scan().progress_text()
	elif available:
		_show_example(entries[id])
	else:
		_show_missing()


## Ustalık satırı: seviye, ek çarpan ve sonraki seviyeye kalan oynama.
func _mastery_text(id: String) -> String:
	var run := state.run
	var level := run.mastery_level(id)
	var text := "Ustalık Sv.%d/%d" % [level, Defs.MASTERY_STEPS.size()]
	if level > 0:
		text += " (+%s çarpan)" % Defs.fmt(run.mastery_bonus(id))
	var left := run.plays_to_next(id)
	if left < 0:
		return text + " · en üst seviye"
	return text + " · sonraki seviyeye %d oynama (veya Ritüel paketi)" % left


func _show_example(entry: Dictionary) -> void:
	var cards: Array = entry["cards"]
	var result: Dictionary = entry["result"]
	example_title.text = "Elindeki en yüksek puanlı örnek"
	var names := PackedStringArray()
	for card: CardData in cards:
		names.append(card.display_name())
	card_list.text = "  ·  ".join(names)
	estimate.text = "%d × %s = %d puan" % [result["base"], Defs.fmt(result["mult"]), result["total"]]
	var after: int = state.score + result["total"]
	if after >= state.target:
		distance.text = "Bu eli oynarsan hedefe ulaşırsın."
	else:
		distance.text = "Bu elden sonra hedefe %d puan kalır." % (state.target - after)
	if result["seal_reward"]:
		distance.text += "  Dört mühür: +1 atma."
	match state.tempo_outcome(result["total"]):
		"continue":
			distance.text += "  Tempo: seri %d olur." % (state.streak + 1)
		"break":
			distance.text += "  Tempo: seri bozulur (%d gerek)." % state.pace()
		_:
			distance.text += "  Tempo: seri için %d gerek." % state.pace()


func _show_missing() -> void:
	example_title.text = "Oynanabilir örnek yok"
	if state.usable_hands() == 0:
		card_list.text = "El hakkı kilitli. Elde tutulan cadıların bedellerini kontrol et."
	elif state.run.is_boss():
		card_list.text = "Eldeki kartlarla patron kuralına uyan bu türde bir seçim yok."
	else:
		card_list.text = "Elindeki kartlar şu anda bu türü oluşturmuyor."
	estimate.text = ""
	if state.discards_left > 0 and not state.deck.draw_pile.is_empty():
		distance.text = "Yeni kart aramak için masada At (D) kullanabilirsin."
	else:
		distance.text = "Puanı görünen başka bir el türünü inceleyebilirsin."


func _apply() -> void:
	if apply_button.disabled:
		return
	var cards: Array[CardData] = entries[ids[active]]["cards"]
	hide()
	chosen.emit(cards)
