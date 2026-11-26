class_name CardView
extends Control
const CardPrint := preload("res://scripts/ui/card_print.gd")
const CardLight := preload("res://scripts/ui/card_light.gd")
const Pace := preload("res://scripts/core/pace.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")

signal clicked(view: CardView)
signal secondary_clicked(view: CardView)

const SIZE := Vector2(56, 80)
const SELECT_LIFT := 10.0   # seçili kart bu kadar yukarıda durur
const HOVER_LIFT := 3.0     # üstüne gelinen kart bu kadar yukarı kalkar
const PAPER := Color(0.95, 0.90, 0.78)
const INK := Color(0.12, 0.08, 0.18)
const GOLD := Color(0.97, 0.78, 0.30)
const FX_TICK := 1.0 / 30.0       # kart efektleri saniyede 30 kez güncellenir
const MAX_LIFT := 14.0            # gölgenin hesaba kattığı en büyük yükseklik
const GLINT_PERIOD := 4.2         # parlak kartlarda ışık yansıması bu aralıkla süzülür
const GLINT_SWEEP := 0.8          # süzülmenin süresi

static var _grain: ImageTexture
static var _starfield: ImageTexture

var _print := CardPrint.new()
var _light := CardLight.new()
var card: CardData
var shown_points: int = 0
var selected := false
var rest_y: float = 0.0
var hotkey := ""            # klavye kısayolu rakamı (boşsa gösterilmez)
var cursor := false         # klavye imleci bu kartın üstünde mi (←→ ile gezilir)
var _hover := false
var _x_tween: Tween
var _y_tween: Tween
var _fade_tween: Tween
var _fx_next := 0.0
var _fx_time := 0.0         # son efekt karesinin saati (hale ve parçacıklar bundan çizilir)
var _lift := 0.0            # kartın masadan yüksekliği (gölge bundan çizilir)
var _sheen := 0.5           # üstüne gelinince ışık yansımasının kart üzerindeki yatay konumu (0..1)
var _glint := -1.0          # süzülen ışık yansımasının ilerlemesi (0..1; negatifse yok)
var _trail := Vector2.ZERO  # uçup giden kartın hız çizgilerinin yönü (kartın arkasında kalan taraf)


func setup(c: CardData, points: int) -> void:
	card = c
	shown_points = points
	custom_minimum_size = SIZE
	size = SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_print.configure(c, points, _paper_texture(c.is_witch()))
	if _print.get_parent() == null:
		add_child(_print)
		add_child(_light)
		mouse_entered.connect(_set_hover.bind(true))
		mouse_exited.connect(_set_hover.bind(false))
	_light.configure(c.is_witch())
	_print.set_shortcut(hotkey)
	_update_light()
	_wake_fx()


## Efekt sürücüsü: yükseklik, fare ışığı ve süzülen parlama değişince kartı yeniden çizdirir.
## Hiçbiri değişmiyorsa (durgun kart) çizim istemez.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if now < _fx_next or card == null:
		return
	_fx_next = now + FX_TICK * Pace.tick_scale()
	var changed := false
	var lift := snappedf(clampf(rest_y - position.y, 0.0, MAX_LIFT), 0.5)
	if not is_equal_approx(lift, _lift):
		_lift = lift
		changed = true
	if _hover and not Pace.lite:
		var sheen := snappedf(clampf(get_local_mouse_position().x / SIZE.x, 0.0, 1.0), 0.05)
		if not is_equal_approx(sheen, _sheen):
			_sheen = sheen
			changed = true
	var glint := -1.0
	if not Pace.lite and _shimmers():
		var phase := fposmod(now + get_index() * 0.65, GLINT_PERIOD)
		if phase < GLINT_SWEEP:
			glint = snappedf(phase / GLINT_SWEEP, 0.05)
	if not is_equal_approx(glint, _glint):
		_glint = glint
		changed = true
	if selected and not Pace.lite:
		_fx_time = now
		changed = true
	if changed:
		queue_redraw()
		_update_light()
	if not _needs_fx():
		set_process(false)

func _needs_fx() -> bool:
	if card == null or not is_visible_in_tree():
		return false
	if _trail != Vector2.ZERO or (_y_tween != null and _y_tween.is_running()):
		return true
	return not Pace.lite and (_hover or selected or _shimmers())

func _wake_fx() -> void:
	_fx_next = 0
	set_process(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if is_visible_in_tree():
			_wake_fx()
		else:
			set_process(false)

func _update_light() -> void:
	var amount := -1.0
	var automatic := false
	if not Pace.lite:
		if _glint >= 0:
			automatic = true
			amount = _glint
		elif _hover:
			amount = _sheen
	_light.update_light(cursor, amount, automatic)


## Geliştirilmiş kart ve seviyesi olan cadı kartı periyodik olarak ışıldar.
func _shimmers() -> bool:
	if card.is_witch():
		return card.level > 0
	return shown_points > card.base_points


func _set_hover(v: bool) -> void:
	if _hover != v:
		_hover = v
		if v and not selected:
			Sfx.play("hover", 1.0 + 0.02 * (get_index() % 5), -3.0)   # yan yana kartlarda perde hafifçe değişir
		_wake_fx()
		_update_light()
		queue_redraw()
		_glide_y()


## Eldeki sıraya göre kısayol rakamını ayarlar (1-9, 10. kart için 0; ötesi için boş).
func set_hotkey_index(i: int) -> void:
	var text := "" if i < 0 or i > 9 else str((i + 1) % 10)
	if text != hotkey:
		hotkey = text
		_print.set_shortcut(text)


func set_cursor(v: bool) -> void:
	if cursor != v:
		cursor = v
		_update_light()


func set_selected(v: bool) -> void:
	if selected != v:
		selected = v
		_wake_fx()
		queue_redraw()
		_glide_y()


## Kartın durması gereken dikey konum: seçiliyken 10, üstüne gelinince 3 piksel yukarıda.
func _target_y() -> float:
	if selected:
		return rest_y - SELECT_LIFT
	return rest_y - (HOVER_LIFT if _hover else 0.0)


## Kart yukarı kalkınca altında kalan şerit de karta aittir. Aksi halde imleç kartın alt
## kenarındayken kart kalkar, imleç dışarıda kalır, kart iner, imleç yine içeri girer ve kart
## sürekli titrer; seçili kartı aynı noktaya tıklayıp bırakmak da imleç kayana dek mümkün olmazdı.
## Kalkış payı sınırlıdır: dağıtılırken uzaktan uçan kart ekranın yarısını kaplamasın.
func _has_point(point: Vector2) -> bool:
	var lift := clampf(rest_y - position.y, 0.0, SELECT_LIFT)
	return Rect2(0.0, 0.0, SIZE.x, SIZE.y + lift).has_point(point)


## Dikeyde yumuşakça hedefe kayar (hover / seçim / dağıtım).
func _glide_y(dur := 0.09, delay := 0.0) -> void:
	var target := _target_y()
	if _y_tween != null and _y_tween.is_valid():
		_y_tween.kill()
	if not is_inside_tree():
		position.y = target
		return
	if is_equal_approx(position.y, target) and delay <= 0.0:
		return
	_wake_fx()
	_y_tween = create_tween()
	_y_tween.tween_property(self, "position:y", target, dur).set_delay(delay) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Yatayda yumuşakça yeni yerine kayar (el değişince kartlar boşluğu kapatır).
func slide_x(target: float, dur := 0.16, delay := 0.0) -> void:
	if _x_tween != null and _x_tween.is_valid():
		_x_tween.kill()
	if not is_inside_tree():
		position.x = target
		return
	if is_equal_approx(position.x, target) and delay <= 0.0:
		return
	_x_tween = create_tween()
	_x_tween.tween_property(self, "position:x", target, dur).set_delay(delay) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Yeni çekilen kart: `from` konumundan görünerek kendi yerine uçar.
func deal_in(from: Vector2, delay: float) -> void:
	var tx := position.x
	position = from
	modulate.a = 0.0
	slide_x(tx, 0.24, delay)
	_glide_y(0.24, delay)
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.14).set_delay(delay)
	# kart masaya inince alt kenarından küçük bir toz bulutu kalkar (solma bitince 0.1 sn sonra);
	# ayrı bir tween yerine aynı tween'e eklenir, kart uçup giderse toz da iptal olur
	_fade_tween.tween_callback(_land_puff).set_delay(0.1)


## İniş tozu: kartın alt kenarında, masaya değdiği yerde birkaç soluk kıvılcım.
func _land_puff() -> void:
	if selected or Pace.reduced or not is_inside_tree() or modulate.a < 0.9:
		return   # kademe 1'de iniş tozu çıkmaz: kart başına bir düğüm eksilir
	UITheme.spark_burst(self, Vector2(SIZE.x / 2.0, SIZE.y + 1.0), Color(0.55, 0.48, 0.70), 4, 0.45)


## Oynanan / atılan kart: kayarak solar ve kendini siler.
func fly_off(offset: Vector2, dur := 0.28) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail = -offset.normalized()
	_wake_fx()
	queue_redraw()
	for old in [_x_tween, _y_tween, _fade_tween]:
		if old != null and old.is_valid():
			old.kill()
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "position", position + offset, dur) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, "modulate:a", 0.0, dur)
	t.chain().tween_callback(queue_free)


## Açıklama yalnızca fare üstünde beklenince üretilir (her kart için baştan hazırlanmaz).
func _get_tooltip(_at_position: Vector2) -> String:
	return _tooltip()


func _tooltip() -> String:
	if card == null:
		return ""
	if card.is_witch():
		var summary := UITheme.witch_summary(card)
		if card.sin != Defs.Sin.NONE and card.level > 0:
			summary += "\n" + WitchEffects.flavor_text(card.family, card.level)
		return summary
	var text := "%s\nPuan: %d" % [card.display_name(), shown_points]
	if card.bonus_points > 0 or shown_points > card.base_points:
		text += " (temel %d)" % card.base_points
	return text


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit(self)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			secondary_clicked.emit(self)


func _draw() -> void:
	if card == null:
		return
	_draw_shadow()
	if _trail != Vector2.ZERO:
		_draw_speed_lines()
	if selected:
		_draw_aura()
	var outline := INK
	if selected or _hover:
		outline = GOLD
	elif not card.is_witch() and shown_points > card.base_points:
		outline = Color(0.62, 0.45, 0.12)
	PixelArt.notched_rect(self, Rect2(Vector2.ZERO, SIZE), outline)

## Gerçek gölge: kart yükseldikçe gölge masada (kartın dinlenme yerinde) kalır, kayar,
## genişler ve silikleşir. Fareyle kartın bir yanına gelinince ışık o yandan düşer,
## gölge karşı yana kayar. Yükseklik 3'ü aşınca dış yanında yumuşak bir yarı gölge belirir.
func _draw_shadow() -> void:
	var lean := (0.5 - _sheen) * 3.0 if _hover else 0.0
	var spread := 1.0 + _lift * 0.12
	var alpha := 0.40 - _lift * 0.014
	var at := Vector2(1.0 + roundf(lean * (0.4 + _lift * 0.1)), 2.0 + _lift * 0.85)
	if _lift > 3.0:
		PixelArt.notched_rect(self, Rect2(at - Vector2(spread, 0.0), SIZE + Vector2(spread * 2.0, spread)), Color(0, 0, 0, alpha * 0.45))
	PixelArt.notched_rect(self, Rect2(at, SIZE), Color(0, 0, 0, alpha))


## Uçup giden kartın arkasında kalan hız çizgileri: farklı uzunlukta üç ince iz,
## kartla birlikte solar. Kart yukarı fırlarsa izler alt kenardan aşağı uzanır.
func _draw_speed_lines() -> void:
	for i in 3:
		var from := Vector2(12.0 + i * 16.0, SIZE.y if _trail.y > 0.0 else 0.0)
		draw_line(from, from + _trail * (10.0 + (i % 2) * 10.0 + i * 3.0), Color(1.0, 0.95, 0.80, 0.30), 1.0)


## Seçili kartın etrafında nabız gibi atan altın hale, kenardan yükselen üç altın parçacık
## ve üst kenarda kısa bir ışık şeridi. Parçacıklar saatten türetilir; saklanan durum yoktur.
func _draw_aura() -> void:
	var pulse := 0.5 + 0.5 * sin(_fx_time * TAU / 1.6)
	PixelArt.notched_rect(self, Rect2(-3, -3, SIZE.x + 6, SIZE.y + 6), Color(GOLD, 0.07 + 0.07 * pulse))
	PixelArt.notched_rect(self, Rect2(-2, -2, SIZE.x + 4, SIZE.y + 4), Color(GOLD, 0.22 + 0.14 * pulse))
	if Pace.lite:
		return
	for i in 3:
		var period := 1.5 + i * 0.35
		var f := fposmod(_fx_time / period + i * 0.31, 1.0)
		var x := 8.0 + fposmod(i * 17.3 + floorf(_fx_time / period + i * 0.31) * 11.0, 40.0)
		var y := -3.0 - f * 20.0
		draw_rect(Rect2(roundf(x), roundf(y), 1, 1 if i != 1 else 2), Color(GOLD.lightened(0.3), sin(f * PI) * 0.9))


## Kağıt dokusu: sabit tohumlu soluk benekler ve lifler. Cadı kartında yıldız tozu ve ışıltılar.
static func _paper_texture(witch: bool) -> Texture2D:
	var cached: ImageTexture = _starfield if witch else _grain
	if cached != null:
		return cached
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 if witch else 5
	var img := Image.create_empty(96, 148, false, Image.FORMAT_RGBA8)   # 48x74 mantıksal alanın 2x yoğunluğu
	if witch:
		for i in 80:
			img.set_pixel(rng.randi_range(0, 95), rng.randi_range(0, 147), Color(0.85, 0.80, 1.0, rng.randf_range(0.15, 0.55)))
		for i in 4:
			var at := Vector2i(rng.randi_range(4, 91), rng.randi_range(4, 143))
			img.set_pixelv(at, Color(1, 0.95, 0.8, 0.75))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				img.set_pixelv(at + d, Color(1, 0.95, 0.8, 0.28))
			img.set_pixelv(at + Vector2i(2, 0), Color(1, 0.95, 0.8, 0.12))
			img.set_pixelv(at + Vector2i(-2, 0), Color(1, 0.95, 0.8, 0.12))
	else:
		for i in 560:
			var dark := rng.randf() < 0.6
			img.set_pixel(rng.randi_range(0, 95), rng.randi_range(0, 147),
				Color(0.35, 0.25, 0.10, 0.07) if dark else Color(1, 1, 1, 0.30))
		for i in 20:
			var fiber := Vector2i(rng.randi_range(0, 84), rng.randi_range(0, 147))
			for k in rng.randi_range(5, 11):
				img.set_pixelv(fiber + Vector2i(k, 0), Color(0.35, 0.25, 0.10, 0.05))
	var tex := ImageTexture.create_from_image(img)
	if witch:
		_starfield = tex
	else:
		_grain = tex
	return tex
