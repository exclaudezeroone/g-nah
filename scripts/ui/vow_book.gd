extends ColorRect

signal changed
signal picked(cards: Array[CardData])

const Vow := preload("res://scripts/core/hand_vow.gd")
const Planner := preload("res://scripts/core/vow_planner.gd")
const CardStrip := preload("res://scripts/ui/vow_cards.gd")
const TINTS := [UITheme.DIM, Color(0.83, 0.56, 0.79), Color(0.51, 0.79, 0.71), Color(0.87, 0.66, 0.44)]

var state: RoundState
const FrameBudget := preload("res://scripts/core/frame_budget.gd")
var _next_status := 0
var planner := Planner.new()
var active := Vow.Path.ECHO
var count := 0
var example := {}
var page: Panel
var routes: Array[Button] = []
var sizes: Array[Button] = []
var route_rule: Label
var route_reward: Label
var route_status: Label
var choose: Button
var release: Button
var size_caption: Label
var first_title: Label
var first_cards: CardStrip
var second_title: Label
var second_cards: CardStrip
var explanation: Label
var apply: Button
var keys: Label

func _ready() -> void:
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.025, 0.015, 0.05, 0.94)
	mouse_filter = Control.MOUSE_FILTER_STOP
	page = Panel.new()
	page.position = Vector2(12, 7)
	page.size = Vector2(616, 346)
	page.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD))
	add_child(page)
	_label(Rect2(15, 6, 270, 27), 17, UITheme.GOLD).text = "Ahit defteri"
	var close := _button(Rect2(495, 9, 106, 24), "Masaya dön (Esc)")
	close.pressed.connect(hide)
	page.add_child(UITheme.rule(Rect2(15, 38, 586, 1)))
	_label(Rect2(16, 45, 202, 20), 11, UITheme.TEXT).text = "İki el için bir ahit seç"
	for path: int in Vow.PATHS:
		var row := _button(Rect2(16, 70 + (path - 1) * 28, 200, 25), "")
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.pressed.connect(_inspect.bind(path))
		routes.append(row)
	route_rule = _label(Rect2(16, 157, 200, 42), 11, UITheme.TEXT)
	route_reward = _label(Rect2(16, 201, 200, 22), 11, UITheme.GOLD)
	route_status = _label(Rect2(16, 228, 200, 49), 10, UITheme.DIM.lightened(0.45))
	choose = _button(Rect2(16, 283, 126, 28), "Ahdi seç (Y)")
	choose.pressed.connect(_sign)
	release = _button(Rect2(146, 283, 70, 28), "Vazgeç")
	release.pressed.connect(_release)
	var divider := ColorRect.new()
	divider.position = Vector2(229, 48)
	divider.size = Vector2(1, 262)
	divider.color = UITheme.BORDER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(divider)
	size_caption = _label(Rect2(245, 45, 95, 24), 10, UITheme.TEXT)
	size_caption.text = "Kart sayısı"
	for n in range(Defs.PLAY_LIMIT + 1):
		var b := _button(Rect2(334 + n * 52, 44, 48, 24), "Tümü" if n == 0 else str(n))
		b.pressed.connect(_filter.bind(n))
		sizes.append(b)
	first_title = _label(Rect2(245, 80, 356, 19), 11, UITheme.GOLD)
	first_cards = _strip(Vector2(245, 102))
	second_title = _label(Rect2(245, 151, 356, 19), 11, UITheme.GOLD)
	second_cards = _strip(Vector2(245, 173))
	explanation = _label(Rect2(245, 221, 356, 59), 10, UITheme.TEXT)
	apply = _button(Rect2(245, 283, 356, 28), "")
	apply.pressed.connect(_apply)
	UITheme.style_button(apply, Color(0.14, 0.27, 0.19), UITheme.GOOD.darkened(0.2))
	page.add_child(UITheme.rule(Rect2(15, 319, 586, 1)))
	keys = _label(Rect2(16, 322, 585, 18), 9, UITheme.DIM.lightened(0.4))
	UITheme.tune_buttons(self)

func _label(rect: Rect2, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	page.add_child(label)
	return label

func _button(rect: Rect2, caption: String) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = caption
	page.add_child(button)
	return button

func _strip(pos: Vector2) -> CardStrip:
	var strip := CardStrip.new()
	strip.position = pos
	strip.size = Vector2(284, 41)
	page.add_child(strip)
	return strip

func open(round_state: RoundState) -> void:
	state = round_state
	planner.update(state)
	if state.vow.path != Vow.Path.NONE:
		active = state.vow.path
	count = 0
	_refresh()
	show()
	move_to_front()

func _inspect(route: int) -> void:
	if _locked() and route != state.vow.path:
		return
	active = route as Vow.Path
	_refresh()

func _filter(n: int) -> void:
	count = n
	_refresh()

func _locked() -> bool:
	return state.hands_played > 0

func _refresh() -> void:
	var vow := state.vow
	for i in routes.size():
		var path: int = Vow.PATHS[i]
		var button := routes[i]
		button.text = "%s%s   +$%d" % ["›  " if path == active else "    ", Vow.TITLES[path], Vow.REWARDS[path]]
		button.disabled = _locked() and path != vow.path
		button.modulate = TINTS[path] if path == active else Color.WHITE
	route_rule.text = Vow.RULES[active]
	route_reward.text = "Bağ kurulunca +$%d" % Vow.REWARDS[active]
	choose.disabled = _locked() or active == vow.path
	choose.text = "Ahit seçildi" if active == vow.path else "Ahdi seç (Y)"
	release.disabled = _locked() or vow.path == Vow.Path.NONE
	var complete := vow.paid > 0
	for i in sizes.size():
		sizes[i].visible = not complete
		sizes[i].modulate = UITheme.GOLD if i == count else Color.WHITE
	size_caption.text = "Tamamlanan ahit" if complete else "Kart sayısı"
	if complete:
		set_process(false)
		_show_completed()
		return
	if _locked():
		route_status.text = "Kart atınca izin korunur. Bağ kurmayan bir el oynarsan yeni iz o olur."
	elif vow.path == Vow.Path.NONE:
		route_status.text = "İlk elden önce karar ver. Ahit almadan da oynayabilirsin."
	else:
		route_status.text = "Seçili ahit: %s. İlk elini oynayana kadar değiştirebilirsin." % Vow.TITLES[vow.path]
	if not planner.choices.has(Vector2i(active, count)):
		_wait_for_example()
		return
	_present_example()

func _wait_for_example() -> void:
	example = {}
	apply.disabled = true
	apply.text = "Örnek aranıyor…"
	first_title.text = "Oynanabilir eller"
	first_cards.set_hand({})
	second_title.text = ""
	second_cards.set_hand({})
	explanation.text = planner.status_text()
	keys.text = "← →  Ahit       ↑ ↓  Kart sayısı       Y  Yalnız ahdi al       Esc  Masaya dön"
	_next_status = Time.get_ticks_usec() + 90000
	set_process(true)

func _process(_delta: float) -> void:
	if not is_visible_in_tree() or state == null:
		set_process(false)
		return
	var deadline := FrameBudget.deadline(false)
	if deadline < 0:
		return
	var start := Time.get_ticks_usec()
	var ready_now := planner.prepare(active, count, deadline)
	FrameBudget.account(start)
	if ready_now:
		_present_example()
	elif start >= _next_status:
		_next_status = start + 90000
		explanation.text = planner.status_text()

func _present_example() -> void:
	set_process(false)
	example = planner.example(active, count)
	apply.disabled = example.is_empty()
	apply.text = "Örneği masada seç (Enter)" if active == state.vow.path else "Ahdi al ve örneği seç (Enter)"
	keys.text = "← →  Ahit       ↑ ↓  Kart sayısı       Y  Yalnız ahdi al       Enter  Örneği seç       Esc  Masaya dön"
	if example.is_empty():
		_show_missing()
	else:
		_show_example()

func _show_missing() -> void:
	var anchor := state.vow.anchor
	if anchor.is_empty():
		first_title.text = "Açılış örneği bulunamadı"
		first_cards.set_hand({})
	else:
		first_title.text = "Son oynanan el · " + str(HandEvaluator.HANDS[anchor.id].name)
		first_cards.set_hand(anchor)
	second_title.text = "Eldeki seçenekler"
	second_cards.set_hand({})
	explanation.text = planner.missing_text(active, count)
	var clue := planner.draw_clue(active)
	if not clue.is_empty():
		explanation.text += "\n" + clue

func _show_example() -> void:
	var play: Dictionary = example.play
	var mark: Dictionary = play.mark
	var play_name: String = HandEvaluator.HANDS[mark.id].name
	if example.closes:
		var anchor := state.vow.anchor
		first_title.text = "Önceki iz · " + str(HandEvaluator.HANDS[anchor.id].name)
		second_title.text = "Şimdi oyna · %s · %d puan" % [play_name, play.score]
		_show_pair(anchor, mark)
		explanation.text = "%s. Bu eli oynarsan +$%d kazanırsın." % [
			Vow.link_text(active, anchor, mark), Vow.REWARDS[active]]
		return
	var replacing := not state.vow.anchor.is_empty()
	first_title.text = "%s · %s · %d puan" % ["Yeni iz" if replacing else "Önce oyna", play_name, play.score]
	if example.held.is_empty():
		first_cards.set_hand(mark)
		second_title.text = "Sonraki elde ara"
		second_cards.set_hand({})
		explanation.text = Vow.next_step(active, mark) + "\nDevamı için kart çekmen gerekebilir."
	else:
		var kept: Dictionary = example.held.mark
		_show_pair(mark, kept)
		second_title.text = "Sonraki el için sakla · " + str(HandEvaluator.HANDS[kept.id].name)
		explanation.text = Vow.link_text(active, mark, kept) + ".\nİlk grubu oyna. Alttaki kartlar elinde kalır."
	if replacing:
		explanation.text += " Önceki izin yerini bu el alır."

func _show_pair(first: Dictionary, second: Dictionary) -> void:
	var first_mask := 0
	var second_mask := 0
	match active:
		Vow.Path.ECHO:
			first_mask = int(first.ranks) & int(second.ranks)
			second_mask = first_mask
		Vow.Path.STAIR:
			first_mask = 1 << first.highest
			second_mask = 1 << second.highest
	first_cards.set_hand(first, first_mask, active == Vow.Path.MIRROR)
	second_cards.set_hand(second, second_mask, active == Vow.Path.MIRROR)

func _show_completed() -> void:
	var vow := state.vow
	example = {}
	first_title.text = "İlk iz · " + str(HandEvaluator.HANDS[vow.anchor.id].name)
	second_title.text = "İkinci iz · " + str(HandEvaluator.HANDS[vow.closing.id].name)
	_show_pair(vow.anchor, vow.closing)
	explanation.text = Vow.link_text(active, vow.anchor, vow.closing)
	route_status.text = "Ahit yerine getirildi. Ödül kasanda."
	apply.disabled = true
	apply.text = "+$%d alındı" % vow.paid
	keys.text = "Esc  Masaya dön"

func _sign() -> void:
	if choose.disabled or not state.choose_vow(active):
		return
	changed.emit()
	hide()

func _release() -> void:
	if release.disabled or not state.choose_vow(Vow.Path.NONE):
		return
	changed.emit()
	hide()

func _apply() -> void:
	if example.is_empty():
		return
	if state.vow.path != active and not state.choose_vow(active):
		return
	var cards: Array[CardData] = []
	cards.assign(example.play.mark.cards)
	hide()
	picked.emit(cards)

func handle_key(key: int) -> void:
	if key in [KEY_ESCAPE, KEY_A]:
		hide()
		return
	if state.vow.paid > 0:
		return
	match key:
		KEY_1, KEY_2, KEY_3:
			_inspect(key - KEY_1 + 1)
		KEY_LEFT, KEY_RIGHT:
			var step := 1 if key == KEY_RIGHT else -1
			_inspect(1 + posmod(active - 1 + step, Vow.PATHS.size()))
		KEY_UP, KEY_DOWN:
			var step := 1 if key == KEY_DOWN else -1
			_filter(posmod(count + step, sizes.size()))
		KEY_Y:
			_sign()
		KEY_ENTER, KEY_KP_ENTER:
			_apply()
