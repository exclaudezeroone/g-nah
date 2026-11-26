extends TextureRect
## Tehlike kenarı: son el hedefe yetmiyorken ekranın kenarları kızıl bir nabızla atar.
## Oyuncuyu paniğe değil dikkate çağırır: kenar kararır, merkez temiz kalır.
## Kapalıyken görünmez ve işlemci harcamaz; geçiş yumuşaktır.

const Pace := preload("res://scripts/core/pace.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")
const TICK := 1.0 / 30.0
const PEAK := 0.55           # nabzın en parlak anındaki saydamlık
const FADE_SPEED := 2.5      # saniyede saydamlık değişimi (açılıp kapanma hızı)
const BEAT := 1.4            # kalp atışı süresi (sn); ses ve kenarın parlaması aynı saatten türer
const BEAT_PEAK := 0.25      # atışın en parlak anı (periyodun dörtte biri: sinüsün tepesi)

var active := false : set = _set_active
var _level := 0.0            # 0..1: efektin şu anki ağırlığı
var _next := 0.0
var _beat_count := 0         # son duyulan atışın numarası (her yeni numara bir "lub-dub" çalar)


func _init() -> void:
	texture = UITheme._vignette_texture()
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	self_modulate = Color(1.0, 0.18, 0.15)
	modulate.a = 0.0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


func _set_active(value: bool) -> void:
	if value and not active:
		_beat_count = beat_number(Time.get_ticks_msec() * 0.001)   # açılışta hemen değil, bir sonraki tepede çalar
	active = value
	set_process(true)


## Kalp atışı numarası: kenarın parlaklık tepesi geçildiğinde bir artar.
static func beat_number(now: float) -> int:
	return floori(now / BEAT - BEAT_PEAK)


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	_level = move_toward(_level, 1.0 if active else 0.0, delta * FADE_SPEED)
	if now >= _next:
		_next = now + TICK * Pace.tick_scale()
		# yavaş bir kalp atışı: iki kısa vuruş, sonra durgunluk
		var beat := pow(maxf(0.0, sin(now * TAU / BEAT)), 6.0)
		modulate.a = _level * PEAK * (0.45 if Pace.lite else 0.35 + 0.65 * beat)
		if active and _level > 0.5 and beat_number(now) != _beat_count:
			_beat_count = beat_number(now)
			Sfx.play("pulse")
	if _level <= 0.0 and not active:
		modulate.a = 0.0
		set_process(false)
