extends Control
## Çekme destesi: kalan kart sayısı azaldıkça incelen kart sırtı yığını.
## Tıklanınca deste dökümü açılır; yeni el çekilirken kartlar buradan uçar.

signal pressed

const CardBack := preload("res://scripts/ui/card_back.gd")
const MAX_LAYERS := 5

var remaining := -1
var total := 1


func _init() -> void:
	size = Vector2(60, 88)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_counts(left: int, all: int) -> void:
	if left == remaining and all == total:
		return
	var drew := remaining >= 0 and left < remaining
	remaining = left
	total = maxi(1, all)
	tooltip_text = "Destede %d kart kaldı. Dökümü açmak için tıkla." % left
	queue_redraw()
	if drew:
		UITheme.pop(self, 1.07)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func layers() -> int:
	if remaining <= 0:
		return 0
	return clampi(ceili(float(MAX_LAYERS) * remaining / total), 1, MAX_LAYERS)


func _draw() -> void:
	var count := layers()
	var top := Vector2(2, 1)
	var font := get_theme_default_font()
	if count == 0:
		# boş deste: kesik çizgili hayalet kart
		var ghost := Color(UITheme.BORDER, 0.7)
		for i in range(0, 80, 6):
			draw_rect(Rect2(top.x, top.y + i, 1, 3), ghost)
			draw_rect(Rect2(top.x + 55, top.y + i, 1, 3), ghost)
		for i in range(0, 56, 6):
			draw_rect(Rect2(top.x + i, top.y, 3, 1), ghost)
			draw_rect(Rect2(top.x + i, top.y + 79, 3, 1), ghost)
		draw_string(font, Vector2(0, 46), "BOŞ", HORIZONTAL_ALIGNMENT_CENTER, 60, 10, UITheme.DIM)
		return
	# yığının masaya düşürdüğü gölge: kalınlıkla birlikte uzar
	PixelArt.notched_rect(self, Rect2(top.x + 2, top.y + 3, 56, 80 + count), Color(0, 0, 0, 0.35))
	# alttaki kartlar bir piksel aşağıda ve koyu; kalınlık hissi verir
	for k in range(count - 1, -1, -1):
		var tint := Color.WHITE if k == 0 else Color(0.62, 0.55, 0.7).lerp(Color.WHITE, 0.25)
		draw_texture_rect(CardBack.texture(), Rect2(top + Vector2(0, k), Vector2(CardBack.LOGICAL)), false, tint)
	var plaque := Rect2(top.x + 14, top.y + 61, 28, 12)
	PixelArt.notched_rect(self, plaque, Color(0.06, 0.03, 0.1, 0.9))
	# sayı levhası: altın çerçeve, üst kenarda ışık
	draw_rect(Rect2(plaque.position.x + 1, plaque.position.y, plaque.size.x - 2, 1), Color(UITheme.GOLD, 0.55))
	draw_rect(Rect2(plaque.position.x + 1, plaque.end.y - 1, plaque.size.x - 2, 1), Color(UITheme.GOLD.darkened(0.4), 0.7))
	draw_string(font, Vector2(top.x, top.y + 70), str(remaining), HORIZONTAL_ALIGNMENT_CENTER, 56, 10, UITheme.GOLD)
