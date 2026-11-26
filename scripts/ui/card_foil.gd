extends RefCounted
## Geliştirilmiş (foil) kartın yansıması: kâğıdı çapraz kesen noktalı (Bayer) ışık bantları ve yıldız kıvılcımlar.
## Katman, kartın aldığı toplam puan artışına göre üç kademedir: hafif altın, zengin altın, ve +6'dan itibaren
## bantların rengi altından gül ve camgöbeğine kayan prizma. Eskiden iki düz çizgiydi; şimdi tek bir 2x yoğunlukta
## dokudur (112x160), kart çizilirken yalnızca bir kez basılır.
## Saf işlevler: paylaşılan duruma dokunmaz, işçi iş parçacığında da çalışır, aynı girdiyle aynı resmi üretir.

const Polish := preload("res://scripts/ui/pixel_polish.gd")
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const SIZE := Vector2i(112, 160)
const PAPER := Rect2i(10, 10, 92, 140)    # bantlar yalnızca kâğıdın içinde, kenar kabartmasının dışına taşmaz
const TIERS := 3
const TIER_STEP := [1, 3, 6]               # kademe için gereken en az puan artışı
const GOLD := Color(0.97, 0.78, 0.30)
const WARM := Color(1.0, 0.93, 0.66)
const STAR_COUNT := [1, 2, 3]

static var _textures: Dictionary[int, ImageTexture] = {}


## Puan artışına göre foil kademesi (0 = foil yok).
static func tier_for(bonus: int) -> int:
	var tier := 0
	for i in TIERS:
		if bonus >= TIER_STEP[i]:
			tier = i + 1
	return tier


static func has_texture(tier: int) -> bool:
	return _textures.has(tier)


static func texture(tier: int) -> Texture2D:
	tier = clampi(tier, 1, TIERS)
	if not _textures.has(tier):
		_textures[tier] = ImageTexture.create_from_image(image(tier))
	return _textures[tier]


## Arka planda hazırlanmış dokuyu önbelleğe koyar (ana iş parçacığı önce üretmişse eskisi kalır).
static func store(tier: int, tex: ImageTexture) -> void:
	if not _textures.has(tier):
		_textures[tier] = tex


## Bandın rengi: kademe 1-2 altın, kademe 3 (prizma) bantın konumuna göre altın → gül → camgöbeği döner.
static func band_color(tier: int, along: float) -> Color:
	if tier >= 3:
		return Color.from_hsv(fposmod(0.10 + along * 0.0042, 1.0), 0.50, 1.0)
	return GOLD if tier == 1 else GOLD.lerp(WARM, 0.45)


static func image(tier: int) -> Image:
	tier = clampi(tier, 1, TIERS)
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for y in range(PAPER.position.y, PAPER.end.y):
		for x in range(PAPER.position.x, PAPER.end.x):
			var along := x * 0.72 + y            # köşegen koordinat: bantlar sol alttan sağ üste uzanır
			var wave := 0.5 + 0.5 * sin(along * 0.105 + tier * 0.9)
			var strength := smoothstep(0.62, 0.98, wave) * (0.55 + 0.15 * tier)
			var cell: int = BAYER[(y & 3) * 4 + (x & 3)]
			if strength > (cell + 0.5) / 16.0:
				img.set_pixel(x, y, Color(band_color(tier, along), 0.30 + 0.05 * tier))
			elif tier >= 2 and absf(wave - 0.5) < 0.012:
				img.set_pixel(x, y, Color(WARM, 0.55))   # bantların arasında ince parlak sırt çizgisi
	_stars(img, tier)
	return img


## Kademe arttıkça çoğalan dört kollu kıvılcımlar; yerleri kademeden türer (kart başına değil), tekrarlanabilir.
static func _stars(img: Image, tier: int) -> void:
	for k in STAR_COUNT[tier - 1]:
		var bits := Polish.mix(tier * 53 + k * 17 + 5)
		var at := Vector2i(PAPER.position.x + 8 + bits % (PAPER.size.x - 16), PAPER.position.y + 8 + (bits >> 9) % (PAPER.size.y - 16))
		img.set_pixelv(at, Color(1, 1, 0.92, 0.95))
		for d in Polish.DIRS:
			for reach in [1, 2]:
				var p: Vector2i = at + d * reach
				img.set_pixelv(p, Color(WARM, 0.62 if reach == 1 else 0.28))
