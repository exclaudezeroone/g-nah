extends Label

enum Location { DRAW, HAND, USED }

const MARKS := ["D", "E", "–"]
const COLORS := [UITheme.TEXT, UITheme.GOLD, UITheme.DIM]
const NAMES := ["Destede", "Elde", "Kullanılmış"]

var _card: CardData
var _run: RunState
var _location := -1


func setup(card: CardData, run: RunState) -> void:
	_card = card
	_run = run
	size = Vector2(33, 23)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_location(location: Location) -> void:
	if _location == location:
		return
	_location = location
	text = MARKS[location]
	add_theme_color_override("font_color", COLORS[location])


func _get_tooltip(_at_position: Vector2) -> String:
	var detail: String
	if _card.is_witch():
		detail = UITheme.witch_summary(_card)
	else:
		detail = "%d puan" % _run.card_points(_card)
	return "%s · %s\n%s" % [_card.display_name(), NAMES[_location], detail]
