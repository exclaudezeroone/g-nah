extends Control

const Vow := preload("res://scripts/core/hand_vow.gd")
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const SLOT := Vector2(67, 39)
const GAP := 5

var cards: Array[CardData] = []
var linked_ranks := 0
var show_all := false

func set_hand(mark: Dictionary, highlight: int = 0, all := false) -> void:
	cards.clear()
	if not mark.is_empty():
		cards.assign(mark.cards)
	linked_ranks = highlight
	show_all = all
	var names := PackedStringArray()
	for card in cards:
		names.append(card.display_name())
	tooltip_text = " · ".join(names)
	mouse_filter = Control.MOUSE_FILTER_PASS
	queue_redraw()

func _draw() -> void:
	var font := get_theme_default_font()
	for i in cards.size():
		var card := cards[i]
		var origin := Vector2(i * (SLOT.x + GAP), 0)
		var tint: Color = Defs.FAMILY_COLORS[card.family]
		var lit := show_all or (not card.is_witch() and (linked_ranks & (1 << card.rank)) != 0)
		var edge := UITheme.GOLD if lit else tint.darkened(0.15)
		PixelArt.notched_rect(self, Rect2(origin + Vector2(1, 2), SLOT), Color(0, 0, 0, 0.48))
		PixelArt.notched_rect(self, Rect2(origin, SLOT), edge)
		var face := UITheme.PANEL.lerp(tint, 0.18)
		draw_rect(Rect2(origin + Vector2.ONE, SLOT - Vector2(2, 2)), face)
		var glyph: String = PixelArt.FAMILY_KEYS[card.family]
		PixelArt.draw_glyph(self, glyph, origin + Vector2(6, 6), 1, tint.lightened(0.4))
		var rank := "Cadı" if card.is_witch() else Vow.rank_name(card.rank)
		draw_string(font, origin + Vector2(18, 15), rank, HORIZONTAL_ALIGNMENT_LEFT, 47, 10, UITheme.TEXT)
		draw_line(origin + Vector2(5, 20), origin + Vector2(61, 20), Color(edge, 0.6))
		if SinSigil.of_witch(card) > 0:
			SinSigil.stamp(self, SinSigil.of_witch(card), origin + Vector2(SLOT.x - 17.0, 22.0), 12.0)
		draw_string(font, origin + Vector2(5, 32), Defs.FAMILY_NAMES[card.family],
			HORIZONTAL_ALIGNMENT_LEFT, 57, 9, tint.lightened(0.35))
