class_name PixelArt
extends RefCounted
## Piksel simgeleri (kod içi bitmap). Her simge tek renkli çizilir; ışık alan kenarlar parlak,
## gölgedeki kenarlar koyu verilir (bkz. `_glyph_texture`).

const GLYPHS := {
	"coin": [
		"..###..",
		".#####.",
		"###.###",
		"###.###",
		"###.###",
		".#####.",
		"..###..",
	],
	"ask": [
		".##.##.",
		"#######",
		"#######",
		".#####.",
		"..###..",
		"...#...",
	],
	"nefret": [
		"...#...",
		"..##...",
		"..###..",
		".#####.",
		"#######",
		".#####.",
		"..###..",
	],
	"korku": [
		"..###..",
		".#...#.",
		"##.#.##",
		".#...#.",
		"..###..",
	],
	"utanc": [
		"...#...",
		"..###..",
		".#####.",
		"#######",
		"#######",
		".#####.",
		"..###..",
	],
	"flame": [
		"...#...",
		"..##...",
		"..###.#",
		".######",
		"#######",
		"#######",
		".#####.",
		"..###..",
	],
	"cadi": [
		"...#...",
		"..###..",
		"..###..",
		".#####.",
		".#####.",
		"#######",
	],
}

const FAMILY_KEYS := ["ask", "nefret", "korku", "utanc"]


## Tüm piksel çizimlerin yoğunluk çarpanı: her mantıksal pikselin yerine 2x2 piksel çizilir (ör. 160x160 yerine 320x320).
## Varsayılan 1280x720 pencerede bir doku pikseli tam bir ekran pikseline denk gelir, düzensiz piksel kalınlığı oluşmaz.
## Doku büyür, ekrandaki boyut aynı kalır; ayrıntı artar.
const DENSITY := 2.0

## Aynı sembolün tüm renkleri ve ölçekleri tek bir dokuyu paylaşır.
static var _glyph_textures: Dictionary[String, ImageTexture] = {}


## Simgenin ekrandaki (mantıksal) boyutu: doku daha yoğun olsa da yer kaplaması değişmez.
static func glyph_size(key: String, scale: int) -> Vector2:
	var rows: Array = GLYPHS[key]
	return Vector2(String(rows[0]).length() * scale, rows.size() * scale)


## Satırlarla verilen bit haritayı 2x yoğunluğa çıkarır: EPX (Scale2x) her pikseli 2x2'ye böler, köşegenler
## ve kavisler basamak basamak yerine yumuşak çıkar. Boş zemin '.' karakteridir; sonuç (en * 2, boy * 2) boyutundadır.
static func upscale(rows: Array) -> Array[String]:
	var w := String(rows[0]).length()
	var h := rows.size()
	var cells := PackedByteArray()
	cells.resize(w * h)
	cells.fill(46)
	for y in h:
		var line: String = rows[y]
		for x in mini(w, line.length()):
			cells[y * w + x] = line.unicode_at(x)
	var big := _epx(cells, w, h)
	var result: Array[String] = []
	for y in h * 2:
		result.append(big.slice(y * w * 2, (y + 1) * w * 2).get_string_from_ascii())
	return result


## EPX: her pikseli 2x2'ye böler; dört komşusu uyuşan köşeleri komşunun değerini alır (kenarlar yumuşar).
static func _epx(src: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h * 4)
	for y in h:
		for x in w:
			var p := src[y * w + x]
			var a := src[(y - 1) * w + x] if y > 0 else 46
			var b := src[y * w + x + 1] if x < w - 1 else 46
			var c := src[y * w + x - 1] if x > 0 else 46
			var d := src[(y + 1) * w + x] if y < h - 1 else 46
			var at := y * 2 * w * 2 + x * 2
			out[at] = a if (c == a and c != d and a != b) else p
			out[at + 1] = b if (a == b and a != c and b != d) else p
			out[at + w * 2] = c if (d == c and d != b and c != a) else p
			out[at + w * 2 + 1] = d if (b == d and b != a and d != c) else p
	return out


## Simgenin (x, y) noktası dolu mu? Taşan koordinatlar boş sayılır.
static func _filled(rows: Array, x: int, y: int) -> bool:
	if y < 0 or y >= rows.size():
		return false
	var row: String = rows[y]
	return x >= 0 and x < row.length() and row[x] == "#"


## Renk basamağı: `t` < 0 rengi koyulaştırırken tonu mora, `t` > 0 aydınlatırken sıcak sarıya kaydırır
## (profesyonel piksel sanatında gölge soğuk, ışık sıcak olur; salt `darkened`/`lightened` rengi çamurlaştırır).
## `t` -1..1 aralığındadır; alfa korunur.
static func shade(color: Color, t: float) -> Color:
	var amount := clampf(absf(t), 0.0, 1.0)
	var target := 0.76 if t < 0.0 else 0.12
	var hue_gap := fposmod(target - color.h + 0.5, 1.0) - 0.5
	var hue := fposmod(color.h + hue_gap * amount * 0.20, 1.0)
	var sat := color.s
	var val := color.v
	if t < 0.0:
		sat = minf(1.0, sat * (1.0 + 0.25 * amount))
		val = val * (1.0 - 0.62 * amount)
	else:
		sat = sat * (1.0 - 0.45 * amount)
		val = val + (1.0 - val) * 0.70 * amount
	return Color.from_hsv(hue, sat, val, color.a)


## Gri tonlu doku: renk çarpanı olarak boyanır. Işık sol üsttendir: parlak kenar tam beyaz, gövde 0.88,
## ışığa sırtını dönen iç piksel (sağ-alt köşegeni boş) 0.76 ve damalı geçişle gölgeye bağlanır,
## alt/sağ kenar koyudur. Düz siluetler ışık alan küçük kabartmalar gibi görünür.
## Doku 2x yoğunluktadır (`upscale`); ekrandaki boyutu `glyph_size` belirler.
static func _glyph_texture(key: String) -> ImageTexture:
	if not _glyph_textures.has(key):
		_glyph_textures[key] = ImageTexture.create_from_image(glyph_image(key))
	return _glyph_textures[key]


## Simgenin gri tonlu piksel verisi (`_glyph_texture` bunu dokuya çevirir). Paylaşılan duruma dokunmaz,
## işçi iş parçacığında da çalışır; gravürdeki aile armaları da aynı resmi kullanır.
static func glyph_image(key: String) -> Image:
	var rows: Array = upscale(GLYPHS[key])
	var bitmap := Image.create_empty(String(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	bitmap.fill(Color.TRANSPARENT)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != "#":
				continue
			var tone := 0.88
			if not _filled(rows, x + 1, y + 1):
				tone = 0.76 if (x + y) % 2 == 0 else 0.88   # gölgeye damalı geçiş
			if not _filled(rows, x, y + 1) or not _filled(rows, x + 1, y):
				tone = 0.64
			if not _filled(rows, x, y - 1) or not _filled(rows, x - 1, y):
				tone = 1.0
			elif tone != 0.64 and not _filled(rows, x - 1, y - 1):
				tone = 0.96   # ışık köşesinin hemen içi: kenar parlaması bir piksel daha yumuşar
			bitmap.set_pixel(x, y, Color(tone, tone, tone, 1.0))
	return bitmap


static func draw_glyph(ci: CanvasItem, key: String, pos: Vector2, scale: int, color: Color) -> void:
	ci.draw_texture_rect(_glyph_texture(key), Rect2(pos, glyph_size(key, scale)), false, color)


## Köşeleri kırpılmış piksel dikdörtgen.
static func notched_rect(ci: CanvasItem, r: Rect2, color: Color) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), color)
	ci.draw_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), color)
