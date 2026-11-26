extends RefCounted
## El şemaları: her el türü dört minik kartla çizilir; eli oluşturan kartlar altın çerçeveyle yükselir,
## desene katılmayan kartlar kararıp aşağıda kalır. El rehberi kuralı okutmadan önce göze gösterir.
## Her şey 2x yoğunlukta kodla çizilir: kart kâğıdı, aile şeridi, aile simgesi ve 3x5 piksel rakam yazısı.
## Hepsi saf işlevdir (paylaşılan duruma dokunmaz), aynı girdiyle aynı resmi üretir.

const DENSITY := 2
const CARD_W := 26                 # kartın doku pikseli cinsinden eni ve boyu (mantıksal 13x19)
const CARD_H := 38
const GAP := 6
const LIFT := 4                    # desene katılan kartın yükselmesi
const COUNT := 4
const SIZE := Vector2((CARD_W * COUNT + GAP * (COUNT - 1)) / 2.0, (CARD_H + LIFT) / 2.0)   # ekrandaki mantıksal boyut
const INK := Color("#24182e")
const PAPER := Color(0.95, 0.90, 0.78)
const WITCH_PAPER := Color(0.25, 0.17, 0.37)
const GOLD := Color(0.97, 0.78, 0.30)
const COLD := Color(0.09, 0.06, 0.14)

# 3x5 piksel yazı tipi: kart köşesinde yazan değerler (L = Lethe, P = Prenses, K = Kral, C = Cadı)
const FONT := {
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", "###", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", "..#", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
	"P": ["###", "#.#", "###", "#..", "#.."],
	"K": ["#.#", "##.", "#..", "##.", "#.#"],
	"L": ["#..", "#..", "#..", "#..", "###"],
	"C": ["###", "#..", "#..", "#..", "###"],
}

# Her el türü için dört kart: [aile, değer, desene katılıyor mu]. Değer 0 = cadı, 1 = Lethe, 11 = Prenses, 12 = Kral.
const PATTERNS := {
	"high": [[1, 12, 1], [2, 8, 0], [0, 5, 0], [3, 3, 0]],
	"pair": [[0, 9, 1], [2, 9, 1], [1, 12, 0], [3, 4, 0]],
	"two_pair": [[0, 12, 1], [1, 12, 1], [2, 5, 1], [3, 5, 1]],
	"trips": [[0, 7, 1], [1, 7, 1], [3, 7, 1], [2, 3, 0]],
	"straight": [[0, 5, 1], [2, 6, 1], [1, 7, 1], [3, 2, 0]],
	"flush": [[2, 2, 1], [2, 6, 1], [2, 9, 1], [2, 12, 1]],
	"dynasty": [[1, 1, 1], [1, 11, 1], [1, 12, 1], [3, 4, 0]],
	"straight_flush": [[0, 5, 1], [0, 6, 1], [0, 7, 1], [0, 8, 1]],
	"sabbat": [[0, 0, 1], [1, 0, 1], [2, 0, 1], [3, 0, 1]],
	"quads": [[0, 7, 1], [1, 7, 1], [2, 7, 1], [3, 7, 1]],
}

static var _textures: Dictionary[String, ImageTexture] = {}


## Değerin kartta görünen yazısı.
static func rank_text(rank: int) -> String:
	match rank:
		0: return "C"
		Defs.RANK_LETHE: return "L"
		Defs.RANK_PRINCESS: return "P"
		Defs.RANK_KING: return "K"
	return str(rank)


## Yazının doku piksel cinsinden eni (her harf 3 piksel, aralarında 1 boşluk, 2 kat büyütülmüş).
static func text_width(text: String) -> int:
	return (text.length() * 4 - 1) * DENSITY


## 3x5 yazıyı `color` ile çizer; `at` sol üst köşedir. Bilinmeyen karakterler atlanır.
static func draw_text(img: Image, at: Vector2i, text: String, color: Color) -> void:
	var x := at.x
	for ch in text:
		if FONT.has(ch):
			var rows: Array = FONT[ch]
			for y in rows.size():
				var row: String = rows[y]
				for col in row.length():
					if row[col] == "#":
						img.fill_rect(Rect2i(x + col * DENSITY, at.y + y * DENSITY, DENSITY, DENSITY), color)
		x += 4 * DENSITY


## Şemanın piksel verisi. Bilinmeyen el türü için boş (saydam) resim döner.
static func image(hand_id: String) -> Image:
	var img := Image.create_empty(CARD_W * COUNT + GAP * (COUNT - 1), CARD_H + LIFT, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	if not PATTERNS.has(hand_id):
		return img
	var cards: Array = PATTERNS[hand_id]
	for i in cards.size():
		var spec: Array = cards[i]
		var hot: bool = spec[2] == 1
		_card(img, Vector2i(i * (CARD_W + GAP), 0 if hot else LIFT), spec[0], spec[1], hot)
	return img


static func texture(hand_id: String) -> Texture2D:
	if not _textures.has(hand_id):
		_textures[hand_id] = ImageTexture.create_from_image(image(hand_id))
	return _textures[hand_id]


## Desene katılan kartların sayısı (rehberin ipucu metni ve testler için).
static func hot_count(hand_id: String) -> int:
	var n := 0
	for spec: Array in PATTERNS.get(hand_id, []):
		n += spec[2]
	return n


## Tek minik kart: gölge, kâğıt, aile şeridi, aile simgesi ve değer. Katılmayan kart kararır.
static func _card(img: Image, at: Vector2i, family: int, rank: int, hot: bool) -> void:
	var witch := rank == 0
	var dye: Color = Defs.FAMILY_COLORS[family]
	var body := Rect2i(at, Vector2i(CARD_W, CARD_H))
	_notched(img, Rect2i(at + Vector2i(2, 2), body.size), Color(0, 0, 0, 0.38 if hot else 0.22))
	_notched(img, body, GOLD if hot else INK)
	_notched(img, body.grow(-1), WITCH_PAPER if witch else PAPER)
	# kâğıdın altı damalı kararır: kart düz bir levha gibi durmaz
	for y in range(CARD_H - 9, CARD_H - 1):
		for x in range(2, CARD_W - 2):
			if (x + y) % 2 == 0:
				_blend(img, at + Vector2i(x, y), Color(0.35, 0.22, 0.08) if not witch else Color.BLACK, 0.13)
	# aile şeridi: üst satır parlak, ışık sol üstten gelir
	img.fill_rect(Rect2i(at + Vector2i(2, 2), Vector2i(CARD_W - 4, 4)), dye)
	img.fill_rect(Rect2i(at + Vector2i(2, 2), Vector2i(CARD_W - 4, 1)), PixelArt.shade(dye, 0.45))
	img.fill_rect(Rect2i(at + Vector2i(2, 5), Vector2i(CARD_W - 4, 1)), PixelArt.shade(dye, -0.45))
	var glyph := PixelArt.glyph_image("cadi" if witch else PixelArt.FAMILY_KEYS[family])
	var tint := Color(0.97, 0.78, 0.30) if witch else dye
	var origin := at + Vector2i((CARD_W - glyph.get_width()) / 2, 8)
	for y in glyph.get_height():
		for x in glyph.get_width():
			var tone := glyph.get_pixel(x, y)
			if tone.a >= 0.5:
				img.set_pixelv(origin + Vector2i(x, y), Color(tint.r * tone.r, tint.g * tone.r, tint.b * tone.r, 1.0))
	var label := rank_text(rank)
	var ink := GOLD if witch else dye.darkened(0.45)
	draw_text(img, at + Vector2i((CARD_W - text_width(label)) / 2, 23), label, ink)
	if not hot:
		for y in body.size.y:
			for x in body.size.x:
				_blend(img, at + Vector2i(x, y), COLD, 0.52)


## Köşeleri kırpık dikdörtgen: dört köşe pikseli atlanır.
static func _notched(img: Image, r: Rect2i, color: Color) -> void:
	img.fill_rect(Rect2i(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), color)
	img.fill_rect(Rect2i(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), color)


## Yalnızca dolu pikselin üstüne `amount` oranında renk karıştırır; saydam zemine dokunmaz.
static func _blend(img: Image, at: Vector2i, color: Color, amount: float) -> void:
	var base := img.get_pixelv(at)
	if base.a > 0.0:
		img.set_pixelv(at, Color(base.lerp(Color(color, 1.0), amount), base.a))
