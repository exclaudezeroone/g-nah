extends Button

const Engraving := preload("res://scripts/ui/card_engraving.gd")
const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const SEAL_SIZE := 16.0             # cadı paketinin günah mührünün çapı

var heading := Label.new()
var detail := Label.new()
var price := Label.new()
var shortcut_label := Label.new()
var family_key: String
var accent: Color
var purchased: bool
var pack_sin := 0                  # cadı paketinde teklif edilen günah (köşede mührü basılır)
var art: Texture2D                  # paketin türünü anlatan soluk gravür (sağ alt köşede durur)
var burning := false                # Arınma paketi: gravürün üstünde kor alevi yanar


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_place(heading, Rect2(29, 5, 159, 19), 11)
	_place(detail, Rect2(9, 26, 146, 44), 9)   # sağ alttaki gravürün altında kalmasın diye dar tutulur
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(shortcut_label, Rect2(8, 73, 16, 17), 10)
	shortcut_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(price, Rect2(30, 73, 157, 17), 10)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _place(label: Label, bounds: Rect2, font_size: int) -> void:
	label.position = bounds.position
	label.size = bounds.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)


func display(pack: ShopPack, run: RunState, slot: int, sold: bool) -> void:
	purchased = sold
	var usable := pack.available(run)
	burning = pack.kind == ShopPack.Kind.PURGE
	disabled = sold or run.money < pack.cost or not usable
	family_key = PixelArt.FAMILY_KEYS[pack.family]
	art = _pack_art(pack)
	pack_sin = pack.sin if pack.kind == ShopPack.Kind.WITCH else 0
	heading.size.x = 159.0 - (SEAL_SIZE + 4.0 if pack_sin > 0 else 0.0)   # başlık mührün altında kalmasın
	var family_color: Color = Defs.FAMILY_COLORS[pack.family]
	accent = family_color.lerp(UITheme.TEXT, 0.30)
	heading.text = pack.title()
	heading.modulate = UITheme.DIM if purchased else UITheme.TEXT
	detail.text = "" if purchased else pack.description(run)
	shortcut_label.text = str(slot + 1)
	shortcut_label.visible = not disabled
	if purchased:
		price.text = "SATILDI"
		price.modulate = UITheme.GOOD
	elif not usable:
		price.text = "KULLANILAMAZ"
		price.modulate = UITheme.DIM
	elif disabled:
		price.text = "$%d  ·  $%d eksik" % [pack.cost, pack.cost - run.money]
		price.modulate = UITheme.BAD.lightened(0.20)
	else:
		price.text = "$%d" % pack.cost
		price.modulate = UITheme.GOLD
	accessibility_name = "%s, %s, %s" % [heading.text, detail.text, price.text]
	tooltip_text = "" if purchased else interest_note(run, pack.cost)
	UITheme.style_button(self, UITheme.PANEL.lerp(family_color, 0.14), family_color)
	queue_redraw()


## Paketin gravürü: cadı paketi cadıyı, rol paketi hedef kartın figürünü, aile paketi o ailenin
## sayı motifini (yedi nokta ile), ritüel paketi aile motifini noktasız gösterir.
static func _pack_art(pack: ShopPack) -> Texture2D:
	match pack.kind:
		ShopPack.Kind.WITCH:
			return Engraving.plate(pack.family, Defs.Role.WITCH)
		ShopPack.Kind.ROLE:
			return Engraving.plate(pack.family, CardData.make(pack.family, pack.rank).role)
		ShopPack.Kind.FAMILY:
			return Engraving.plate(pack.family, Defs.Role.NUMBER, 7)
		ShopPack.Kind.PURGE:
			return Engraving.plate(pack.family, Defs.Role.NUMBER, pack.rank)   # çıkarılacak kartın kendi gravürü
	return Engraving.plate(pack.family, Defs.Role.NUMBER)


## Bu parayı harcamak tur sonu faizini ne kadar düşürür? Satın almadan önce görünsün.
static func interest_note(run: RunState, cost: int) -> String:
	if run.money < cost:
		return ""
	var lost := run.interest_loss(cost)
	if lost <= 0:
		return "Harcayınca tur sonu faizin değişmez."
	return "Harcayınca tur sonu faizin $%d azalır ($%d → $%d)." % [
		lost, run.interest_for(run.money), run.interest_for(run.money - cost)]


## Arınma paketinin gravürü kül olur: üstünde iki katmanlı kor alevi (koyu gölge, turuncu gövde, sarı çekirdek)
## ve altında dumanlaşan soluk noktalar. Alınamayan ya da satılmış pakette alev soluklaşır.
func _draw_embers(ink: Color) -> void:
	var fade := 0.35 if purchased else (0.55 if disabled else 1.0)
	var at := Vector2(size.x - 40.0 + 9.0, 38.0)
	PixelArt.draw_glyph(self, "flame", at + Vector2(1, 1), 2, Color(0.05, 0.02, 0.08, 0.7 * fade))
	PixelArt.draw_glyph(self, "flame", at, 2, Color(0.95, 0.42, 0.12, fade))
	PixelArt.draw_glyph(self, "flame", at + Vector2(3, 5), 1, Color(1.0, 0.86, 0.35, fade))
	for k in 4:
		var puff := Vector2(at.x + 3.0 + k * 4.0, at.y - 2.0 - (k % 2) * 3.0)
		draw_rect(Rect2(puff, Vector2.ONE), Color(ink.lightened(0.3), (0.5 - 0.1 * k) * fade))


func _draw() -> void:
	if family_key.is_empty():
		return
	var ink := accent.darkened(0.35) if purchased else accent
	if art != null:
		draw_texture_rect(art, Rect2(size.x - 40.0, 36.0, Engraving.LOGICAL_W, Engraving.LOGICAL_H), false, Color(1, 1, 1, 0.14 if purchased else (0.5 if not disabled else 0.28)))
	if burning:
		_draw_embers(ink)
	if pack_sin > 0:
		# günah mührü sağ üst köşede durur; satın alınmış ya da alınamayan paketlerde soluklaşır
		SinSigil.stamp(self, pack_sin, Vector2(size.x - SEAL_SIZE - 5.0, 5.0), SEAL_SIZE, 0.35 if purchased else (0.6 if disabled else 1.0))
	var seal := Rect2(6, 5, 20, 19)
	PixelArt.notched_rect(self, seal, ink.darkened(0.63))
	# mühür mumu gibi kabarık: üst kenarda ışık, alt kenarda gölge, simgenin altında koyu iz
	draw_rect(Rect2(seal.position.x + 1, seal.position.y, seal.size.x - 2, 1), Color(ink, 0.55))
	draw_rect(Rect2(seal.position.x + 1, seal.end.y - 1, seal.size.x - 2, 1), Color(0, 0, 0, 0.45))
	var glyph_size := PixelArt.glyph_size(family_key, 2)
	var origin := (seal.get_center() - glyph_size * 0.5).floor()
	PixelArt.draw_glyph(self, family_key, origin + Vector2(0, 1), 2, Color(0, 0, 0, 0.5))
	PixelArt.draw_glyph(self, family_key, origin, 2, ink)
	var footer := Rect2(3, 71, size.x - 6, size.y - 74)
	draw_rect(footer, Color(UITheme.BG, 0.75))
	draw_line(footer.position, footer.position + Vector2(footer.size.x, 0), ink.darkened(0.45))
	if not disabled:
		PixelArt.notched_rect(self, Rect2(8, 74, 16, 15), ink.darkened(0.62))
	elif not purchased:
		PixelArt.draw_glyph(self, "coin", Vector2(10, 75), 2, UITheme.GOLD.darkened(0.25))
	if purchased:
		var center := Vector2(size.x * 0.5, 48)
		PixelArt.notched_rect(self, Rect2(center - Vector2(11, 10), Vector2(22, 20)), UITheme.GOOD.darkened(0.68))
		draw_line(center + Vector2(-6, 0), center + Vector2(-2, 4), UITheme.GOOD, 2)
		draw_line(center + Vector2(-2, 4), center + Vector2(6, -5), UITheme.GOOD, 2)
