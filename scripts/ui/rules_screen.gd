extends ColorRect
## Menüdeki "Kurallar" sayfası: yeni oyuncuya oyunun akışını tek bakışta anlatır.
## Sayılar kodun sabitlerinden üretilir, bu yüzden denge değişince sayfa eskimez.

signal closed

const SinSigil := preload("res://scripts/ui/sin_sigil.gd")
const ENTRY_H := 76.0       # Günahlar sayfasında bir günahın kapladığı yükseklik
const ENTRY_W := 292.0

var unlocked_tier := 0   # menüdeki rekor kaydından gelir; kilitli dereceler soluk gösterilir
var _title: Label
var _rules_page: Control
var _sins_page: Control
var _page_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.025, 0.015, 0.05, 0.93)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := Panel.new()
	panel.position = Vector2(16, 8)
	panel.size = Vector2(608, 344)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD))
	add_child(panel)
	UITheme.dress(panel, UITheme.GOLD)
	_title = _text(panel, Rect2(14, 8, 300, 22), 15, UITheme.GOLD)
	panel.add_child(UITheme.rule(Rect2(14, 30, 580, 1)))
	panel.add_child(UITheme.family_strip(Rect2(14, 31, 580, 2)))
	# iki sayfa: Kurallar (tur, cadı, el türü, Kefaret) ve Günahlar (yedi günahın mührü, nimet-bedeli, Patron kuralı)
	_rules_page = Control.new()
	_rules_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_rules_page)
	_text(_rules_page, Rect2(14, 38, 288, 196), 8, Color.WHITE).text = round_text()
	_text(_rules_page, Rect2(312, 38, 288, 196), 8, Color.WHITE).text = witch_text()
	_text(_rules_page, Rect2(14, 242, 580, 26), 8, UITheme.DIM.lightened(0.35)).text = hands_text()
	_text(_rules_page, Rect2(14, 276, 580, 60), 8, UITheme.GOLD.darkened(0.1)).text = penance_text()
	_sins_page = _build_sins_page()
	panel.add_child(_sins_page)
	var close := Button.new()
	close.text = "Kapat (Esc)"
	close.position = Vector2(500, 8)
	close.size = Vector2(94, 20)
	close.pressed.connect(close_screen)
	UITheme.style_button(close, Color(0.30, 0.22, 0.08), UITheme.GOLD)
	panel.add_child(close)
	_page_btn = Button.new()
	_page_btn.position = Vector2(396, 8)
	_page_btn.size = Vector2(98, 20)
	_page_btn.pressed.connect(toggle_page)
	UITheme.style_button(_page_btn, Color(0.20, 0.15, 0.08), UITheme.GOLD.darkened(0.3))
	panel.add_child(_page_btn)
	show_sins(false)
	UITheme.tune_buttons(self)


## Günahlar sayfası: her günah için mühür, ad, Sv.1 nimet-bedeli ve o günahın Patron kuralı.
## Bölüm sırasıyla dizilir (oyuncunun karşılaşacağı sıra); sol sütunda ilk dört, sağda kalan üç ve bir ipucu.
func _build_sins_page() -> Control:
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var entries := sin_entries()
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var column := 0 if i < 4 else 1
		var row := i if i < 4 else i - 4
		var origin := Vector2(14.0 + column * (ENTRY_W + 8.0), 40.0 + row * ENTRY_H)
		var seal := SinSigil.icon(entry["sin"], 30.0)
		seal.position = origin + Vector2(2, 4)
		page.add_child(seal)
		_text(page, Rect2(origin + Vector2(40, 0), Vector2(ENTRY_W - 44, 14)), 10, UITheme.GOLD).text = entry["title"]
		_text(page, Rect2(origin + Vector2(40, 15), Vector2(ENTRY_W - 44, 34)), 8, Color.WHITE).text = entry["effect"]
		_text(page, Rect2(origin + Vector2(40, 50), Vector2(ENTRY_W - 44, 12)), 8, UITheme.BAD.lightened(0.2)).text = entry["boss"]
		page.add_child(UITheme.rule(Rect2(origin + Vector2(0, ENTRY_H - 8.0), Vector2(ENTRY_W, 1))))
	var note := _text(page, Rect2(14.0 + ENTRY_W + 8.0, 40.0 + 3 * ENTRY_H, ENTRY_W, 64), 8, UITheme.DIM.lightened(0.35))
	note.text = "Mühür, günahı olan cadının kartında (sol üst), tur ekranında ve pazarda görünür.\nEtkiler Sv.1 içindir; seviye yükseldikçe nimet de bedel de büyür (Sv.%d'ye kadar).\nHer bölüm bir günahtır; son turu o günahın Patron kuralıyla oynanır." % Defs.MAX_WITCH_LEVEL
	return page


## Sayfa verisi (bölüm sırasıyla): mühür numarası, "1. Kibir" başlığı, Sv.1 nimet+bedel, Patron kuralı.
static func sin_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in Defs.ANTE_SINS.size():
		var sin: Defs.Sin = Defs.ANTE_SINS[i]
		var lines := WitchEffects.describe(sin, 1).split("\n")
		out.append({
			"sin": sin,
			"title": "%d. %s" % [i + 1, Defs.SIN_NAMES[sin]],
			"effect": "Nimet: %s\n%s" % [lines[0], lines[1] if lines.size() > 1 else ""],
			"boss": RunState.boss_rule(sin),
		})
	return out


## Sayfayı değiştirir: Kurallar ↔ Günahlar.
func toggle_page() -> void:
	show_sins(not _sins_page.visible)


func show_sins(on: bool) -> void:
	_sins_page.visible = on
	_rules_page.visible = not on
	_title.text = "Yedi Günah" if on else "Kurallar"
	_page_btn.text = "Kurallar (G)" if on else "Günahlar (G)"


func close_screen() -> void:
	closed.emit()


## Sayfa açıkken altındaki ekranın kısayolları (Boşluk = oyna gibi) çalışmasın:
## bu sayfa yalnızca kapatma tuşlarını işler, F11 dışındaki her tuşu yutar.
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or k.keycode == KEY_F11:
		return
	if k.keycode in [KEY_G, KEY_TAB]:
		toggle_page()
	elif k.keycode in [KEY_ESCAPE, KEY_K] or UITheme.is_confirm_key(k.keycode):
		close_screen()
	get_viewport().set_input_as_handled()


## Tur akışı, puan ve ödül mekanikleri.
static func round_text() -> String:
	return "\n".join([
		"TUR",
		"%d bölüm x 3 tur = %d tur; her turda hedef puana ulaş." % [RunState.ANTE_COUNT, RunState.ANTE_COUNT * 3],
		"%d kartlık el; her elde en fazla %d kart oyna, %d kart at." % [Defs.HAND_SIZE, Defs.PLAY_LIMIT, Defs.DISCARD_LIMIT],
		"Turda %d el, %d atma hakkı var. Hedefe ulaşınca tur biter." % [Defs.HANDS_PER_ROUND, Defs.DISCARDS_PER_ROUND],
		"",
		"PUAN = TABAN x ÇARPAN",
		"Taban: oynanan kartların puanı. Çarpan: el türü + bonuslar.",
		"Yeni tür: turda ilk kez oynanan el türü +%s çarpan." % Defs.fmt(Scoring.NEW_HAND_BONUS),
		"Ustalık: bir eli %d, %d, %d kez oynayınca seviye atlar (+%s çarpan)." % [
			Defs.MASTERY_STEPS[0], Defs.MASTERY_STEPS[1], Defs.MASTERY_STEPS[2], Defs.fmt(Defs.MASTERY_MULT)],
		"Tempo: bir el hedefin 1/%d'ünü getirirse seri sürer (+%s çarpan)." % [Defs.HANDS_PER_ROUND, Defs.fmt(Defs.TEMPO_STEP)],
		"Mühür: dört ailenin kartını da oynarsan +1 atma hakkı.",
		"Ahit (A): ilk elden önce seç, iki eli bağla ve para kazan.",
		"ÖDÜL: tur + kalan el + faiz ($%d'te $1) + taşırma + tempo." % Defs.INTEREST_STEP,
		"Patron turu ganimeti: $%d (her %d bölümde +$1)." % [Defs.BOSS_BOUNTY_BASE, Defs.BOSS_BOUNTY_EVERY],
		"Zaferden sonra Sonsuz Gece (C): hedefler büyür, koşu sürer.",
	])


## Cadılar, Sabbat, Pazar ve Patron turları.
static func witch_text() -> String:
	return "\n".join([
		"CADILAR",
		"Destede dört cadı var (her aileden bir). Puan vermezler.",
		"Elindeyken nimet + bedel getirir; seviye (1-%d) ikisini büyütür." % Defs.MAX_WITCH_LEVEL,
		"Lethe oynarsan cadı puan bedelleri o el için askıya alınır.",
		"Dört cadıyı birlikte oyna: Sabbat, her cadı %d puan." % Defs.SABBAT_POINTS,
		"",
		"PAZAR",
		"3 paket: Aile, Rol (+%d), Cadı, Ritüel, Arınma (kart çıkarır)." % ShopPack.ROLE_BONUS,
		"Sıradaki turun hedefi ve Patron kuralı pazarın üstünde yazar.",
		"Yenileme $%d, her %d yenilemede +$1 (günahsız cadıya paket hep çıkar)." % [Defs.REROLL_BASE_COST, Defs.REROLL_RAMP_EVERY],
		"PATRON: her bölümün son turunda günaha göre özel kural.",
		"KISAYOLLAR",
		"1-9 / ←→↑↓ seç, Boşluk oyna, D at, S sırala, H rehber,",
		"B deste, O çekiş, F hız, M ses, K kurallar, Esc duraklat, F11 tam ekran.",
	])


## El türleri ve çarpanları, tablodan üretilir.
static func hands_text() -> String:
	var parts: Array[String] = []
	for id: String in HandEvaluator.HANDS:
		parts.append("%s x%s" % [HandEvaluator.HANDS[id]["name"], Defs.fmt(HandEvaluator.HANDS[id]["mult"])])
	return "EL TÜRLERİ: " + "  ·  ".join(parts)


## Kefaret derecelerinin tablosu; açılmamış dereceler "kilitli" yazar.
func penance_text() -> String:
	var parts: Array[String] = []
	for tier in range(1, Penance.MAX_TIER + 1):
		var line := "%d %s: %s" % [tier, Penance.tier_name(tier), Penance.rule_text(tier)]
		parts.append(line if tier <= unlocked_tier else line + " (kilitli)")
	return "KEFARET (zaferle açılır, dereceler birikir)\n" + "  ·  ".join(parts)


static func _text(parent: Control, r: Rect2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
