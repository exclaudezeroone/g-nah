extends Node2D
## Harcanan parayı kasadan seçilen pazar düğmesine taşır.

const FLIGHT_TIME := 0.48
const COIN_DELAY := 0.07
const IMPACT_TIME := 0.16

var origin: Vector2
var destination: Vector2
var accent: Color
var coin_count: int
var elapsed := 0.0


func _init(start: Vector2, finish: Vector2, price: int, tint: Color) -> void:
	origin = start
	destination = finish
	accent = tint
	coin_count = clampi(price, 1, 5)
	z_index = 5


func _process(delta: float) -> void:
	elapsed += delta
	var last_arrival := FLIGHT_TIME + (coin_count - 1) * COIN_DELAY
	if elapsed >= last_arrival + IMPACT_TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for i in coin_count:
		var age := elapsed - i * COIN_DELAY
		if age < 0.0:
			break
		if age < FLIGHT_TIME:
			_draw_coin(age / FLIGHT_TIME, i)
		elif age < FLIGHT_TIME + IMPACT_TIME:
			_draw_impact((age - FLIGHT_TIME) / IMPACT_TIME)


func _draw_coin(progress: float, index: int) -> void:
	var center := origin.lerp(destination, progress)
	# Kontrol noktası ekranın içinde kalır, üst kenardaki bakiye de görünür.
	var bend := Vector2(destination.x, origin.y + 18.0 + index * 3.0)
	center = center.lerp(bend, 2.0 * progress * (1.0 - progress)).round()
	var half_width := roundf(1.0 + 2.0 * absf(cos(progress * TAU + index)))
	var face := Rect2(center - Vector2(half_width, 3), Vector2(half_width * 2, 6))
	draw_rect(face.grow(1), UITheme.GOLD.darkened(0.65))
	draw_rect(face, UITheme.GOLD)
	draw_rect(Rect2(face.position, Vector2(face.size.x, 1)), Color.WHITE)
	if half_width >= 2.0:
		draw_rect(Rect2(center, Vector2(1, 2)), UITheme.GOLD.darkened(0.35))


func _draw_impact(progress: float) -> void:
	var tint := accent.lightened(0.4)
	tint.a = 1.0 - progress
	var radius := 3.0 + progress * 8.0
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var offset: Vector2 = direction * radius
		draw_rect(Rect2((destination + offset).round(), Vector2(2, 2)), tint)
