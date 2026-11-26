class_name RoundScreen
extends Control
## Tur ekranı: el, seçim, oynama/atma, cadı paneli ve skor.

signal finished(won: bool)
signal abandoned                    # duraklatma menüsünden koşu bırakıldı
signal rules_requested              # kurallar sayfası istendi (K ya da menü)

var run: RunState
var rs: RoundState
var selected: Array[CardData] = []
var sort_by_family := false
var views: Array[CardView] = []

var seal_marks: Array[Label] = []
var seal_title: Label
var info_label: Label
var title_label: Label
const FrameBudget := preload("res://scripts/core/frame_budget.gd")
var _warm_stage := 0
var _deck_panel: Panel
var _deck_built := 0
var _wanted_analysis := false
var _idle_after := 0
const Pace := preload("res://scripts/core/pace.gd")
const TableFelt := preload("res://scripts/ui/table_felt.gd")
const SealFlight := preload("res://scripts/ui/seal_flight.gd")
const ScoreForecast := preload("res://scripts/ui/score_forecast.gd")
var seal_layer: Node2D
const DangerEdge := preload("res://scripts/ui/danger_edge.gd")
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const RoundBanner := preload("res://scripts/ui/round_banner.gd")
const NightBadge := preload("res://scripts/ui/night_badge.gd")
var danger_edge: DangerEdge          # son el hedefe yetmiyorken kızıl nabız
var score_forecast: ScoreForecast
var score_fill: ColorRect
var witch_icons: Array[Control] = []
var witch_sigils: Array[Control] = []     # cadı panelindeki günah mühürleri
var ante_sigil: Control                    # sol panelde bölümün günahının mührü
const VowBook := preload("res://scripts/ui/vow_book.gd")
const Vow := preload("res://scripts/core/hand_vow.gd")
var vow_book: VowBook
var vow_button: Button
var vow_hint: Label
var preview_scroll: ScrollContainer
var preview_label: Label
var witch_panels: Array[Panel] = []
var witch_labels: Array[Label] = []
var hand_area: Control
var clear_btn: Button
var play_btn: Button
var discard_btn: Button
var sort_btn: Button
var speed_btn: Button
const HandGuide = preload("res://scripts/ui/hand_guide.gd")
const DrawReport := preload("res://scripts/ui/draw_report.gd")
var draw_report: DrawReport
var guide: HandGuide
var guide_btn: Button
var deck_btn: Button
const DeckCell = preload("res://scripts/ui/deck_cell.gd")
const DeckPile = preload("res://scripts/ui/deck_pile.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")
var pause: PauseMenu
var menu_btn: Button
var cursor := -1                    # klavye imleci: elde kaçıncı kartın üstünde (-1: yok)
var _loss_armed := false            # son el hedefe yetmiyor: Oyna'ya bir kez daha basılırsa oynanır
var deck_pile: DeckPile
var deck_overlay: ColorRect
var _deck_counts: Label
var _deck_families: Array[Label] = []
var _deck_remaining := PackedInt32Array()
var _deck_cells: Dictionary[CardData, DeckCell] = {}
var _deck_dirty := true
var overlay: Control
var boss_label: Label
var tempo_label: Label
var _tempo_tip_key := -1            # tempo ipucunun hangi el başı hedef payı için kurulduğu
var _notice := ""          # son tıklamanın kısa uyarısı (örn. seçim sınırı)
var _overlay_done := false
var _overlay_pending := false
var _overlay_opened_ms := 0
var _leave_offset := Vector2.ZERO   # oynanan/atılan kartların çıkış yönü (sıfırsa anında silinir)
var _shake_tween: Tween
var _bar_tween: Tween               # skor çubuğunun dolma animasyonu
var _play_was_enabled := false      # Oyna düğmesi az önce açıldı mı (animasyon için)
# Cadı panelleri için hazır stiller (her yenilemede yeniden üretilmesin)
var _panel_on: Array[StyleBoxFlat] = []
var _panel_off: Array[StyleBoxFlat] = []
var _witch_in_hand: Array = [null, null, null, null]   # panel durumu önbelleği (yalnızca değişince güncellenir)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	rs = RoundState.new(run)
	rs.start()
	rs.sort_hand(sort_by_family)
	_refresh()
	UITheme.tune_buttons(self)
	RoundBanner.attach(self, run)   # bölümün ilk turu ve Patron turu tanıtılır


## Boş alana sağ tık: seçimi temizle.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_clear_selection()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode == KEY_F11:
		return
	if vow_book != null and vow_book.visible:
		vow_book.handle_key(key.keycode)
	elif guide != null and guide.visible:
		guide.handle_key(key.keycode)
	else:
		return
	get_viewport().set_input_as_handled()


## Klavye kısayolları: 1-9,0 ya da ←→↑↓ kart seç / Boşluk, Enter oyna / D at / S sırala /
## Esc temizle (seçim yoksa duraklat) / K kurallar.
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var key: int = k.keycode
	if key == KEY_F11 and not (pause != null and pause.visible):
		return   # tam ekran tuşu deste dökümü ve atma hesabı açıkken de çalışsın (Main karşılar)
	if pause != null and pause.visible:
		pause.handle_key(key)
		get_viewport().set_input_as_handled()
		return
	if draw_report != null and draw_report.visible:
		if key in [KEY_ESCAPE, KEY_O]:
			draw_report.hide()
		get_viewport().set_input_as_handled()
		return
	if deck_overlay != null and deck_overlay.visible:
		if key == KEY_O:
			_open_draw_report()
		elif key == KEY_ESCAPE or key == KEY_B:
			_close_deck()
		get_viewport().set_input_as_handled()
		return
	if overlay != null:
		if UITheme.is_confirm_key(key):
			# tuşa art arda basışla sonuç paneli okunmadan geçilmesin
			if UITheme.input_settled(_overlay_opened_ms):
				_confirm_overlay()
			get_viewport().set_input_as_handled()
		return
	if rs.finished:
		return
	var handled := true
	if key >= KEY_1 and key <= KEY_9:
		_toggle_index(key - KEY_1)
	elif key == KEY_0:
		_toggle_index(9)
	elif UITheme.is_confirm_key(key):
		if not play_btn.disabled:
			_on_play()
		else:
			_deny(play_btn, "Önce oynayacağın kartları seç.")
	elif key == KEY_D:
		if not discard_btn.disabled:
			_on_discard()
		else:
			_deny(discard_btn, "Önce atacağın kartları seç.")
	elif key == KEY_S:
		_on_sort()
	elif key == KEY_O:
		_open_draw_report()
	elif key == KEY_A:
		_open_vow()
	elif key == KEY_H:
		_open_guide()
	elif key == KEY_B:
		_open_deck()
	elif key == KEY_F:
		_cycle_speed()
	elif key == KEY_K:
		rules_requested.emit()
	elif key == KEY_LEFT:
		_move_cursor(-1)
	elif key == KEY_RIGHT:
		_move_cursor(1)
	elif key == KEY_HOME or key == KEY_END:
		_move_cursor(0, 0 if key == KEY_HOME else views.size() - 1)
	elif key == KEY_UP or key == KEY_DOWN:
		_cursor_pick(key == KEY_UP)
	elif key == KEY_ESCAPE and selected.is_empty():
		_open_pause()
	elif key == KEY_ESCAPE or key == KEY_BACKSPACE:
		_clear_selection()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	add_child(UITheme.backdrop())

	var left := _panel(Rect2(4, 4, 140, 218))
	UITheme.dress(left, UITheme.BORDER.lightened(0.3))
	title_label = _label(left, Rect2(6, 5, 106, 36))
	title_label.add_theme_color_override("font_color", UITheme.GOLD)
	ante_sigil = SinSigil.icon(run.boss_sin(), 20.0)
	ante_sigil.position = Vector2(114, 8)
	ante_sigil.mouse_filter = Control.MOUSE_FILTER_STOP
	ante_sigil.tooltip_text = "%s Bölümü" % Defs.SIN_NAMES[run.boss_sin()]
	if run.is_boss():
		ante_sigil.tooltip_text += "\n" + run.boss_text()
	left.add_child(ante_sigil)
	left.add_child(UITheme.rule(Rect2(6, 43, 128, 1)))
	info_label = _label(left, Rect2(6, 45, 128, 92))
	info_label.add_theme_font_size_override("font_size", 9)
	info_label.add_theme_constant_override("line_spacing", 1)
	if run.night > 0:
		left.add_child(_night_badge())
	_build_seal_tracker(left)
	tempo_label = _label(left, Rect2(6, 160, 128, 12))
	tempo_label.add_theme_font_size_override("font_size", 8)
	tempo_label.mouse_filter = Control.MOUSE_FILTER_STOP
	deck_btn = _button("", Rect2(10, 178, 62, 24), _open_deck)
	guide_btn = _button("Rehber (H)", Rect2(74, 178, 64, 24), _open_guide)
	guide_btn.add_theme_font_size_override("font_size", 9)
	guide_btn.size = Vector2(64, 24)
	deck_btn.add_theme_font_size_override("font_size", 9)
	guide_btn.tooltip_text = "El türlerini ve elindeki oynanabilir örnekleri incele."
	# skor çubuğu: hedefe ne kadar yaklaşıldığını gösterir
	var bar_back := Panel.new()
	bar_back.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.03, 0.09, 0.8), UITheme.BORDER, 1))
	bar_back.position = Vector2(6, 204)
	bar_back.size = Vector2(128, 8)
	bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(bar_back)
	score_fill = ColorRect.new()
	score_fill.color = UITheme.GOLD
	score_fill.position = Vector2(7, 205)
	score_fill.size = Vector2(0, 6)
	score_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(score_fill)
	# çubuğa kalınlık: üstte ışık, altta gölge çizgisi (dolgunun genişliğiyle birlikte büyür)
	for edge in 2:
		var bevel := ColorRect.new()
		bevel.color = Color(1, 1, 1, 0.38) if edge == 0 else Color(0, 0, 0, 0.28)
		bevel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if edge == 0 else Control.PRESET_BOTTOM_WIDE)
		if edge == 0:
			bevel.offset_bottom = 1.0
		else:
			bevel.offset_top = -1.0
		bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		score_fill.add_child(bevel)
	# çubuğun önünde: çeyrek işaretleri ve dolgunun ucunda parlayan ince ışık
	for quarter in range(1, 4):
		var tick := ColorRect.new()
		tick.color = Color(1, 1, 1, 0.16)
		tick.position = Vector2(7 + roundi(126.0 * quarter / 4.0), 205)
		tick.size = Vector2(1, 6)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left.add_child(tick)
	var tip := ColorRect.new()
	tip.color = Color(1.0, 0.95, 0.70, 0.85)
	tip.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	tip.offset_left = -1.0
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_fill.clip_contents = true   # dolgu boşken uçtaki ışık da görünmesin
	score_fill.add_child(tip)
	score_forecast = ScoreForecast.new()
	score_forecast.position = score_fill.position
	score_forecast.size = Vector2(126, 6)
	left.add_child(score_forecast)

	var center := _panel(Rect2(150, 4, 486, 104))
	center.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD.darkened(0.45)))
	UITheme.dress(center)
	preview_scroll = ScrollContainer.new()
	preview_scroll.position = Vector2(6, 4)
	preview_scroll.size = Vector2(410, 68)
	preview_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(preview_scroll)
	preview_label = _label(preview_scroll, Rect2())
	preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(UITheme.rule(Rect2(6, 74, 408, 1)))
	vow_button = Button.new()
	vow_button.position = Vector2(6, 77)
	vow_button.size = Vector2(87, 23)
	vow_button.pressed.connect(_open_vow)
	center.add_child(vow_button)
	vow_hint = _label(center, Rect2(99, 76, 314, 26))
	vow_hint.add_theme_font_size_override("font_size", 9)
	vow_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vow_hint.mouse_filter = Control.MOUSE_FILTER_PASS
	deck_pile = DeckPile.new()
	deck_pile.position = Vector2(486 - 66, 8)
	deck_pile.pressed.connect(_open_deck)
	center.add_child(deck_pile)

	for i in 4:
		var p := _panel(Rect2(150 + i * 123, 112, 117, 110))
		var fc: Color = Defs.FAMILY_COLORS[i]
		_panel_on.append(UITheme.box(UITheme.PANEL.lerp(fc, 0.16), fc, 3))
		_panel_off.append(UITheme.box(UITheme.PANEL, fc.darkened(0.4)))
		p.add_theme_stylebox_override("panel", _panel_off[i])
		UITheme.dress(p, fc)
		p.add_child(UITheme.witch_portrait(i, Vector2(117 - 35, 110 - 33), 0.3))
		# üstte aile rengi şerit, köşede aile sembolü
		var bar := ColorRect.new()
		bar.color = fc
		bar.position = Vector2(3, 3)
		bar.size = Vector2(111, 2)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(bar)
		var l := _label(p, Rect2(5, 9, 107, 97))
		l.add_theme_font_size_override("font_size", 9)
		l.add_theme_constant_override("line_spacing", 1)   # [ELDE] satırı dahil yedi satır panele sığsın
		var icon := UITheme.glyph_icon(PixelArt.FAMILY_KEYS[i], 2, fc)
		icon.position = Vector2(117 - 6 - icon.size.x, 8)
		p.add_child(icon)
		witch_icons.append(icon)
		var seal := SinSigil.icon(SinSigil.of_witch(run.get_witch(i)), 14.0)
		seal.position = Vector2(icon.position.x - 18.0, 8)
		p.add_child(seal)
		witch_sigils.append(seal)
		witch_panels.append(p)
		witch_labels.append(l)

	# el masası: üstte pirinç çivili ahşap korkuluk, altında dokuma keçe (bkz. table_felt.gd)
	add_child(TableFelt.build(Rect2(0, 226, 640, 134)))
	# kartların altında titreşen sıcak mum ışığı havuzu: masaya derinlik verir
	add_child(UITheme.CandleGlow.create(Rect2(20, 236, 600, 100)))

	hand_area = Control.new()
	hand_area.position = Vector2(0, 226)
	hand_area.size = Vector2(640, 92)
	hand_area.mouse_filter = Control.MOUSE_FILTER_IGNORE   # boş masaya sağ tık seçimi temizler
	add_child(hand_area)

	clear_btn = _button("Temizle", Rect2(4, 324, 82, 28), _clear_selection)
	menu_btn = _button("Menü", Rect2(90, 324, 54, 28), _open_pause)
	menu_btn.tooltip_text = "Duraklat (Esc): kurallar, hız, tam ekran ve koşuyu bırakma."
	play_btn = _button("Oyna (Boşluk)", Rect2(150, 324, 100, 28), _on_play)
	discard_btn = _button("At (D)", Rect2(256, 324, 100, 28), _on_discard)
	sort_btn = _button("Sırala: Değer (S)", Rect2(362, 324, 108, 28), _on_sort)
	speed_btn = _button(Pace.speed_text(), Rect2(580, 324, 56, 28), _cycle_speed)
	speed_btn.add_theme_font_size_override("font_size", 9)
	speed_btn.tooltip_text = "Animasyon hızını değiştir: x1, x1.5, x2, x3 (F). Puan hesabı etkilenmez."
	boss_label = _label(self, Rect2(476, 324, 100, 28))
	boss_label.add_theme_font_size_override("font_size", 8)
	boss_label.add_theme_color_override("font_color", UITheme.BAD)
	boss_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_layer = Node2D.new()
	add_child(seal_layer)
	danger_edge = DangerEdge.new()
	add_child(danger_edge)
	UITheme.style_button(play_btn, Color(0.14, 0.27, 0.19), UITheme.GOOD.darkened(0.25))
	UITheme.style_button(discard_btn, Color(0.29, 0.13, 0.17), UITheme.BAD.darkened(0.25))


## Sonsuz Gece rozeti: info satırlarının sağında, geceyi madalyonla ve numarasıyla gösterir.
func _night_badge() -> TextureRect:
	var badge := TextureRect.new()
	# boyut verilmeden önce doku atanırsa en küçük boyut dokunun kendisi (64x64) olur ve rozet iki kat büyür
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_SCALE
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge.position = Vector2(100, 49)
	badge.size = NightBadge.LOGICAL
	badge.texture = NightBadge.texture(run.night)
	badge.mouse_filter = Control.MOUSE_FILTER_STOP
	badge.tooltip_text = "Sonsuz Gece %d\nHer bölümde hedefler %%%d büyür; ödüle her gece +$1 eklenir." % [
		run.night, roundi((Defs.ENDLESS_GROWTH - 1.0) * 100.0)]
	return badge


func _build_seal_tracker(parent: Control) -> void:
	seal_title = _label(parent, Rect2(6, 137, 128, 12))
	seal_title.add_theme_font_size_override("font_size", 9)
	seal_title.mouse_filter = Control.MOUSE_FILTER_STOP
	seal_title.tooltip_text = "Tur içinde dört ailenin her birinden bir kart oyna ve bir kez +1 atma hakkı kazan."
	for family in Defs.FAMILY_NAMES.size():
		var mark := _label(parent, Rect2(6 + family * 32, 147, 32, 12))
		mark.add_theme_font_size_override("font_size", 8)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.mouse_filter = Control.MOUSE_FILTER_STOP
		seal_marks.append(mark)


## `play_err` verilirse (seçim değişince zaten hesaplanmıştır) oynama kontrolü yinelenmez.
func _update_seals(play_err: Variant = null) -> void:
	var incoming: Array[int] = []
	if not selected.is_empty():
		if play_err == null:
			play_err = rs.analyze(selected)["play_error"]
		if play_err == "":
			incoming = rs.new_seals(selected)
	var count := rs.sealed_families.size()
	if count == seal_marks.size():
		seal_title.text = "Mühür ödülü alındı"
	else:
		seal_title.text = "Mühür %d/%d · Ödül +1 atma" % [count, seal_marks.size()]
	for family in seal_marks.size():
		var mark := seal_marks[family]
		var name_text: String = Defs.FAMILY_NAMES[family]
		var color: Color = Defs.FAMILY_COLORS[family]
		if rs.sealed_families.has(family):
			mark.text = "✓" + name_text.left(2)
			mark.modulate = color.lightened(0.4)
			mark.tooltip_text = name_text + " mührü alındı."
		elif incoming.has(family):
			mark.text = "+" + name_text.left(2)
			mark.modulate = UITheme.GOLD
			mark.tooltip_text = "Bu eli oynarsan " + name_text + " mührünü alırsın."
		else:
			mark.text = name_text.left(2)
			mark.modulate = Color.LIGHT_GRAY
			mark.tooltip_text = name_text + " mührü için bu aileden bir kart oyna."


func _panel(r: Rect2) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	add_child(p)
	return p


func _label(parent: Control, r: Rect2) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _button(text: String, r: Rect2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.pressed.connect(cb)
	add_child(b)
	return b


# --- Yenileme ---

func _refresh(deck_changed := true) -> void:
	_schedule_idle()
	if deck_changed:
		_deck_dirty = true
	selected = selected.filter(func(c): return c in rs.hand)
	_notice = ""
	_loss_armed = false
	_rebuild_hand()
	_update_labels()
	_update_buttons()
	if rs.finished and overlay == null and not _overlay_pending:
		# son elin etkisi görülsün diye sonuç paneli kısa bir gecikmeyle açılır
		_overlay_pending = true
		get_tree().create_timer(0.6).timeout.connect(_show_overlay)


func _rebuild_hand() -> void:
	# Elde kalan kartların görünümü yeniden kullanılır (yeniden çizim / yeniden kurulum yok),
	# yalnızca çıkanlar uçup solar, yeni çekilenler için görünüm üretilir.
	var kept := {}
	for v in views:
		if v.card in rs.hand:
			kept[v.card] = v
		elif _leave_offset != Vector2.ZERO and v.is_inside_tree():
			_spark_burst(hand_area.position + v.position + CardView.SIZE / 2.0, Defs.FAMILY_COLORS[v.card.family])
			v.fly_off(_leave_offset)
		else:
			v.queue_free()
	views.clear()
	_leave_offset = Vector2.ZERO
	var n := rs.hand.size()
	cursor = mini(cursor, n - 1)
	var step := minf(CardView.SIZE.x + 4.0, (632.0 - CardView.SIZE.x) / maxf(1.0, n - 1.0))
	var total_w := step * (n - 1) + CardView.SIZE.x
	var x0 := (640.0 - total_w) / 2.0
	var fresh := 0
	var dealt_sound := false
	# çok kart birden dağıtılınca toplam gecikme sınırlı kalır (8 kartta bile en geç 0.25 sn)
	var stagger := minf(0.05, 0.25 / maxf(1.0, float(n - kept.size())))
	for i in n:
		var c: CardData = rs.hand[i]
		var tx := x0 + i * step
		var v: CardView = kept.get(c)
		if v != null:
			v.set_hotkey_index(i)
			v.set_selected(c in selected)
			v.set_cursor(i == cursor)
			v.slide_x(tx)
		else:
			v = CardView.new()
			hand_area.add_child(v)
			v.setup(c, run.card_points(c))
			v.set_hotkey_index(i)
			v.rest_y = 12
			v.position = Vector2(tx, 12)
			v.clicked.connect(_on_card_clicked)
			v.secondary_clicked.connect(func(_v): _clear_selection())
			v.set_selected(c in selected)
			v.set_cursor(i == cursor)
			v.deal_in(deck_pile.global_position - hand_area.global_position + Vector2(2, 1), 0.1 + fresh * stagger)
			fresh += 1
			if not dealt_sound and is_inside_tree():
				dealt_sound = true
				get_tree().create_timer(0.1).timeout.connect(Sfx.play.bind("deal"))   # kartlar destede ayrıldığı an
		views.append(v)


## Birkaç küçük renkli kıvılcım saçar (kart çıkarken).
func _spark_burst(origin: Vector2, color: Color, count := 5) -> void:
	UITheme.spark_burst(self, origin, color, count)


## Seçili kartların ekrandaki orta noktası (şok dalgasının doğduğu yer).
func _play_center() -> Vector2:
	var sum := Vector2.ZERO
	var count := 0
	for v in views:
		if v.card in selected:
			sum += hand_area.position + v.position + CardView.SIZE / 2.0
			count += 1
	return sum / count if count > 0 else Vector2(320, 270)


## Seçili kartlarda en çok bulunan ailenin rengi (cadılar altın sayılır).
func _dominant_color() -> Color:
	var tally := {}
	for c in selected:
		if not c.is_witch():
			tally[c.family] = int(tally.get(c.family, 0)) + 1
	var best := -1
	for family: int in tally:
		if best < 0 or tally[family] > tally[best]:
			best = family
	return UITheme.GOLD if best < 0 else Defs.FAMILY_COLORS[best]


## Ekranın ortasında yükselip kaybolan puan yazısı.
func _score_popup(text: String, color: Color, y := 190.0, font_size := 18) -> void:
	var l := Label.new()
	l.text = text
	l.position = Vector2(150, y)
	l.size = Vector2(486, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	# koyu kontur ve renkli gölge: yazı arka plandan kopar, hafif ışıyor gibi görünür
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.14))
	l.add_theme_color_override("font_shadow_color", Color(color.darkened(0.5), 0.8))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.pivot_offset = Vector2(243, 12)
	l.scale = Vector2(0.6, 0.6)
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.set_parallel(true)
	t.tween_property(l, "position:y", y - 40.0, 0.9).set_delay(0.14)
	t.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.7)
	t.chain().tween_callback(l.queue_free)


## Küçük ekran sarsıntısı (güçlü eller için).
func _shake(strength: float) -> void:
	if not Pace.allows_shake():
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	position = Vector2.ZERO
	_shake_tween = create_tween()
	for i in 4:
		var f := 1.0 - i * 0.25
		var off := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * strength * f
		_shake_tween.tween_property(self, "position", off, 0.035)
	_shake_tween.tween_property(self, "position", Vector2.ZERO, 0.035)


func _update_labels() -> void:
	boss_label.text = run.boss_text()
	boss_label.mouse_filter = Control.MOUSE_FILTER_STOP if run.is_boss() else Control.MOUSE_FILTER_IGNORE
	boss_label.tooltip_text = "%s Patronu: bu tur boyunca yukarıdaki kural geçerlidir." % Defs.SIN_NAMES[run.boss_sin()] if run.is_boss() else ""
	title_label.text = run.round_title(false)
	if run.tier > 0:
		title_label.text += " · Derece %d" % run.tier
	var usable := rs.usable_hands()
	var hands_text := str(usable)
	if usable < rs.hands_left:
		hands_text += " (%d kilitli)" % (rs.hands_left - usable)
	info_label.text = "Hedef: %d\nSkor: %d\nEl: %s\nAtma: %d\nPara: $%d\nEl boyutu: %d" % [
		rs.target, rs.score, hands_text, rs.discards_left,
		run.money, rs.hand_limit()]
	deck_btn.text = "Deste (B)"
	deck_btn.tooltip_text = "Çekilebilecek %d kartı incele." % rs.deck.draw_pile.size()
	guide_btn.disabled = rs.finished
	deck_btn.disabled = rs.finished
	var ratio := clampf(float(rs.score) / maxf(1.0, float(rs.target)), 0.0, 1.0)
	var fill_w := floorf(126.0 * ratio)
	if _bar_tween != null and _bar_tween.is_valid():
		_bar_tween.kill()
	if is_inside_tree() and fill_w > score_fill.size.x:
		# skor çubuğu yeni değerine akarak dolar ve kısa süre parlar
		_bar_tween = create_tween()
		_bar_tween.tween_property(score_fill, "size:x", fill_w, 0.45) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		UITheme.pulse(score_fill)
	else:
		score_fill.size.x = fill_w
	score_fill.color = UITheme.GOOD if rs.score >= rs.target else UITheme.GOLD

	danger_edge.active = not rs.finished and rs.hands_left <= 1 and rs.score < rs.target
	deck_pile.set_counts(rs.deck.draw_pile.size(), run.cards.size())
	_update_seals()
	_update_tempo()
	preview_label.text = _preview_text()

	for fam in 4:
		var w := run.get_witch(fam)
		witch_labels[fam].text = UITheme.witch_summary(w) + ("\n[ELDE]" if w in rs.hand else "")
		SinSigil.set_icon(witch_sigils[fam], SinSigil.of_witch(w))
		var in_hand := w in rs.hand
		if _witch_in_hand[fam] != in_hand:
			_witch_in_hand[fam] = in_hand
			witch_labels[fam].modulate = Color.WHITE if in_hand else Color(1, 1, 1, 0.55)
			witch_icons[fam].modulate = Color.WHITE if in_hand else Color(1, 1, 1, 0.45)
			witch_sigils[fam].modulate = Color.WHITE if in_hand else Color(1, 1, 1, 0.6)
			SinSigil.set_glow(witch_sigils[fam], in_hand)
			witch_panels[fam].add_theme_stylebox_override("panel", _panel_on[fam] if in_hand else _panel_off[fam])
			if in_hand:
				# cadı ele gelince paneli aile renginde bir kez parlar
				UITheme.pulse(witch_panels[fam])
				UITheme.pop(witch_icons[fam], 1.5)
				UITheme.shockwave(self, witch_panels[fam].position + witch_panels[fam].size / 2.0, Defs.FAMILY_COLORS[fam], 0.6)


## Sol paneldeki tempo göstergesi: seri basamakları ve el başı hedef payı.
func _update_tempo() -> void:
	var step := mini(rs.streak, Defs.TEMPO_MAX)
	tempo_label.text = "Seri %d/%d · el başı %d+" % [step, Defs.TEMPO_MAX, rs.pace()]
	tempo_label.modulate = UITheme.GOLD if rs.streak > 0 else UITheme.DIM
	if _tempo_tip_key == rs.pace():
		return   # ipucu yalnızca el başı hedef payı değişince (yeni tur) yeniden kurulur
	_tempo_tip_key = rs.pace()
	tempo_label.tooltip_text = ("Tempo: bir el en az %d puan getirirse seri uzar, yoksa sıfırlanır.\n" +
		"Seri, sonraki ele basamak başı +%s çarpan verir (en fazla +%s).\n" +
		"Tur kazanılırken seri %d ise $1, %d ise $2 ödül.") % [rs.pace(), Defs.fmt(Defs.TEMPO_STEP),
		Defs.fmt(Scoring.tempo_mult(Defs.TEMPO_MAX)), Defs.TEMPO_PAYOUT_MIN, Defs.TEMPO_MAX]


func _preview_text(err: Variant = null, derr: Variant = null) -> String:
	var text := ""
	var projected_points := 0
	var vow_step := {}
	if selected.is_empty():
		text = "Kart seç: en fazla %d oyna, %d at. Atma hakkı: %d, bir atma %d hak harcar." % [
			Defs.PLAY_LIMIT, Defs.DISCARD_LIMIT, rs.discards_left, rs.discard_cost()]
		text += "\nİpucu: Lethe oynarsan cadıların puan bedelleri o el için askıya alınır."
		text += "\nTempo: el başı %d puan tutturan eller seri kurar, seri sonraki ele çarpan verir." % rs.pace()
		text += "\nKısayol: rakam (1-9, 0) ya da ←→ imleç + ↑ seç / ↓ bırak, Boşluk oyna, D at, S sırala, K kurallar, Esc temizle/duraklat."
	else:
		if err == null:
			err = rs.analyze(selected)["play_error"]
		if err == "":
			var r: Dictionary = rs.analyze(selected)["preview"]
			projected_points = r["total"]
			vow_step = r["vow"]
			var tier := "" if r["mastery"] == 0 else " (Ustalık Sv.%d)" % r["mastery"]
			text = "%s%s: %d x %s = %d" % [r["hand_name"], tier, r["base"], Defs.fmt(r["mult"]), r["total"]]
			text += "\n" + _target_forecast(r["total"]) + _tempo_forecast(r["total"])
			for n in r["notes"]:
				text += "\n  " + n
		else:
			text = err
		# oynanamıyorsa ama atılabiliyorsa oyuncuya söyle (At düğmesi neden açık?)
		if derr == null:
			derr = rs.analyze(selected)["discard_error"]
		if err != "" and derr == "":
			text += "\nİstersen At (D) ile değiştirebilirsin."
		elif derr != "" and not rs.finished:
			text += "\nAt: " + derr
	if _notice != "":
		text += "\n" + _notice
	if not rs.last_result.is_empty():
		var l := rs.last_result
		text += "\nSon el: %s %d x %s = %d" % [l["hand_name"], l["base"], Defs.fmt(l["mult"]), l["total"]]
	_refresh_vow(vow_step, projected_points)
	preview_scroll.scroll_vertical = 0
	score_forecast.preview(rs.score, projected_points, rs.target)
	return text


func _refresh_vow(step: Dictionary, points: int) -> void:
	var vow := rs.vow
	var skipped := vow.path == Vow.Path.NONE and rs.hands_played > 0
	vow_button.disabled = rs.finished or skipped
	vow_button.text = "Ahit (A)" if vow.path == Vow.Path.NONE else Vow.TITLES[vow.path] + " (A)"
	vow_button.tooltip_text = "Art arda iki eli bağlayarak para kazan. Defteri aç (A)."
	vow_hint.modulate = UITheme.GOLD
	if skipped:
		vow_hint.text = "Bu tur ahit alınmadı."
		vow_hint.modulate = UITheme.DIM.lightened(0.25)
	elif vow.path == Vow.Path.NONE:
		vow_hint.text = "İlk elden önce bir ahit seçebilirsin."
	elif vow.paid > 0:
		vow_hint.text = "%s tamam · +$%d" % [Vow.TITLES[vow.path], vow.paid]
		vow_hint.modulate = UITheme.GOOD
	elif not step.is_empty():
		vow_hint.text = vow.forecast(step, rs.hands_left == 1 or rs.score + points >= rs.target)
	elif vow.anchor.is_empty():
		vow_hint.text = Vow.RULES[vow.path]
	else:
		vow_hint.text = Vow.next_step(vow.path, vow.anchor)
	vow_hint.tooltip_text = vow_hint.text


func _open_vow() -> void:
	if vow_button.disabled:
		return
	if vow_book == null:
		vow_book = VowBook.new()
		add_child(vow_book)
		vow_book.changed.connect(_sync_selection)
		vow_book.picked.connect(_choose_example)
	_wanted_analysis = true
	vow_book.open(rs)


func _target_forecast(points: int) -> String:
	var projected := rs.score + points
	var remaining := rs.target - projected
	if remaining <= 0:
		return "Hedef tamamlanır · %d / %d" % [projected, rs.target]
	var text := "Hedefe %d kalır · %d / %d" % [remaining, projected, rs.target]
	var per_hand := rs.required_after(points)
	if per_hand > 0:
		text += " · sonraki ellerde %d+" % per_hand
	if rs.is_losing_play(points):
		text += " · SON EL: yetmezse tur biter"
	return text


## Hedef satırının sonuna eklenen kısa tempo bilgisi.
func _tempo_forecast(points: int) -> String:
	match rs.tempo_outcome(points):
		"continue":
			return " · Seri %d" % (rs.streak + 1)
		"break":
			return " · Seri bozulur (%d gerek)" % rs.pace()
	return " · Seri için %d gerek" % rs.pace()


func _discard_hint(error: String) -> String:
	if not error.is_empty():
		return error
	var remaining := rs.discards_left - rs.discard_cost()
	var held := rs.held_excluding(selected)
	var capacity := rs.capacity_for(held)
	var vacancies := maxi(0, capacity - held.size())
	var hint := "%d kart atılır · %d atma hakkı kalır." % [selected.size(), remaining]
	var vow_warning := rs.vow.discard_hint(rs.hand, selected)
	if not vow_warning.is_empty():
		hint += "\n" + vow_warning
	if rs.deck.draw_pile.is_empty():
		return hint + "\nDestede çekilecek kart kalmadı."
	if vacancies > 0:
		return hint + "\nÇekiş olasılıkları için O tuşuna bas."
	return hint


func _update_buttons(play_err: Variant = null, discard_err: Variant = null) -> void:
	if play_err == null:
		play_err = rs.analyze(selected)["play_error"]
	if discard_err == null:
		discard_err = rs.analyze(selected)["discard_error"]
	clear_btn.disabled = rs.finished or selected.is_empty()
	clear_btn.text = "Temizle" if selected.is_empty() else "Temizle (%d)" % selected.size()
	play_btn.disabled = rs.finished or play_err != ""
	play_btn.text = "Yine de oyna" if _loss_armed else "Oyna (Boşluk)"
	discard_btn.disabled = rs.finished or discard_err != ""
	discard_btn.tooltip_text = _discard_hint(discard_err)
	var can_play := not play_btn.disabled
	if can_play and not _play_was_enabled:
		UITheme.pop(play_btn, 1.08)   # oynanabilir bir seçim olunca düğme "uyanır"
	_play_was_enabled = can_play
	sort_btn.text = "Sırala: Aile (S)" if sort_by_family else "Sırala: Değer (S)"


# --- Girdi ---

func _on_card_clicked(v: CardView) -> void:
	_follow_cursor(views.find(v))
	_toggle_card(v.card)


func _toggle_index(i: int) -> void:
	if i >= 0 and i < views.size():
		_follow_cursor(i)
		_toggle_card(views[i].card)


## Klavye imleci açıksa fare ya da rakamla seçilen karta geçer (imleç kaldığı yerde unutulmasın).
func _follow_cursor(index: int) -> void:
	if cursor >= 0 and index >= 0:
		cursor = index
		_apply_cursor()


func _toggle_card(c: CardData) -> void:
	if rs.finished:
		return
	_notice = ""
	if c in selected:
		selected.erase(c)
		Sfx.play("deselect")
	elif selected.size() < Defs.DISCARD_LIMIT:
		selected.append(c)
		Sfx.play("select", 1.0 + 0.04 * selected.size())   # seçilen kart arttıkça perde hafifçe yükselir
	else:
		_notice = "En fazla %d kart seçilebilir." % Defs.DISCARD_LIMIT
		Sfx.play("deny")
	_sync_selection()


func _clear_selection() -> void:
	if rs.finished or selected.is_empty():
		return
	selected.clear()
	_notice = ""
	_sync_selection()


## Klavyeyle reddedilen eylem (örn. kart seçmeden Boşluk): düğme titrer; seçim boşsa nedeni yazılır.
## Seçim doluysa önizleme zaten sebebi gösterir, tekrar yazılmaz.
func _deny(button: Button, empty_hint: String) -> void:
	UITheme.wiggle(button)
	Sfx.play("deny")
	if selected.is_empty():
		_notice = empty_hint
		preview_label.text = _preview_text()


## Klavye imlecini kaydırır (`step`) ya da `to` verilirse doğrudan oraya koyar. İlk basışta
## imleç soldan (ya da ←'de sağdan) başlar; uçlarda başa sarar.
func _move_cursor(step: int, to := -1) -> void:
	var n := views.size()
	if n == 0:
		return
	if to >= 0:
		cursor = clampi(to, 0, n - 1)
	elif cursor < 0:
		cursor = 0 if step > 0 else n - 1
	else:
		cursor = posmod(cursor + step, n)
	_apply_cursor()


## ↑ imlecin altındaki kartı seçer, ↓ bırakır (kart da aynı yönde kalkar / iner).
func _cursor_pick(select: bool) -> void:
	if cursor < 0:
		_move_cursor(1)
	if cursor < 0 or cursor >= views.size():
		return
	var card := views[cursor].card
	if (card in selected) != select:
		_toggle_card(card)


func _apply_cursor() -> void:
	for i in views.size():
		views[i].set_cursor(i == cursor)


func _open_pause() -> void:
	if rs.finished or overlay != null:
		return
	if pause == null:
		pause = PauseMenu.new()
		pause.hide()
		add_child(pause)
		pause.resumed.connect(_close_pause)
		pause.rules_requested.connect(rules_requested.emit)
		pause.speed_changed.connect(func(): speed_btn.text = Pace.speed_text())
		pause.abandoned.connect(abandoned.emit)
	pause.open(run)


func _close_pause() -> void:
	pause.hide()


## Seçim değişince kartları, önizlemeyi ve düğmeleri günceller.
func _sync_selection() -> void:
	FrameBudget.interaction()
	_loss_armed = false
	for view in views:
		view.set_selected(view.card in selected)
	# hatalar bir kez hesaplanıp hem metne hem düğmelere verilir
	var report := rs.analyze(selected)
	var err: String = report["play_error"]
	var derr: String = report["discard_error"]
	_update_seals(err)
	preview_label.text = _preview_text(err, derr)
	_update_buttons(err, derr)


func _on_play() -> void:
	var plan: Dictionary = rs.analyze(selected)["preview"]
	if not _loss_armed and rs.hands_left == 1 and not plan.is_empty() and rs.is_losing_play(plan["total"]):
		# son el hedefe yetmiyor: yanlışlıkla tur kaybedilmesin, ikinci basış oynar
		_loss_armed = true
		_notice = "Bu el hedefe yetmiyor ve son elin. Yine de oynamak için tekrar bas."
		preview_label.text = _preview_text()
		_update_buttons()
		UITheme.wiggle(play_btn)
		Sfx.play("deny")
		return
	_loss_armed = false
	var res := rs.play(selected)
	if res.has("total"):
		_send_new_seals(res["new_seals"])
		score_forecast.deposit(rs.score, rs.target)
		_leave_offset = Vector2(0, -60)
		var popup := "+%d" % res["total"]
		var oath_reward := int(res["vow"].get("reward", 0))
		if oath_reward > 0:
			popup += " · Ahit +$%d" % oath_reward
		if res["seal_reward"]:
			popup += " · +1 atma"
		_score_popup(popup, UITheme.GOLD)
		_announce_progress(res)
		_flash_witch_seals(res["notes"])
		var big := float(res["total"]) / maxf(1.0, float(rs.target))
		Sfx.play("play_big" if big >= 0.2 else "play", Sfx.streak_pitch(int(res["streak"]) if res["on_pace"] else 0))
		if res["mastery_up"] and is_inside_tree():
			get_tree().create_timer(0.3).timeout.connect(Sfx.play.bind("mastery"))
		UITheme.shockwave(self, _play_center(), _dominant_color(), clampf(0.5 + big * 3.0, 0.5, 1.6))
		if big >= 0.2:
			_shake(clampf(big * 6.0, 1.0, 3.0))
			UITheme.flash(self, UITheme.GOLD.lightened(0.3), clampf(big * 0.5, 0.08, 0.22))
	selected.clear()
	# yeni çekilen kartlar sona eklenir; seçili sıralamayı koru
	rs.sort_hand(sort_by_family)
	_refresh()


## Puana katkı yapan günahlı cadıların paneldeki mührü vuruşla büyür ve kendi renginde kıvılcım saçar:
## oyuncu hangi cadının ne kattığını yalnızca yazıdan değil, panelden de görür.
func _flash_witch_seals(notes: Array) -> void:
	var witches: Array = []
	for fam in 4:
		witches.append(run.get_witch(fam))
	for fam in SinSigil.fired_families(witches, notes):
		var w: CardData = witches[fam]
		var seal := witch_sigils[fam]
		UITheme.pop(seal, 1.8)
		var center := witch_panels[fam].position + seal.position + seal.size / 2.0
		UITheme.spark_burst(self, center, Defs.SIN_COLORS[w.sin], 6, 1.2)


## Ustalık seviyesi atlaması ve tempo serisi için ikinci, daha küçük bir yazı.
func _announce_progress(res: Dictionary) -> void:
	var parts: Array[String] = []
	var tint: Color = UITheme.GOOD
	if res["mastery_up"]:
		parts.append("Ustalık: %s Sv.%d!" % [res["hand_name"], run.mastery_level(res["hand_id"])])
		tint = UITheme.GOLD.lightened(0.25)
		UITheme.spark_burst(self, Vector2(395, 170), UITheme.GOLD, 10, 1.8)
		UITheme.shockwave(self, Vector2(395, 170), UITheme.GOLD, 1.2)
	if res["on_pace"]:
		parts.append("Seri %d" % res["streak"])
	elif res["streak_before"] > 0:
		parts.append("Seri bozuldu")
		Sfx.play("streak_break")
		if not res["mastery_up"]:
			tint = UITheme.DIM
	if not parts.is_empty():
		_score_popup("  ·  ".join(parts), tint, 214.0, 12)
	if res["on_pace"]:
		UITheme.pop(tempo_label, 1.25)


func _send_new_seals(families: Array) -> void:
	if not families.is_empty():
		Sfx.play("seal")   # yeni mühür kazanıldı: işaretleyiciye uçarken tek bir tiz çın
	var sent := 0
	for family: int in families:
		var mark := seal_marks[family]
		var finish := get_global_transform().affine_inverse() * mark.get_global_rect().get_center()
		for view in views:
			if view.card.family != family or view.card not in selected:
				continue
			var origin := get_global_transform().affine_inverse() * view.get_global_rect().get_center()
			var flight := SealFlight.new()
			flight.launch(family, origin, finish, sent * 0.045, PixelArt._glyph_texture(PixelArt.FAMILY_KEYS[family]))
			seal_layer.add_child(flight)
			sent += 1
			break


func _on_discard() -> void:
	if rs.discard(selected):
		_leave_offset = Vector2(0, 36)
		Sfx.play("discard")
	selected.clear()
	rs.sort_hand(sort_by_family)
	_refresh()


## Animasyon hızını x1 -> x1.5 -> x2 -> x3 döngüsünde değiştirir (F tuşu ya da düğme).
func _cycle_speed() -> void:
	Pace.cycle_speed()
	speed_btn.text = Pace.speed_text()
	UITheme.pop(speed_btn, 1.12)


# Önce dağıtım ve düğme girdisi işlenir. Kullanılmayan panellerin hücreleri
# küçük gruplarda kurulur. Panel açılırsa önceliği görünen içerik alır.
func _schedule_idle() -> void:
	_idle_after = Time.get_ticks_usec() + 180000
	set_process(true)

func _process(_delta: float) -> void:
	if rs == null or rs.finished:
		set_process(false)
		return
	if not is_visible_in_tree() or Time.get_ticks_usec() < _idle_after:
		return
	if deck_overlay != null and deck_overlay.visible and _deck_built < run.cards.size():
		var deadline := FrameBudget.deadline(false)
		if deadline >= 0:
			var start := Time.get_ticks_usec()
			_fill_deck_cells(deadline)
			FrameBudget.account(start)
		return
	if _showing_panel():
		return
	var deadline := FrameBudget.deadline(true)
	if deadline < 0:
		return
	var start := Time.get_ticks_usec()
	match _warm_stage:
		0:
			if deck_overlay == null:
				_build_deck_overlay()
			_fill_deck_cells(deadline)
			if _deck_built == run.cards.size():
				_warm_stage += 1
		1:
			_ensure_guide()
			_warm_stage += 1
		2:
			_ensure_draw_report()
			_warm_stage += 1
		_:
			if _wanted_analysis:
				var scan := rs.play_scan()
				scan.advance(rs, deadline)
				if scan.finished:
					set_process(false)
			else:
				set_process(false)
	FrameBudget.account(start)

func _showing_panel() -> bool:
	return ((guide != null and guide.visible)
		or (vow_book != null and vow_book.visible)
		or (draw_report != null and draw_report.visible)
		or (deck_overlay != null and deck_overlay.visible)
		or (pause != null and pause.visible))

func _ensure_guide() -> void:
	if guide != null:
		return
	guide = HandGuide.new()
	guide.hide()
	add_child(guide)
	guide.chosen.connect(_choose_example)

func _ensure_draw_report() -> void:
	if draw_report != null:
		return
	draw_report = DrawReport.new()
	draw_report.hide()
	add_child(draw_report)

func _on_sort() -> void:
	sort_by_family = not sort_by_family
	rs.sort_hand(sort_by_family)
	_refresh(false)


func _open_guide() -> void:
	if rs.finished:
		return
	_wanted_analysis = true
	_ensure_guide()
	guide.open(rs, selected)


func _choose_example(cards: Array[CardData]) -> void:
	selected.assign(cards)
	_notice = ""
	_sync_selection()


func _open_draw_report() -> void:
	if rs.finished:
		return
	if deck_overlay != null:
		deck_overlay.hide()
	_ensure_draw_report()
	draw_report.open(rs, selected)


func _open_deck() -> void:
	if rs.finished:
		return
	if deck_overlay == null:
		_build_deck_overlay()
	if _deck_built == run.cards.size():
		if _deck_dirty:
			_refresh_deck_overlay()
	else:
		_idle_after = 0
		set_process(true)
	deck_overlay.show()
	deck_overlay.move_to_front()


func _build_deck_overlay() -> void:
	deck_overlay = ColorRect.new()
	deck_overlay.hide()
	deck_overlay.color = Color(0, 0, 0, 0.75)
	deck_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(deck_overlay)
	deck_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	_deck_panel = panel
	panel.position = Vector2(36, 48)
	panel.size = Vector2(568, 264)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD))
	deck_overlay.add_child(panel)
	var title := _label(panel, Rect2(16, 10, 280, 22))
	title.text = "Deste dökümü"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	var odds_button := Button.new()
	odds_button.text = "Atma hesabı (O)"
	odds_button.position = Vector2(324, 9)
	odds_button.size = Vector2(127, 24)
	odds_button.pressed.connect(_open_draw_report)
	panel.add_child(odds_button)
	UITheme.tune_buttons(odds_button)
	var close := Button.new()
	close.text = "Kapat (Esc)"
	close.position = Vector2(460, 9)
	close.size = Vector2(92, 24)
	close.pressed.connect(_close_deck)
	panel.add_child(close)
	UITheme.tune_buttons(close)
	_deck_counts = _label(panel, Rect2(16, 37, 536, 20))
	_deck_counts.text = "Deste dökümü hazırlanıyor…"
	panel.add_child(UITheme.rule(Rect2(16, 61, 536, 1)))
	for rank in range(Defs.RANK_KING + 1):
		var header := _label(panel, Rect2(92 + rank * 35, 72, 33, 18))
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		header.text = "L" if rank == Defs.RANK_LETHE else run.get_card(0, rank).corner_label()
	for fam in Defs.FAMILY_NAMES.size():
		var y := 96 + fam * 29
		var family := _label(panel, Rect2(16, y, 76, 23))
		family.add_theme_color_override("font_color", Defs.FAMILY_COLORS[fam].lightened(0.25))
		_deck_families.append(family)
		_deck_remaining.append(-1)
	panel.add_child(UITheme.rule(Rect2(16, 213, 536, 1)))
	var legend := _label(panel, Rect2(16, 220, 536, 36))
	legend.text = "C  Cadı     L  Lethe     P  Prenses     K  Kral\nAile adının yanındaki sayı, o aileden hâlâ çekilebilecek kartları gösterir."


func _fill_deck_cells(deadline: int) -> void:
	while _deck_built < run.cards.size():
		var card := run.cards[_deck_built]
		var cell := DeckCell.new()
		cell.setup(card, run)
		cell.position = Vector2(92 + card.rank * 35, 96 + card.family * 29)
		_deck_panel.add_child(cell)
		_deck_cells[card] = cell
		cell.hide()
		_deck_built += 1
		if Time.get_ticks_usec() >= deadline and _deck_built < run.cards.size():
			return
	if _deck_dirty:
		_refresh_deck_overlay()
	for cell: DeckCell in _deck_cells.values():
		cell.show()


func _refresh_deck_overlay() -> void:
	_deck_counts.text = "D  Destede %d      E  Elde %d      –  Kullanılmış %d" % [
		rs.deck.draw_pile.size(), rs.hand.size(), rs.deck.discard_pile.size()]
	var remaining := PackedInt32Array()
	remaining.resize(_deck_families.size())
	for card in rs.deck.draw_pile:
		remaining[card.family] += 1
		_deck_cells[card].set_location(DeckCell.Location.DRAW)
	for card in rs.hand:
		_deck_cells[card].set_location(DeckCell.Location.HAND)
	for card in rs.deck.discard_pile:
		_deck_cells[card].set_location(DeckCell.Location.USED)
	for fam in remaining.size():
		if remaining[fam] != _deck_remaining[fam]:
			_deck_families[fam].text = "%s (%d)" % [Defs.FAMILY_NAMES[fam], remaining[fam]]
	_deck_remaining = remaining
	_deck_dirty = false


func _close_deck() -> void:
	deck_overlay.hide()


func _show_overlay() -> void:
	if overlay != null:
		return
	_overlay_opened_ms = Time.get_ticks_msec()
	Sfx.play("win" if rs.won else "lose")
	overlay = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)

	var p := Panel.new()
	p.position = Vector2(150, 56)
	p.size = Vector2(340, 244)
	var accent: Color = UITheme.GOLD if rs.won else UITheme.BAD
	p.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, accent, 3))
	overlay.add_child(p)
	var head := Label.new()
	head.position = Vector2(0, 8)
	head.size = Vector2(340, 18)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", accent)
	p.add_child(head)
	p.add_child(UITheme.rule(Rect2(20, 28, 300, 1)))
	p.add_child(UITheme.family_strip(Rect2(20, 30, 300, 2)))
	for side in 2:
		# başlığın iki yanında bölümün günah mührü: tur sonu paneli hangi günahta olduğunu hatırlatır
		var emblem := SinSigil.icon(run.boss_sin(), 18.0)
		emblem.position = Vector2(14.0 if side == 0 else 340.0 - 14.0 - 18.0, 6)
		p.add_child(emblem)
	var l :=_label(p, Rect2(10, 36, 320, 52))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# tur değerlendirmesi: karne (kazanınca) ya da kaybın somut nedenleri
	var review := _label(p, Rect2(18, 92, 304, 110))
	review.add_theme_font_size_override("font_size", 8)
	review.add_theme_color_override("font_color", UITheme.DIM.lightened(0.3))
	review.text = "\n".join(RoundReview.lines(rs))
	var btn := Button.new()
	btn.position = Vector2(110, 208)
	btn.size = Vector2(120, 30)
	p.add_child(btn)

	if rs.won:
		head.text = "TUR KAZANILDI"
		l.text = "Skor %d / %d\nÖdül: $%d\n%s" % [rs.score, rs.target, rs.reward["total"], Payout.breakdown_text(rs.reward)]
		btn.text = ("Zafer!" if run.is_last_round() else "Pazara git") + " (Enter)"
	else:
		head.text = "TUR KAYBEDİLDİ"
		l.text = "Skor %d / %d\nKoşu burada bitti." % [rs.score, rs.target]
		btn.text = "Menü (Enter)"
	UITheme.style_button(btn, Color(0.14, 0.27, 0.19) if rs.won else Color(0.29, 0.13, 0.17), accent.darkened(0.2))
	btn.pressed.connect(_confirm_overlay)
	UITheme.tune_buttons(overlay)

	# açılış animasyonu: perde solarak gelir, panel hafifçe büyüyerek oturur
	overlay.modulate.a = 0.0
	p.pivot_offset = p.size / 2.0
	p.scale = Vector2(0.85, 0.85)
	var t := overlay.create_tween().set_parallel(true)
	t.tween_property(overlay, "modulate:a", 1.0, 0.2)
	t.tween_property(p, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if rs.won:
		# zafer: panelin üst kenarından altın kıvılcım yağmuru
		for x in [200.0, 320.0, 440.0]:
			UITheme.spark_burst(self, Vector2(x, 56.0), UITheme.GOLD, 10, 1.8)


func _confirm_overlay() -> void:
	if _overlay_done:
		return
	_overlay_done = true
	finished.emit(rs.won)
