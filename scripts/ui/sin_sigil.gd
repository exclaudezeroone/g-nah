extends RefCounted
## Yedi günahın mühürleri: koyu disk, altın halka ve ortada günahın amblemi.
## Amblemler 9x9 bit haritadır; 2x yoğunluğa (18x18) çıkarılıp ışığa göre gölgelenir, disk 24 piksel çaplıdır
## ve ekranda 12x12 mantıksal piksel yer kaplar. Aynı dokuyu cadı gravürü, pazar teklifi, tur ekranı,
## bölüm tanıtımı ve bitiş ekranındaki Günah Yolu paylaşır; her günahın rengi `Defs.SIN_COLORS` içindedir.

const DISC := 24          # doku çapı (piksel)
const LOGICAL := 12       # ekrandaki varsayılan boyut (mantıksal piksel)
const EMBLEM_AT := 3      # 18x18 amblemin diskteki sol-üst ofseti
const INK := Color("#1d1328")
const GOLD := Color("#b48149")
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

# Her satır bir piksel sırasıdır; '#' dolu, '.' boş. Sıra `Defs.Sin` ile aynıdır (0 = Boş: amblemsiz).
const EMBLEMS := [
	[],
	[   # Öfke: yıldırım
		"......##.",
		".....###.",
		"....###..",
		"...###...",
		"..#######",
		"....###..",
		"...###...",
		"..###....",
		".##......",
	],
	[   # Açgözlülük: kesme elmas
		".........",
		"..#####..",
		".#######.",
		"#########",
		".###.###.",
		"..##.##..",
		"...###...",
		"....#....",
		".........",
	],
	[   # Kıskançlık: kirpikli, dikey gözbebekli göz
		".........",
		".........",
		".#..#..#.",
		"..#####..",
		".###.###.",
		"####.####",
		".###.###.",
		"..#####..",
		".........",
	],
	[   # Tembellik: kum saati (boşa akan zaman)
		"#########",
		".#.....#.",
		"..#...#..",
		"...#.#...",
		"....#....",
		"...###...",
		"..#####..",
		".#######.",
		"#########",
	],
	[   # Oburluk: çatal
		".#..#..#.",
		".#..#..#.",
		".#..#..#.",
		".#######.",
		"..#####..",
		"....#....",
		"....#....",
		"....#....",
		"...###...",
	],
	[   # Şehvet: kalp
		".##...##.",
		"####.####",
		"#########",
		"#########",
		".#######.",
		"..#####..",
		"...###...",
		"....#....",
		".........",
	],
	[   # Kibir: taç
		".........",
		"#...#...#",
		"##.###.##",
		"#########",
		"#########",
		"#.#.#.#.#",
		"#########",
		".........",
		".........",
	],
]

static var _textures: Dictionary[int, ImageTexture] = {}


static func valid(sin: int) -> bool:
	return sin > 0 and sin < EMBLEMS.size()


## Cadı kartının mühür gösterip göstermeyeceği: günahı olan ve seviyesi 1+ olan cadı.
static func of_witch(card: CardData) -> int:
	return card.sin if card != null and card.is_witch() and card.level > 0 else 0


static func texture(sin: int) -> Texture2D:
	if not _textures.has(sin):
		_textures[sin] = ImageTexture.create_from_image(image(sin))
	return _textures[sin]


static func has_texture(sin: int) -> bool:
	return _textures.has(sin)


## Arka planda hazırlanmış dokuyu önbelleğe koyar (ana iş parçacığı önce üretmişse eskisi kalır).
static func store_texture(sin: int, tex: ImageTexture) -> void:
	if not _textures.has(sin):
		_textures[sin] = tex


## Mührün piksel verisi. Sahne ağacına ve paylaşılan duruma dokunmaz, işçi iş parçacığında da çalışır.
## Dış kenar koyu mürekkep, onun içinde ışığa göre parlayan altın halka, sonra renkli koyu disk gelir.
## Disk, sol üstten sağ alta Bayer noktalarıyla kararır; amblem ışık alan kenarlarda parlak, gölge
## kenarlarında koyudur ve diske bir piksellik düşen gölge bırakır.
static func image(sin: int) -> Image:
	var img := Image.create_empty(DISC, DISC, false, Image.FORMAT_RGBA8)
	if not valid(sin):
		return img
	var color: Color = Defs.SIN_COLORS[sin]
	var mid := (DISC - 1) / 2.0
	var deep := _q(PixelArt.shade(color, -0.78))
	var lit := _q(PixelArt.shade(color, -0.55))
	for y in DISC:
		for x in DISC:
			var dx := x - mid
			var dy := y - mid
			var d := sqrt(dx * dx + dy * dy)
			if d > DISC / 2.0 - 0.3:
				continue
			if d > 10.4:
				img.set_pixel(x, y, INK)
			elif d > 8.4:
				var light := clampf(-(dx + dy) / (2.0 * mid), -1.0, 1.0)
				img.set_pixel(x, y, PixelArt.shade(GOLD, snappedf(light, 0.5) * 0.62))
			else:
				var glow := clampf(0.55 - (dx + dy) / (4.0 * mid), 0.0, 1.0)
				var cell: int = BAYER[(y & 3) * 4 + (x & 3)]
				img.set_pixel(x, y, lit if glow > (cell + 0.5) / 16.0 else deep)
	_ring_studs(img)
	var emblem: Array = PixelArt.upscale(EMBLEMS[sin])
	var shadow := _q(PixelArt.shade(color, -0.92))
	for y in emblem.size():
		var row: String = emblem[y]
		for x in row.length():
			if row[x] == "#" and not PixelArt._filled(emblem, x + 1, y + 1):
				var at := Vector2i(EMBLEM_AT + x + 1, EMBLEM_AT + y + 1)
				if _inside(at) and (img.get_pixelv(at).is_equal_approx(lit) or img.get_pixelv(at).is_equal_approx(deep)):
					img.set_pixelv(at, shadow)
	for y in emblem.size():
		var row: String = emblem[y]
		for x in row.length():
			if row[x] != "#":
				continue
			var tone := color
			if not PixelArt._filled(emblem, x, y - 1) or not PixelArt._filled(emblem, x - 1, y):
				tone = PixelArt.shade(color, 0.58)
			elif not PixelArt._filled(emblem, x + 1, y) or not PixelArt._filled(emblem, x, y + 1):
				tone = PixelArt.shade(color, -0.34)
			if _in_disc(Vector2i(EMBLEM_AT + x, EMBLEM_AT + y)):   # amblemin köşeleri diskin dışına taşmaz
				img.set_pixel(EMBLEM_AT + x, EMBLEM_AT + y, tone)
	_emblem_glow(img, emblem, color, shadow)
	_rim_glint(img, color, lit, deep)
	return img


## Amblem diskte kor gibi parlar: en yakın boş pikseller günahın rengine yarı yarıya, bir piksel ötesi damalı hafifçe boyanır.
## Amblemin düşen gölgesi ve diskin dışı (halka, mürekkep) bu ışımadan etkilenmez.
static func _emblem_glow(img: Image, emblem: Array, color: Color, shadow: Color) -> void:
	var mid := Vector2((DISC - 1) / 2.0, (DISC - 1) / 2.0)
	for y in range(-2, emblem.size() + 2):
		for x in range(-2, String(emblem[0]).length() + 2):
			if PixelArt._filled(emblem, x, y):
				continue
			var near := false
			var far := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					if PixelArt._filled(emblem, x + dx, y + dy):
						if absi(dx) + absi(dy) == 1:
							near = true
						else:
							far = true
			if not near and not (far and (x + y) % 2 == 0):
				continue
			var at := Vector2i(EMBLEM_AT + x, EMBLEM_AT + y)
			if not _inside(at) or Vector2(at).distance_to(mid) > 8.2:
				continue
			var below := img.get_pixelv(at)
			if not below.is_equal_approx(shadow):
				img.set_pixelv(at, below.lerp(color, 0.46 if near else 0.17))


## Halkada dört yönde 2x2 parlak altın düğme, köşegenlerde kararmış düğme: kart sırtındaki madalyonla aynı işçilik.
static func _ring_studs(img: Image) -> void:
	var mid := DISC / 2 - 1
	var far := DISC - 4
	for stud in [Vector2i(mid, 2), Vector2i(2, mid), Vector2i(far, mid), Vector2i(mid, far)]:
		var tone := PixelArt.shade(GOLD, 0.78 if stud.x + stud.y < DISC else -0.30)
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			if img.get_pixelv(stud + d).a > 0.0:
				img.set_pixelv(stud + d, tone)
	for diagonal in [Vector2i(5, 5), Vector2i(DISC - 6, 5), Vector2i(5, DISC - 6), Vector2i(DISC - 6, DISC - 6)]:
		if img.get_pixelv(diagonal).a > 0.0:
			img.set_pixelv(diagonal, PixelArt.shade(GOLD, -0.45))


## Diskin sol üst yayında dört piksellik parlama: mühür parlak bir cam gibi ışık alır. Renk, günahın rengine çalar.
static func _rim_glint(img: Image, color: Color, lit: Color, deep: Color) -> void:
	var shine := PixelArt.shade(color, 0.85)
	for at in [Vector2i(6, 7), Vector2i(7, 6), Vector2i(6, 8), Vector2i(8, 6)]:
		var below := img.get_pixelv(at)
		if below.is_equal_approx(lit) or below.is_equal_approx(deep):
			img.set_pixelv(at, below.lerp(shine, 0.55))


## Rengi 8 bite yuvarlar: görüntüden okunan piksel, yazılan renkle `is_equal_approx` ile eşleşebilsin.
static func _q(c: Color) -> Color:
	return Color.from_rgba8(c.r8, c.g8, c.b8)


static func _in_disc(at: Vector2i) -> bool:
	var mid := (DISC - 1) / 2.0
	return Vector2(at).distance_to(Vector2(mid, mid)) <= DISC / 2.0 - 0.3


static func _inside(at: Vector2i) -> bool:
	return at.x >= 0 and at.y >= 0 and at.x < DISC and at.y < DISC


## Mührü `at` noktasına `diameter` mantıksal piksel çapında çizer. `alpha` soluk (tamamlanmamış) halini verir;
## `shadow` mührün altına bir piksellik yumuşak gölge koyar (koyu panel üstünde mühür kabarık görünür).
static func stamp(ci: CanvasItem, sin: int, at: Vector2, diameter := float(LOGICAL), alpha := 1.0, shadow := true) -> void:
	if not valid(sin):
		return
	var rect := Rect2(at, Vector2(diameter, diameter))
	if shadow:
		ci.draw_texture_rect(texture(sin), Rect2(at + Vector2(0, 1), rect.size), false, Color(0, 0, 0, 0.42 * alpha))
	ci.draw_texture_rect(texture(sin), rect, false, Color(1, 1, 1, alpha))


## Paneller için hazır simge: `set_icon` ile günahı değişir, günah 0 ise gizlenir.
static func icon(sin: int, diameter := float(LOGICAL)) -> Control:
	var c := Control.new()
	c.size = Vector2(diameter, diameter + 1.0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("sin", sin)
	c.visible = valid(sin)
	c.draw.connect(func():
		var id := int(c.get_meta("sin"))
		if c.get_meta("glow", false) and valid(id):
			# elde olan cadının mührü arkasında günah renginde yumuşak bir hale taşır
			c.draw_circle(Vector2.ONE * diameter * 0.5, diameter * 0.66, Color(Defs.SIN_COLORS[id], 0.20))
			c.draw_circle(Vector2.ONE * diameter * 0.5, diameter * 0.58, Color(Defs.SIN_COLORS[id], 0.16))
		stamp(c, id, Vector2.ZERO, diameter))
	return c


## Mührün arkasındaki haleyi açar / kapatır (örn. cadı elde mi).
static func set_glow(c: Control, on: bool) -> void:
	if bool(c.get_meta("glow", false)) != on:
		c.set_meta("glow", on)
		c.queue_redraw()


## Simgenin günahını değiştirir; aynı günah verilirse yeniden çizdirmez.
static func set_icon(c: Control, sin: int) -> void:
	var next := sin if valid(sin) else 0
	if int(c.get_meta("sin")) != next:
		c.set_meta("sin", next)
		c.queue_redraw()
	c.visible = next > 0


## Puan notlarında ("Aşk Öfke: +3 çarpan") adı geçen günahlı cadıların aileleri: bir elin puanına hangi cadının
## katkı yaptığı buradan bulunur. `notes` Scoring/WitchEffects'in yazdığı satırlardır.
static func fired_families(witches: Array, notes: Array) -> Array[int]:
	var out: Array[int] = []
	for w: CardData in witches:
		if of_witch(w) == 0:
			continue
		var tag := "%s %s:" % [Defs.FAMILY_NAMES[w.family], Defs.SIN_NAMES[w.sin]]
		for note in notes:
			if String(note).begins_with(tag):
				out.append(w.family)
				break
	return out


## Türkçe büyük harf: i -> İ, ı -> I (Godot'un `to_upper` noktalı büyük İ'yi bilmez).
static func upper(text: String) -> String:
	return text.replace("i", "İ").to_upper()
