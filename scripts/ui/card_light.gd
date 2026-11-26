extends Node2D

const PAPER_BOX := Rect2(4, 4, 48, 72)
const STEPS := 20
const WIDTHS := [11.0, 4.0]
const OPACITY := [0.55, 1.0]
const GOLD := Color(0.97, 0.78, 0.30)
const SIZE := Vector2(56, 80)
static var _frames := {}
var _tint := Color.WHITE
var _step := -1
var _automatic := false
var _cursor := false

func configure(witch: bool) -> void:
	_tint = Color(0.80, 0.72, 1.0) if witch else Color(1.0, 0.95, 0.78)
	queue_redraw()

func update_light(cursor: bool, amount: float, automatic: bool) -> void:
	var step := -1 if amount < 0 else clampi(roundi(amount * STEPS), 0, STEPS)
	if _cursor == cursor and _step == step and _automatic == automatic:
		return
	_cursor = cursor
	_step = step
	_automatic = automatic
	queue_redraw()

static func _bands(step: int) -> Array:
	if _frames.has(step):
		return _frames[step]
	var cx := lerpf(-12.0, SIZE.x + 12.0, float(step) / STEPS)
	var bounds := PackedVector2Array([
		PAPER_BOX.position, Vector2(PAPER_BOX.end.x, PAPER_BOX.position.y),
		PAPER_BOX.end, Vector2(PAPER_BOX.position.x, PAPER_BOX.end.y),
	])
	var bands := []
	for width: float in WIDTHS:
		var half := width * 0.5
		var strip := PackedVector2Array([
			Vector2(cx - half - 14, PAPER_BOX.end.y),
			Vector2(cx + half - 14, PAPER_BOX.end.y),
			Vector2(cx + half + 14, PAPER_BOX.position.y),
			Vector2(cx - half + 14, PAPER_BOX.position.y),
		])
		bands.append(Geometry2D.intersect_polygons(strip, bounds))
	_frames[step] = bands
	return bands

func _draw() -> void:
	if _cursor:
		draw_rect(Rect2(2, 2, SIZE.x - 4, SIZE.y - 4), Color(GOLD, 0.85), false, 1.0)
		var tip := Vector2(SIZE.x / 2.0, SIZE.y + 3.0)
		for row in 3:
			draw_rect(Rect2(tip.x - row, tip.y + row, 1 + row * 2, 1), GOLD)
	if _step < 0:
		return
	var bands := _bands(_step)
	var strength := 0.22 if _automatic else 0.14
	for i in bands.size():
		var color := Color(_tint, strength * OPACITY[i])
		for polygon: PackedVector2Array in bands[i]:
			draw_colored_polygon(polygon, color)
