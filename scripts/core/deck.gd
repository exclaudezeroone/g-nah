class_name Deck
extends RefCounted
## Tur içindeki çekme destesi. Balatro gibi: bitince yeniden karıştırılmaz.

var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []


func _init(cards: Array[CardData]) -> void:
	draw_pile = cards.duplicate()
	draw_pile.shuffle()


func draw_one() -> CardData:
	if draw_pile.is_empty():
		return null
	return draw_pile.pop_back()


func is_empty() -> bool:
	return draw_pile.is_empty()


func discard(card: CardData) -> void:
	discard_pile.append(card)
