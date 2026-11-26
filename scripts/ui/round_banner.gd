extends Control
## Bölümün ilk turunda ve her Patron turunda ekranın ortasından geçen tanıtım bandı: günahın mührü,
## adı ve (Patron turunda) o turun özel kuralı. Patron kuralı daha önce yalnızca alt köşedeki küçük kızıl
## yazıdan okunuyordu; band kuralı tur başlamadan, mührüyle birlikte göze sokar. Oyunu bekletmez:
## fare olaylarını yutmaz, herhangi bir tuş ya da tıklama bandı hemen kapanışa alır.

const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const Pace := preload("res://scripts/core/pace.gd")
const Sfx := preload("res://scripts/ui/sfx.gd")

const BAND_Y := 124.0
const BAND_H := 60.0
const DURATION := 2.3     # toplam süre (sn): giriş, bekleme, çıkış
const ENTER := 0.16       # süreye oranla giriş bitişi
const EXIT := 0.80        # süreye oranla çıkışın başlangıcı
const SEAL := 44.0        # bandın solundaki mührün çapı
const MIN_SKIP_AGE := 0.4 # girişin hemen başında basılan tuş bandı kapatmaz (tur başlatma tuşu olabilir)

var _plan := {}
var _age := 0.0


## Bu tur için tanıtım gerekir mi? Bölümün ilk turu ve Patron turu tanıtılır; ara tur sessiz geçer.
## Dönen sözlük: sin, title, sub, boss. Gerekmiyorsa boş sözlük.
static func plan(run: RunState) -> Dictionary:
	if run.stage != 0 and not run.is_boss():
		return {}
	var sin: Defs.Sin = run.boss_sin()
	var shown: String = SinSigil.upper(Defs.SIN_NAMES[sin])
	if run.is_boss():
		return {"sin": sin, "boss": true, "title": "PATRON  ·  " + shown,
			"sub": RunState.night_prefix(run.night) + run.boss_text().trim_prefix("PATRON: ") + "   ·   Hedef %d" % run.target_for(run.ante, run.stage)}
	return {"sin": sin, "boss": false, "title": shown + " BÖLÜMÜ",
		"sub": "%sBölüm %d / %d   ·   Patron kuralı: %s" % [RunState.night_prefix(run.night), run.ante + 1, RunState.ANTE_COUNT,
			RunState.boss_rule(sin as Defs.Sin).trim_prefix("PATRON: ")]}


## Gerekiyorsa bandı `parent` üstüne koyar ve döndürür; gerekmiyorsa null.
static func attach(parent: Control, run: RunState) -> Control:
	var info := plan(run)
	if info.is_empty():
		return null
	var banner := new()
	banner._plan = info
	banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(banner)
	Sfx.play("gong_boss" if info["boss"] else "gong")   # bölüm açılışı gongla, Patron gerilimle duyurulur
	return banner


## Zaman çizgisi: 0..1 arası ilerleme (giriş / bekleme / çıkış fazlarını `_draw` ayırır).
static func progress(age: float) -> float:
	return clampf(age / DURATION, 0.0, 1.0)


## Giriş ve çıkışta bandın ne kadarının açık olduğu (0..1): ortadan açılır, ortada kapanır.
static func openness(t: float) -> float:
	if t < ENTER:
		return ease(t / ENTER, 0.35)
	if t > EXIT:
		return ease(1.0 - (t - EXIT) / (1.0 - EXIT), 0.35)
	return 1.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	queue_redraw()


func _input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed)
	if pressed and _age > MIN_SKIP_AGE and progress(_age) < EXIT:
		_age = DURATION * EXIT


func _draw() -> void:
	if _plan.is_empty():
		return
	var t := progress(_age)
	var open := openness(t)
	var boss: bool = _plan["boss"]
	var sin: int = _plan["sin"]
	var accent: Color = UITheme.BAD.lightened(0.15) if boss else UITheme.GOLD
	var half := BAND_H * 0.5 * open
	var mid := BAND_Y + BAND_H * 0.5
	var band := Rect2(0.0, mid - half, size.x, half * 2.0)
	draw_rect(band, Color(0.03, 0.015, 0.06, 0.88))
	# aile renginde incecik şerit ve altın çift çizgi: bant bir sayfa başlığı gibi çerçevelenir
	draw_rect(Rect2(band.position.x, band.position.y, band.size.x, 1.0), accent)
	draw_rect(Rect2(band.position.x, band.position.y + 2.0, band.size.x, 1.0), Color(accent, 0.35))
	draw_rect(Rect2(band.position.x, band.end.y - 1.0, band.size.x, 1.0), accent)
	draw_rect(Rect2(band.position.x, band.end.y - 3.0, band.size.x, 1.0), Color(accent, 0.35))
	if open < 0.98:
		return   # yalnızca çizgiler açılır; içerik bant tamamen açılınca gelir
	var fade := clampf(minf(t / (ENTER * 2.0), (1.0 - t) / (1.0 - EXIT)), 0.0, 1.0)
	_draw_sweep(t, band)
	var breath := 0.0 if Pace.reduced else snappedf(sin_wave(t), 1.0)   # mühür tam piksel adımlarla yükselip iner
	var seal_at := Vector2(86.0, mid - SEAL * 0.5 - breath)
	if boss and not Pace.reduced:
		# Patron mührünün arkasında nabız gibi atan kızıl hale
		draw_circle(seal_at + Vector2.ONE * SEAL * 0.5, SEAL * (0.62 + 0.05 * sin_wave(t)), Color(accent, 0.12 * fade))
	SinSigil.stamp(self, sin, seal_at, SEAL, fade)
	var font := get_theme_default_font()
	var title_at := Vector2(148.0, mid - 3.0)
	draw_string(font, title_at + Vector2(1, 1), _plan["title"], HORIZONTAL_ALIGNMENT_LEFT, 440, 22, Color(0, 0, 0, 0.6 * fade))
	draw_string(font, title_at, _plan["title"], HORIZONTAL_ALIGNMENT_LEFT, 440, 22, Color(accent, fade))
	draw_string(font, title_at + Vector2(0, 17), _plan["sub"], HORIZONTAL_ALIGNMENT_LEFT, 450, 10, Color(UITheme.TEXT, 0.9 * fade))
	# sağ uçta mührün küçük yinelemesi: bant iki yandan dengelenir
	SinSigil.stamp(self, sin, Vector2(size.x - 86.0 - 14.0, mid - 7.0), 14.0, 0.7 * fade, false)


## Bantın üstünden bir kez geçen çapraz ışık şeridi (giriş bittikten hemen sonra).
func _draw_sweep(t: float, band: Rect2) -> void:
	var from := ENTER
	var to := ENTER + 0.22
	if Pace.lite or t < from or t > to:
		return
	var x := lerpf(-60.0, size.x + 20.0, (t - from) / (to - from))
	draw_colored_polygon(PackedVector2Array([
		Vector2(x, band.position.y + 3.0), Vector2(x + 26.0, band.position.y + 3.0),
		Vector2(x + 10.0, band.end.y - 3.0), Vector2(x - 16.0, band.end.y - 3.0)]), Color(1, 1, 1, 0.07))


## -1..1 arası yavaş dalga: mühür bekleme boyunca nefes alır gibi yarım piksel oynar.
static func sin_wave(t: float) -> float:
	return sin(t * TAU * 2.0)
