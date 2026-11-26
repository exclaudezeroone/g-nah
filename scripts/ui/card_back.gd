extends RefCounted
## Kart sırtı: koyu mor zemin, altın çift çerçeve, baklava kafes ve ortada göz amblemi.
## Deste yığınında ve menüdeki kart yelpazesinde kullanılır.

const Engraving := preload("res://scripts/ui/card_engraving.gd")
const Polish := preload("res://scripts/ui/pixel_polish.gd")
# Kart ekranda 56x80 mantıksal piksel yer kaplar; sırt 2x yoğunlukta (112x160) pişirilir.
const LOGICAL := Vector2i(56, 80)
const SIZE := Vector2i(112, 160)

static var _texture: ImageTexture


static func _frame(img: Image, r: Rect2i, color: Color) -> void:
	img.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x, 1), color)
	img.fill_rect(Rect2i(r.position.x, r.end.y - 1, r.size.x, 1), color)
	img.fill_rect(Rect2i(r.position.x, r.position.y, 1, r.size.y), color)
	img.fill_rect(Rect2i(r.end.x - 1, r.position.y, 1, r.size.y), color)


static func texture() -> Texture2D:
	if _texture == null:
		_texture = ImageTexture.create_from_image(image())
	return _texture


## Arka planda hazırlanmış dokuyu yerleştirir (ana iş parçacığı önce üretmişse eskisi kalır).
static func store(texture: ImageTexture) -> void:
	if _texture == null:
		_texture = texture


## Kart sırtının piksel verisi; paylaşılan duruma dokunmadığı için işçi iş parçacığında da çalışır.
static func image() -> Image:
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var ink := Color("#1a1026")
	var gold := Color("#b48149")
	var velvet := Color("#2c1a42")
	var lattice := Color("#3d2660")
	# dış koyu kenar, iki piksel kalınlığında altın çizgi, koyu altın çizgi, iç koyu kenar, kadife zemin (köşeler kırpık)
	for layer in [[0, ink], [1, gold], [3, PixelArt.shade(gold, -0.30)], [4, ink], [5, velvet]]:
		var inset: int = layer[0]
		var r := Rect2i(inset, inset, SIZE.x - inset * 2, SIZE.y - inset * 2)
		img.fill_rect(Rect2i(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), layer[1])
		img.fill_rect(Rect2i(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), layer[1])
	# baklava kafesi: kesişimlerde açık bir düğüm
	for y in range(10, SIZE.y - 10):
		for x in range(10, SIZE.x - 10):
			var down := (x + y) % 12 == 0
			var up := posmod(x - y, 12) == 0
			if down or up:
				img.set_pixel(x, y, PixelArt.shade(lattice, 0.30) if (down and up) else lattice)
	_shade_velvet(img)
	_frame(img, Rect2i(10, 10, SIZE.x - 20, SIZE.y - 20), PixelArt.shade(gold, -0.18))
	_frame(img, Rect2i(13, 13, SIZE.x - 26, SIZE.y - 26), PixelArt.shade(gold, -0.60))
	_gild_edges(img, gold)
	_corner_stars(img, gold)
	# merkez madalyonu: koyu disk, çift altın halka, göz amblemi
	var c := Vector2(SIZE.x / 2.0, SIZE.y / 2.0)
	for y in SIZE.y:
		for x in SIZE.x:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d < 30.0:
				img.set_pixel(x, y, ink if d < 26.5 else gold)
				if d >= 23.5 and d < 25.0:
					img.set_pixel(x, y, PixelArt.shade(gold, -0.36))
	var tones := {
		"i": ink, "s": Color("#5b3a2c"), "m": Color("#a8743f"),
		"h": Color("#e9b866"), "g": gold, "L": Color("#ffe1a1"),
	}
	var eye: Array = PixelArt.upscale(Engraving.EYE)
	for y in eye.size():
		var row: String = eye[y]
		for x in row.length():
			if tones.has(row[x]):
				var px := (SIZE.x - row.length()) / 2 + x
				var py := (SIZE.y - eye.size()) / 2 + y
				if Vector2(px + 0.5, py + 0.5).distance_to(c) < 25.5:
					img.set_pixel(px, py, tones[row[x]])
	_medallion_studs(img, c, gold)
	Polish.bead_ring(img, c, 35.0, 28, PixelArt.shade(gold, 0.10))   # madalyonu çevreleyen inci dizisi
	return img


## Kadife üstte açılır, altta kararır; geçiş Bayer matrisiyle noktalanır (kafes çizgileri de dahil).
static func _shade_velvet(img: Image) -> void:
	for y in range(8, SIZE.y - 8):
		var strength := 0.0
		if y < 43:
			strength = (43 - y) / 36.0
		elif y > 112:
			strength = (y - 112) / 40.0
		for x in range(8, SIZE.x - 8):
			var cell: int = Engraving.BAYER[(y & 3) * 4 + (x & 3)]
			if strength * 0.9 > (cell + 0.5) / 16.0:
				# ışık üstte soluk mor-pembeye, gölge altta lacivert-mora çalar (düz beyaz/siyah kadifeyi grileştirirdi)
				var tone := Color("#9a78c8") if y < 80 else Color("#0b0519")
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(tone, 0.22 if y < 80 else 0.18))


## Altın çizginin (iki piksel) üst/sol kenarı parlar, alt/sağ kenarı kararır: çerçeve işlenmiş metal gibi görünür.
static func _gild_edges(img: Image, gold: Color) -> void:
	for k in 2:
		var lit := 0.50 - 0.22 * k
		var dim := -0.40 + 0.14 * k
		for i in range(3, SIZE.x - 3):
			img.set_pixel(i, 1 + k, PixelArt.shade(gold, lit))
			img.set_pixel(i, SIZE.y - 2 - k, PixelArt.shade(gold, dim))
		for j in range(3, SIZE.y - 3):
			img.set_pixel(1 + k, j, PixelArt.shade(gold, lit - 0.1))
			img.set_pixel(SIZE.x - 2 - k, j, PixelArt.shade(gold, dim))


## Dört köşede dört uçlu altın yıldız: çerçevenin köşegen kafesle buluştuğu yer. Kollar uca doğru incelip kararır.
static func _corner_stars(img: Image, gold: Color) -> void:
	var arm := [gold, gold, gold, gold, PixelArt.shade(gold, -0.30), PixelArt.shade(gold, -0.55)]
	for corner in 4:
		var c := Vector2i(20 if corner % 2 == 0 else SIZE.x - 21, 20 if corner < 2 else SIZE.y - 21)
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var perp := Vector2i(dir.y, dir.x)
			for k in arm.size():
				img.set_pixelv(c + dir * (k + 1), arm[k])
			for k in 2:
				var side := PixelArt.shade(gold, -0.12 - 0.20 * k)
				img.set_pixelv(c + dir * (k + 1) + perp, side)
				img.set_pixelv(c + dir * (k + 1) - perp, side)
		for d in [Vector2i(1, 1), Vector2i(-1, -1), Vector2i(2, 2), Vector2i(-2, -2)]:
			img.set_pixelv(c + d, gold)
		for d in [Vector2i(1, -1), Vector2i(-1, 1)]:
			img.set_pixelv(c + d, PixelArt.shade(gold, -0.24))
		img.set_pixelv(c, PixelArt.shade(gold, 0.60))


## Madalyonun altın halkasında sekiz düğme: ana yönlerde 2x2 parlak, köşegenlerde 2x2 yarı koyu.
static func _medallion_studs(img: Image, c: Vector2, gold: Color) -> void:
	for k in 8:
		var dir := Vector2.from_angle(k * TAU / 8.0)
		var at := Vector2i((c + dir * 28.0).floor())
		var tone := PixelArt.shade(gold, 0.60) if k % 2 == 0 else PixelArt.shade(gold, -0.24)
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			img.set_pixelv(at + d, tone)
		if k % 2 == 0:
			img.set_pixelv(at, PixelArt.shade(gold, 0.85))
