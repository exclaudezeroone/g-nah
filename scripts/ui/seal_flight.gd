extends Node2D

const Pace := preload("res://scripts/core/pace.gd")
const FLIGHT := 0.50
const IMPACT := 0.34
const TAIL := 0.16

var family: int
var ink: Color
var highlight: Color
var shadow: Color
var source: Vector2
var destination: Vector2
var control_a: Vector2
var control_b: Vector2
var elapsed: float
var origin_width: float
var emblem: Texture2D


func launch(which: int, start: Vector2, finish: Vector2, delay: float, icon: Texture2D) -> void:
	family = which
	ink = Defs.FAMILY_COLORS[family]
	highlight = ink.lightened(0.66)
	shadow = ink.darkened(0.62)
	source = start
	destination = finish
	emblem = icon
	elapsed = -delay
	var distance := source.distance_to(destination)
	var lift := clampf(distance * 0.27, 28.0, 78.0)
	control_a = source + Vector2(12.0, -lift)
	control_b = destination + Vector2(minf(distance * 0.35, 94.0), -lift * 0.45)
	origin_width = clampf(distance * 0.055, 6.0, 18.0)


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= FLIGHT + IMPACT:
		queue_free()
	elif elapsed >= 0.0:
		queue_redraw()


func _point(t: float) -> Vector2:
	var u := smoothstep(0.0, 1.0, t)
	return source.bezier_interpolate(control_a, control_b, destination, u)


func _draw() -> void:
	if elapsed < 0.0:
		return
	var t := clampf(elapsed / FLIGHT, 0.0, 1.0)
	if elapsed < TAIL:
		_draw_lift(elapsed / TAIL)
	if elapsed < FLIGHT + TAIL:
		_draw_ribbon()
	if elapsed < FLIGHT:
		var head := _point(t).round()
		_draw_emblem(head, t)
	else:
		_draw_stamp(clampf((elapsed - FLIGHT) / IMPACT, 0.0, 1.0))


func _draw_lift(t: float) -> void:
	var half_span := lerpf(origin_width, 3.0, t)
	var height := 6.0 * t
	var color := Color(ink, 1.0 - t)
	for side in [-1.0, 1.0]:
		var foot := source + Vector2(side * half_span, 3.0 - height)
		var tip := foot + Vector2(side * 3.0, -4.0)
		draw_line(foot.round(), tip.round(), color, 2)
		draw_rect(Rect2(tip.round(), Vector2.ONE * 2.0), Color(highlight, color.a))


func _draw_ribbon() -> void:
	var end := minf(elapsed / FLIGHT, 1.0)
	var start := maxf((elapsed - TAIL) / FLIGHT, 0.0)
	if end <= start:
		return
	var prev := _point(start)
	var fade := 1.0 - clampf((elapsed - FLIGHT) / TAIL, 0.0, 1.0)
	var steps := Pace.ribbon_steps()
	for i in range(1, steps + 1):
		var weight := float(i) / steps
		var next := _point(lerpf(start, end, weight))
		var alpha := weight * fade
		var tangent := (next - prev).normalized()
		var normal := tangent.orthogonal()
		var spread := sin(weight * PI) * 3.0
		var fringe := (next + normal * spread).round()
		draw_line(prev.round(), next.round(), Color(shadow, alpha * 0.66), 4.0)
		draw_line(prev.round(), next.round(), Color(ink, alpha), 2.0)
		if i % 3 == 0:
			draw_rect(Rect2(fringe, Vector2.ONE), Color(highlight, alpha))
		prev = next


func _draw_emblem(head: Vector2, t: float) -> void:
	var pulse := sin(t * PI)
	var span := roundf(10.0 + 5.0 * pulse)
	var frame := Rect2(head - Vector2.ONE * span * 0.5, Vector2.ONE * span)
	draw_texture_rect(emblem, Rect2(frame.position + Vector2(1, 2), frame.size), false, shadow)
	draw_texture_rect(emblem, frame, false, highlight)
	match family:
		Defs.Family.ASK:
			_draw_petals(head, t)
		Defs.Family.NEFRET:
			_draw_cinders(head, t)
		Defs.Family.KORKU:
			_draw_echo(head, t)
		Defs.Family.UTANC:
			_draw_drops(head, t)


func _draw_petals(center: Vector2, t: float) -> void:
	for i in 4:
		var angle := t * TAU + i * PI * 0.5
		var orbit := Vector2(cos(angle) * 10.0, sin(angle) * 4.0)
		var base := (center + orbit).round()
		var axis := Vector2.from_angle(angle + 0.6)
		var tip := (base + axis * 4.0).round()
		var left := (base + axis * 1.5 + axis.orthogonal() * 1.4).round()
		var right := (base + axis * 1.5 - axis.orthogonal() * 1.4).round()
		draw_colored_polygon(PackedVector2Array([base, left, tip, right]), ink)
		draw_line(left, tip, highlight)


func _draw_cinders(center: Vector2, t: float) -> void:
	for i in 5:
		var age := fposmod(t * 2.0 + i * 0.21, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var drift := Vector2(side * (4.0 + i * 0.8), 11.0)
		var foot := (center + drift * age).round()
		var tip := foot + Vector2(side * 2.0, 3.0 + age * 4.0)
		var alpha := 1.0 - age
		draw_line(foot, tip.round(), Color(ink, alpha), 2.0)
		draw_rect(Rect2(foot, Vector2.ONE * 2.0), Color(highlight, alpha))


func _draw_echo(center: Vector2, t: float) -> void:
	for i in 2:
		var age := fposmod(t * 1.6 + i * 0.5, 1.0)
		var width := 6.0 + age * 11.0
		var height := 3.0 + age * 5.0
		var color := Color(ink, (1.0 - age) * 0.9)
		for side in [-1.0, 1.0]:
			var peak := center + Vector2(width * side, 0)
			var edge := center + Vector2((width - 4.0) * side, -height)
			var foot := center + Vector2((width - 4.0) * side, height)
			draw_line(edge.round(), peak.round(), color)
			draw_line(peak.round(), foot.round(), color)


func _draw_drops(center: Vector2, t: float) -> void:
	for i in 3:
		var age := fposmod(t * 2.0 + float(i) / 3.0, 1.0)
		var x := sin(age * PI + i) * 7.0
		var y := age * age * 15.0 + 3.0
		var bottom := (center + Vector2(x, y)).round()
		var length := 2.0 + age * 3.0
		var top := bottom - Vector2(0, roundf(length))
		var color := Color(ink, 1.0 - age)
		draw_line(top, bottom, color)
		draw_rect(Rect2(bottom - Vector2.RIGHT, Vector2(3, 1)), color)
		draw_rect(Rect2(bottom, Vector2.ONE), Color(highlight, color.a))


func _draw_stamp(t: float) -> void:
	var radius := lerpf(3.0, 15.0, ease(t, 0.45))
	var alpha := 1.0 - t
	for i in 8:
		var axis := Vector2.from_angle(i * TAU / 8.0)
		var inside := (destination + axis * (radius - 2.0)).round()
		var outside := (destination + axis * radius).round()
		draw_line(inside, outside, Color(highlight, alpha), 2 if i % 2 == 0 else 1)
	var inset := roundf(lerpf(0.0, 4.0, t))
	var half_size := Vector2(10.0 + inset, 5.0 + inset)
	for sign_x in [-1.0, 1.0]:
		for sign_y in [-1.0, 1.0]:
			var corner := destination + half_size * Vector2(sign_x, sign_y)
			var color := Color(ink, alpha)
			draw_line(corner, corner - Vector2(sign_x * 4.0, 0), color)
			draw_line(corner, corner - Vector2(0, sign_y * 3.0), color)
