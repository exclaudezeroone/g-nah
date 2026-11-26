extends RefCounted
## Kart yüzünün durağan süsleri tek dokuya pişirilir: kâğıt, kenar kabartması, noktalı (dither)
## ışık-gölge geçişi, köşe kıvrımları, ortadaki resim yuvası ve tepelik.
## Aile ve cadı başına bir kez üretilir; kart her çizildiğinde onlarca dikdörtgen yerine tek doku çizilir.

const NightScene := preload("res://scripts/ui/night_scene.gd")
const Polish := preload("res://scripts/ui/pixel_polish.gd")
# Kart ekranda 56x80 mantıksal piksel yer kaplar; yüz 2x yoğunlukta (112x160) pişirilir.
const LOGICAL := Vector2i(56, 80)
const SIZE := Vector2i(112, 160)
const PAPER := Color(0.95, 0.90, 0.78)
const WITCH_PAPER := Color(0.20, 0.13, 0.30)
const WITCH_INNER := Color(0.25, 0.17, 0.37)
const GOLD := Color(0.97, 0.78, 0.30)
const WELL := Rect2i(20, 40, 72, 66)
# Köşe kıvrımı: '#' çizilir. Satırlar köşeden içeri doğru uzanır; doku yoğunluğuna `PixelArt.upscale` ile çıkarılır.
const CURL := ["####.", "#....", "#.##.", "#.#..", "....."]
# Yan süsler: artı yerine küçük baklava (5x5, yoğunluğa çıkarılınca 10x10)
const DIAMOND := ["..#..", ".###.", "#####", ".###.", "..#.."]
const FOX_SPOTS := 6        # kâğıdın yaşlanma lekesi sayısı (kâğıt rengi kart başına bir kez, aileye göre dağılır)
const FOX_BROWN := Color(0.42, 0.27, 0.10)

static var _faces: Dictionary[int, ImageTexture] = {}


static func face_key(family: int, witch: bool, royal := false) -> int:
	return family * 4 + (1 if witch else 0) + (2 if royal else 0)


## `royal`: Lethe, Prenses ve Kral kartları altın çerçeveli resim yuvası ve ek tepelik düğmeleri alır.
static func face(family: int, witch: bool, royal := false) -> Texture2D:
	var key := face_key(family, witch, royal)
	if _faces.has(key):
		return _faces[key]
	var tex := ImageTexture.create_from_image(face_image(family, witch, royal))
	_faces[key] = tex
	return tex


static func has_face(family: int, witch: bool, royal := false) -> bool:
	return _faces.has(face_key(family, witch, royal))


## Arka planda hazırlanmış yüzü önbelleğe koyar (ana iş parçacığı önce üretmişse eskisi kalır).
static func store_face(family: int, witch: bool, royal: bool, texture: ImageTexture) -> void:
	var key := face_key(family, witch, royal)
	if not _faces.has(key):
		_faces[key] = texture


## Kart yüzünün piksel verisi; paylaşılan duruma dokunmadığı için işçi iş parçacığında da çalışır.
static func face_image(family: int, witch: bool, royal := false) -> Image:
	var fam: Color = Defs.FAMILY_COLORS[family]
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	_notched(img, Rect2i(6, 6, SIZE.x - 12, SIZE.y - 12), WITCH_PAPER if witch else PAPER)
	if witch:
		_notched(img, Rect2i(9, 9, SIZE.x - 18, SIZE.y - 18), WITCH_INNER)
	_bevel_ring(img)
	_shade_paper(img, witch)
	_dotted_border(img, Color(GOLD if witch else fam, 0.35 if witch else 0.24))
	_corner_curls(img, Color(GOLD if witch else fam, 0.8 if witch else 0.55))
	_edge_diamonds(img, Color(GOLD if witch else fam, 0.7 if witch else 0.45))
	if not witch:
		_foxing(img, family)
		_worn_edges(img, family)
	_well(img, fam, witch, royal)
	return img


## Kâğıdın yaşlanma lekelerinin merkezleri: resim yuvasının dışında, çerçevenin içinde kalır; aileye göre farklı dağılır
## (dört ailenin kâğıdı birbirinin kopyası görünmesin) ama her üretimde aynıdır.
static func foxing_spots(family: int) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	var step := 0
	while spots.size() < FOX_SPOTS and step < 200:
		var mix := Polish.mix(family * 977 + step * 31 + 7)
		step += 1
		var at := Vector2i(16 + mix % (SIZE.x - 32), 16 + (mix >> 8) % (SIZE.y - 32))
		if not WELL.grow(4).has_point(at):
			spots.append(at)
	return spots


## Yaşlanma lekeleri: her biri merkezde koyu, kenarlara doğru damalı seyrelen kahverengi küçük bir leke.
static func _foxing(img: Image, family: int) -> void:
	for at in foxing_spots(family):
		var radius := 2 + Polish.mix(at.x * 131 + at.y) % 3
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var dist := Vector2(dx, dy).length()
				if dist > radius or (dist > radius * 0.6 and (dx + dy) % 2 != 0):
					continue
				_tint(img, at.x + dx, at.y + dy, Color(FOX_BROWN, 0.16 - 0.10 * dist / radius))


## Kâğıdın dış kenarı elden ele geçmiş gibi aşınır: kenar şeridinde seyrek, açık-koyu renk sıçramaları.
static func _worn_edges(img: Image, family: int) -> void:
	for k in 46:
		var mix := Polish.mix(family * 5003 + k * 17 + 3)
		var along := mix % (SIZE.x - 20) + 10
		var along_y := (mix >> 9) % (SIZE.y - 20) + 10
		var inset := 6 + (mix >> 17) % 2
		var spots := [Vector2i(along, inset), Vector2i(along, SIZE.y - 1 - inset), Vector2i(inset, along_y), Vector2i(SIZE.x - 1 - inset, along_y)]
		var at: Vector2i = spots[(mix >> 20) % 4]
		_tint(img, at.x, at.y, Color(FOX_BROWN, 0.30) if k % 3 != 0 else Color(1, 1, 1, 0.34))


static func _notched(img: Image, r: Rect2i, color: Color) -> void:
	img.fill_rect(Rect2i(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), color)
	img.fill_rect(Rect2i(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), color)


## Yalnızca dolu (kâğıt) piksellerin üstüne yarı saydam renk karıştırır; boşluğa dokunmaz.
static func _tint(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var base := img.get_pixel(x, y)
	if base.a > 0.0:
		img.set_pixel(x, y, base.lerp(Color(color, 1.0), color.a))


## Aile renkli dış halkanın üst/sol kenarı ışık, alt/sağ kenarı gölge alır: kart bir levha gibi kalınlaşır.
## Halka kâğıdın altından görünür; burada yalnızca yarı saydam ışık ve gölge pikselleri yazılır.
## Beş basamaklı geçiş (0.30 ... 0.07) kabartmayı mantıksal pikselden çok daha ince işler.
static func _bevel_ring(img: Image) -> void:
	var last_x := SIZE.x - 1
	var last_y := SIZE.y - 1
	var steps := [0.30, 0.24, 0.18, 0.12, 0.07]
	for k in steps.size():
		var a: float = steps[k]
		for i in range(3, last_x - 2):
			img.set_pixel(i, 1 + k, Color(1, 1, 1, a))
			img.set_pixel(i, last_y - 1 - k, Color(0, 0, 0, a))
		for j in range(3, last_y - 2):
			img.set_pixel(1 + k, j, Color(1, 1, 1, a))
			img.set_pixel(last_x - 1 - k, j, Color(0, 0, 0, a))


## Kâğıdın üstüne ışık, altına gölge; geçiş 4x4 Bayer matrisiyle noktalanır (piksel sanatı geçişi).
static func _shade_paper(img: Image, witch: bool) -> void:
	var light := Color(0.65, 0.55, 0.95) if witch else Color(1, 1, 1)
	var shade := Color(0, 0, 0) if witch else Color(0.35, 0.22, 0.08)
	_dither_fade(img, Rect2i(8, 8, SIZE.x - 16, 28), light, 0.55, 0.0)
	_dither_fade(img, Rect2i(8, 120, SIZE.x - 16, 33), shade, 0.0, 0.7)
	# kenarlarda da hafif karartma: kâğıdın ortası dışa göre daha aydınlık görünür
	for j in range(17, 144):
		for edge in [8, SIZE.x - 9]:
			if (j + edge) % 2 == 0:
				_tint(img, edge, j, Color(shade, 0.10))


static func _dither_fade(img: Image, r: Rect2i, color: Color, from_strength: float, to_strength: float) -> void:
	for y in r.size.y:
		var strength := lerpf(from_strength, to_strength, float(y) / maxf(1.0, r.size.y - 1.0))
		for x in r.size.x:
			var cell: int = NightScene.BAYER[((r.position.y + y) & 3) * 4 + ((r.position.x + x) & 3)]
			if strength > (cell + 0.5) / 16.0:
				_tint(img, r.position.x + x, r.position.y + y, Color(color, 0.20))


## Kâğıdın iç kenarında iki piksel dolu, iki piksel boş kesikli ince çerçeve.
static func _dotted_border(img: Image, color: Color) -> void:
	for x in range(12, SIZE.x - 12, 4):
		for k in 2:
			_tint(img, x + k, 8, color)
			_tint(img, x + k, SIZE.y - 9, color)
	for y in range(12, SIZE.y - 12, 4):
		for k in 2:
			_tint(img, 8, y + k, color)
			_tint(img, SIZE.x - 9, y + k, color)


## Etiketlerin bulunmadığı iki köşeye (sağ üst, sol alt) küçük kıvrım: kartın dört köşesi dengelenir.
static func _corner_curls(img: Image, color: Color) -> void:
	var curl := PixelArt.upscale(CURL)
	for corner in 2:
		var origin := Vector2i(SIZE.x - 12, 10) if corner == 0 else Vector2i(10, SIZE.y - 12)
		var dir := -1 if corner == 0 else 1
		var vdir := 1 if corner == 0 else -1
		for row in curl.size():
			var line: String = curl[row]
			for col in line.length():
				if line[col] == "#":
					_tint(img, origin.x + dir * col, origin.y + vdir * row, color)


## Resim yuvasının iki yanında, kâğıt kenarının ortasında küçük baklava süs.
static func _edge_diamonds(img: Image, color: Color) -> void:
	var diamond := PixelArt.upscale(DIAMOND)
	for cx in [15, SIZE.x - 16]:
		for row in diamond.size():
			var line: String = diamond[row]
			for col in line.length():
				if line[col] == "#":
					_tint(img, cx - line.length() / 2 + col, 72 - diamond.size() / 2 + row, color)


## Resim yuvası: soluk aile rengi zemin, çukur gölgesi, ince çerçeve, köşelerde altın düğmeler ve tepelik.
static func _well(img: Image, fam: Color, witch: bool, royal: bool) -> void:
	var r := WELL
	for y in r.size.y:
		for x in r.size.x:
			var notch := (x == 0 or x == r.size.x - 1) and (y == 0 or y == r.size.y - 1)
			if not notch:
				_tint(img, r.position.x + x, r.position.y + y, Color(fam, 0.14))
	var frame := Color(GOLD, 0.8) if royal else Color(fam, 0.55 if witch else 0.38)
	for x in range(1, r.size.x - 1):
		_tint(img, r.position.x + x, r.position.y, frame)
		_tint(img, r.position.x + x, r.end.y - 1, frame)
		# çukur gölgesi: üst dört satır karanlık, alt dört satır ışık (yuva kâğıda gömülü görünür)
		for k in 4:
			_tint(img, r.position.x + x, r.position.y + 1 + k, Color(0, 0, 0, 0.14 - 0.035 * k))
			_tint(img, r.position.x + x, r.end.y - 2 - k, Color(1, 1, 1, 0.13 - 0.03 * k))
	for y in range(1, r.size.y - 1):
		_tint(img, r.position.x, r.position.y + y, frame)
		_tint(img, r.end.x - 1, r.position.y + y, frame)
	# köşelerde 3x3 altın düğme: sol üstü parlak, sağ alt köşesi koyu
	var stud := GOLD if witch else GOLD.darkened(0.2)
	for corner in [r.position, Vector2i(r.end.x - 3, r.position.y), Vector2i(r.position.x, r.end.y - 3), r.end - Vector2i(3, 3)]:
		img.fill_rect(Rect2i(corner, Vector2i(3, 3)), stud)
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			img.set_pixelv(corner + d, stud.lightened(0.4 if d == Vector2i(0, 0) else 0.22))
		img.set_pixelv(corner + Vector2i(2, 2), stud.darkened(0.35))
	var crest := Color(fam, 0.75 if witch else 0.6)
	var mid := SIZE.x / 2
	for row in 6:
		for x in range(mid - 7 + row, mid - 7 + row + 15 - row * 2):
			_tint(img, x, 39 - row, crest)
	# tepelik taşı: iki piksel genişlikte, altı yukarı daralan altın damla
	for x in [mid - 1, mid]:
		img.set_pixel(x, 27, GOLD.lightened(0.3))
		img.set_pixel(x, 30, GOLD)
		img.set_pixel(x, 31, GOLD)
		_tint(img, x, 32, Color(GOLD, 0.55))
	for x in [mid - 2, mid - 1, mid, mid + 1]:
		img.set_pixel(x, 28, GOLD.lightened(0.12))
		img.set_pixel(x, 29, GOLD)
	for x in [mid - 3, mid + 2]:
		_tint(img, x, 29, Color(GOLD, 0.6))
		_tint(img, x, 30, Color(GOLD, 0.6))
	if royal:
		# soyluların tepeliğinde iki yan düğme: kartlar sıradan sayı kartlarından hemen ayrılır
		for sx in [mid - 12, mid + 11]:
			img.fill_rect(Rect2i(sx, 36, 2, 2), GOLD)
			_tint(img, sx, 35, Color(GOLD, 0.5))
			_tint(img, sx + 1, 35, Color(GOLD, 0.5))
			_tint(img, sx, 34, Color(GOLD, 0.25))
			_tint(img, sx + 1, 34, Color(GOLD, 0.25))
