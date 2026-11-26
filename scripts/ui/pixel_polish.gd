extends RefCounted
## Piksel cilası: kodla çizilen gravür, mühür ve kart sırtının üstüne profesyonel piksel sanatı teknikleri uygulanır.
##  - `blend_tones`   : komşu renk basamaklarının sınırında damalı geçiş (noktalı yumuşatma, bant yok).
##  - `rim_and_bounce`: ışığa dönük kenarlara parlak çizgi, gölge yüzeylere zeminden yansıyan soğuk ışık.
##  - `gold_glints`   : altın yüzeylerde dört kollu parıltı yıldızı (parlak altın pikselin üstünde).
##  - `family_crest`  : soyluların köşesinde boş kalan yere ailenin armasını kazır.
##  - `motes`         : motifin çevresinde süzülen ışık tozları.
##  - `bead_ring`     : inci dizisi (kart sırtında madalyonu çevreler).
## Hepsi saf işlevdir: yalnızca verilen resme / harf haritasına dokunur, sahne ağacını ve paylaşılan durumu kullanmaz,
## bu yüzden işçi iş parçacıklarında da çalışır. Aynı girdi her zaman aynı çıktıyı verir.

const RAMP := "smh"          # koyudan açığa boya basamakları (gölge, orta, ışık)
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const CREST_CLEAR := 4       # arma köşesinde en fazla bu kadar dolu piksel varsa basılır
const TWINKLE := Color(1.0, 0.97, 0.86)
# Parlak ışık tozlarının aileye özgü 3x3 biçimi (sıra `Defs.Family` ile aynı): kalp, alev, göz, hilal.
const MOTE_SHAPES := [
	["#.#", "###", ".#."],
	["..#", ".##", "###"],
	[".#.", "#.#", ".#."],
	["##.", "#..", "##."],
]


## Motifin harf haritasında `s`, `m`, `h` bölgelerinin sınırını damalı yumuşatır: açık bölgenin koyuya komşu
## pikselleri damada koyu tona, koyu bölgenin açığa komşu pikselleri damanın öbür yarısında açık tona geçer.
## Yalnızca üç komşusu aynı tonda olan (köşe ve ince çizgi olmayan) pikseller değişir; motifin boyutu aynı kalır.
static func blend_tones(motif: Array) -> Array[String]:
	var h := motif.size()
	var w := String(motif[0]).length()
	var cells := PackedByteArray()
	cells.resize(w * h)
	cells.fill(46)
	for y in h:
		var line: String = motif[y]
		for x in mini(w, line.length()):
			cells[y * w + x] = line.unicode_at(x)
	var out := cells.duplicate()
	for y in h:
		for x in w:
			var here := RAMP.find(char(cells[y * w + x]))
			if here < 0:
				continue
			var same := 0
			var darker := false
			var lighter := false
			for d in DIRS:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var there := RAMP.find(char(cells[ny * w + nx]))
				if there < 0:
					continue
				if there == here:
					same += 1
				elif there == here - 1:
					darker = true
				elif there == here + 1:
					lighter = true
			if same < 3 or darker == lighter:
				continue
			if darker and (x + y) % 2 == 0:
				out[y * w + x] = RAMP.unicode_at(here - 1)
			elif lighter and (x + y) % 2 == 1:
				out[y * w + x] = RAMP.unicode_at(here + 1)
	var rows: Array[String] = []
	for y in h:
		rows.append(out.slice(y * w, (y + 1) * w).get_string_from_ascii())
	return rows


## Kapalı (boya) pikselin komşusu mürekkep ya da boşsa o yön "açık"tır (bir yüzün kenarı).
static func _edge(img: Image, x: int, y: int, ink: Color) -> bool:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return true
	var px := img.get_pixel(x, y)
	return px.a < 0.5 or px.is_equal_approx(ink)


## Işık sol üsttendir: üst ya da sol kenarı açık boya pikseli parlar (ikisi birden açıksa köşe daha parlak),
## alt ya da sağ kenarı açık koyu pikseller zeminden yansıyan soğuk ışığı alır. Mürekkep ve boşluk değişmez.
static func rim_and_bounce(img: Image, ink: Color, dye: Color) -> void:
	var source := img.duplicate() as Image   # komşuluk hep özgün resimden okunur, yazılanlardan değil
	var bounce := Color.from_hsv(fposmod(dye.h + 0.08, 1.0), 0.45, 0.85)
	for y in range(1, img.get_height() - 1):
		for x in range(1, img.get_width() - 1):
			var px := source.get_pixel(x, y)
			if px.a < 0.95 or px.is_equal_approx(ink):
				continue
			var top := _edge(source, x, y - 1, ink)
			var left := _edge(source, x - 1, y, ink)
			if top or left:
				img.set_pixel(x, y, PixelArt.shade(px, 0.20 if top and left else 0.11))
			elif (_edge(source, x, y + 1, ink) or _edge(source, x + 1, y, ink)) and px.get_luminance() < 0.42:
				img.set_pixel(x, y, px.lerp(bounce, 0.22))


## Parlak altın (`light`) piksellerinden, dört komşusu da dolu olanları (iç yüzey) aday sayar ve tohuma göre
## `count` tanesine parıltı yıldızı koyar: merkez neredeyse beyaz, kollar bir ve iki piksel uzar.
static func gold_glints(img: Image, light: Color, salt: int, count := 2) -> void:
	var spots: Array[Vector2i] = []
	for y in range(2, img.get_height() - 2):
		for x in range(2, img.get_width() - 2):
			if not img.get_pixel(x, y).is_equal_approx(light):
				continue
			var inside := true
			for d in DIRS:
				inside = inside and img.get_pixel(x + d.x, y + d.y).a > 0.95
			if inside:
				spots.append(Vector2i(x, y))
	if spots.is_empty():
		return
	var chosen: Array[Vector2i] = []
	for k in mini(count, spots.size()):
		var at := spots[posmod(salt * 7 + k * 13 + k * k * 5, spots.size())]
		if at not in chosen:
			chosen.append(at)
			_twinkle(img, at)


static func _twinkle(img: Image, at: Vector2i) -> void:
	img.set_pixelv(at, TWINKLE)
	for d in DIRS:
		for reach in [1, 2]:
			var p: Vector2i = at + d * reach
			var below := img.get_pixelv(p)
			if below.a > 0.5:
				img.set_pixelv(p, below.lerp(TWINKLE, 0.7 if reach == 1 else 0.32))


## Ailenin armasını (`PixelArt` simgesi) dört köşeden en boş olanına basar. Köşe doluysa (en az dolu bile
## `CREST_CLEAR` pikseli aşıyorsa) hiçbir şey çizilmez: arma figürün üstünü hiç kapatmaz. Arma koyu bir
## çerçeveyle ve yarı saydam basılır, gravürün üstünde kazınmış bir mühür gibi okunur. Basılan köşeyi döndürür
## (basılmadıysa Vector2i(-1, -1)).
static func family_crest(img: Image, family: int, dye: Color, ink: Color) -> Vector2i:
	var glyph := PixelArt.glyph_image(PixelArt.FAMILY_KEYS[family])
	var gw := glyph.get_width()
	var gh := glyph.get_height()
	var best := Vector2i(-1, -1)
	var best_fill := 1 << 20
	for corner in 4:
		var at := Vector2i(1 if corner % 2 == 0 else img.get_width() - gw - 1, 1 if corner < 2 else img.get_height() - gh - 1)
		var fill := 0
		for y in range(-1, gh + 1):
			for x in range(-1, gw + 1):
				var p := at + Vector2i(x, y)
				if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height() and img.get_pixelv(p).a >= 0.5:
					fill += 1
		if fill < best_fill:
			best_fill = fill
			best = at
	if best_fill > CREST_CLEAR:
		return Vector2i(-1, -1)
	var body := dye.lightened(0.30)
	for y in range(-1, gh + 1):
		for x in range(-1, gw + 1):
			var edge := best + Vector2i(x, y)
			if _solid(glyph, x, y) or img.get_pixelv(edge).a >= 0.5:
				continue
			var touches := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					touches = touches or _solid(glyph, x + dx, y + dy)
			if touches:
				img.set_pixelv(edge, Color(ink, 0.7))
	for y in gh:
		for x in gw:
			var tone := glyph.get_pixel(x, y)
			if tone.a >= 0.5:
				img.set_pixelv(best + Vector2i(x, y), Color(body.r * tone.r, body.g * tone.r, body.b * tone.r, 0.82))
	return best


static func _solid(glyph: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < glyph.get_width() and y < glyph.get_height() and glyph.get_pixel(x, y).a >= 0.5


## Motifin çevresinde (elips üzerinde) `count` ışık tozu: her üçüncüsü parlak toz, kalanı soluk tek piksel.
## Parlak toz `family` verilmişse ailenin 3x3 biçimindedir (kalp, alev, göz, hilal), verilmemişse artı biçimlidir.
## Yalnızca boş pikselleri boyar; figürün üstüne hiçbir şey çizmez.
static func motes(img: Image, salt: int, color: Color, count := 7, family := -1) -> void:
	var center := Vector2(img.get_width(), img.get_height()) * 0.5
	var bright := color.lightened(0.5)
	for k in count:
		var bits := mix(salt * 31 + k)
		var angle := float(bits % 360) / 360.0 * TAU
		var radius := 17.0 + float((bits >> 9) % 14)
		var at := Vector2i((center + Vector2.from_angle(angle) * Vector2(radius * 1.05, radius * 0.95)).round())
		if at.x < 1 or at.y < 1 or at.x >= img.get_width() - 1 or at.y >= img.get_height() - 1 or img.get_pixelv(at).a >= 0.5:
			continue
		var strong := k % 3 == 0
		img.set_pixelv(at, Color(bright, 0.95 if strong else 0.60))
		if strong and family >= 0 and family < MOTE_SHAPES.size():
			_stamp_shape(img, MOTE_SHAPES[family], at - Vector2i.ONE, bright)
		elif strong:
			for d in DIRS:
				if img.get_pixelv(at + d).a < 0.5:
					img.set_pixelv(at + d, Color(color, 0.35))


## 3x3 biçimi `origin` köşesinden başlayarak yalnızca boş piksellere basar; ilk pikseli en parlaktır.
static func _stamp_shape(img: Image, shape: Array, origin: Vector2i, color: Color) -> void:
	for y in shape.size():
		var row: String = shape[y]
		for x in row.length():
			var p := origin + Vector2i(x, y)
			if row[x] == "#" and p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height() and img.get_pixelv(p).a < 0.5:
				img.set_pixelv(p, Color(color, 0.9) if x + y == 0 else Color(color, 0.62))


## Küçük tamsayı karması (konum seçimleri tohuma bağlı ama rastgele görünür; her çağrıda aynı sonucu verir).
static func mix(n: int) -> int:
	var x := (n * 2654435761) & 0x7fffffff
	x = ((x >> 13) ^ x) * 1274126177 & 0x7fffffff
	return (x >> 7) ^ x


## Merkez çevresinde `count` inci: her biri 2x2, sol üstü parlak, sağ altı koyu, ortası `body` renginde.
## `radius` pikseldir; resim sınırı dışına düşen inci atlanır. Altına bir piksellik gölge düşer.
static func bead_ring(img: Image, center: Vector2, radius: float, count: int, body: Color) -> void:
	for k in count:
		var at := Vector2i((center + Vector2.from_angle(k * TAU / count - PI / 2.0) * radius).floor())
		if at.x < 1 or at.y < 1 or at.x >= img.get_width() - 3 or at.y >= img.get_height() - 3:
			continue
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var tone := body
			if d == Vector2i(0, 0):
				tone = PixelArt.shade(body, 0.75)
			elif d == Vector2i(1, 1):
				tone = PixelArt.shade(body, -0.50)
			img.set_pixelv(at + d, tone)
		var shadow := at + Vector2i(1, 2)
		img.set_pixelv(shadow, img.get_pixelv(shadow).lerp(Color(0.04, 0.02, 0.08), 0.55))
		img.set_pixelv(shadow + Vector2i(1, 0), img.get_pixelv(shadow + Vector2i(1, 0)).lerp(Color(0.04, 0.02, 0.08), 0.35))
