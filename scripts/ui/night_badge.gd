extends RefCounted
## Sonsuz Gece rozeti: tur ekranında geceyi gösteren, 2x yoğunlukta (64x64 doku, 32x32 mantıksal) çizilmiş madalyon.
## Koyu mor gökte hilal ve yıldızlar, altın halka (geceler derinleştikçe gül ve kızıla döner), altta gece numarası
## için küçük bir levha. Numara `HandDiagram`ın 3x5 piksel yazı tipiyle basılır.
## Saf işlev: paylaşılan duruma dokunmaz, aynı girdiyle aynı resmi üretir.

const HandDiagram := preload("res://scripts/ui/hand_diagram.gd")
const Polish := preload("res://scripts/ui/pixel_polish.gd")
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const SIZE := Vector2i(64, 64)
const LOGICAL := Vector2(32, 32)
const CENTER := Vector2(31.5, 29.5)
const INK := Color("#1a1026")
const SKY_TOP := Color("#4a2a78")
const SKY_LOW := Color("#14091f")
const MOON := Color("#ffe9b0")
const MAX_SHOWN := 99                  # levhada en fazla iki hane gösterilir
const DEEP_NIGHT := 5                  # bu geceden sonra halka kızıla döner

static var _textures: Dictionary[int, ImageTexture] = {}


## Halkanın rengi: ilk geceler altın, derinleştikçe gül, DEEP_NIGHT'tan sonra kızıl (tehlike artar).
static func ring_color(night: int) -> Color:
	var gold := Color("#d9a441")
	var rose := Color("#d65f87")
	var blood := Color("#d6342f")
	var depth := clampf(float(night - 1) / float(DEEP_NIGHT - 1), 0.0, 1.0)
	return gold.lerp(rose, minf(depth * 2.0, 1.0)).lerp(blood, maxf(depth * 2.0 - 1.0, 0.0))


static func texture(night: int) -> Texture2D:
	night = clampi(night, 1, MAX_SHOWN)
	if not _textures.has(night):
		_textures[night] = ImageTexture.create_from_image(image(night))
	return _textures[night]


static func image(night: int) -> Image:
	night = clampi(night, 1, MAX_SHOWN)
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var ring := ring_color(night)
	_disc(img, ring)
	_stars(img, night)
	_crescent(img)
	_plaque(img, night, ring)
	return img


## Gökyüzü diski: dış koyu kenar, parlak halka ve içte yukarıdan aşağı koyulaşan damalı zemin.
static func _disc(img: Image, ring: Color) -> void:
	for y in SIZE.y:
		for x in SIZE.x:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(CENTER + Vector2(0.5, 0.5))
			if d > 31.0:
				continue
			if d > 29.5:
				img.set_pixel(x, y, INK)
			elif d > 26.5:
				# halka: sol üstte parlak, sağ altta gölgeli
				var lit := float(x + y) / float(SIZE.x + SIZE.y)
				img.set_pixel(x, y, PixelArt.shade(ring, 0.45 - lit * 0.95))
			elif d > 25.5:
				img.set_pixel(x, y, INK)
			else:
				var cell: int = BAYER[(y & 3) * 4 + (x & 3)]
				var fall := float(y) / float(SIZE.y)
				img.set_pixel(x, y, SKY_LOW if fall > (cell + 0.5) / 16.0 * 0.9 + 0.12 else SKY_TOP)


## Hilal: büyük açık daireden kaydırılmış koyu daire çıkarılır; sol kenar parlak, iç kenar yumuşak.
static func _crescent(img: Image) -> void:
	var outer := Vector2(29.0, 26.0)
	var cut := Vector2(36.0, 22.0)
	for y in range(8, 46):
		for x in range(10, 50):
			var p := Vector2(x + 0.5, y + 0.5)
			if p.distance_to(outer) > 13.0 or p.distance_to(cut) < 11.5:
				continue
			var edge := p.distance_to(cut) - 11.5
			var tone := MOON
			if p.distance_to(outer) > 11.6:
				tone = PixelArt.shade(MOON, -0.35)        # dış kenar gölge
			elif edge < 1.6:
				tone = PixelArt.shade(MOON, 0.55)          # iç kenar ışık
			elif (x + y) % 2 == 0 and p.x > outer.x - 3.0:
				tone = PixelArt.shade(MOON, -0.18)
			img.set_pixel(x, y, tone)


## Diskte dağılmış küçük yıldızlar; sayısı geceyle artar (en fazla 9), yerleri geceden türer.
static func _stars(img: Image, night: int) -> void:
	for k in mini(4 + night, 9):
		var bits := Polish.mix(night * 29 + k * 7 + 3)
		var at := Vector2i(14 + bits % 38, 8 + (bits >> 8) % 34)
		if Vector2(at).distance_to(CENTER) > 22.0 or img.get_pixelv(at).a < 0.5:
			continue
		var bright := k % 3 == 0
		img.set_pixelv(at, Color(1, 0.96, 0.82) if bright else Color(0.80, 0.72, 0.95, 0.85))
		if bright:
			for d in Polish.DIRS:
				img.set_pixelv(at + d, Color(1, 0.96, 0.82, 0.45))


## Gece numarası levhası: altta ortada altın kenarlı koyu şerit; sayı 3x5 yazı tipiyle iki kat büyütülerek yazılır.
static func _plaque(img: Image, night: int, ring: Color) -> void:
	var text := str(night)
	var width := HandDiagram.text_width(text) + 8
	var plate := Rect2i((SIZE.x - width) / 2, 46, width, 14)
	img.fill_rect(plate.grow(1), INK)
	img.fill_rect(plate, PixelArt.shade(ring, -0.55))
	img.fill_rect(Rect2i(plate.position, Vector2i(plate.size.x, 1)), PixelArt.shade(ring, 0.30))
	HandDiagram.draw_text(img, Vector2i(plate.position.x + 4, plate.position.y + 2), text, MOON)
