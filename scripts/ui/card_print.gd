extends Control

const CardFace := preload("res://scripts/ui/card_face.gd")
const Engraving := preload("res://scripts/ui/card_engraving.gd")
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const CardFoil := preload("res://scripts/ui/card_foil.gd")
const WitchFrame := preload("res://scripts/ui/witch_frame.gd")
const SIZE := Vector2(CardFace.LOGICAL)
const PAPER := CardFace.PAPER
const GOLD := Color(0.97, 0.78, 0.30)
var card: CardData
var shown_points := 0
var hotkey := ""
var _face: Texture2D
var _plate: Texture2D
var _grain: Texture2D

func configure(data: CardData, points: int, paper: Texture2D) -> void:
	card = data
	shown_points = points
	_grain = paper
	var witch := card.is_witch()
	var royal := not witch and card.role != Defs.Role.NUMBER
	_face = CardFace.face(card.family, witch, royal)
	# cadının gravürü günahına göre değişir: sol üst köşede günah mührü durur
	_plate = Engraving.plate(card.family, card.role, SinSigil.of_witch(card) if witch else card.rank)
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func set_shortcut(value: String) -> void:
	if value != hotkey:
		hotkey = value
		queue_redraw()

func _draw() -> void:
	if card == null:
		return
	var fam_col: Color = Defs.FAMILY_COLORS[card.family]
	var witch := card.is_witch()
	var ink := PAPER if witch else fam_col.darkened(0.35)

	var bonus := shown_points - card.base_points
	var foil := not witch and bonus > 0
	PixelArt.notched_rect(self, Rect2(1, 1, SIZE.x - 2, SIZE.y - 2), fam_col)
	# kâğıt, kenar kabartması, noktalı ışık-gölge, köşe kıvrımları ve resim yuvası tek dokuda pişmiştir
	draw_texture_rect(_face, Rect2(Vector2.ZERO, SIZE), false)
	draw_texture_rect(_grain, Rect2(4, 3, 48, 74), false)
	if witch and card.level >= WitchFrame.MIN_LEVEL:
		# güçlenmiş cadı: seviyesine göre zenginleşen altın işlemeli çerçeve, mücevherleri günahın renginde
		draw_texture_rect(WitchFrame.texture(card.level, card.sin), Rect2(Vector2.ZERO, SIZE), false)

	var font := get_theme_default_font()
	var label := card.corner_label()
	_corner(font, label, ink)
	var fam_key: String = PixelArt.FAMILY_KEYS[card.family]
	PixelArt.draw_glyph(self, fam_key, Vector2(6, 17), 1, fam_col)
	if hotkey != "":
		# üst ortada küçük kısayol rakamı: klavyeyle hangi tuşun bu kartı seçtiğini gösterir
		_centered(font, hotkey, 10, 8, Color(ink.r, ink.g, ink.b, 0.6))

	draw_texture_rect(_plate, Rect2(12, 21, Engraving.LOGICAL_W, Engraving.LOGICAL_H), false)
	if foil:
		# geliştirilmiş kart: gravürün de üstünden geçen noktalı altın yansıma bantları (artış büyüdükçe prizmaya döner)
		draw_texture_rect(CardFoil.texture(CardFoil.tier_for(bonus)), Rect2(Vector2.ZERO, SIZE), false)

	match card.role:
		Defs.Role.NUMBER:
			pass
		Defs.Role.WITCH:
			var s: String = Defs.SIN_NAMES[card.sin] if card.level > 0 else "Boş"
			_centered(font, s, 56, 8, ink)
			if card.level > 0:
				_centered(font, "Sv.%d" % card.level, 66, 8, Color(0.97, 0.78, 0.30))
				_draw_level_pips()
		_:
			_centered(font, Defs.ROLE_NAMES[card.role].to_upper(), 58, 8, ink)

	if foil:
		_centered(font, "+%d" % bonus, 69, 8, Color(0.75, 0.50, 0.05))
		# geliştirilmiş kartın sağ üst köşesinde altın parıltı
		var gold := Color(0.97, 0.78, 0.30)
		var sx := SIZE.x - 11.0
		draw_rect(Rect2(sx + 1, 5, 1, 3), gold)
		draw_rect(Rect2(sx, 6, 3, 1), gold)

## Cadının seviyesi yazının altında yedi küçük kristalle de gösterilir: dolu olanlar altın, kalanlar soluk.
func _draw_level_pips() -> void:
	var x0 := (SIZE.x - Defs.MAX_WITCH_LEVEL * 3.0 + 1.0) / 2.0
	for i in Defs.MAX_WITCH_LEVEL:
		var at := Vector2(x0 + i * 3.0, 71.0)
		if i < card.level:
			draw_rect(Rect2(at, Vector2(2, 2)), GOLD)
			draw_rect(Rect2(at, Vector2.ONE), GOLD.lightened(0.45))
		else:
			draw_rect(Rect2(at, Vector2(2, 2)), Color(1, 1, 1, 0.14))


func _corner(font: Font, text: String, color: Color) -> void:
	draw_string(font, Vector2(5, 14), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
	draw_set_transform(Vector2(SIZE.x - 5, SIZE.y - 14), PI, Vector2.ONE)
	draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _centered(font: Font, text: String, y: float, fsize: int, color: Color) -> void:
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, fsize, color)
