extends Control
## Oyun akışı: Menü -> Tur -> Pazar -> Tur ... -> Zafer / Yenilgi

const RunRecord := preload("res://scripts/core/run_record.gd")
const Pace := preload("res://scripts/core/pace.gd")
const FrameBudget := preload("res://scripts/core/frame_budget.gd")
const WarmUp := preload("res://scripts/ui/warm_up.gd")
const TextureBaker := preload("res://scripts/ui/texture_baker.gd")
const CardFace := preload("res://scripts/ui/card_face.gd")
const RulesScreen := preload("res://scripts/ui/rules_screen.gd")
const SinPath := preload("res://scripts/ui/sin_path.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")
const MENU_SINS := [Defs.Sin.SEHVET, Defs.Sin.OFKE, Defs.Sin.KIBIR, Defs.Sin.TEMBELLIK]   # yelpazedeki cadıların günahları (aile sırasıyla)

var run: RunState
var record := RunRecord.new()         # koşular arası kalıcı rekorlar
var current: Control
var _confirm: Callable = Callable()   # menü / bitiş ekranında Enter ile çalışan eylem
var _swapped_ms := 0                  # son ekran değişiminin zamanı
var _toast: Label                     # kısa süreli bildirim (örn. hız değişimi)
var _toast_tween: Tween
var _tier_label: Label                # menüdeki Kefaret derecesi başlığı (açılmadıysa null)
var _tier_rule: Label                 # seçili derecenin yeni kuralı
var _rules: Control                   # açık "Kurallar" sayfası (menüde)
var _on_menu := false                 # ana menü açık mı
var _lite_told := false               # hafif mod açıldığı oyuncuya bir kez bildirilir
var _alt_key: Key = KEY_NONE          # ikinci eylem tuşu (bitiş ekranında R = yeni koşu)
var _alt_action: Callable = Callable()
var _endless_action: Callable = Callable()   # zafer ekranında C: Sonsuz Gece'ye devam
var _sound_btn: Button                # menüdeki ses düğmesi (başka ekranda null olabilir)


func _ready() -> void:
	theme = UITheme.build()
	Pace.load_settings()
	record.load_record()
	_bake_menu_textures()
	Sfx.attach(self)
	_show_menu()
	add_child(WarmUp.new())   # menü açıkken kart dokuları sırayla hazırlanır


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		Pace.set_focus(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		Pace.set_focus(true)


## Menünün ilk karesinde gereken ağır dokular (ay, siluet, ışık havuzu ve yelpazedeki kartlar)
## çekirdeklere yayılarak üretilir: açılış, bunların toplamı kadar değil en uzunu kadar sürer.
func _bake_menu_textures() -> void:
	if not TextureBaker.available():
		return   # iş parçacığı yoksa menü dokuları ilk kullanımda ana iş parçacığında üretilir
	var jobs: Array[Dictionary] = [
		{"build": UITheme.NightScene.moon_image, "finish": UITheme.NightScene.store_moon},
		{"build": UITheme.NightScene.skyline_image, "finish": UITheme.NightScene.store_skyline},
		{"build": UITheme.CandleGlow.pool_image, "finish": UITheme.CandleGlow.store_pool},
	]
	# yelpazedeki dört cadı (günah mühürlü gravürleriyle) ve Aşk Kralı (bkz. _menu_fan)
	for family in Defs.FAMILY_NAMES.size():
		var sin: int = MENU_SINS[family]
		jobs.append({
			"build": UITheme.Engraving.plate_image.bind(family, Defs.Role.WITCH, sin),
			"finish": func(texture: ImageTexture): UITheme.Engraving.store_plate(family, Defs.Role.WITCH, sin, texture)})
		jobs.append({
			"build": CardFace.face_image.bind(family, true, false),
			"finish": func(texture: ImageTexture): CardFace.store_face(family, true, false, texture)})
	jobs.append({
		"build": UITheme.Engraving.plate_image.bind(0, Defs.Role.KING, Defs.RANK_KING),
		"finish": func(texture: ImageTexture): UITheme.Engraving.store_plate(0, Defs.Role.KING, Defs.RANK_KING, texture)})
	jobs.append({
		"build": CardFace.face_image.bind(0, false, true),
		"finish": func(texture: ImageTexture): CardFace.store_face(0, false, true, texture)})
	TextureBaker.bake_now(jobs)


func _process(delta: float) -> void:
	FrameBudget.begin_frame()
	Pace.observe(delta / maxf(Engine.time_scale, 0.01))
	if Pace.lite and not _lite_told:
		_lite_told = true
		_show_toast("Oyun yavaşladı: süs animasyonları kısıldı (hafif mod)")
	elif _lite_told and Pace.level == 0:
		_lite_told = false   # kareler uzun süre akıcı gitti: süsler geri döndü, bir sonraki yavaşlama yine bildirilir
		_show_toast("Oyun yeniden akıcı: süs animasyonları geri açıldı")


## Menü ve bitiş ekranlarında Enter/Boşluk ile ilerle.
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F11:
		_show_toast("Tam ekran: %s" % ("açık" if Pace.toggle_fullscreen() else "kapalı"))
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_M:
		_toggle_sound()
		get_viewport().set_input_as_handled()
		return
	# Kurallar sayfası açıkken tuşları kendisi yutar (bkz. rules_screen.gd); buraya ulaşmaz.
	if _on_menu and k.keycode == KEY_K:
		_toggle_rules()
		get_viewport().set_input_as_handled()
		return
	# F: animasyon hızı. Tur ekranı kendi düğmesini günceller; diğer ekranlarda burada karşılanır.
	if k.keycode == KEY_F and not (current is RoundScreen):
		_show_toast("Animasyon hızı: x%s" % Defs.fmt(Pace.cycle_speed()))
		get_viewport().set_input_as_handled()
		return
	if _tier_label != null and _tier_step(k.keycode) != 0:
		_change_tier(_tier_step(k.keycode))
		get_viewport().set_input_as_handled()
		return
	# bitiş ekranında R: hemen yeni koşu (menüye uğramadan "bir koşu daha")
	if _alt_key != KEY_NONE and k.keycode == _alt_key:
		get_viewport().set_input_as_handled()
		if UITheme.input_settled(_swapped_ms):
			_alt_action.call()
		return
	# zafer ekranında C: koşuyu bitirmeden Sonsuz Gece'ye devam
	if not _endless_action.is_null() and k.keycode == KEY_C:
		get_viewport().set_input_as_handled()
		if UITheme.input_settled(_swapped_ms):
			_endless_action.call()
		return
	if _confirm.is_null():
		return
	if UITheme.is_confirm_key(k.keycode):
		get_viewport().set_input_as_handled()
		# ekran yeni açıldıysa art arda basılan tuş onu hemen geçmesin
		if UITheme.input_settled(_swapped_ms):
			_confirm.call()


## Sesi açar / kapatır (M tuşu ya da menü düğmesi), müziği buna uydurur ve durumu bildirir.
func _toggle_sound() -> void:
	var on := Pace.toggle_sound()
	Sfx.refresh()
	_refresh_sound_ui()
	_show_toast("Ses: %s" % ("açık" if on else "kapalı"))


func _refresh_sound_ui() -> void:
	if is_instance_valid(_sound_btn):
		_sound_btn.text = "Ses: %s (M)" % ("açık" if Pace.sound else "kapalı")


## Üst ortada kısa süre görünüp sönen bildirim. Ekran değişse de yaşar, art arda çağrılırsa yenilenir.
func _show_toast(text: String) -> void:
	if _toast == null:
		_toast = Label.new()
		_toast.position = Vector2(170, 3)
		_toast.size = Vector2(300, 14)
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast.add_theme_font_size_override("font_size", 9)
		_toast.add_theme_color_override("font_color", UITheme.GOLD)
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_toast)
	_toast.text = text
	_toast.move_to_front()
	_toast.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = _toast.create_tween()
	_toast_tween.tween_interval(1.0)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _swap(node: Control) -> void:
	FrameBudget.interaction()
	_swapped_ms = Time.get_ticks_msec()
	_confirm = Callable()
	_alt_key = KEY_NONE
	_alt_action = Callable()
	_endless_action = Callable()
	_tier_label = null
	_tier_rule = null
	_on_menu = false
	if current != null:
		current.queue_free()
	current = node
	add_child(node)
	# her yeni ekran kısa bir solma ile açılır
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, 0.18)


func _show_menu() -> void:
	Sfx.set_mood(1.0)
	var root := Control.new()
	root.add_child(UITheme.backdrop(true))
	# başlığın arkasında ve kart yelpazesinin altında titreşen sıcak ışık (tam 2x ölçek: 600x100)
	root.add_child(UITheme.CandleGlow.create(Rect2(20, 46, 600, 100), UITheme.GOLD, 0.14))
	root.add_child(UITheme.CandleGlow.create(Rect2(20, 262, 600, 100), Color(1.0, 0.72, 0.38), 0.2))
	root.add_child(UITheme.glyph_row(22))

	var title := Label.new()
	title.text = "YEDİ BÜYÜK GÜNAH"
	title.position = Vector2(0, 60)
	title.size = Vector2(640, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title.add_theme_color_override("font_shadow_color", Color(0.45, 0.22, 0.10))
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color(0.10, 0.04, 0.16))
	root.add_child(title)
	UITheme.pop_in(title, 0.45)
	UITheme.breathe(title)
	root.add_child(UITheme.rule(Rect2(170, 96, 300, 1)))
	root.add_child(UITheme.family_strip(Rect2(170, 98, 300, 2)))

	var sub := Label.new()
	sub.text = "Aşk  -  Nefret  -  Korku  -  Utanç\n21 turu geç. Cadılar güç verir, ama bedelini öder."
	sub.position = Vector2(0, 110)
	sub.size = Vector2(640, 34)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", UITheme.DIM.lightened(0.25))
	root.add_child(sub)

	var best_text := record.menu_text()
	if best_text != "":
		var best := Label.new()
		best.text = best_text
		best.position = Vector2(0, 152)
		best.size = Vector2(640, 28)
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		best.add_theme_font_size_override("font_size", 10)
		best.add_theme_color_override("font_color", UITheme.GOLD.darkened(0.1))
		root.add_child(best)

	var tier_ui := _menu_tier_picker()
	root.add_child(tier_ui)

	var btn := Button.new()
	btn.text = "Başla (Enter)"
	btn.position = Vector2(260, 222)
	btn.size = Vector2(120, 32)
	btn.pressed.connect(_start_run)
	UITheme.style_button(btn, Color(0.30, 0.22, 0.08), UITheme.GOLD)
	root.add_child(btn)
	UITheme.breathe(btn, Color(1.15, 1.1, 0.95), 1.0)

	# altta yelpaze gibi açılmış kartlar, arkalarında yedi kuleli gece manzarası
	root.add_child(_menu_fan())

	var rules_btn := Button.new()
	rules_btn.text = "Kurallar (K)"
	rules_btn.position = Vector2(14, 328)
	rules_btn.size = Vector2(84, 22)
	rules_btn.pressed.connect(_toggle_rules)
	UITheme.style_button(rules_btn, Color(0.20, 0.15, 0.08), UITheme.GOLD.darkened(0.3))
	root.add_child(rules_btn)
	var screen_btn := Button.new()
	screen_btn.text = "Tam ekran (F11)"
	screen_btn.position = Vector2(108, 328)
	screen_btn.size = Vector2(124, 22)
	screen_btn.pressed.connect(func(): _show_toast("Tam ekran: %s" % ("açık" if Pace.toggle_fullscreen() else "kapalı")))
	UITheme.style_button(screen_btn, Color(0.20, 0.15, 0.08), UITheme.GOLD.darkened(0.3))
	root.add_child(screen_btn)
	_sound_btn = Button.new()
	_refresh_sound_ui()   # yazı boyuttan önce verilir: düğme komşularıyla aynı en küçük yüksekliğe oturur
	_sound_btn.position = Vector2(448, 328)   # kart yelpazesinin sağında, onu örtmez
	_sound_btn.size = Vector2(100, 22)
	_sound_btn.pressed.connect(_toggle_sound)
	UITheme.style_button(_sound_btn, Color(0.20, 0.15, 0.08), UITheme.GOLD.darkened(0.3))
	root.add_child(_sound_btn)
	var quit_btn := Button.new()
	quit_btn.text = "Çıkış"
	quit_btn.position = Vector2(556, 328)
	quit_btn.size = Vector2(70, 22)
	UITheme.style_button(quit_btn, Color(0.29, 0.13, 0.17), UITheme.BAD.darkened(0.3))
	UITheme.two_step(quit_btn, "Emin misin?", get_tree().quit)
	root.add_child(quit_btn)

	_swap_root(root)
	_confirm = _start_run
	_on_menu = true
	if record.unlocked_tier > 0:
		_tier_label = tier_ui.get_node("baslik")
		_tier_rule = tier_ui.get_node("kural")
		_refresh_tier_ui()


## Kurallar sayfasını açar ya da kapatır (menüde K).
func _toggle_rules() -> void:
	if _rules != null:
		_rules.queue_free()
		_rules = null
		return
	_rules = RulesScreen.new()
	_rules.unlocked_tier = record.unlocked_tier
	_rules.closed.connect(_toggle_rules)
	add_child(_rules)


## Menüdeki Kefaret derecesi seçicisi: "◄ Derece 2 · Suçlu ►" ve seçili derecenin yeni kuralı.
## Hiç derece açılmadıysa yalnızca nasıl açılacağını söyleyen soluk bir ipucu gösterilir.
func _menu_tier_picker() -> Control:
	var box := Control.new()
	if record.unlocked_tier == 0:
		var hint := Label.new()
		hint.text = "Bir koşuyu kazan: Kefaret dereceleri açılır"
		hint.position = Vector2(0, 202)
		hint.size = Vector2(640, 12)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 8)
		hint.add_theme_color_override("font_color", UITheme.DIM)
		box.add_child(hint)
		return box
	var head := Label.new()
	head.name = "baslik"
	head.position = Vector2(240, 185)
	head.size = Vector2(160, 14)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 10)
	box.add_child(head)
	var rule := Label.new()
	rule.name = "kural"
	rule.position = Vector2(140, 202)
	rule.size = Vector2(360, 12)
	rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule.add_theme_font_size_override("font_size", 8)
	rule.add_theme_color_override("font_color", UITheme.DIM.lightened(0.3))
	box.add_child(rule)
	for side in 2:
		var arrow := Button.new()
		arrow.text = "<" if side == 0 else ">"
		arrow.position = Vector2(214 if side == 0 else 404, 183)
		arrow.size = Vector2(22, 18)
		arrow.pressed.connect(_change_tier.bind(-1 if side == 0 else 1))
		UITheme.style_button(arrow, Color(0.20, 0.15, 0.08), UITheme.GOLD.darkened(0.3))
		box.add_child(arrow)
	return box


## Sol/sağ ok ve A/D tuşları derece seçicisini kaydırır; başka tuş 0 döner.
func _tier_step(keycode: int) -> int:
	if keycode == KEY_LEFT or keycode == KEY_A:
		return -1
	if keycode == KEY_RIGHT or keycode == KEY_D:
		return 1
	return 0


func _change_tier(step: int) -> void:
	if _tier_label == null:
		return
	var before := record.chosen_tier
	if record.shift_tier(step) != before:
		_refresh_tier_ui()
		UITheme.pulse(_tier_label)


func _refresh_tier_ui() -> void:
	var tier := record.chosen_tier
	_tier_label.text = Penance.label(tier)
	# derece yükseldikçe başlık altından kızıla döner
	_tier_label.add_theme_color_override("font_color",
		UITheme.GOLD.lerp(UITheme.BAD, float(tier) / Penance.MAX_TIER))
	_tier_rule.text = Penance.rule_text(tier) if tier > 0 else "Olağan oyun"
	if tier > 1:
		_tier_rule.text += "  (+ önceki dereceler)"


## Menünün altında yelpaze gibi açılan beş kart: dört cadı ve ortada Aşk Kralı.
## Kartlar aşağıdan sırayla yükselir, sonra yavaşça sallanır.
func _menu_fan() -> Control:
	var fan := Control.new()
	fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cards: Array[CardData] = [CardData.make(0, 0), CardData.make(1, 0), CardData.make(0, Defs.RANK_KING),
		CardData.make(2, 0), CardData.make(3, 0)]
	var witch_sins := {0: [MENU_SINS[0], 3], 1: [MENU_SINS[1], 2], 3: [MENU_SINS[2], 4], 4: [MENU_SINS[3], 1]}
	for i in cards.size():
		var data := cards[i]
		if witch_sins.has(i):
			data.sin = witch_sins[i][0]
			data.level = witch_sins[i][1]
		var view := CardView.new()
		view.setup(data, data.base_points)
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.pivot_offset = Vector2(CardView.SIZE.x / 2.0, 200.0)   # uzak eksen: kartlar geniş açılır
		var angle := deg_to_rad((i - 2) * 12.0)
		var home := Vector2(320.0 - CardView.SIZE.x / 2.0, 258.0)
		view.position = home + Vector2(0, 90)
		view.rotation = angle
		view.modulate.a = 0.0
		fan.add_child(view)
		var rise := view.create_tween().set_parallel(true)
		rise.tween_property(view, "position", home, 0.4).set_delay(0.25 + i * 0.07) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.tween_property(view, "modulate:a", 1.0, 0.2).set_delay(0.25 + i * 0.07)
		var sway := view.create_tween().set_loops()
		sway.tween_interval(1.0)
		sway.tween_property(view, "rotation", angle + 0.025, 2.2 + i * 0.25) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		sway.tween_property(view, "rotation", angle - 0.025, 2.2 + i * 0.25) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return fan


func _swap_root(root: Control) -> void:
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UITheme.tune_buttons(root)
	_swap(root)


func _start_run() -> void:
	run = RunState.new(record.chosen_tier)
	record.save_record()   # seçilen derece bir sonraki açılışta hatırlanır
	_show_round()


func _show_round() -> void:
	Sfx.set_mood(Sfx.mood_pitch(run.total_ante(), run.stage))   # bölümler ilerledikçe ve Patron turunda müzik gerilir
	var s := RoundScreen.new()
	s.run = run
	s.finished.connect(_on_round_finished)
	s.rules_requested.connect(_toggle_rules)
	s.abandoned.connect(_on_run_abandoned)
	_swap(s)


## Koşu bitince rekorlara işler; kırılan rekorları ve koşu özetini bitiş metnine ekler.
func _finish_run_text(headline: String, won: bool) -> String:
	var fresh := record.submit(run, won)
	run.victory_recorded = run.victory_recorded or won   # Sonsuz Gece'ye devam edilirse zafer ikinci kez sayılmaz
	var text := headline + "\n\n" + run.summary_text()
	if not fresh.is_empty():
		text += "\n\n" + "\n".join(fresh)
	return text


func _on_round_finished(won: bool) -> void:
	if not won:
		_show_end("YENİLDİN", _finish_run_text("Cadılar kazandı.\n%s'da düştün." % run.round_title(), false))
	elif run.is_last_round():
		_show_end("ZAFER", _finish_run_text("Yedi günahı da geçtin.\nSonsuz Gece seni bekliyor: hedefler büyür, deste ve cadılar sende kalır.", true))
	else:
		_show_shop()


func _show_shop() -> void:
	var s := ShopScreen.new()
	s.run = run
	s.finished.connect(func():
		run.advance()
		_show_round())
	s.rules_requested.connect(_toggle_rules)
	_swap(s)


## Zafer ekranından Sonsuz Gece'ye geçiş: koşu ve deste sürer, önce pazar açılır, sonra bölümler baştan başlar.
func _continue_endless() -> void:
	run.begin_endless()
	_show_shop()


## Duraklatma menüsünden bırakılan koşu yenilgi sayılır: tur rekoru ve özet yine kaydedilir.
func _on_run_abandoned() -> void:
	if _rules != null:
		_toggle_rules()
	_show_end("KOŞU BIRAKILDI", _finish_run_text("%s'da koşuyu bıraktın." % run.round_title(), false))


## Verilen kutuya sığan en büyük yazı boyutu (10 → 7). Satır yüksekliği yazı tipinden ve Label'ın satır aralığından gelir;
## satır sayısına bakmak yetmez, çünkü yedek yazı tipleri satırı beklenenden yüksek yapabilir.
func _fit_font_size(text: String, box_height: float) -> int:
	var font := get_theme_default_font()
	var gaps := text.count("\n") * get_theme_constant("line_spacing", "Label")
	for candidate in [10, 9, 8]:
		if font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, candidate).y + gaps <= box_height:
			return candidate
	return 7


func _show_end(title_text: String, body: String) -> void:
	Sfx.set_mood(1.0 if title_text == "ZAFER" else Sfx.LOSS_MOOD)   # yenilgide müzik alçalır
	var root := Control.new()
	var accent: Color = UITheme.GOLD if title_text == "ZAFER" else UITheme.BAD
	# zaferde ay altın, yenilgide kızıl doğar
	root.add_child(UITheme.backdrop(true, Color(1.15, 1.05, 0.8) if title_text == "ZAFER" else Color(1.0, 0.5, 0.45),
		1 if title_text == "ZAFER" else 2))
	root.add_child(UITheme.CandleGlow.create(Rect2(20, 72, 600, 100), accent, 0.16))
	root.add_child(UITheme.glyph_row(40))
	if run != null:
		# Günah Yolu: kaç günahı geçtiğin ve nerede düştüğün mühürlerle gösterilir
		var path := SinPath.new()
		path.position = Vector2(0, 69)
		path.setup(run, title_text == "ZAFER")
		root.add_child(path)
	var h := Label.new()
	h.text = title_text
	h.position = Vector2(0, 100)
	h.size = Vector2(640, 30)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 24)
	h.add_theme_color_override("font_color", accent)
	root.add_child(h)
	UITheme.pop_in(h, 0.45)
	root.add_child(UITheme.rule(Rect2(220, 136, 200, 1)))
	root.add_child(UITheme.family_strip(Rect2(220, 138, 200, 2)))
	var t := Label.new()
	t.text = body
	t.position = Vector2(0, 144)
	t.size = Vector2(640, 170)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# koşu özeti uzadıkça yazı küçülür: metin altındaki düğmelere taşmasın
	t.add_theme_font_size_override("font_size", _fit_font_size(body, t.size.y))
	root.add_child(t)
	# zaferde (ve koşu henüz Sonsuz Gece'de değilken) üçüncü bir düğme: koşuyu bitirmeden sürdür
	var can_continue := title_text == "ZAFER" and run != null and not run.endless
	var btn := Button.new()
	btn.text = "Menüye dön (Enter)"
	btn.position = Vector2(48 if can_continue else 150, 318)
	btn.size = Vector2(160 if not can_continue else 150, 32)
	btn.pressed.connect(_show_menu)
	UITheme.style_button(btn, Color(0.30, 0.22, 0.08), UITheme.GOLD)
	root.add_child(btn)
	var again := Button.new()
	again.text = "Yeni koşu (R)"
	again.position = Vector2(216 if can_continue else 328, 318)
	again.size = Vector2(140, 32)
	again.pressed.connect(_start_run)
	UITheme.style_button(again, Color(0.14, 0.27, 0.19), UITheme.GOOD.darkened(0.25))
	root.add_child(again)
	if can_continue:
		var endless_btn := Button.new()
		endless_btn.text = "Sonsuz Gece (C)"
		endless_btn.position = Vector2(364, 318)
		endless_btn.size = Vector2(228, 32)
		endless_btn.tooltip_text = "Koşu sürer: yedi bölüm baştan, hedefler her bölümde %%%d büyür." % roundi((Defs.ENDLESS_GROWTH - 1.0) * 100.0)
		endless_btn.pressed.connect(_continue_endless)
		UITheme.style_button(endless_btn, Color(0.27, 0.10, 0.20), UITheme.BAD.lightened(0.1))
		root.add_child(endless_btn)
		UITheme.breathe(endless_btn, Color(1.15, 1.05, 1.1), 1.2)
	_swap_root(root)
	_confirm = _show_menu
	_alt_key = KEY_R
	_alt_action = _start_run
	if can_continue:
		_endless_action = _continue_endless
