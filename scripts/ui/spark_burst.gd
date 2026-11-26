extends Node2D

const TRAVEL_TIME := 0.4
const FADE_DELAY := 0.1
const SPARK_SIZE := Vector2(2, 2)

var _offsets := PackedVector2Array()
var _color: Color
var _age := 0.0


func _init(origin: Vector2, color: Color, count: int, reach: float) -> void:
	position = origin
	_color = color.lightened(0.3)
	_offsets.resize(count)
	for i in count:
		var angle := randf() * TAU
		var distance := randf_range(14.0, 34.0) * reach
		_offsets[i] = Vector2.from_angle(angle) * distance


func _process(delta: float) -> void:
	_age += delta
	if _age >= FADE_DELAY + TRAVEL_TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var remaining := 1.0 - minf(_age / TRAVEL_TIME, 1.0)
	var progress := 1.0 - remaining * remaining
	var tint := _color
	tint.a *= 1.0 - clampf((_age - FADE_DELAY) / TRAVEL_TIME, 0.0, 1.0)
	for offset in _offsets:
		draw_rect(Rect2(offset * progress, SPARK_SIZE), tint)
