extends RefCounted
## Cadı kartının seviye çerçevesi: Sv.3'ten itibaren kartın kenarına altın işlemeli bir çerçeve oturur ve
## seviye yükseldikçe zenginleşir. Sv.3-4 köşe pahları ve ince çizgi, Sv.5-6 günah renginde köşe mücevherleri
## ve yan baklavalar, Sv.7 köşelerde kıvrık süs, günah renginde ışıltılı çift çizgi ve kenar mücevherleri taşır.
## Böylece güçlenmiş cadı elde tek bakışta ayırt edilir. Mücevherler cadının günahının renginde parlar.
## Saf işlevler: paylaşılan duruma dokunmaz, işçi iş parçacığında da çalışır, aynı girdiyle aynı resmi üretir.

const SIZE := Vector2i(112, 160)
const MIN_LEVEL := 3
const INSET := 11                          # çerçevenin kâğıt kenarına uzaklığı (doku pikseli)
const GOLD := Color("#b48149")
const LIGHT := Color("#ffe1a1")
const INK := Color("#24182e")
const ARM := 10                            # köşe pahının kol uzunluğu

static var _textures: Dictionary[int, ImageTexture] = {}


## Seviyenin çerçeve kademesi: 0 = çerçeve yok, 1 (Sv.3-4), 2 (Sv.5-6), 3 (Sv.7).
static func tier_for(level: int) -> int:
	if level < MIN_LEVEL:
		return 0
	return 1 + (1 if level >= 5 else 0) + (1 if level >= Defs.MAX_WITCH_LEVEL else 0)


static func _key(tier: int, sin: int) -> int:
	return tier * 8 + clampi(sin, 0, 7)


## Çerçeve dokusu; çerçevesiz seviyede null.
static func texture(level: int, sin: int) -> Texture2D:
	var tier := tier_for(level)
	if tier == 0:
		return null
	var key := _key(tier, sin)
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(image(tier, sin))
	return _textures[key]


## Çerçevenin piksel verisi (kademe 1..3). Saydam zemin üstüne yalnızca çerçeve pikselleri yazılır.
static func image(tier: int, sin: int) -> Image:
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var jewel: Color = Defs.SIN_COLORS[clampi(sin, 0, Defs.SIN_COLORS.size() - 1)]
	var alpha: float = [0.0, 0.55, 0.75, 0.95][clampi(tier, 0, 3)]
	if tier >= 3:
		_halo(img, jewel)
	_hairline(img, alpha)
	_brackets(img)
	if tier >= 2:
		for corner in 4:
			_gem(img, _corner_point(corner, 7), jewel)
		for side in 2:
			_diamond(img, Vector2i(INSET if side == 0 else SIZE.x - 1 - INSET, SIZE.y / 2 + 4), jewel)
	if tier >= 3:
		for corner in 4:
			_curl(img, corner)
		_gem(img, Vector2i(SIZE.x / 2, SIZE.y - 1 - INSET), jewel)
	return img


## Çerçevenin dört köşesinden birinin `inset` kadar içindeki nokta (sol üst, sağ üst, sol alt, sağ alt).
static func _corner_point(corner: int, inset: int) -> Vector2i:
	var x := INSET + inset if corner % 2 == 0 else SIZE.x - 1 - INSET - inset
	var y := INSET + inset if corner < 2 else SIZE.y - 1 - INSET - inset
	return Vector2i(x, y)


## Çerçeve çizgisi: köşeleri kırpık ince altın dikdörtgen. Üst ve sol kenar ışık, alt ve sağ kenar gölge alır.
static func _hairline(img: Image, alpha: float) -> void:
	var r := Rect2i(INSET, INSET, SIZE.x - INSET * 2, SIZE.y - INSET * 2)
	for x in range(r.position.x + 2, r.end.x - 2):
		img.set_pixel(x, r.position.y, Color(LIGHT, alpha))
		img.set_pixel(x, r.end.y - 1, Color(PixelArt.shade(GOLD, -0.35), alpha))
	for y in range(r.position.y + 2, r.end.y - 2):
		img.set_pixel(r.position.x, y, Color(LIGHT, alpha))
		img.set_pixel(r.end.x - 1, y, Color(PixelArt.shade(GOLD, -0.35), alpha))


## Dört köşede L biçimli iki piksel kalınlığında parlak kol; dış kenarı koyu mürekkep çizgisiyle ayrılır.
static func _brackets(img: Image) -> void:
	for corner in 4:
		var origin := _corner_point(corner, 0)
		var dx := 1 if corner % 2 == 0 else -1
		var dy := 1 if corner < 2 else -1
		for k in ARM:
			var tone := PixelArt.shade(GOLD, 0.55 - 0.05 * k) if (dx > 0 and dy > 0) or k < 3 else PixelArt.shade(GOLD, 0.1 - 0.03 * k)
			for t in 2:
				img.set_pixelv(origin + Vector2i(k * dx, t * dy), tone)
				img.set_pixelv(origin + Vector2i(t * dx, k * dy), tone)
			img.set_pixelv(origin + Vector2i(k * dx, -dy), Color(INK, 0.7))
			img.set_pixelv(origin + Vector2i(-dx, k * dy), Color(INK, 0.7))
		img.set_pixelv(origin + Vector2i(-dx, -dy), Color(INK, 0.7))


## Köşe mücevheri: 4x4 günah renginde taş; sol üst parlak, sağ alt koyu, çevresinde koyu çerçeve.
static func _gem(img: Image, center: Vector2i, color: Color) -> void:
	for y in range(-3, 3):
		for x in range(-3, 3):
			var edge := x == -3 or x == 2 or y == -3 or y == 2
			if edge and (x == -3 or x == 2) and (y == -3 or y == 2):
				continue
			var tone := Color(INK, 0.85) if edge else color
			if not edge:
				if x + y <= -2:
					tone = color.lightened(0.55)
				elif x + y >= 0:
					tone = color.darkened(0.30)
			img.set_pixelv(center + Vector2i(x, y), tone)


## Yan baklava: kenar ortasında dört uçlu minik süs.
static func _diamond(img: Image, center: Vector2i, color: Color) -> void:
	for y in range(-3, 4):
		for x in range(-3, 4):
			var d := absi(x) + absi(y)
			if d == 3:
				img.set_pixelv(center + Vector2i(x, y), Color(INK, 0.85))
			elif d < 3:
				img.set_pixelv(center + Vector2i(x, y), color.lightened(0.45) if d == 0 else color)


## Sv.7 köşe kıvrımı: köşeden içeri uzanan, uca doğru sönen noktalı çeyrek yay.
static func _curl(img: Image, corner: int) -> void:
	var origin := _corner_point(corner, 0)
	var dx := 1 if corner % 2 == 0 else -1
	var dy := 1 if corner < 2 else -1
	for step in 22:
		var angle := step / 21.0 * PI * 0.5
		var at := origin + Vector2i(roundi(cos(angle) * 15.0) * dx, roundi(sin(angle) * 15.0) * dy)
		if step % 2 == 0:
			img.set_pixelv(at, Color(LIGHT, 0.85 - 0.5 * step / 21.0))


## Sv.7 ışıltısı: çerçevenin hemen dışında günah renginde soluk çift çizgi.
static func _halo(img: Image, color: Color) -> void:
	var r := Rect2i(INSET - 2, INSET - 2, SIZE.x - (INSET - 2) * 2, SIZE.y - (INSET - 2) * 2)
	for x in range(r.position.x + 2, r.end.x - 2):
		img.set_pixel(x, r.position.y, Color(color, 0.30))
		img.set_pixel(x, r.end.y - 1, Color(color, 0.30))
	for y in range(r.position.y + 2, r.end.y - 2):
		img.set_pixel(r.position.x, y, Color(color, 0.30))
		img.set_pixel(r.end.x - 1, y, Color(color, 0.30))
