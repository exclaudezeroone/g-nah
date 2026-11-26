extends Node2D
## Güçlü bir el oynanınca ya da ustalık atlayınca merkezden yayılan şok dalgası:
## parlak bir çekirdek, genişleyen noktalı halka, onu geriden izleyen ikinci halka ve
## dışarı fırlayan ışın çizgileri. Her şey piksele oturur; sıfırdan sonra kendini siler.

const Pace := preload("res://scripts/core/pace.gd")
const LIFE := 0.55
const REACH := 110.0        # güç 1.0'da halkanın son yarıçapı
const CORE_LIFE := 0.22     # çekirdek parlaması bu orana kadar sürer

var _tint: Color
var _power: float
var _age := 0.0
var _rays := PackedFloat32Array()


func _init(origin: Vector2, color: Color, power: float) -> void:
	position = origin
	z_index = 4
	_tint = color.lightened(0.35)
	_power = clampf(power, 0.5, 1.6)
	var count := 0 if Pace.reduced else 10   # ışınlar kademe 1'de çizilmez, hiç üretilmez
	var turn := randf() * TAU
	for i in count:
		_rays.append(turn + i * TAU / count)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var f := _age / LIFE
	var travel := 1.0 - pow(1.0 - f, 3.0)
	var reach := REACH * _power
	if f < CORE_LIFE:
		var core := 1.0 - f / CORE_LIFE
		draw_circle(Vector2.ZERO, (6.0 + 10.0 * _power) * core, Color(1.0, 0.96, 0.82, 0.45 * core))
	var radius := 10.0 + travel * reach
	if not Pace.lite:
		draw_circle(Vector2.ZERO, radius, Color(_tint, 0.07 * (1.0 - f)))   # dalganın içi hafifçe aydınlanır
	_ring(radius, minf(1.0, pow(1.0 - f, 1.2) * 1.1), 3.0 if f < 0.45 else 2.0)
	if Pace.lite:
		return
	var lag := clampf((f - 0.12) / 0.88, 0.0, 1.0)
	if lag > 0.0:
		_ring(6.0 + (1.0 - pow(1.0 - lag, 3.0)) * reach * 0.6, (1.0 - lag) * 0.5, 2.0)
	for angle in _rays:
		var dir := Vector2.from_angle(angle)
		draw_line((dir * (reach * (0.2 + 0.4 * travel))).round(), (dir * (reach * (0.4 + 0.55 * travel))).round(),
			Color(_tint, (1.0 - f) * 0.7), 1.0)


## Yarıçapı `radius` olan noktalı halka: nokta sayısı çevreyle büyür, boşluk kalmaz.
func _ring(radius: float, alpha: float, thickness: float) -> void:
	var steps := clampi(int(radius * TAU / 2.0), 16, 200)
	var color := Color(_tint, alpha)
	for i in steps:
		var at := (Vector2.from_angle(i * TAU / steps) * radius).round()
		draw_rect(Rect2(at - Vector2.ONE * (thickness * 0.5), Vector2.ONE * thickness), color)
