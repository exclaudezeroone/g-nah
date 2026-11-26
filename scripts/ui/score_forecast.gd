extends Control

const STRIPE_PERIOD := 6
var _stripes: Texture2D
var _pattern_size := Vector2i.ZERO
var _last_right := -1
var _last_phase := -1
var _next_beacon := 0
var committed := 0.0
var projected := 0.0
var front := 0.0
var start_front := 0.0
var transition := 1.0
var phase := 0.0
var hit_time := 1.0
var hit_ratio := 0.0
var crossed_goal := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func preview(points: int, additional: int, goal: int) -> void:
	var denominator := float(maxi(1, goal))
	var base := clampf(points / denominator, 0.0, 1.0)
	var end := clampf((points + additional) / denominator, base, 1.0)
	if is_equal_approx(committed, base) and is_equal_approx(projected, end):
		return
	committed = base
	projected = end
	start_front = clampf(front, base, 1.0)
	front = start_front
	transition = 0.0
	set_process(true)
	queue_redraw()


func deposit(points: int, goal: int) -> void:
	hit_ratio = clampf(float(points) / maxi(1, goal), 0.0, 1.0)
	crossed_goal = points >= goal
	hit_time = 0.0
	set_process(true)


func _process(delta: float) -> void:
	transition = minf(1.0, transition + delta / 0.16)
	var had_impact := hit_time < 1.0
	hit_time = minf(1.0, hit_time + delta / 0.54)
	phase = fposmod(phase + delta * 10.0, 6.0)
	front = lerpf(start_front, projected, ease(transition, 0.45))
	var right := roundi(front * size.x)
	var stripe := floori(phase)
	var now := Time.get_ticks_msec()
	var beacon_due := projected >= 1.0 and now >= _next_beacon
	if right != _last_right or stripe != _last_phase or had_impact or beacon_due:
		_last_right = right
		_last_phase = stripe
		if beacon_due:
			_next_beacon = now + 33
		queue_redraw()
	if transition >= 1.0 and hit_time >= 1.0 and front <= committed:
		set_process(false)


func _draw() -> void:
	var left := roundf(committed * size.x)
	var right := roundf(front * size.x)
	if right > left:
		_draw_projection(left, right)
		if projected >= 1.0:
			_draw_goal_beacon(right)
	if hit_time < 1.0:
		_draw_deposit()
		if crossed_goal:
			_draw_goal_crown()


func _draw_projection(left: float, right: float) -> void:
	var tint := UITheme.GOOD if projected >= 1.0 else UITheme.GOLD
	var width := right - left
	draw_rect(Rect2(left, 0, width, size.y), Color(tint, 0.30))
	draw_line(Vector2(left, 0), Vector2(right, 0), Color(tint, 0.7))
	var texture := _stripe_texture()
	var origin := posmod(-floori(phase), STRIPE_PERIOD)
	var destination := Rect2(left, 0, width, size.y)
	draw_texture_rect_region(texture, destination, Rect2(origin, 0, width, size.y), Color(tint, 0.82))
	draw_rect(Rect2(right - 1, 0, 1, size.y), tint.lightened(0.35))


# Öngörü taramasının altı fazı aynı dokunun yatayda kaydırılmış parçalarıdır.
# Çubuk daralsa da genişlese de çizim listesine tek doku komutu eklenir.
func _stripe_texture() -> Texture2D:
	var dimensions := Vector2i(maxi(1, ceili(size.x)) + STRIPE_PERIOD, maxi(1, ceili(size.y)))
	if _stripes != null and _pattern_size == dimensions:
		return _stripes
	var img := Image.create_empty(dimensions.x, dimensions.y, false, Image.FORMAT_RGBA8)
	for y in dimensions.y:
		var start := posmod(dimensions.y - y, STRIPE_PERIOD)
		for x in range(start, dimensions.x, STRIPE_PERIOD):
			img.set_pixel(x, y, Color.WHITE)
	_pattern_size = dimensions
	_stripes = ImageTexture.create_from_image(img)
	return _stripes


func _draw_goal_beacon(x: float) -> void:
	var light := 0.65 + cos(phase * TAU / 6.0) * 0.25
	var tint := Color(UITheme.GOOD.lightened(0.6), light)
	var top := Vector2(x - 2, -2)
	draw_line(top, top + Vector2(-3, -3), tint)
	draw_line(top, top + Vector2(3, -3), tint)
	draw_rect(Rect2(top - Vector2(1, 1), Vector2(2, 2)), tint)


func _draw_deposit() -> void:
	var x := roundf(size.x * hit_ratio)
	var tint := UITheme.GOOD if crossed_goal else UITheme.GOLD
	var center := Vector2(x, size.y * 0.5)
	var radius := (12.0 if crossed_goal else 7.0) * ease(hit_time, 0.5)
	var alpha := 1.0 - hit_time
	for side in [-1.0, 1.0]:
		var ray := Vector2(0, side)
		var tip := (center + ray * radius).round()
		draw_line(tip, tip - ray * 3, Color(tint.lightened(0.6), alpha))
		var wing := (center + Vector2(side * radius, 0)).round()
		draw_line(wing, wing - Vector2(side * 2, 0), Color(tint, alpha))
	var sweep := lerpf(maxf(0.0, x - 22.0), x, ease(hit_time, 0.5))
	var width := minf(3.0, x - sweep)
	if width > 0.0:
		draw_rect(Rect2(floorf(sweep), 0, width, size.y), Color(Color.WHITE, alpha * 0.75))

func _draw_goal_crown() -> void:
	var x := size.x - 5.0
	var rise := smoothstep(0.0, 0.5, hit_time)
	var y := -2.0 - roundf(rise * 3.0)
	var opacity := 1.0 - smoothstep(0.65, 1.0, hit_time)
	var crown := PackedVector2Array([
		Vector2(x - 4, y - 3),
		Vector2(x - 2, y - 1),
		Vector2(x, y - 4),
		Vector2(x + 2, y - 1),
		Vector2(x + 4, y - 3),
		Vector2(x + 3, y + 1),
		Vector2(x - 3, y + 1),
	])
	draw_colored_polygon(crown, Color(UITheme.GOLD, opacity))
	draw_line(Vector2(x - 3, y + 2), Vector2(x + 3, y + 2), Color(UITheme.GOOD, opacity))
