extends RefCounted
## El masası: üstte işlenmiş ahşap/pirinç korkuluk, altında dokuma izli koyu keçe ve yanlara doğru kararan kenar.
## Doku 640x134 üretilir (eski 427x89 dokunun 1,5 katı), 640x134'lük alana birebir oturur;
## masa ekranın alt kısmını kaplar.

const NightScene := preload("res://scripts/ui/night_scene.gd")
const W := 640
const H := 134
const RAIL := [
	Color(0.86, 0.66, 0.32),   # üst parlak pirinç çizgi
	Color(0.74, 0.54, 0.27),   # pirinç ışık
	Color(0.58, 0.38, 0.20),   # pirinç altı sıcak geçiş
	Color(0.46, 0.29, 0.18),   # ahşap ışık
	Color(0.35, 0.22, 0.16),   # ahşap orta
	Color(0.24, 0.15, 0.13),   # ahşap gövde
	Color(0.13, 0.07, 0.11),   # alt koyu kenar
]
const SHADOW_ROWS := 12
const NAIL_STEP := 32
const NAIL_AT := 16

static var _texture: ImageTexture


static func texture() -> Texture2D:
	if _texture == null:
		_texture = ImageTexture.create_from_image(image())
	return _texture


## Arka planda hazırlanmış dokuyu yerleştirir (ana iş parçacığı önce üretmişse eskisi kalır).
static func store(texture: ImageTexture) -> void:
	if _texture == null:
		_texture = texture


## Masanın piksel verisi; paylaşılan duruma dokunmadığı için işçi iş parçacığında da çalışır.
static func image() -> Image:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var felt := Color(0.05, 0.03, 0.09, 0.55)
	img.fill(felt)
	_weave(img)
	_edge_falloff(img)
	_rail(img)
	_wood_grain(img)
	return img


## Keçe dokusu: iki piksel atlayan çapraz dokuma, hafif mor ve soluk.
static func _weave(img: Image) -> void:
	for y in range(RAIL.size() + SHADOW_ROWS, H):
		for x in W:
			if (x + y) % 6 == 0:
				img.set_pixel(x, y, Color(0.30, 0.22, 0.46, 0.14))
			elif (x - y + 600) % 12 == 0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.18))


## Yanlara ve alta doğru kararan noktalı kenar: masa ortada aydınlık, uçlarda derin görünür.
static func _edge_falloff(img: Image) -> void:
	for y in H:
		for x in W:
			var dx := absf(x - W / 2.0) / (W / 2.0)
			var dy := float(y) / H
			var strength := clampf(dx * dx * 0.9 + dy * dy * 0.35 - 0.15, 0.0, 1.0)
			var cell: int = NightScene.BAYER[(y & 3) * 4 + (x & 3)]
			if strength > (cell + 0.5) / 16.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.0, 0.0, 0.02, 0.8), 0.5))


## Üst korkuluk: yedi renkli şerit, altında noktalı gölge ve her 32 pikselde bir pirinç çivi.
static func _rail(img: Image) -> void:
	for y in RAIL.size():
		img.fill_rect(Rect2i(0, y, W, 1), RAIL[y])
	for y in range(RAIL.size(), RAIL.size() + SHADOW_ROWS):
		var strength := 1.0 - float(y - RAIL.size()) / SHADOW_ROWS
		for x in W:
			var cell: int = NightScene.BAYER[(y & 3) * 4 + (x & 3)]
			if strength > (cell + 0.5) / 16.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0.5))
	for x in range(NAIL_AT, W - 3, NAIL_STEP):
		# 3x2 çivi başı: sol yarısı parlak, sağ ucu pirinç, altında koyu gölge
		img.set_pixel(x, 2, Color(1.0, 0.90, 0.60))
		img.set_pixel(x + 1, 2, Color(1.0, 0.88, 0.55))
		img.set_pixel(x + 2, 2, Color(0.72, 0.52, 0.24))
		img.set_pixel(x, 3, Color(0.10, 0.05, 0.08))
		img.set_pixel(x + 1, 3, Color(0.10, 0.05, 0.08))
		img.set_pixel(x + 2, 3, Color(0.30, 0.19, 0.14))


## Korkuluğun ahşap şeritlerinde (4. ve 5. satır) sekiz piksellik açık damar kesikleri: tek renk şerit yerine
## işlenmiş tahta okunur. Kesik konumları sabit bir karmayla seçilir, her üretimde aynı çıkar.
static func _wood_grain(img: Image) -> void:
	for y in [3, 4]:
		var vein: Color = RAIL[y].lerp(Color(0.78, 0.55, 0.30), 0.35)
		for run in range(W / 8 + 1):
			if ((run * 7919 + y * 104729) % 13) < 3:
				for x in range(run * 8, mini(run * 8 + 8, W)):
					if y == 3 and x >= NAIL_AT and (x - NAIL_AT) % NAIL_STEP < 3:
						continue   # çivinin gölge pikseli ezilmesin
					img.set_pixel(x, y, vein)


## Masa görünümünü verir: tıklamayı engellemez, `rect` alanını doldurur.
static func build(rect: Rect2) -> TextureRect:
	var table := TextureRect.new()
	table.texture = texture()
	table.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	table.stretch_mode = TextureRect.STRETCH_SCALE
	table.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.position = rect.position
	table.size = rect.size
	return table
