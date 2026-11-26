class_name UITheme
extends RefCounted
## Tek yerden piksel tarzı tema. `res://assets/fonts/pixel.ttf` varsa otomatik kullanılır.

const Pace = preload("res://scripts/core/pace.gd")
const SparkBurst = preload("res://scripts/ui/spark_burst.gd")
const Ambient = preload("res://scripts/ui/ambient.gd")
const Shockwave = preload("res://scripts/ui/shockwave.gd")
const CandleGlow = preload("res://scripts/ui/candle_glow.gd")
const NightScene = preload("res://scripts/ui/night_scene.gd")
const Engraving = preload("res://scripts/ui/card_engraving.gd")
const OrnamentRule = preload("res://scripts/ui/ornament_rule.gd")
const Sfx = preload("res://scripts/ui/sfx.gd")
const BG := Color(0.09, 0.06, 0.14)
const BG_TOP := Color(0.15, 0.09, 0.24)
const PANEL := Color(0.15, 0.10, 0.23)
const BORDER := Color(0.40, 0.28, 0.60)
const TEXT := Color(0.93, 0.89, 0.80)
const DIM := Color(0.55, 0.50, 0.62)
const GOLD := Color(0.97, 0.78, 0.30)
const GOOD := Color(0.45, 0.85, 0.50)
const BAD := Color(0.95, 0.40, 0.40)


static func box(bg: Color, border: Color, bw := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(0)
	s.anti_aliasing = false
	s.set_content_margin_all(4)
	# sert, hafif alt gölge (piksel hissi)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_offset = Vector2(0, 2)
	s.shadow_size = 1
	return s


## Aynı renk çiftini kullanan düğmeler dört durum stilini paylaşır (pazar her yenilendiğinde
## ve her satın almada yeniden üretilmesin). Stiller yalnızca okunur, paylaşmak güvenlidir.
static var _button_styles := {}


## Düğmeye renkli (normal / üzerinde / basılı / pasif) bir görünüm verir.
static func style_button(b: Button, bg: Color, border: Color) -> void:
	var key := [bg, border]
	if not _button_styles.has(key):
		_button_styles[key] = [
			box(bg, border),
			box(bg.lightened(0.15), GOLD),
			box(bg.darkened(0.3), GOLD),
			box(bg.darkened(0.45), border.darkened(0.55)),
		]
	var styles: Array = _button_styles[key]
	b.add_theme_stylebox_override("normal", styles[0])
	b.add_theme_stylebox_override("hover", styles[1])
	b.add_theme_stylebox_override("pressed", styles[2])
	b.add_theme_stylebox_override("disabled", styles[3])


## Ağaçtaki tüm düğmelere el imleci verir ve klavye odağını kapatır.
## Odak kapalı olmalı: aksi halde tıklanan düğme Boşluk/Enter tuşunu yutar
## ve oyun kısayolları (Oyna, Pazara git...) çalışmaz.
static func tune_buttons(node: Node) -> void:
	if node is BaseButton:
		node.focus_mode = Control.FOCUS_NONE
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if not node.has_meta("click_sound"):
			node.set_meta("click_sound", true)   # düğme birden çok kez ayarlansa da tıklama sesi bir kez bağlanır
			node.pressed.connect(Sfx.play.bind("click"))
	for child in node.get_children():
		tune_buttons(child)


## İki adımlı onay düğmesi: ilk basışta yazısı `armed_text` olur ve `window` sn beklenir,
## bu sürede ikinci basış `action`'ı çalıştırır; süre dolarsa düğme eski haline döner.
## Geri dönüşü geri alınamayan eylemler (koşuyu bırakmak, oyundan çıkmak) için.
static func two_step(b: Button, armed_text: String, action: Callable, window := 2.5) -> void:
	b.set_meta("idle_text", b.text)
	b.set_meta("armed_token", 0)
	b.pressed.connect(func():
		if int(b.get_meta("armed_token")) != 0:
			disarm(b)
			action.call()
			return
		# her kurulum kendi jetonunu taşır: eski bir zamanlayıcı yeni kurulumu bozmaz
		var token := Time.get_ticks_usec()
		b.set_meta("armed_token", token)
		b.text = armed_text
		UITheme.wiggle(b)
		# gerçek süreyle say: hız çarpanı onay süresini kısaltmasın
		b.get_tree().create_timer(window, true, false, true).timeout.connect(func():
			if is_instance_valid(b) and int(b.get_meta("armed_token")) == token:
				disarm(b)))


## `two_step` düğmesini beklemeden eski haline döndürür.
static func disarm(b: Button) -> void:
	if b.has_meta("idle_text"):
		b.set_meta("armed_token", 0)
		b.text = b.get_meta("idle_text")


## Reddedilen bir eylemde (örn. oynanamayan seçimde Boşluk) öğe iki yana kısa titrer ve kızarır.
static func wiggle(item: Control) -> void:
	if item == null or not item.is_inside_tree():
		return
	if item.has_meta("wiggle_tw"):
		var old: Tween = item.get_meta("wiggle_tw")
		if old != null and old.is_valid():
			old.kill()
		item.position.x = float(item.get_meta("wiggle_x"))
	var home := item.position.x
	item.set_meta("wiggle_x", home)
	item.modulate = Color(1.5, 0.75, 0.75)
	var tw := item.create_tween()
	for dx in [-3.0, 3.0, -2.0, 2.0, 0.0]:
		tw.tween_property(item, "position:x", home + dx, 0.04)
	item.set_meta("wiggle_tw", tw)
	item.create_tween().tween_property(item, "modulate", Color.WHITE, 0.3)


## Ekran açılalı yeterince süre geçti mi? Art arda basılan onay tuşu yeni ekranı hemen geçmesin.
static func input_settled(opened_ms: int, wait_ms := 400) -> bool:
	return Time.get_ticks_msec() - opened_ms >= wait_ms


## Onay tuşu mu? (Enter, Boşluk)
static func is_confirm_key(key: int) -> bool:
	return key == KEY_ENTER or key == KEY_KP_ENTER or key == KEY_SPACE


static func build() -> Theme:
	var t := Theme.new()
	if ResourceLoader.exists("res://assets/fonts/pixel.ttf"):
		t.default_font = load("res://assets/fonts/pixel.ttf")
	t.default_font_size = 10

	t.set_stylebox("normal", "Button", box(PANEL, BORDER))
	t.set_stylebox("hover", "Button", box(Color(0.22, 0.15, 0.34), GOLD))
	t.set_stylebox("pressed", "Button", box(Color(0.10, 0.07, 0.17), GOLD))
	t.set_stylebox("disabled", "Button", box(Color(0.11, 0.08, 0.17), Color(0.25, 0.20, 0.33)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", DIM)

	t.set_stylebox("panel", "Panel", box(PANEL, BORDER))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 1)

	# fare üstü açıklama kutusu da piksel temasına uysun
	var tip := box(Color(0.07, 0.04, 0.12, 0.97), GOLD.darkened(0.35))
	tip.set_content_margin_all(6)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", 9)
	return t


# Arka plan dokuları ve toz noktaları bir kez üretilir; her ekran geçişinde paylaşılır.
static var _vig_tex: GradientTexture2D
static var _dust_cache: Array = []


static func _vignette_texture() -> GradientTexture2D:
	if _vig_tex == null:
		var vg := Gradient.new()
		vg.offsets = PackedFloat32Array([0.55, 1.0])
		vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.55)])
		var vt := GradientTexture2D.new()
		vt.gradient = vg
		vt.width = 64
		vt.height = 36
		vt.fill = GradientTexture2D.FILL_RADIAL
		vt.fill_from = Vector2(0.5, 0.5)
		vt.fill_to = Vector2(1.0, 0.5)
		_vig_tex = vt
	return _vig_tex


static func _dust_points() -> Array:
	if _dust_cache.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 28:
			var pos := Vector2(rng.randi_range(4, 634), rng.randi_range(4, 354)).floor()
			var big := rng.randf() < 0.25
			var base := GOLD if rng.randf() < 0.3 else BORDER
			_dust_cache.append([Rect2(pos, Vector2(2, 2) if big else Vector2(1, 1)),
				Color(base.r, base.g, base.b, 0.30 if big else 0.22)])
	return _dust_cache


## Tüm ekranlar için ortak arka plan: üstten alta koyulaşan noktalı (dither) gökyüzü,
## birkaç soluk "toz" noktası ve kenarlarda karartma (vinyet).
## `scene` açıksa ay, yıldızlar ve yedi kuleli siluet de eklenir (menü ve bitiş ekranları).
static func backdrop(scene := false, moon_tint := Color.WHITE, mood := 0) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sky := TextureRect.new()
	sky.texture = NightScene.sky(BG_TOP, BG)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(sky)
	# toz, kor, yıldız, ay ve pencere hareketi tek bir sürücüde (bkz. ambient.gd)
	var ambient := Ambient.new()
	ambient.dust = _dust_points()
	ambient.mood = mood
	if scene:
		NightScene.populate(root, ambient, moon_tint)
	root.add_child(ambient)

	var vig := TextureRect.new()
	vig.texture = _vignette_texture()
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(vig)
	return root


## Ortalanmış süs sırası: dört aile sembolü + ortada cadı.
static func glyph_row(y: float, scale := 4) -> Control:
	var keys := ["ask", "nefret", "cadi", "korku", "utanc"]
	var c := Control.new()
	c.position = Vector2(0, y)
	c.size = Vector2(640, 7 * scale)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var cell := 7.0 * scale
		var gap := 5.0 * scale
		var x := (640.0 - (keys.size() * cell + (keys.size() - 1) * gap)) / 2.0
		for key in keys:
			var fi: int = PixelArt.FAMILY_KEYS.find(key)
			var col: Color = GOLD if fi < 0 else Defs.FAMILY_COLORS[fi]
			var gs: Vector2 = PixelArt.glyph_size(key, scale)
			var p := Vector2(x + (cell - gs.x) / 2.0, (cell - gs.y) / 2.0)
			PixelArt.draw_glyph(c, key, p + Vector2(0, 1), scale, Color(0, 0, 0, 0.45))
			PixelArt.draw_glyph(c, key, p, scale, col)
			x += cell + gap)
	# süs sırası yavaşça aşağı yukarı süzülür (yalnızca menü / bitiş ekranında kullanılır)
	c.tree_entered.connect(func():
		var t := c.create_tween().set_loops()
		t.tween_property(c, "position:y", y - 3.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(c, "position:y", y, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	return c


## Tek renkli, hafif gölgeli piksel sembolü (panel ve düğme köşelerine süs).
static func glyph_icon(key: String, scale: int, color: Color) -> Control:
	var gs: Vector2 = PixelArt.glyph_size(key, scale)
	var c := Control.new()
	c.size = gs + Vector2(0, 1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		PixelArt.draw_glyph(c, key, Vector2(0, 1), scale, Color(0, 0, 0, 0.45))
		PixelArt.draw_glyph(c, key, Vector2.ZERO, scale, color))
	return c


## Dört aile rengini yan yana gösteren ince şerit.
static func family_strip(r: Rect2) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var w := r.size.x / 4.0
		for i in 4:
			var col: Color = Defs.FAMILY_COLORS[i]
			c.draw_rect(Rect2(floorf(i * w), 0.0, ceilf(w), r.size.y), col))
	return c


## Düğüm ağaçta ise `fn` hemen, değilse ağaca girince bir kez çalışır.
static func when_in_tree(node: Node, fn: Callable) -> void:
	if node.is_inside_tree():
		fn.call()
	else:
		node.tree_entered.connect(fn, CONNECT_ONE_SHOT)


## Öğeyi ağaca girince hafifçe nefes aldırır (renk tonu yavaşça açılıp kapanır).
static func breathe(item: CanvasItem, tint := Color(1.18, 1.12, 0.92), dur := 1.4) -> void:
	when_in_tree(item, func():
		var tw := item.create_tween().set_loops()
		tw.tween_property(item, "modulate", tint, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(item, "modulate", Color.WHITE, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))


## Başlık gibi öğeler açılırken küçükten büyüyerek yerine oturur (boyutu önceden verilmiş olmalı).
static func pop_in(item: Control, dur := 0.35) -> void:
	item.pivot_offset = item.size / 2.0
	item.scale = Vector2(0.7, 0.7)
	when_in_tree(item, func():
		item.create_tween().tween_property(item, "scale", Vector2.ONE, dur) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## Kısa "pıt" efekti: öğe büyük başlayıp normale döner (düğme açıldığında vb.).
static func pop(item: Control, from := 1.1) -> void:
	if item == null or not item.is_inside_tree():
		return
	if item.has_meta("pop_tw"):
		var old: Tween = item.get_meta("pop_tw")
		if old != null and old.is_valid():
			old.kill()
	item.pivot_offset = item.size / 2.0
	item.scale = Vector2(from, from)
	var tw := item.create_tween()
	tw.tween_property(item, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	item.set_meta("pop_tw", tw)


## Aynı anda yaşayan kıvılcım ve şok dalgası sayısı. Tuşa art arda basılınca (özellikle x3 hızda)
## efektler üst üste yığılıp kareyi yavaşlatmasın: tavan dolunca yeni süs efekti açılmaz,
## oynanışı ve puan yazısını etkilemez. Kademe 1'de tavan yarıya iner.
const EFFECT_CAP := 14
static var _live_effects := 0


static func live_effects() -> int:
	return _live_effects


static func effect_cap() -> int:
	return EFFECT_CAP / 2 if Pace.reduced else EFFECT_CAP


## Efekti `parent`'a ekler; tavan doluysa efekti silip false döner. Sayaç efekt ağaçtan çıkınca azalır.
static func _admit_effect(parent: Control, effect: Node) -> bool:
	if not parent.is_inside_tree():
		parent.add_child(effect)   # ağaçta olmayan ebeveynde sayaç tutulamaz; efekt ağaca girince kendi biter
		return true
	if _live_effects >= effect_cap():
		effect.free()
		return false
	_live_effects += 1
	effect.tree_exited.connect(_release_effect, CONNECT_ONE_SHOT)
	parent.add_child(effect)
	return true


static func _release_effect() -> void:
	_live_effects = maxi(0, _live_effects - 1)


## `origin` noktasından birkaç küçük renkli kıvılcım saçar (`reach` ile menzil büyür).
static func spark_burst(parent: Control, origin: Vector2, color: Color, count := 5, reach := 1.0) -> void:
	if count > 0:
		_admit_effect(parent, SparkBurst.new(origin, color, Pace.spark_count(count), reach))


## `origin` noktasından yayılan şok dalgası (halkalar ve ışın çizgileri). `power` 0.5-1.6 arası:
## büyük eller daha geniş ve parlak dalga yollar. Hafif modda tek halkaya iner.
static func shockwave(parent: Control, origin: Vector2, color: Color, power := 1.0) -> void:
	_admit_effect(parent, Shockwave.new(origin, color, power))


## Ekranı kısa süre renkli bir ışıkla doldurup söndürür (güçlü el, ustalık atlaması).
## Işık tıklamaları engellemez; kendini siler.
static func flash(parent: Control, color: Color, peak := 0.2, dur := 0.28) -> void:
	var veil := ColorRect.new()
	veil.color = Color(color, peak)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(veil)
	var tw := veil.create_tween()
	tw.tween_property(veil, "color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(veil.queue_free)


## Bir öğeyi kısa süre parlatıp normale döndürür (satın alma, değişim geri bildirimi).
static func pulse(item: CanvasItem) -> void:
	if item == null or not item.is_inside_tree():
		return
	item.modulate = Color(1.7, 1.5, 1.0)
	item.create_tween().tween_property(item, "modulate", Color.WHITE, 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Süslü altın ayraç: uçlara doğru solar, ortasında elmas taşır (bkz. ornament_rule.gd).
static func rule(r: Rect2) -> Control:
	return OrnamentRule.new(r)


## Panel boyutuna göre bir kez üretilen noktalı ışık-gölge kaplaması: üst kenar aydınlık, alt kenar karanlık.
## Aynı boyuttaki paneller (dört cadı paneli gibi) tek dokuyu paylaşır.
static var _panel_shades: Dictionary[Vector2i, ImageTexture] = {}

## Oyunun süslü panellerinin kaplama boyutları (panel boyutu - 4): tur ekranı sol / orta / cadı panelleri,
## pazar cadı paneli, duraklatma menüsü ve kurallar sayfası. Açılışta arka planda hazırlanır;
## listede olmayan bir boyut yine çalışır, yalnızca ilk çizimde üretilir.
const SHADE_SIZES: Array[Vector2i] = [
	Vector2i(136, 214), Vector2i(482, 100), Vector2i(113, 106), Vector2i(147, 120),
	Vector2i(216, 252), Vector2i(604, 340),
]


static func has_panel_shade(size: Vector2i) -> bool:
	return _panel_shades.has(size)


## Arka planda hazırlanmış kaplamayı yerleştirir (ana iş parçacığı önce üretmişse eskisi kalır).
static func store_panel_shade(size: Vector2i, texture: ImageTexture) -> void:
	if not _panel_shades.has(size):
		_panel_shades[size] = texture


static func _panel_shade(size: Vector2i) -> ImageTexture:
	if not _panel_shades.has(size):
		_panel_shades[size] = ImageTexture.create_from_image(panel_shade_image(size))
	return _panel_shades[size]


## Kaplamanın piksel verisi; paylaşılan duruma dokunmadığı için işçi iş parçacığında da çalışır.
static func panel_shade_image(size: Vector2i) -> Image:
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var band := mini(16, size.y / 3)
	for y in size.y:
		var strength := 0.0
		if y < band:
			strength = 1.0 - float(y) / band
		elif y >= size.y - band:
			strength = 1.0 - float(size.y - 1 - y) / band
		if strength <= 0.0:
			continue
		var tone := Color(1, 1, 1, 0.09) if y < band else Color(0, 0, 0, 0.16)
		for x in size.x:
			var cell: int = NightScene.BAYER[(y & 3) * 4 + (x & 3)]
			if strength > (cell + 0.5) / 16.0:
				img.set_pixel(x, y, tone)
	return img


## Paneli piksel süslerle donatır: iç kenarda ışık/gölge çizgisi, dört köşede altın
## L ayraç ve çerçevenin üstüne oturan küçük perçin. Panelin çocukları arasına en alta eklenir.
static func dress(panel: Control, accent := GOLD) -> void:
	var o := Control.new()
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.draw.connect(func():
		var w := o.size.x
		var h := o.size.y
		if w > 12.0 and h > 12.0:
			o.draw_texture(_panel_shade(Vector2i(int(w) - 4, int(h) - 4)), Vector2(2, 2))
		o.draw_rect(Rect2(2, 2, w - 4, 1), Color(1, 1, 1, 0.07))
		o.draw_rect(Rect2(2, 2, 1, h - 4), Color(1, 1, 1, 0.05))
		o.draw_rect(Rect2(2, h - 3, w - 4, 1), Color(0, 0, 0, 0.30))
		o.draw_rect(Rect2(w - 3, 2, 1, h - 4), Color(0, 0, 0, 0.22))
		var bracket := Color(accent, 0.8)
		for corner in 4:
			var left := corner % 2 == 0
			var top := corner < 2
			o.draw_rect(Rect2(4.0 if left else w - 9.0, 4.0 if top else h - 5.0, 5, 1), bracket)
			o.draw_rect(Rect2(4.0 if left else w - 5.0, 4.0 if top else h - 9.0, 1, 5), bracket)
			o.draw_rect(Rect2(1.0 if left else w - 3.0, 1.0 if top else h - 3.0, 2, 2), accent.lightened(0.35)))
	panel.add_child(o)
	panel.move_child(o, 0)


## Cadı gravürünü panelin köşesine soluk bir portre olarak yerleştirir (`alpha` ile canlanır).
static func witch_portrait(family: int, at: Vector2, alpha := 0.3) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.texture = Engraving.plate(family, Defs.Role.WITCH)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.position = at
	portrait.size = Vector2(32, 30)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.modulate.a = alpha
	return portrait


## Cadı özetleri (aile, günah, seviye) üçlüsüne göre saklanır: tur ekranı her yenilemede dört cadıyı,
## pazar ve deste dökümü ipuçları da aynı metinleri yeniden biçimlemesin.
static var _witch_texts: Dictionary[Vector3i, String] = {}


static func witch_summary(w: CardData) -> String:
	var empty := w.sin == Defs.Sin.NONE or w.level <= 0
	var key := Vector3i(int(w.family), 0 if empty else int(w.sin), 0 if empty else w.level)
	if _witch_texts.has(key):
		return _witch_texts[key]
	var head := "%s Cadısı" % Defs.FAMILY_NAMES[w.family]
	var text: String
	if empty:
		text = "%s\nBoş\n%s" % [head, WitchEffects.describe(Defs.Sin.NONE, 0)]
	else:
		text = "%s\n%s  Sv.%d\n%s" % [head, Defs.SIN_NAMES[w.sin], w.level, WitchEffects.describe(w.sin, w.level)]
	_witch_texts[key] = text
	return text
