extends Control
## Süslü ayraç: uçlara doğru solan altın çizgi, ortasında elmas ve iki yanında birer nokta.
## Kısa (60 pikselden dar) ya da kalın ayraçlar düz çizgi olarak kalır.

const FADE := 28.0   # çizginin uçlarda sönmeye başladığı uzunluk


var color := Color(0.97, 0.78, 0.30, 0.45)


func _init(r: Rect2) -> void:
	position = r.position
	size = r.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if size.y > 1.5 or size.x < 60.0:
		draw_rect(Rect2(Vector2.ZERO, size), color)
		return
	var w := int(size.x)
	var mid := w / 2
	# çizgi: ortada boşluk, uçlarda soluk (2 piksellik parçalarla çizilir)
	for x in range(0, w, 2):
		if absi(x - mid) < 9:
			continue
		var edge := minf(float(x), float(w - x))
		var a := color.a * clampf(edge / FADE, 0.15, 1.0)
		draw_rect(Rect2(x, 0, 2, 1), Color(color, a))
		draw_rect(Rect2(x, 1, 2, 1), Color(0, 0, 0, 0.22 * a / maxf(color.a, 0.01)))
	var bright := Color(color, 0.95).lightened(0.3)
	# elmas (5 satır) ve iki yanda nokta
	for dy in range(-2, 3):
		var half := 2 - absi(dy)
		draw_rect(Rect2(mid - half, dy, half * 2 + 1, 1), bright if dy <= 0 else Color(color, 0.8))
	for side in [-1, 1]:
		draw_rect(Rect2(mid + side * 6, 0, 1, 1), bright)
