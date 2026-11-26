extends TextureRect
## Kartların durduğu masanın üstüne vuran sıcak mum ışığı: noktalı (dither) eliptik bir
## ışık havuzu. Toplamsal karışımla altındaki koyu zemini aydınlatır ve mum gibi titreşir.
## Titreşim saniyede 30 kez güncellenir; hafif modda ışık sabit kalır.

const Pace := preload("res://scripts/core/pace.gd")
const NightScene := preload("res://scripts/ui/night_scene.gd")
const W := 300                       # doku boyutu (2x ölçekle çizilir)
const H := 50
const TICK := 1.0 / 30.0

static var _texture: ImageTexture
var base_alpha := 0.2
var _next := 0.0


## `rect` alanını kaplayan, `tint` renginde ışık havuzu üretir.
static func create(rect: Rect2, tint := Color(1.0, 0.72, 0.38), alpha := 0.2) -> TextureRect:
	var glow := new()
	glow.texture = pool_texture()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.position = rect.position
	glow.size = rect.size
	glow.self_modulate = tint
	glow.base_alpha = alpha
	glow.modulate.a = alpha
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = blend
	return glow


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if now < _next:
		return
	_next = now + TICK * Pace.tick_scale()
	if Pace.lite:
		modulate.a = base_alpha
		return
	var flicker := 0.86 + 0.08 * sin(now * 6.3) + 0.05 * sin(now * 14.9 + 1.3) + 0.03 * sin(now * 23.1)
	modulate.a = base_alpha * flicker


## Merkezden kenara seyrelen elips: yoğun bölgede dolu nokta, sınırda yarı saydam nokta.
static func pool_texture() -> Texture2D:
	if _texture == null:
		_texture = ImageTexture.create_from_image(pool_image())
	return _texture


## Arka planda hazırlanmış dokuyu yerleştirir (ana iş parçacığı önce üretmişse eskisi kalır).
static func store_pool(texture: ImageTexture) -> void:
	if _texture == null:
		_texture = texture


## Işık havuzunun piksel verisi; paylaşılan duruma dokunmadığı için işçi iş parçacığında da çalışır.
static func pool_image() -> Image:
	var data := PackedByteArray()
	data.resize(W * H * 4)
	for y in H:
		var dy := (y + 0.5 - H / 2.0) / (H / 2.0)
		for x in W:
			var dx := (x + 0.5 - W / 2.0) / (W / 2.0)
			var strength := pow(maxf(0.0, 1.0 - sqrt(dx * dx + dy * dy)), 1.6)
			var threshold: float = (NightScene.BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0
			var alpha := 255 if strength * 0.9 > threshold else (70 if strength * 0.9 > threshold * 0.45 else 0)
			if alpha > 0:
				var at := (y * W + x) * 4
				data[at] = 255
				data[at + 1] = 255
				data[at + 2] = 255
				data[at + 3] = alpha
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, data)
