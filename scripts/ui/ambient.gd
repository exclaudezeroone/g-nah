extends Control
## Arka planın bütün süs hareketi tek yerde: toz pırıltısı, yükselen kor, yıldız ışıltısı,
## ayın nefesi ve kule pencerelerinin parıltısı. Önceden bunlar ~17 ayrı sonsuz tween'di.
## Burada tek bir sürücü saniyede 30 kez günceller (piksel sanatında fark edilmez),
## hareket gerçek saate bağlıdır (animasyon hızından etkilenmez) ve düşük işlemci modunda
## oyun boştayken ekran yenilemesi de bu hızda kalır. Hafif modda kor ve yıldızlar kapanır.

const Pace := preload("res://scripts/core/pace.gd")
const NightScene := preload("res://scripts/ui/night_scene.gd")
const TICK := 1.0 / 30.0
const MIST_W := 160                          # sis dokusu (2x ölçekle çizilir, yatayda kesintisiz döşenir)
const MIST_H := 22
const STREAK_PERIOD := 11.0                  # akan yıldız bu aralıkla geçer
const STREAK_LIFE := 0.7
const EMBER_COUNT := 12
const BAT_COUNT := 3
const BAT_FRAMES := [
	["#.....#", "##.#.##", ".#####.", "..#.#.."],   # kanatlar yukarıda
	["..#.#..", ".#####.", "##.#.##", "#.....#"],   # kanatlar aşağıda
]
const STAR_TINTS := [Color(0.95, 0.92, 0.80), Color(0.75, 0.85, 1.0), Color(1.0, 0.82, 0.62), Color(0.95, 0.78, 0.92)]
const EMBER_COLUMN_MIN := 8.0
const EMBER_COLUMN_SPAN := 622.0

var dust: Array = []                         # [Rect2, Color] çiftleri
var stars := PackedVector2Array()            # boşsa yıldız çizilmez
var halo: CanvasItem                         # ay: renk tonu yavaşça açılıp kapanır
var halo_tint := Color(1.12, 1.08, 1.0)
var lights: CanvasItem                       # kule pencereleri: saydamlık nefes alır
var mood := 0                                # 0 gece, 1 zafer (altın kıvılcım yağmuru), 2 yenilgi (kül)
var mist_tint := Color(0.62, 0.55, 0.82)
static var _mist: ImageTexture
static var _bat_textures: Array[Texture2D] = []
var _windows: Array[Rect2] = []
var _embers: Array[Color] = []
var _now := 0.0
var _next_tick := 0.0
var _par := Vector2.ZERO                     # fareyle yumuşatılmış sapma (-1..1): katmanlar farklı hızda kayar
var _halo_home := Vector2.ZERO
var _halo_known := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in EMBER_COUNT:
		_embers.append(UITheme.GOLD if i % 3 == 0 else (Defs.FAMILY_COLORS[i % 4] as Color).lightened(0.25))
	_now = Time.get_ticks_msec() * 0.001
	if mood == 1:
		mist_tint = Color(0.95, 0.78, 0.45)
	elif mood == 2:
		mist_tint = Color(0.70, 0.40, 0.42)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if now < _next_tick:
		return
	_next_tick = now + TICK * Pace.tick_scale()
	_now = now
	_follow_mouse()
	_breathe()
	queue_redraw()


## Fare ekranın neresindeyse katmanlar ona göre yumuşakça kayar: uzak gökyüzü bir yana,
## yakın sis ve kor öbür yana gider (paralaks). Hafif modda hareket durur.
func _follow_mouse() -> void:
	var aim := Vector2.ZERO
	if not Pace.lite and is_inside_tree():
		aim = ((get_viewport().get_mouse_position() - Vector2(320, 180)) / Vector2(320, 180)) \
			.clamp(Vector2(-1, -1), Vector2.ONE)
	_par = _par.lerp(aim, 0.1)


## Verilen derinlikteki katmanın piksele yuvarlanmış kayması (negatif: uzak, pozitif: yakın).
func _shift(depth: float) -> Vector2:
	return (_par * depth).round()


## Ay ve pencereler: saydamlık ve ton, saate bağlı kosinüs eğrisiyle.
func _breathe() -> void:
	var moon := halo as Control
	if moon != null:
		if not _halo_known:
			_halo_known = true
			_halo_home = moon.position
		moon.position = _halo_home + _shift(-2.0)
	if halo != null:
		var k := 0.5 - 0.5 * cos(_now * TAU / 6.0)
		halo.modulate = Color.WHITE.lerp(halo_tint, k)
	if lights != null:
		lights.modulate.a = 0.775 + 0.225 * cos(_now * TAU / 3.4)


func _draw() -> void:
	var gain := 0.775 + 0.225 * cos(_now * TAU / 4.8)
	draw_set_transform(_shift(2.0))
	for d in dust:
		var color: Color = d[1]
		color.a *= gain
		draw_rect(d[0], color)
	if Pace.lite:
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(Vector2.ZERO)
	if halo != null:
		_draw_shafts()
	if lights != null:
		_draw_blinks()
		_draw_wisps()
	draw_set_transform(_shift(-2.0))
	_draw_stars()
	# kademe 1'de en çok çizim komutu harcayan süsler (akan yıldız, yarasa, iki sis şeridi) kapanır
	if not stars.is_empty() and not Pace.reduced:
		_draw_streak()
		_draw_bats()
	draw_set_transform(Vector2.ZERO)
	if not Pace.reduced:
		_draw_mist(262.0, 3.0, 2.0, 0.11)
	draw_set_transform(_shift(5.0))
	_draw_embers()
	if mood != 0:
		_draw_mood()
	draw_set_transform(Vector2.ZERO)
	if not Pace.reduced:
		_draw_mist(312.0, -6.0, 6.0, 0.15)


## Aydan inen üç soluk ışık huzmesi: ayın rengini alır, her biri kendi hızında nefes alır.
func _draw_shafts() -> void:
	var apex := Vector2(528, 84) + _shift(-2.0)
	var glow := Color(0.95, 0.88, 0.65) * halo.self_modulate
	for i in 3:
		var pulse := 0.5 + 0.5 * sin(_now * TAU / (7.0 + i * 2.3) + i * 2.0)
		var spread := 34.0 + i * 30.0
		var foot := 330.0 - i * 150.0
		draw_colored_polygon(PackedVector2Array([apex + Vector2(-5, 0), apex + Vector2(5, 6),
			Vector2(foot + spread, 352), Vector2(foot - spread, 352)]), Color(glow, 0.02 + 0.03 * pulse))


## Kule pencereleri ara sıra titrer: her pencere kendi aralığında kısa süre kararır,
## bazen art arda iki kez (mum gibi). Karartma, taş renginde bir yama olarak çizilir.
func _draw_blinks() -> void:
	if _windows.is_empty():
		var top := 360.0 - NightScene.LAND_H * NightScene.SCREEN
		for w in NightScene.window_rects():
			# yama camı ve yanlara taşan ışığı kapatır; denizlik ve lento taş olarak kalır
			var at := Vector2(w.position) * NightScene.SCREEN + Vector2(-1, top)
			var extent := Vector2(w.size) * NightScene.SCREEN + Vector2(2, 0)
			_windows.append(Rect2(at, extent))
	var glass := Color(0.06, 0.04, 0.10, 0.88 * lights.modulate.a)
	for j in _windows.size():
		var phase := fposmod(_now + j * 2.3, 5.0 + (j % 4) * 1.7)
		if phase < 0.12 or (j % 3 == 0 and phase > 0.22 and phase < 0.30):
			draw_rect(_windows[j], glass)


## Birkaç saniyede bir gökyüzünü çizen akan yıldız: parlak baş ve sönen kuyruk.
## Konum, geçiş numarasından türetilir; saklanan durum yoktur.
func _draw_streak() -> void:
	var cycle := _now / STREAK_PERIOD
	var turn := floori(cycle)
	var age := (cycle - turn) * STREAK_PERIOD
	if age > STREAK_LIFE:
		return
	var f := age / STREAK_LIFE
	var start := Vector2(40.0 + fposmod(sin(turn * 91.7) * 43758.5, 1.0) * 380.0,
		12.0 + fposmod(sin(turn * 17.3) * 9437.2, 1.0) * 50.0)
	var dir := Vector2(1.0, 0.45).normalized()
	var head := start + dir * f * 160.0
	for k in 8:
		var fade := (1.0 - k / 8.0) * sin(f * PI)
		draw_rect(Rect2((head - dir * k * 4.0).round(), Vector2.ONE * (2.0 if k < 2 else 1.0)), Color(1.0, 0.95, 0.80, fade))


## Ayın önünden ve kulelerin üstünden geçen yarasalar: her biri kendi periyodunda ekranı baştan uca
## kateder, dalgalı bir yol izler ve kanat çırpar. Konum saatten türetilir; saklanan durum yoktur.
func _draw_bats() -> void:
	var color := Color(0.03, 0.015, 0.06, 0.92)
	for i in BAT_COUNT:
		var period := 17.0 + i * 6.0
		var f := fposmod(_now / period + i * 0.41, 1.0)
		var heading := 1.0 if i % 2 == 0 else -1.0
		var x := lerpf(-20.0, 660.0, f if heading > 0.0 else 1.0 - f)
		var y := 52.0 + i * 34.0 + 16.0 * sin(f * TAU * 3.0 + i * 1.7)
		var sprite := _bat_texture(int(_now * 7.0 + i) % BAT_FRAMES.size())
		draw_texture_rect(sprite, Rect2(Vector2(x, y).round(), sprite.get_size()), false, color)


static func _bat_texture(index: int) -> Texture2D:
	if _bat_textures.is_empty():
		for pattern: Array in BAT_FRAMES:
			var fine: Array = PixelArt.upscale(pattern)   # yarasa 2x yoğunlukta: kanat uçları yumuşar, ekrandaki boyut aynı kalır
			var width := String(fine[0]).length()
			var img := Image.create_empty(width, fine.size(), false, Image.FORMAT_RGBA8)
			for y in fine.size():
				var line: String = fine[y]
				for x in width:
					if line[x] == "#":
						img.set_pixel(x, y, Color.WHITE)
			_bat_textures.append(ImageTexture.create_from_image(img))
	return _bat_textures[index]


## Mezarlığın üstünde süzülen üç yeşil ruh ışığı: ağır ağır dolaşır, nabız gibi parlar ve arkalarında soluk iz bırakır.
func _draw_wisps() -> void:
	var glow := Color(0.55, 0.95, 0.62)
	for i in 3:
		var t := _now * (0.45 + i * 0.12) + i * 2.1
		var at := Vector2(318.0 + i * 26.0 + sin(t) * 10.0, 330.0 - (i % 2) * 9.0 + cos(t * 1.3) * 4.0).round()
		var pulse := 0.35 + 0.35 * sin(_now * 2.3 + i * 1.9)
		var trail := Vector2(-cos(t), sin(t * 1.3) * 0.4) * 3.0
		draw_rect(Rect2((at + trail * 2.0).round(), Vector2.ONE), Color(glow, pulse * 0.25))
		draw_rect(Rect2((at + trail).round(), Vector2.ONE), Color(glow, pulse * 0.45))
		draw_rect(Rect2(at + Vector2(-2, 0), Vector2(6, 2)), Color(glow, pulse * 0.25))
		draw_rect(Rect2(at + Vector2(0, -2), Vector2(2, 6)), Color(glow, pulse * 0.25))
		draw_rect(Rect2(at, Vector2(2, 2)), Color(glow.lightened(0.4), 0.55 + pulse * 0.4))


## Yatayda kesintisiz kayan noktalı sis şeridi. `speed` px/sn (negatif: ters yön),
## `depth` paralaks derinliği. Kayma 2 piksellik ızgaraya oturur: sis piksel sanatı gibi kalır.
func _draw_mist(y: float, speed: float, depth: float, alpha: float) -> void:
	var span := MIST_W * 2.0
	var shown := roundf(fposmod(_now * speed, span) / 2.0) * 2.0
	var x := fposmod(_shift(depth).x - shown, span) - span
	var tint := Color(mist_tint, alpha)
	while x < 640.0:
		draw_texture_rect(mist_texture(), Rect2(x, y, span, MIST_H * 2.0), false, tint)
		x += span


## Orta yoğun, kenarları seyrelen noktalı (Bayer) sis dokusu; iki yandan kesintisiz birleşir.
static func mist_texture() -> Texture2D:
	if _mist != null:
		return _mist
	var data := PackedByteArray()
	data.resize(MIST_W * MIST_H * 4)
	for y in MIST_H:
		var fade := 1.0 - absf(float(y) / (MIST_H - 1) * 2.0 - 1.0)
		for x in MIST_W:
			var u := float(x) / MIST_W * TAU
			var density := 0.5 + 0.28 * sin(u * 2.0 + y * 0.21) + 0.22 * sin(u * 5.0 - y * 0.37 + 1.7)
			var threshold: float = (NightScene.BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0
			if density * fade * 1.25 - 0.35 > threshold * 0.5:
				var at := (y * MIST_W + x) * 4
				data[at] = 255
				data[at + 1] = 255
				data[at + 2] = 255
				data[at + 3] = 255
	_mist = ImageTexture.create_from_image(Image.create_from_data(MIST_W, MIST_H, false, Image.FORMAT_RGBA8, data))
	return _mist


## Bitiş ekranı havası: zaferde yukarı süzülen altın kıvılcımlar, yenilgide aşağı savrulan kül.
func _draw_mood() -> void:
	var victory := mood == 1
	for i in 26:
		var duration := (3.0 + (i % 5) * 0.6) if victory else (7.0 + (i % 4) * 1.1)
		var cycle := (_now + i * 0.37) / duration
		var turn := floori(cycle)
		var f := cycle - turn
		var x := ember_column(i + 40, turn) + sin(f * TAU * 2.0 + i) * (4.0 if victory else 9.0)
		var y := lerpf(364.0, -8.0, f) if victory else lerpf(-8.0, 364.0, f)
		var alpha := sin(f * PI) * (0.85 if victory else 0.5)
		var color := UITheme.GOLD.lightened(0.15 * (i % 3)) if victory else Color(0.62, 0.40, 0.42)
		var at := Vector2(x, y).round()
		var big := i % 3 == 0
		draw_rect(Rect2(at, Vector2.ONE * (2.0 if big else 1.0)), Color(color, alpha))
		if victory and big and alpha > 0.5:
			draw_rect(Rect2(at + Vector2(-1, 0), Vector2(4, 1)), Color(color, alpha * 0.4))
			draw_rect(Rect2(at + Vector2(0, -1), Vector2(1, 4)), Color(color, alpha * 0.4))


## Yıldızlar dört renkte (sıcak beyaz, buz mavisi, kehribar, gül) parlar; parlak anda dört kol uca doğru incelip
## sönerek uzar ve çekirdeğin sol üst pikseli beyaza döner.
func _draw_stars() -> void:
	for i in stars.size():
		var s := stars[i]
		var a := 0.25 + 0.55 * absf(sin(_now * TAU / 7.0 + i * 1.3))
		var col := Color(STAR_TINTS[i % STAR_TINTS.size()], a)
		draw_rect(Rect2(s, Vector2(2, 2)), col)
		if a > 0.65:
			draw_rect(Rect2(s, Vector2.ONE), Color(1.0, 1.0, 0.95, a))
			for reach in 3:
				var arm := Color(col, a * (0.55 - 0.17 * reach))
				draw_rect(Rect2(s + Vector2(-1.0 - reach, 0.0), Vector2(1, 2)), arm)
				draw_rect(Rect2(s + Vector2(2.0 + reach, 0.0), Vector2(1, 2)), arm)
				draw_rect(Rect2(s + Vector2(0.0, -1.0 - reach), Vector2(2, 1)), arm)
				draw_rect(Rect2(s + Vector2(0.0, 2.0 + reach), Vector2(2, 1)), arm)


## Bir korun belirli bir döngüde yükseleceği sütun (x). Tanımlı bir sahte rastgelelik:
## aynı (kor, döngü) hep aynı sütunu verir, döngü değişince sütun değişir.
static func ember_column(index: int, turn: int) -> float:
	var noise := fposmod(sin(index * 12.9898 + turn * 78.233) * 43758.5453, 1.0)
	return EMBER_COLUMN_MIN + noise * EMBER_COLUMN_SPAN


## Her kor kendi periyodunda alttan üste süzülür; döngü başında sütunu yeniden seçilir.
## Sütun, (kor, döngü numarası) çiftinden türetilir: saklanacak durum ve geri çağrı yok.
func _draw_embers() -> void:
	for i in _embers.size():
		var delay := maxf(0.01, i * 0.7)
		var duration := 6.0 + float(i % 5)
		var cycle := _now / (delay + duration)
		var turn := floori(cycle)
		var age := (cycle - turn) * (delay + duration)
		if age < delay:
			continue
		var f := (age - delay) / duration
		var alpha := sin(f * PI) * 0.55
		if alpha < 0.02:
			continue
		var at := Vector2(ember_column(i, turn) + sin(f * TAU * 1.5 + i) * 5.0, lerpf(352.0, -6.0, f)).round()
		var side := 2.0 if i % 4 == 0 else 1.0
		draw_rect(Rect2(at, Vector2(side, side)), Color(_embers[i], alpha))
