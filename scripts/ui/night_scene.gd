extends RefCounted
## Menü ve bitiş ekranlarının gece manzarası: noktalı (dither) gökyüzü, hilal ay,
## yedi kuleli siluet ve her kulede o günahın renginde yanan pencere.
## Tüm dokular kodla üretilir ve bir kez önbelleğe alınır.

## Gökyüzü ve siluet ayla aynı yoğunlukta üretilir: bir doku pikseli bir mantıksal (640x360) piksele denk gelir.
## Kule yerleşimi (`TOWERS`, `STARS`, `MOON_X`) 320x180'lik mantıksal ızgarada kalır, çizim `D` katı ince yapılır.
const D := 2              # doku yoğunluğu: mantıksal ızgaranın kaç katı ince
const W := 320 * D        # gökyüzü ve siluet dokusunun genişliği
const SKY_H := 180 * D
const LAND_H := 72 * D    # siluet dokusunun yüksekliği (ekranın alt 144 pikseli)
const SCREEN := 640.0 / W # bir doku pikselinin ekrandaki (mantıksal) boyutu
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const SIN_GLOW := [
	Color(0.95, 0.30, 0.22), Color(0.98, 0.80, 0.30), Color(0.92, 0.38, 0.68), Color(0.62, 0.45, 0.95),
	Color(0.95, 0.55, 0.20), Color(0.40, 0.85, 0.45), Color(0.50, 0.62, 0.82),
]
# Kuleler: [sol x, genişlik, gövde yüksekliği, çatı yüksekliği (0 = mazgallı)]
const TOWERS := [
	[6, 14, 30, 20], [34, 10, 44, 16], [58, 18, 24, 0], [118, 12, 16, 10],
	[236, 12, 20, 12], [262, 18, 30, 0], [292, 14, 40, 22],
]
const HORIZON_GLOW := Color(0.45, 0.20, 0.40)   # ufukta soluk kızıl-mor parıltı
const HORIZON_ROW := 124                         # parıltının en yoğun olduğu gökyüzü satırı
const MOON_X := 264                              # ayın siluet dokusundaki yatay konumu (kuleler ışığı bu yönden alır)
const WINDOW := Vector2i(5, 7)                   # pencere (doku pikseli): dört gözlü, üstü kemerli
# Flama bezi (doku pikseli): direğin sağında rüzgârda uzanan sivri uç
const PENNANT := [
	"########",
	"#######.",
	"######..",
	"####....",
	"##......",
]
const GRAVE := [
	"..###..", ".#####.", "#######", "#######", "#######", "#######", "#######",
]
const CROSS := [
	"..#..", "..#..", "#####", "..#..", "..#..", "..#..", "..#..", "..#..",
]
const DEAD_TREE := [
	"..#.....#..", "..##...##..", "...#..##...", "#..##.#..#.", ".#.###.#.#.", "..####.##..",
	"...###.#...", "....###....", ".....##....", ".....##....", "....####...", "...######..",
]
const STARS := [Vector2(40, 18), Vector2(96, 40), Vector2(150, 12), Vector2(206, 30),
	Vector2(268, 56), Vector2(22, 70), Vector2(180, 64),
	# soluk ikinci kuşak: ay ve kule tepeleri dışında seyrek serpilmiş küçük yıldızlar
	Vector2(12, 8), Vector2(66, 26), Vector2(84, 6), Vector2(124, 34), Vector2(140, 58), Vector2(168, 24),
	Vector2(190, 8), Vector2(214, 50), Vector2(60, 52), Vector2(110, 74), Vector2(232, 94), Vector2(312, 92)]

static var _sky: ImageTexture
static var _moon: ImageTexture
static var _land: ImageTexture
static var _windows: ImageTexture


## Üstten alta 8 renk basamağı; basamaklar arası 4x4 Bayer matrisiyle noktalanır (ince doku: geçişler yumuşak okunur).
static func sky(top: Color, bottom: Color) -> Texture2D:
	if _sky != null:
		return _sky
	const STEPS := 8
	var palette: Array[Color] = []
	for i in STEPS:
		palette.append(top.lerp(bottom, float(i) / (STEPS - 1)))
	var data := PackedByteArray()
	for y in SKY_H:
		var f := float(y) / (SKY_H - 1) * (STEPS - 1)
		var base := mini(int(f), STEPS - 2)
		var frac := f - base
		# bir satırda desen her 4 pikselde tekrar eder: 4 pikseli üretip ikiye katlayarak çoğalt
		# (80 ekleme yerine 7 ekleme; fazlalık satır genişliğine kırpılır)
		var row := PackedByteArray()
		for x in 4:
			var threshold: float = (BAYER[(y & 3) * 4 + x] + 0.5) / 16.0
			var c: Color = palette[base + (1 if frac > threshold else 0)]
			var glow := maxf(0.0, 1.0 - absf(y - HORIZON_ROW * D) / (44.0 * D)) * 0.55
			if glow > (BAYER[((y + 2) & 3) * 4 + ((x + 2) & 3)] + 0.5) / 16.0:
				c = c.lerp(HORIZON_GLOW, 0.5)
			row.append_array(PackedByteArray([c.r8, c.g8, c.b8, 255]))
		while row.size() < W * 4:
			row.append_array(row.duplicate())
		row.resize(W * 4)
		data.append_array(row)
	_sky = ImageTexture.create_from_image(Image.create_from_data(W, SKY_H, false, Image.FORMAT_RGBA8, data))
	return _sky


## Hilal ay: parlak disk eksi kaydırılmış gölge diski; çevresinde noktalı hale.
static func moon() -> Texture2D:
	if _moon == null:
		_moon = ImageTexture.create_from_image(moon_image())
	return _moon


## Arka planda hazırlanmış ayı yerleştirir (ana iş parçacığı önce üretmişse eskisi kalır).
static func store_moon(texture: ImageTexture) -> void:
	if _moon == null:
		_moon = texture


## Ayın piksel verisi; paylaşılan duruma dokunmadığı için işçi iş parçacığında da çalışır.
## Ay 160x160 alana 160x160 doku olarak oturur (eski 80x80'in 2x yoğunluğu); ölçüler `MOON_D` ile büyür.
const MOON_D := 2.0
const MOON_SIZE := 160

static func moon_image() -> Image:
	var img := Image.create_empty(MOON_SIZE, MOON_SIZE, false, Image.FORMAT_RGBA8)
	var c := Vector2(MOON_SIZE / 2.0, MOON_SIZE / 2.0)
	var cut := c + Vector2(8, -4) * MOON_D
	for y in MOON_SIZE:
		for x in MOON_SIZE:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			var in_cut := p.distance_to(cut) < 16.5 * MOON_D
			if d < 18.0 * MOON_D and not in_cut:
				var rim := p.distance_to(cut) - 16.5 * MOON_D
				img.set_pixel(x, y, Color("#fff1c8") if rim < 2.0 * MOON_D else Color("#e2c98f"))
			elif d >= 18.0 * MOON_D and d < 38.0 * MOON_D:
				var strength := pow(1.0 - (d - 18.0 * MOON_D) / (20.0 * MOON_D), 2.0) * 0.5
				if strength > (BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0:
					img.set_pixel(x, y, Color(0.95, 0.85, 0.6, 0.30))
	_moon_surface(img, c, cut)
	return img


## Ay yüzeyi: noktalı koyu "deniz" lekeleri, kenarda gölge dişleri ve kenar parlamalı kraterler.
## Yalnızca ışıklı (kesilmemiş) hilal pikselleri boyanır.
static func _moon_surface(img: Image, c: Vector2, cut: Vector2) -> void:
	var sea := Color("#bfa56c")
	for y in img.get_height():
		for x in img.get_width():
			var p := Vector2(x + 0.5, y + 0.5)
			if img.get_pixel(x, y).a < 0.9 or p.distance_to(cut) < 19.0 * MOON_D:
				continue
			var patch := 0.5 + 0.5 * sin(x * 0.31 / MOON_D + 1.3) * sin(y * 0.27 / MOON_D - 0.6)
			if patch > 0.78 and patch * 0.85 > (BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0 + 0.4:
				img.set_pixel(x, y, sea)
	# [merkez, yarıçap]: koyu çanak, üst-sol kenarda aydınlık dudak
	for pit in [[Vector2(30, 46), 2], [Vector2(36, 54), 2], [Vector2(27, 38), 1], [Vector2(33, 31), 2], [Vector2(24, 50), 1]]:
		var at: Vector2 = pit[0] * MOON_D
		if at.distance_to(cut) < 19.0 * MOON_D or at.distance_to(c) > 17.0 * MOON_D:
			continue
		var radius := maxi(1, roundi(pit[1] * MOON_D))
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var dist := Vector2(dx, dy).length()
				if dist > radius + 0.4:
					continue   # yuvarlak çanak: kare blok değil
				var tone := Color("#a58a54")
				if dist >= radius - 1.2 and dx + dy <= -radius * 0.8:
					tone = Color("#fff1c8")   # ışığa dönük üst-sol dudak
				elif dx + dy >= radius * 0.6:
					tone = Color("#8c7443")   # çanağın gölgeli alt-sağ dibi
				img.set_pixel(int(at.x) + dx, int(at.y) + dy, tone)


## Kulenin mantıksal ızgaradaki (320x180) sınırı.
static func _tower_bounds(t: Array) -> Rect2i:
	var body_top: int = LAND_H / D - 8 - t[2]
	return Rect2i(t[0], body_top, t[1], t[2] + 8)


## Mantıksal dikdörtgeni doku piksellerine çevirir.
static func _hires(r: Rect2i) -> Rect2i:
	return Rect2i(r.position * D, r.size * D)


## Yedi kuleli koyu siluet: en arkada soluk dağ sırası, sonra sis sırtı, ay yönünden ışık alan
## tuğlalı kuleler, flamalar, kemerli pencere denizlikleri ve önde ölü ağaçlar, mezar taşları, çimen kıyısı.
static func skyline() -> Texture2D:
	if _land == null:
		_land = ImageTexture.create_from_image(skyline_image())
	return _land


## Arka planda hazırlanmış silueti yerleştirir (ana iş parçacığı önce üretmişse eskisi kalır).
static func store_skyline(texture: ImageTexture) -> void:
	if _land == null:
		_land = texture


## Siluetin piksel verisi; paylaşılan duruma dokunmadığı için işçi iş parçacığında da çalışır.
static func skyline_image() -> Image:
	var img := Image.create_empty(W, LAND_H, false, Image.FORMAT_RGBA8)
	var haze := Color(0.14, 0.09, 0.23)
	var stone := Color(0.06, 0.04, 0.10)
	var edge := Color(0.13, 0.09, 0.20)
	var moonlight := Color(0.62, 0.52, 0.55)
	_far_peaks(img)
	_haze_ridge(img, haze)
	for t: Array in TOWERS:
		var logical := _tower_bounds(t)
		var r := _hires(logical)
		img.fill_rect(Rect2i(r.position.x - 2 * D, LAND_H - 12 * D, r.size.x + 4 * D, 8 * D), stone)   # taş kaide
		img.fill_rect(r, stone)
		_masonry(img, r, stone)
		# ay yönündeki kenar ışık alır (sağdaki kulelerde sol kenar, soldakilerde sağ kenar)
		var lit_left := logical.position.x + logical.size.x / 2 > MOON_X
		var lit_x := r.position.x if lit_left else r.end.x - 1
		var lit_dir := 1 if lit_left else -1
		var lit_rows := r.size.y - 6 * D
		img.fill_rect(Rect2i(lit_x, r.position.y, 1, lit_rows), edge.lerp(moonlight, 0.35))
		img.fill_rect(Rect2i(lit_x + lit_dir, r.position.y, 1, lit_rows), edge.lerp(moonlight, 0.14))
		_moon_wash(img, r, lit_x, lit_dir, stone)
		if t[3] == 0:
			# mazgal dişleri
			for k in range(0, r.size.x, 4 * D):
				img.fill_rect(Rect2i(r.position.x + k, r.position.y - 2 * D, 2 * D, 2 * D), stone)
		else:
			_roof(img, r, t[3] * D, lit_dir, stone, edge.lerp(moonlight, 0.5))
			if logical.position.y - t[3] >= 7:   # en yüksek çatılar dokunun üstüne taşar, flama koymaya yer yok
				_pennant(img, r.position.x + (r.size.x >> 1), r.position.y - t[3] * D)
	for w in window_rects():
		img.fill_rect(Rect2i(w.position.x - 1, w.end.y, w.size.x + 2, 1), edge)                  # denizlik
		img.fill_rect(Rect2i(w.position.x - 1, w.position.y + 1, 1, w.size.y - 1), edge.lerp(stone, 0.4))   # çerçeve
		img.fill_rect(Rect2i(w.end.x, w.position.y + 1, 1, w.size.y - 1), edge.lerp(stone, 0.4))
		img.fill_rect(Rect2i(w.position.x + 1, w.position.y - 1, w.size.x - 2, 1), edge)         # lento: taş çerçeve
	img.fill_rect(Rect2i(0, LAND_H - 5 * D, W, 5 * D), stone)
	_graveyard(img, stone, edge)
	_ground_mist(img, haze)
	return img


## Sivri çatı: her satırda iki yandan daralır, soluk kiremit sıraları taşın düz karalığını kırar;
## ay yönündeki kenar sivri uç boyunca iki piksellik parlak bir sırt taşır.
static func _roof(img: Image, r: Rect2i, rows: int, lit_dir: int, stone: Color, ridge: Color) -> void:
	var tile := stone.lightened(0.07)
	var half := r.size.x / 2.0 - 0.5
	for row in rows:
		var inset := int(float(rows - row) / rows * half)
		var y := r.position.y - (rows - row)
		var left := r.position.x + inset
		var width := r.size.x - inset * 2
		img.fill_rect(Rect2i(left, y, width, 1), stone)
		if row % 4 == 2:
			for x in range(left, left + width):
				if (x + row / 4 * 3) % 5 == 0:
					img.set_pixel(x, y, tile)
		var ridge_x := left if lit_dir > 0 else left + width - 1
		img.set_pixel(ridge_x, y, ridge)
		if width > 3:
			img.set_pixel(ridge_x + lit_dir, y, ridge.lerp(stone, 0.55))


## Ay ışığı kule gövdesine vurur: ışıklı kenardan içeri altı sütun boyunca damalı (dither) açık taş,
## uzaklaştıkça seyrelir. Düz tek renk gövde yerine yüzey ışığa dönük yarıda hafifçe parlar.
static func _moon_wash(img: Image, r: Rect2i, lit_x: int, dir: int, stone: Color) -> void:
	var wash := stone.lerp(Color(0.62, 0.52, 0.55), 0.22)
	for k in range(2, 3 * D + 1):
		var x := lit_x + dir * k
		if x < r.position.x or x >= r.end.x:
			continue
		for y in range(r.position.y + 1, r.end.y - 7 * D):
			var cell: int = BAYER[(y & 3) * 4 + (x & 3)]
			if 15 - 2 * k > cell + 1:
				img.set_pixel(x, y, wash)


## Zemin sisi: kule diplerine ve mezarlığa doğru yoğunlaşan, damalı dağıtılmış mor sis.
## Yalnızca dolu pikselleri sise boyar; yukarıdan aşağıya yoğunluk artar, yakın plan uzak plandan ayrılır.
static func _ground_mist(img: Image, haze: Color) -> void:
	var top := LAND_H - 30 * D
	for y in range(top, LAND_H - 5 * D):
		var strength := float(y - top) / (25.0 * D)
		for x in W:
			var cell: int = BAYER[(y & 3) * 4 + (x & 3)]
			if strength * 0.9 > (cell + 0.5) / 16.0:
				var base := img.get_pixel(x, y)
				if base.a > 0.9:
					img.set_pixel(x, y, base.lerp(haze, 0.30))


## En arkadaki mavimsi dağ sırası; tepesi iki satır boyunca damalı noktalanır ve ay ışığı soluk bir
## kenar parlaması bırakır; sis sırtının arkasında kaybolur.
static func _far_peaks(img: Image) -> void:
	var far := Color(0.20, 0.13, 0.32)
	var rim := far.lerp(Color(0.45, 0.35, 0.62), 0.30)
	for x in W:
		var lx := x / float(D)
		var h := int((33.0 + 13.0 * sin(lx * 0.021 + 0.5) + 7.0 * sin(lx * 0.07 + 2.0) + 3.0 * sin(lx * 0.19)) * D)
		img.fill_rect(Rect2i(x, LAND_H - h, 1, h), far)
		if x % 2 == 0:
			img.set_pixel(x, LAND_H - h, Color(far, 0.0))   # tepe çizgisi kırpık: damalı kenar
			img.set_pixel(x, LAND_H - h + 1, rim)
		else:
			img.set_pixel(x, LAND_H - h, rim)


## Sis sırtı: dağların önündeki alçak tepeler; üst piksel sırası ay ışığıyla hafif açılır.
static func _haze_ridge(img: Image, haze: Color) -> void:
	var glint := haze.lerp(Color(0.45, 0.35, 0.62), 0.22)
	for x in W:
		var lx := x / float(D)
		var h := int((20.0 + 7.0 * sin(lx * 0.045) + 4.0 * sin(lx * 0.13 + 1.0)) * D)
		img.fill_rect(Rect2i(x, LAND_H - h, 1, h), haze)
		img.set_pixel(x, LAND_H - h, glint)


## Kule gövdesine tuğla sıraları: ince derz çizgileri ve satır satır kayan dikey derzler.
## Bazı tuğlalar bir ton açıktır; düz tek renk yerine işlenmiş taş okunur.
static func _masonry(img: Image, r: Rect2i, stone: Color) -> void:
	var joint := stone.lightened(0.10)
	var pale := stone.lightened(0.045)
	var course_h := 4 * D
	var brick_w := 6 * D
	var course := 0
	var y := r.position.y + 3 * D
	while y < r.end.y - 6 * D:
		img.fill_rect(Rect2i(r.position.x + D, y, r.size.x - 2 * D, 1), joint)
		var shift := course % 2 * 3 * D
		var brick := 0
		for x in range(r.position.x + 2 * D + shift, r.end.x - D, brick_w):
			img.fill_rect(Rect2i(x, y + 1, 1, course_h - 1), joint)
			var width := mini(brick_w - 1, r.end.x - D - (x + 1))
			if (course * 5 + brick * 3) % 7 == 0 and width > 0:
				img.fill_rect(Rect2i(x + 1, y + 1, width, course_h - 1), pale)
			brick += 1
		course += 1
		y += course_h


## Sivri çatının ucunda ince direk ve rüzgârda uzanan kızıl flama; bezin üst sırası ay ışığını yakalar.
static func _pennant(img: Image, x: int, y: int) -> void:
	var cloth := Color(0.34, 0.07, 0.14)
	var pole := Color(0.04, 0.025, 0.08)   # gökyüzüne karşı siluet: bezi çatıya bağlayan direk görünür kalır
	var height := PENNANT.size() + 9
	img.fill_rect(Rect2i(x, y - height, 1, height), pole)
	for row in PENNANT.size():
		var line: String = PENNANT[row]
		for col in line.length():
			if line[col] == "#":
				img.set_pixel(x + 1 + col, y - height + row, cloth.lerp(Color(0.62, 0.20, 0.28), 0.5) if row == 0 else cloth)


## Ön planda ölü ağaçlar, mezar taşları ve haçlar (2x yoğunlukta yumuşatılmış); zemin çizgisi çimen tutamlarıyla
## tırtıklanır. Ay sağdadır: taşların sağ ve üst kenarları ışık alır.
static func _graveyard(img: Image, stone: Color, edge: Color) -> void:
	var ground := LAND_H - 5 * D
	for x in W:
		var tuft := clampi(int((1.5 * sin(x * 0.55) + 1.0 * sin(x * 1.4) + 1.0) * D), 0, 3 * D)
		img.fill_rect(Rect2i(x, ground - tuft, 1, tuft), stone)
	for spot in [[93, DEAD_TREE], [158, GRAVE], [168, CROSS], [178, GRAVE], [205, DEAD_TREE], [152, CROSS]]:
		var shape: Array = PixelArt.upscale(spot[1])
		var left: int = spot[0] * D
		for y in shape.size():
			var row: String = shape[y]
			for x in row.length():
				if row[x] == "#":
					var at := Vector2i(left + x, ground - shape.size() + y)
					var lit := not PixelArt._filled(shape, x + 1, y) or (not PixelArt._filled(shape, x, y - 1) and x % 2 == 0)
					img.set_pixelv(at, edge if lit else stone)


## Her pencerenin siluet dokusundaki dikdörtgeni, sırayla (kule kule, yukarıdan aşağı).
## Hem pencere dokusunu çizmek hem de ambient'in tek tek söndürüp yakması için kullanılır.
static func window_rects() -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	for t: Array in TOWERS:
		var r := _tower_bounds(t)
		var cx := (r.position.x + (r.size.x >> 1)) * D
		for k in maxi(1, int(t[2] / 12.0)):
			rects.append(Rect2i(cx - 3, (r.position.y + 5 + k * 10) * D, WINDOW.x, WINDOW.y))
	return rects


## Pencerenin hangi kuleye ait olduğu (rengini belirler): `window_rects` ile aynı sırada.
static func window_tower(index: int) -> int:
	var seen := 0
	for i in TOWERS.size():
		seen += maxi(1, int(TOWERS[i][2] / 12.0))
		if index < seen:
			return i
	return TOWERS.size() - 1


## Kulelerin pencereleri: her kule bir günahın rengini taşır, ayrı dokuda olduğu için nefes alabilir.
## Pencere kemerli ve dört gözlüdür: koyu çıta haç çizer, her gözün ortasında daha parlak bir çekirdek yanar;
## cam dışına yanlardan ve üstten soluk bir ışık taşar.
static func windows() -> Texture2D:
	if _windows != null:
		return _windows
	var img := Image.create_empty(W, LAND_H, false, Image.FORMAT_RGBA8)
	var rects := window_rects()
	for j in rects.size():
		var glow: Color = SIN_GLOW[window_tower(j)]
		var w := rects[j]
		var at := w.position
		img.fill_rect(w, glow)
		img.set_pixelv(at, Color(0, 0, 0, 0))                          # kemer: üst köşeler yuvarlak
		img.set_pixelv(Vector2i(w.end.x - 1, at.y), Color(0, 0, 0, 0))
		var bar := PixelArt.shade(glow, -0.55)
		img.fill_rect(Rect2i(at.x + 2, at.y, 1, w.size.y), bar)
		img.fill_rect(Rect2i(at.x, at.y + 3, w.size.x, 1), bar)
		for core in [Vector2i(1, 1), Vector2i(3, 1), Vector2i(1, 5), Vector2i(3, 5)]:
			img.set_pixelv(at + core, PixelArt.shade(glow, 0.40))
		for dy in range(0, w.size.y):
			img.set_pixel(at.x - 1, at.y + dy, Color(glow, 0.30))
			img.set_pixel(w.end.x, at.y + dy, Color(glow, 0.30))
		for dx in range(1, w.size.x - 1):
			img.set_pixel(at.x + dx, at.y - 1, Color(glow, 0.20))
			img.set_pixel(at.x + dx, w.end.y, Color(glow, 0.16))
	_windows = ImageTexture.create_from_image(img)
	return _windows


static func _layer(tex: Texture2D, rect: Rect2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = rect.position
	tr.size = rect.size
	return tr


## Ay ve silueti `parent` içine ekler; ay `moon_tint` ile boyanır (yenilgide kızıl).
## Ayın nefesi, pencere parıltısı ve yıldız ışıltısı `ambient` sürücüsüne bağlanır:
## yıldızlar onun çiziminde, ay ve pencereler onun saatiyle canlanır.
static func populate(parent: Control, ambient, moon_tint := Color.WHITE) -> void:
	var halo := _layer(moon(), Rect2(448, 4, 160, 160))
	halo.self_modulate = moon_tint   # modulate nefes alma animasyonuna ayrılır
	parent.add_child(halo)
	ambient.halo = halo
	var points := PackedVector2Array()
	for star in STARS:
		points.append(star * 2.0)
	ambient.stars = points

	var land := _layer(skyline(), Rect2(0, 360.0 - LAND_H * SCREEN, 640, LAND_H * SCREEN))
	parent.add_child(land)
	var lights := _layer(windows(), land.get_rect())
	parent.add_child(lights)
	ambient.lights = lights
